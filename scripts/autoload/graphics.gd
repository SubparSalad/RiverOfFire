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
## The vertex-snap grid PS1 mode gives the world shaders (0 = off).
var ps1_jitter := 0.0

var _retro_layer: CanvasLayer
var _retro_rect: ColorRect
var _toast: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SteamDeck") == "1":
		preset = "deck"
	var saved := String(Settings.get_value("graphics/preset"))
	if PRESETS.has(saved):
		preset = saved
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--preset="):
			var p := a.substr(9)
			if PRESETS.has(p):
				preset = p
		elif a == "--low-spec":
			preset = "deck"
		elif a == "--retro":
			Settings.values["video/ps1_mode"] = true
	_build_retro_layer()
	apply.call_deferred()


## Picks a preset and drops the player's per-effect overrides.
func set_preset(p: String) -> void:
	preset = p
	Settings.set_value("graphics/overrides", {}, false)
	Settings.set_value("graphics/preset", p)


func is_deck() -> bool:
	return preset == "deck"


## What each preset turns on. Any of these the player changes in Options is
## an override (Settings "graphics/overrides") on top of the preset.
const PRESET_VALUES := {
	"ultra": {"msaa": 4, "screen_aa": "off", "taa": false, "shadows": "ultra", "ssao": true, "ssil": true,
		"ssr": false, "volumetric_fog": true, "fog": true, "bloom": true, "dof": true, "clutter": 1.0, "lod": 1.0},
	"high": {"msaa": 2, "screen_aa": "off", "taa": false, "shadows": "high", "ssao": true, "ssil": false,
		"ssr": false, "volumetric_fog": true, "fog": true, "bloom": true, "dof": true, "clutter": 0.7, "lod": 1.0},
	"deck": {"msaa": 0, "screen_aa": "fxaa", "taa": false, "shadows": "medium", "ssao": true, "ssil": false,
		"ssr": false, "volumetric_fog": true, "fog": true, "bloom": true, "dof": true, "clutter": 0.45, "lod": 2.0},
	"low": {"msaa": 0, "screen_aa": "fxaa", "taa": false, "shadows": "low", "ssao": false, "ssil": false,
		"ssr": false, "volumetric_fog": false, "fog": true, "bloom": true, "dof": false, "clutter": 0.25, "lod": 4.0},
}
const SHADOW_SIZES := {"off": 0, "low": 1024, "medium": 2048, "high": 4096, "ultra": 8192}


## The value of one GPU effect: the player's override, else the preset's.
func effect(name: String) -> Variant:
	var o: Dictionary = Settings.get_value("graphics/overrides") if is_instance_valid(Settings) else {}
	if o.has(name):
		return o[name]
	return PRESET_VALUES.get(preset, PRESET_VALUES["ultra"]).get(name)


func is_custom() -> bool:
	return not (Settings.get_value("graphics/overrides") as Dictionary).is_empty()


## Effect switches read by EnvBuilder when it builds an Environment.
func want(name: String) -> bool:
	match name:
		"shadows_many":
			return effect("shadows") in ["high", "ultra"]
		"shadows":
			return effect("shadows") != "off"
	var v: Variant = effect(name)
	return true if v == null else bool(v)


## How much ground clutter (grass, wildflowers, leaf cards) to scatter, as a
## share of the full Ultra density. Scenes multiply their counts by this.
func clutter_density() -> float:
	return float(effect("clutter"))


## How far away grass is still drawn, in metres.
func clutter_range() -> float:
	return lerpf(38.0, 90.0, clampf((clutter_density() - 0.25) / 0.75, 0.0, 1.0))


