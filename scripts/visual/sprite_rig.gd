extends Node3D
## A pixel-art sprite standing in the 3D world.
##
## Draws one frame of a sprite sheet on a quad that always turns to face the
## camera's yaw (upright, like pixel sprites in a 3D diorama), lit by the scene's lights
## through the pixel_sprite shader. Also draws a soft blob shadow on the ground.

const SHADER := preload("res://shaders/pixel_sprite.gdshader")
const PIXEL_SIZE := 0.045

var material: ShaderMaterial
var quad_mesh: MeshInstance3D
var shadow_mesh: MeshInstance3D
var hframes := 1
var vframes := 1
var height := 1.0

var _anim: Array = []
var _anim_fps := 8.0
var _anim_time := 0.0
var _anim_loop := true
var _frame := 0
var _flash := 0.0
var _flash_decay := 6.0
var _hover := 0.0
var _hover_time := 0.0


func setup(sheet: Dictionary, pixel_size: float = PIXEL_SIZE, shadow_radius: float = 0.45) -> void:
	# Sheets carry their own pixel size; the argument is the fallback.
	pixel_size = sheet.get("pixel_size", pixel_size)
	hframes = sheet["hframes"]
	vframes = sheet["vframes"]
	var cell: Vector2i = sheet["cell"]
	var quad := QuadMesh.new()
	quad.size = Vector2(cell.x * pixel_size, cell.y * pixel_size)
	quad.center_offset = Vector3(0.0, quad.size.y * 0.5, 0.0)
	height = quad.size.y

	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("albedo_tex", sheet["albedo"])
	material.set_shader_parameter("normal_tex", sheet["normal"])
	if sheet.has("emission"):
		material.set_shader_parameter("emission_tex", sheet["emission"])
		material.set_shader_parameter("emission_strength", 2.5)
	material.set_shader_parameter("frames", Vector2(hframes, vframes))

	quad_mesh = MeshInstance3D.new()
	quad_mesh.mesh = quad
	quad_mesh.material_override = material
	quad_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(quad_mesh)

	if shadow_radius > 0.0:
		shadow_mesh = MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(shadow_radius * 2.4, shadow_radius * 1.4)
		shadow_mesh.mesh = plane
		shadow_mesh.material_override = _shadow_material()
		shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadow_mesh.position.y = 0.02
		add_child(shadow_mesh)
	set_frame(0)


static var _shadow_mat: StandardMaterial3D

static func _shadow_material() -> StandardMaterial3D:
	if _shadow_mat:
		return _shadow_mat
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.55))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.albedo_texture = tex
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _shadow_mat


## Float the sprite above its shadow (drones, spirits).

## Swap the colour sheet in place (same frames and normals): the per-act
## party palette uses this so a walker can change look without a rebuild.
func set_albedo(sheet: Dictionary) -> void:
	material.set_shader_parameter("albedo_tex", sheet["albedo"])

func set_hover(amount: float) -> void:
	_hover = amount


func play(frames: Array, fps: float = 8.0, loop: bool = true) -> void:
	if frames == _anim and loop == _anim_loop:
		return
	_anim = frames
	_anim_fps = fps
	_anim_loop = loop
	_anim_time = 0.0
	if not frames.is_empty():
		set_frame(frames[0])


func hold(frame: int) -> void:
	_anim = []
	set_frame(frame)


func set_frame(frame: int) -> void:
	_frame = frame
	if material:
		material.set_shader_parameter("frame", float(frame))


func set_flip(flip: bool) -> void:
	material.set_shader_parameter("flip_h", flip)


func set_tint(c: Color) -> void:
	material.set_shader_parameter("tint", c)


func set_glow(amount: float) -> void:
	material.set_shader_parameter("emission_boost", amount)


func set_rim(c: Color, strength: float) -> void:
	material.set_shader_parameter("rim_color", c)
	material.set_shader_parameter("rim_strength", strength)


func flash(c: Color = Color(1, 1, 1), strength: float = 1.0, decay: float = 6.0) -> void:
	_flash = strength
	_flash_decay = decay
	material.set_shader_parameter("flash_color", c)
	material.set_shader_parameter("flash", _flash)


func _process(delta: float) -> void:
	if not material:
		return
	if not _anim.is_empty():
		_anim_time += delta
		var idx := int(_anim_time * _anim_fps)
		if _anim_loop:
			idx = idx % _anim.size()
		else:
			idx = mini(idx, _anim.size() - 1)
		if _anim[idx] != _frame:
			set_frame(_anim[idx])
	if _flash > 0.0:
		_flash = maxf(_flash - delta * _flash_decay, 0.0)
		material.set_shader_parameter("flash", _flash)
	if _hover > 0.0:
		_hover_time += delta
		quad_mesh.position.y = _hover + sin(_hover_time * 3.0) * 0.12
	var cam := get_viewport().get_camera_3d()
	if cam:
		# Upright like diorama sprites, leaning back halfway toward a steep
		# camera so 48 px characters keep their height on screen.
		quad_mesh.global_rotation = Vector3(cam.global_rotation.x * 0.5, cam.global_rotation.y, 0.0)


## Picks the walk row for a ground-plane direction and sets flip.
## Returns "front", "back" or "side".
static func facing_for(dir: Vector3) -> String:
	if absf(dir.x) >= absf(dir.z) * 0.8:
		return "side"
	return "back" if dir.z < 0.0 else "front"
