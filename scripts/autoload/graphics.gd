extends Node
## Graphics presets. Ultra renders at native resolution with every effect on;
## the Steam Deck preset keeps the same look (fog, glow, shadows, ambient
## occlusion) and pays for it with FSR upscaling and smaller shadow maps.
##
## Picked automatically: "deck" when Steam reports a Steam Deck (SteamDeck=1),
## otherwise "ultra". Override with `-- --preset=high` (ultra, high, deck, low).
## F3 cycles presets in game. F2 toggles the optional retro (PS1) filter.

signal changed(preset: String)

const PRESETS := ["ultra", "high", "deck", "low"]

var preset := "ultra"
var retro_filter := false

var _retro_layer: CanvasLayer
var _retro_rect: ColorRect
var _toast: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SteamDeck") == "1":
		preset = "deck"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--preset="):
			var p := a.substr(9)
			if PRESETS.has(p):
				preset = p
		elif a == "--low-spec":
			preset = "deck"
		elif a == "--retro":
			retro_filter = true
	_build_retro_layer()
	apply.call_deferred()


func is_deck() -> bool:
	return preset == "deck"


## Effect switches read by EnvBuilder when it builds an Environment.
func want(effect: String) -> bool:
	match effect:
		"ssil":
			return preset == "ultra"
		"ssao":
			return preset != "low"
		"volumetric_fog":
			return preset != "low"
		"shadows_many":
			return preset == "ultra" or preset == "high"
	return true


## How much ground clutter (grass, wildflowers, leaf cards) to scatter, as a
## share of the full Ultra density. Scenes multiply their counts by this.
func clutter_density() -> float:
	match preset:
		"high":
			return 0.7
		"deck":
			return 0.45
		"low":
			return 0.25
	return 1.0


## How far away grass is still drawn, in metres.
func clutter_range() -> float:
	return {"ultra": 90.0, "high": 70.0, "deck": 50.0, "low": 38.0}.get(preset, 70.0)


func apply() -> void:
	var vp := get_viewport()
	match preset:
		"ultra":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.positional_shadow_atlas_size = 8192
			RenderingServer.directional_shadow_atlas_set_size(8192, true)
			RenderingServer.environment_set_volumetric_fog_volume_size(160, 128)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 2, 50, 300)
		"high":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.positional_shadow_atlas_size = 4096
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.environment_set_volumetric_fog_volume_size(96, 96)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300)
		"deck":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.scaling_3d_scale = 0.77
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.positional_shadow_atlas_size = 2048
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.environment_set_volumetric_fog_volume_size(48, 48)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 1, 50, 300)
		"low":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.67
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.positional_shadow_atlas_size = 1024
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
	if preset == "deck" and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_retro_layer.visible = retro_filter
	changed.emit(preset)


func set_retro(on: bool) -> void:
	retro_filter = on
	_retro_layer.visible = retro_filter


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_ps1"):
		set_retro(not retro_filter)
		_show_toast("Retro filter " + ("on" if retro_filter else "off"))
	elif event is InputEventKey and (event as InputEventKey).pressed and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_F3:
		preset = PRESETS[(PRESETS.find(preset) + 1) % PRESETS.size()]
		apply()
		_show_toast("Graphics: " + preset.capitalize() + "  (reload the area for every effect)")


func _build_retro_layer() -> void:
	# Optional PS1 look: point-sampled 240-line downscale, ordered dither and
	# 15-bit colour banding. Sits above the 3D view and below every HUD.
	_retro_layer = CanvasLayer.new()
	_retro_layer.layer = 1
	add_child(_retro_layer)
	_retro_rect = ColorRect.new()
	_retro_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_retro_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float lines = 240.0;
void fragment() {
	vec2 vp = vec2(textureSize(screen, 0));
	vec2 grid = vec2(floor(lines * vp.x / vp.y), lines);
	vec2 cell = floor(SCREEN_UV * grid);
	vec3 c = texture(screen, (cell + 0.5) / grid).rgb;
	int bx = int(mod(cell.x, 4.0));
	int by = int(mod(cell.y, 4.0));
	int bayer[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float d = (float(bayer[by * 4 + bx]) / 16.0 - 0.5) / 31.0;
	c = floor((c + d) * 31.0 + 0.5) / 31.0;
	COLOR = vec4(c, 1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_retro_rect.material = mat
	_retro_layer.add_child(_retro_rect)
	_retro_layer.visible = false
	_toast = Label.new()
	_toast.add_theme_font_size_override("font_size", 30)
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.position = Vector2(40, 40)
	_toast.modulate.a = 0.0
	var top := CanvasLayer.new()
	top.layer = 60
	add_child(top)
	top.add_child(_toast)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(1.5)
	t.tween_property(_toast, "modulate:a", 0.0, 0.5)