func apply() -> void:
	var vp := get_viewport()
	var scale := float(Settings.get_value("video/render_scale"))
	if preset == "deck" and not (Settings.get_value("graphics/overrides") as Dictionary).has("render_scale") \
			and is_equal_approx(scale, 1.0):
		scale = 0.77
	match String(Settings.get_value("video/upscaler")):
		"fsr":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		"fsr2":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		_:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if preset == "deck" and scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale
	vp.fsr_sharpness = (1.0 - float(Settings.get_value("video/sharpness"))) * 2.0
	vp.msaa_3d = {2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X, 8: Viewport.MSAA_8X}.get(int(effect("msaa")), Viewport.MSAA_DISABLED)
	vp.screen_space_aa = {"fxaa": Viewport.SCREEN_SPACE_AA_FXAA, "smaa": Viewport.SCREEN_SPACE_AA_SMAA}.get(String(effect("screen_aa")), Viewport.SCREEN_SPACE_AA_DISABLED)
	vp.use_taa = bool(effect("taa")) or vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2
	vp.mesh_lod_threshold = float(effect("lod"))
	var shadow: int = SHADOW_SIZES.get(String(effect("shadows")), 4096)
	vp.positional_shadow_atlas_size = maxi(shadow, 256)
	RenderingServer.directional_shadow_atlas_set_size(maxi(shadow, 256), true)
	var soft: int = {"off": RenderingServer.SHADOW_QUALITY_HARD, "low": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		"medium": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "high": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
		"ultra": RenderingServer.SHADOW_QUALITY_SOFT_HIGH}.get(String(effect("shadows")), RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	match String(effect("shadows")):
		"ultra":
			RenderingServer.environment_set_volumetric_fog_volume_size(160, 128)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 2, 50, 300)
		"high":
			RenderingServer.environment_set_volumetric_fog_volume_size(96, 96)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300)
		_:
			RenderingServer.environment_set_volumetric_fog_volume_size(48, 48)
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 1, 50, 300)
	_apply_shadows_to_lights(get_tree().root)
	for we in _world_environments(get_tree().root):
		apply_environment(we.environment)
	retro_filter = bool(Settings.get_value("video/ps1_mode"))
	_apply_post()
	changed.emit(preset)


## Sets the player's effects on an Environment. EnvBuilder calls this when it
## builds one; apply() calls it again on every live one when a setting changes.
## The scene's own fog density is kept in "base_fog" metadata, so switching
## volumetric fog off (which thickens plain fog to make up) can be undone.
func apply_environment(env: Environment) -> void:
	if env == null:
		return
	if not env.has_meta("base_fog"):
		env.set_meta("base_fog", env.fog_density)
	env.ssao_enabled = want("ssao")
	env.ssil_enabled = want("ssil")
	env.ssr_enabled = want("ssr")
	env.glow_enabled = want("bloom")
	env.fog_enabled = want("fog")
	env.volumetric_fog_enabled = want("volumetric_fog") and want("fog")
	env.fog_density = float(env.get_meta("base_fog")) * (1.0 if env.volumetric_fog_enabled else 1.6)


func _world_environments(n: Node) -> Array[WorldEnvironment]:
	var out: Array[WorldEnvironment] = []
	if n is WorldEnvironment:
		out.append(n)
	for c in n.get_children():
		out.append_array(_world_environments(c))
	return out


## Shadows "off" turns off the sun's shadow; the other levels leave lights as
## their scene made them.
func _apply_shadows_to_lights(n: Node) -> void:
	if n is DirectionalLight3D:
		var l := n as DirectionalLight3D
		if not l.has_meta("had_shadow"):
			l.set_meta("had_shadow", l.shadow_enabled)
		l.shadow_enabled = bool(l.get_meta("had_shadow")) and want("shadows")
	for c in n.get_children():
		_apply_shadows_to_lights(c)


func set_retro(on: bool) -> void:
	Settings.set_value("video/ps1_mode", on)


