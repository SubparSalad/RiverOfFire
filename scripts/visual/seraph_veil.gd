extends Node3D
## The projected "angel of light" that hides a horn-king (2 Cor 11:14).
## Six glowing wings drawn additively behind the king's sprite. While it is up
## the king takes almost no damage; Ilka's Discernment exposes it.

const PixelArt := preload("res://scripts/visual/pixel_art.gd")

var quad: MeshInstance3D
var material: StandardMaterial3D
var light: OmniLight3D
var _t := 0.0
var _base_scale := 1.0


func setup(width: float = 7.0, center_height: float = 3.0) -> void:
	var sheet := PixelArt.sheet("veil")
	var cell: Vector2i = sheet["cell"]
	var q := QuadMesh.new()
	q.size = Vector2(width, width * float(cell.y) / float(cell.x))
	material = StandardMaterial3D.new()
	material.albedo_texture = sheet["albedo"]
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(1.4, 1.2, 0.8, 1.0)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	quad = MeshInstance3D.new()
	quad.mesh = q
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = Vector3(0, center_height, -0.3)
	add_child(quad)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.88, 0.6)
	light.light_energy = 3.0
	light.omni_range = 9.0
	light.position = Vector3(0, center_height, 1.2)
	add_child(light)


func _process(delta: float) -> void:
	_t += delta
	if quad:
		var s := _base_scale * (1.0 + sin(_t * 2.2) * 0.03)
		quad.scale = Vector3(s, s, s)


## Shatter outward and vanish.
func expose() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "_base_scale", 1.6, 0.6)
	t.tween_property(material, "albedo_color:a", 0.0, 0.6)
	t.tween_property(light, "light_energy", 0.0, 0.6)
	await t.finished
	visible = false


## The projector reboots: the light comes back.
func restore() -> void:
	visible = true
	_base_scale = 0.6
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "_base_scale", 1.0, 0.8)
	t.tween_property(material, "albedo_color:a", 1.0, 0.8)
	t.tween_property(light, "light_energy", 3.0, 0.8)