## The full-screen pass: PS1 mode (line grid, dither, colour depth) and the
## player's brightness, contrast and colour-vision filter. It is only on when
## one of them is not neutral. PS1 vertex jitter is a shader global read by the
## surface and rock shaders.
func _apply_post() -> void:
	var ps1 := retro_filter
	var mat := _retro_rect.material as ShaderMaterial
	var cb := String(Settings.get_value("access/colorblind"))
	var bright := float(Settings.get_value("video/brightness"))
	var contrast := float(Settings.get_value("video/contrast"))
	mat.set_shader_parameter("ps1", ps1)
	mat.set_shader_parameter("lines", float(Settings.get_value("video/ps1_lines")))
	mat.set_shader_parameter("dither", bool(Settings.get_value("video/ps1_dither")))
	mat.set_shader_parameter("levels", pow(2.0, float(Settings.get_value("video/ps1_color_bits"))) - 1.0)
	mat.set_shader_parameter("brightness", bright)
	mat.set_shader_parameter("contrast", contrast)
	mat.set_shader_parameter("cb_mode", ["off", "protanopia", "deuteranopia", "tritanopia"].find(cb))
	mat.set_shader_parameter("cb_strength", float(Settings.get_value("access/colorblind_strength")))
	_retro_layer.visible = ps1 or cb != "off" or not is_equal_approx(bright, 1.0) or not is_equal_approx(contrast, 1.0)
	ps1_jitter = float(Settings.get_value("video/ps1_lines")) if ps1 and bool(Settings.get_value("video/ps1_jitter")) else 0.0
	RenderingServer.global_shader_parameter_set("ps1_jitter", ps1_jitter)


func post_visible() -> bool:
	return _retro_layer.visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_ps1"):
		set_retro(not retro_filter)
		_show_toast("PS1 mode " + ("on" if retro_filter else "off"))
	elif event is InputEventKey and (event as InputEventKey).pressed and not event.is_echo() \
			and (event as InputEventKey).physical_keycode == KEY_F3:
		set_preset(PRESETS[(PRESETS.find(preset) + 1) % PRESETS.size()])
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
uniform bool ps1 = false;
uniform float lines = 240.0;
uniform bool dither = true;
uniform float levels = 31.0;
uniform float brightness = 1.0;
uniform float contrast = 1.0;
uniform int cb_mode = 0;
uniform float cb_strength = 1.0;

// Colour-vision correction (daltonize): simulate what the eye misses and
// move that difference into channels it can see.
vec3 daltonize(vec3 c, int mode, float k) {
	vec3 lms = mat3(vec3(17.8824, 3.45565, 0.0299566), vec3(43.5161, 27.1554, 0.184309), vec3(4.11935, 3.86714, 1.46709)) * c;
	vec3 sim = lms;
	if (mode == 1) sim.x = 2.02344 * lms.y - 2.52581 * lms.z;
	else if (mode == 2) sim.y = 0.494207 * lms.x + 1.24827 * lms.z;
	else sim.z = -0.395913 * lms.x + 0.801109 * lms.y;
	vec3 rgb = mat3(vec3(0.0809444479, -0.0102485335, -0.000365296938), vec3(-0.130504409, 0.0540193266, -0.00412161469), vec3(0.116721066, -0.113614708, 0.693511405)) * sim;
	vec3 err = c - rgb;
	vec3 fix = vec3(0.0, err.r * 0.7 + err.g, err.r * 0.7 + err.b);
	return clamp(c + fix * k, 0.0, 1.0);
}

void fragment() {
	vec2 vp = vec2(textureSize(screen, 0));
	vec2 uv = SCREEN_UV;
	vec2 cell = floor(uv * vp);
	if (ps1) {
		vec2 grid = vec2(floor(lines * vp.x / vp.y), lines);
		cell = floor(uv * grid);
		uv = (cell + 0.5) / grid;
	}
	vec3 c = texture(screen, uv).rgb;
	if (ps1) {
		float d = 0.0;
		if (dither) {
			int bx = int(mod(cell.x, 4.0));
			int by = int(mod(cell.y, 4.0));
			int bayer[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
			d = (float(bayer[by * 4 + bx]) / 16.0 - 0.5) / levels;
		}
		c = floor((c + d) * levels + 0.5) / levels;
	}
	c = (c - 0.5) * contrast + 0.5;
	c = clamp(c * brightness, 0.0, 1.0);
	if (cb_mode > 0) {
		c = daltonize(c, cb_mode, cb_strength);
	}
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
