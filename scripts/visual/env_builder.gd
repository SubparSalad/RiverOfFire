extends RefCounted
## Builds the lit 3D set dressing for every area: environments and
## post-processing, procedural stone, rock, lava and flame materials, gothic
## architecture (pillars, pointed arches, chains, cages, banners), the Gates of
## Hades with the Concord drilling rig, braziers, torches and embers.
##
## Everything is primitive or generated meshes plus procedural shaders, so it
## is placeholder art that already has the final lighting model and real
## surface detail. Painted textures can replace any material by id later.

const SURFACE := preload("res://shaders/surface.gdshader")
const ROCK := preload("res://shaders/rock.gdshader")
const LAVA := preload("res://shaders/lava.gdshader")
const FLAME := preload("res://shaders/flame.gdshader")

static var _materials := {}


## kind: "gates" (hell cavern), "town" (night), "world" (dusk over the
## Dry River), "battle" (same as gates), "ship" (a Concord ship interior,
## the dungeon kit's Daystar).
static func make_environment(kind: String = "gates") -> WorldEnvironment:
	var env := Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 0.9
	env.set_glow_level(1, 0.6)
	env.set_glow_level(3, 1.0)
	env.set_glow_level(5, 0.8)
	env.fog_enabled = true
	env.adjustment_enabled = true
	match kind:
		"town", "world":
			# The prologue: a green, living country in golden late-afternoon
			# light. The realms below get darker from here on down.
			# A painted day sky with drifting, sun-lit clouds (shaders/day_sky).
			var sky := Sky.new()
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/day_sky.gdshader")
			sm.set_shader_parameter("cloud_cover", 0.5 if kind == "world" else 0.42)
			sky.sky_material = sm
			# The clouds drift, so the sky is redrawn every frame; a 256 px
			# radiance map in real-time mode keeps that cheap.
			sky.process_mode = Sky.PROCESS_MODE_REALTIME
			sky.radiance_size = Sky.RADIANCE_SIZE_256
			env.background_mode = Environment.BG_SKY
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_energy = 0.75
			env.tonemap_exposure = 1.0
			env.glow_intensity = 0.7
			env.glow_bloom = 0.04
			# Soft blue aerial haze, a touch of golden light shafts.
			env.fog_light_color = Color(0.62, 0.7, 0.82)
			env.fog_density = 0.004 if kind == "world" else 0.006
			env.fog_sky_affect = 0.25
			env.volumetric_fog_density = 0.004
			env.volumetric_fog_albedo = Color(1.0, 0.92, 0.78)
			env.volumetric_fog_emission = Color(0.0, 0.0, 0.0)
			env.volumetric_fog_anisotropy = 0.6
			env.adjustment_contrast = 1.06
			env.adjustment_saturation = 1.12
		"ship":
			# A Concord ship interior going wrong (style guide, "The Daystar"):
			# cold blue-black air, cyan panel light, red emergency strobes and
			# smoke. The strobes and fires are the scene's own lights.
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.012, 0.03, 0.045)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.38, 0.56, 0.66)
			env.ambient_light_energy = 0.38
			env.tonemap_exposure = 1.1
			env.glow_intensity = 0.9
			env.glow_bloom = 0.06
			env.fog_light_color = Color(0.03, 0.07, 0.1)
			env.fog_density = 0.016
			env.volumetric_fog_density = 0.02
			env.volumetric_fog_albedo = Color(0.55, 0.62, 0.7)
			env.volumetric_fog_emission = Color(0.012, 0.0, 0.0)
			env.volumetric_fog_anisotropy = 0.35
			env.adjustment_contrast = 1.1
			env.adjustment_saturation = 1.05
		_:
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.016, 0.008, 0.01)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.5, 0.36, 0.32)
			env.ambient_light_energy = 0.42
			env.tonemap_exposure = 1.15
			env.glow_intensity = 1.0
			env.glow_bloom = 0.08
			env.fog_light_color = Color(0.14, 0.05, 0.035)
			env.fog_density = 0.014
			env.volumetric_fog_density = 0.016
			env.volumetric_fog_albedo = Color(0.75, 0.5, 0.4)
			env.volumetric_fog_emission = Color(0.03, 0.006, 0.0)
			env.volumetric_fog_anisotropy = 0.4
			env.adjustment_contrast = 1.12
			env.adjustment_saturation = 1.1
	env.volumetric_fog_emission_energy = 1.0
	# Graphics presets (Graphics autoload) decide the expensive effects.
	env.ssao_enabled = Graphics.want("ssao")
	env.ssao_intensity = 1.8
	env.ssao_radius = 1.2
	env.ssil_enabled = Graphics.want("ssil")
	env.volumetric_fog_enabled = Graphics.want("volumetric_fog")
	if not env.volumetric_fog_enabled:
		env.fog_density *= 1.6
	var we := WorldEnvironment.new()
	we.environment = env
	return we


## Tilt-shift depth of field: a miniature diorama feel.
static func make_camera_attributes(far: float = 24.0) -> CameraAttributesPractical:
	var ca := CameraAttributesPractical.new()
	ca.dof_blur_far_enabled = true
	ca.dof_blur_far_distance = far
	ca.dof_blur_far_transition = far * 0.6
	ca.dof_blur_near_enabled = true
	ca.dof_blur_near_distance = 5.0
	ca.dof_blur_near_transition = 3.0
	ca.dof_blur_amount = 0.07
	return ca


# --- materials ----------------------------------------------------------------------

## Procedural surface presets (shaders/surface.gdshader).
const SURFACES := {
	"hell_floor": {"pattern": 0, "scale": 0.55, "color_a": Color(0.3, 0.24, 0.21), "color_b": Color(0.13, 0.1, 0.09),
		"mortar_color": Color(0.03, 0.015, 0.01), "mortar": 0.07, "grime": 0.6, "glow": 2.2, "bump": 1.4},
	"flagstone": {"pattern": 0, "scale": 0.7, "color_a": Color(0.36, 0.33, 0.3), "color_b": Color(0.2, 0.19, 0.18),
		"mortar_color": Color(0.06, 0.05, 0.05), "mortar": 0.05, "grime": 0.45, "bump": 1.2},
	"cobble": {"pattern": 3, "scale": 1.3, "color_a": Color(0.34, 0.32, 0.3), "color_b": Color(0.18, 0.17, 0.17),
		"mortar_color": Color(0.07, 0.06, 0.05), "mortar": 0.08, "grime": 0.5, "bump": 1.6, "wetness": 0.4},
	"dirt": {"pattern": 4, "scale": 0.5, "color_a": Color(0.25, 0.2, 0.15), "color_b": Color(0.14, 0.11, 0.08),
		"mortar_color": Color(0.1, 0.08, 0.06), "grime": 0.3, "bump": 0.8},
	"grass": {"pattern": 4, "scale": 0.35, "color_a": Color(0.3, 0.44, 0.15), "color_b": Color(0.14, 0.25, 0.08),
		"mortar_color": Color(0.2, 0.3, 0.1), "grime": 0.15, "bump": 0.9, "roughness_base": 0.95},
	"path": {"pattern": 4, "scale": 0.6, "color_a": Color(0.5, 0.42, 0.3), "color_b": Color(0.34, 0.28, 0.2),
		"mortar_color": Color(0.3, 0.25, 0.18), "grime": 0.2, "bump": 0.8},
	"ashlar": {"pattern": 1, "scale": 0.9, "color_a": Color(0.42, 0.38, 0.33), "color_b": Color(0.25, 0.23, 0.21),
		"mortar_color": Color(0.08, 0.07, 0.06), "mortar": 0.05, "grime": 0.55, "bump": 1.3},
	"dark_ashlar": {"pattern": 1, "scale": 0.7, "color_a": Color(0.2, 0.16, 0.15), "color_b": Color(0.1, 0.08, 0.08),
		"mortar_color": Color(0.02, 0.01, 0.01), "mortar": 0.06, "grime": 0.7, "bump": 1.5, "glow": 0.0},
	"plaster": {"pattern": 4, "scale": 0.8, "color_a": Color(0.58, 0.52, 0.42), "color_b": Color(0.4, 0.35, 0.28),
		"grime": 0.5, "bump": 0.6},
	"planks": {"pattern": 2, "scale": 2.2, "color_a": Color(0.33, 0.22, 0.13), "color_b": Color(0.18, 0.11, 0.07),
		"mortar_color": Color(0.04, 0.025, 0.015), "mortar": 0.05, "grime": 0.4, "bump": 1.0},
	"shingles": {"pattern": 5, "scale": 2.4, "color_a": Color(0.24, 0.16, 0.14), "color_b": Color(0.12, 0.08, 0.08),
		"mortar_color": Color(0.03, 0.02, 0.02), "mortar": 0.06, "grime": 0.5, "bump": 1.5},
	"bronze_panels": {"pattern": 6, "scale": 0.18, "color_a": Color(0.36, 0.25, 0.14), "color_b": Color(0.2, 0.13, 0.08),
		"mortar_color": Color(0.05, 0.03, 0.02), "mortar": 0.08, "grime": 0.6, "bump": 2.0,
		"metallic_base": 0.75, "roughness_base": 0.45},
}


static func surface(id: String) -> ShaderMaterial:
	var key := "surface:" + id
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	var p: Dictionary = SURFACES.get(id, SURFACES["flagstone"])
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	_materials[key] = m
	return m


## Rock palettes: "cave" (sooty basalt of the realms) or "sand" (the
## sandstone of the Dry River country above).
static func rock_material(veins: float = 0.0, seed_: float = 0.0, palette: String = "cave") -> ShaderMaterial:
	var key := "rock:%.2f:%.1f:%s" % [veins, seed_, palette]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = ROCK
	m.set_shader_parameter("veins", veins)
	m.set_shader_parameter("seed", seed_)
	if palette == "leaf":
		m.set_shader_parameter("color_a", Color(0.3, 0.5, 0.17))
		m.set_shader_parameter("color_b", Color(0.1, 0.24, 0.08))
		m.set_shader_parameter("strata", 0.5)
		m.set_shader_parameter("displace", 0.3)
		m.set_shader_parameter("freq", 1.4)
	elif palette == "sand":
		m.set_shader_parameter("color_a", Color(0.66, 0.52, 0.38))
		m.set_shader_parameter("color_b", Color(0.38, 0.28, 0.21))
		m.set_shader_parameter("strata", 6.0)
		m.set_shader_parameter("displace", 0.16)
		m.set_shader_parameter("freq", 1.1)
	_materials[key] = m
	return m


static func lava_material() -> ShaderMaterial:
	if _materials.has("lava"):
		return _materials["lava"]
	var m := ShaderMaterial.new()
	m.shader = LAVA
	_materials["lava"] = m
	return m


static func material(id: String) -> Material:
	if _materials.has(id):
		return _materials[id]
	if SURFACES.has(id):
		return surface(id)
	var m := StandardMaterial3D.new()
	match id:
		"ground":
			return surface("hell_floor")
		"rock":
			return rock_material(0.6)
		"bronze":
			return surface("bronze_panels")
		"iron":
			m.albedo_color = Color(0.09, 0.085, 0.08)
			m.metallic = 0.8
			m.roughness = 0.55
		"rig":
			m.albedo_color = Color(0.5, 0.38, 0.12)
			m.metallic = 0.65
			m.roughness = 0.45
		"rig_dark":
			m.albedo_color = Color(0.1, 0.095, 0.09)
			m.metallic = 0.7
			m.roughness = 0.55
		"wood":
			return surface("planks")
		"bark":
			m.albedo_color = Color(0.24, 0.18, 0.13)
			m.roughness = 1.0
		"cloth_red":
			m.albedo_color = Color(0.38, 0.05, 0.04)
			m.roughness = 0.95
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"cloth_blue":
			m.albedo_color = Color(0.08, 0.12, 0.3)
			m.roughness = 0.95
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"cloth_tan":
			m.albedo_color = Color(0.45, 0.36, 0.24)
			m.roughness = 0.95
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"gold":
			m.albedo_color = Color(0.75, 0.55, 0.25)
			m.metallic = 0.9
			m.roughness = 0.3
		"waystone":
			m.albedo_color = Color(0.58, 0.57, 0.55)
			m.roughness = 0.75
			m.emission_enabled = true
			m.emission = Color(0.6, 0.78, 1.0)
			m.emission_energy_multiplier = 0.5
		"window":
			m.albedo_color = Color(0.1, 0.05, 0.02)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.62, 0.25)
			m.emission_energy_multiplier = 2.6
		"ember":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.55, 0.2)
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.vertex_color_use_as_albedo = true
		"smoke":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.vertex_color_use_as_albedo = true
			m.albedo_texture = _soft_dot()
		"wellspring":
			m.albedo_color = Color(0.1, 0.03, 0.02)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.36, 0.12)
			m.emission_energy_multiplier = 3.5
		"warning":
			m.albedo_color = Color(0.2, 0.02, 0.02)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.1, 0.05)
			m.emission_energy_multiplier = 5.0
		"bone":
			m.albedo_color = Color(0.62, 0.56, 0.46)
			m.roughness = 0.8
		_:
			push_error("EnvBuilder: unknown material '%s'" % id)
	_materials[id] = m
	return m


static func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


# --- primitives -----------------------------------------------------------------------

static func box(parent: Node3D, size: Vector3, pos: Vector3, mat_id: String, collide: bool = false, rot_y: float = 0.0) -> Node3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material(mat_id)
	if not collide:
		mi.position = pos
		mi.rotation.y = rot_y
		parent.add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	body.add_child(mi)
	parent.add_child(body)
	return body


static func cylinder(parent: Node3D, r_top: float, r_bottom: float, h: float, pos: Vector3, mat_id: String, sides: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	mi.mesh = c
	mi.material_override = material(mat_id)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	parent.add_child(body)


static func rock(parent: Node3D, pos: Vector3, radius: float, rng: RandomNumberGenerator, collide: bool = true, veins: float = 0.6, palette: String = "cave") -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * rng.randf_range(1.4, 2.4)
	mesh.radial_segments = 12
	mesh.rings = 7
	mi.mesh = mesh
	var m := rock_material(veins, float(rng.randi_range(0, 4)), palette)
	mi.material_override = m
	mi.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
	mi.scale = Vector3(rng.randf_range(0.8, 1.4), 1.0, rng.randf_range(0.8, 1.4))
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = radius * 0.9
		cs.height = 6.0
		shape.shape = cs
		body.add_child(shape)
		body.add_child(mi)
		parent.add_child(body)
	else:
		mi.position = pos
		parent.add_child(mi)


## A rock wall: a row of tall jagged slabs from a to b.
static func cliff(parent: Node3D, a: Vector3, b: Vector3, height: float, rng: RandomNumberGenerator, veins: float = 0.4, palette: String = "cave") -> void:
	var d := b - a
	var n := maxi(2, int(d.length() / 3.0))
	for i in n:
		var p := a + d * (float(i) + rng.randf()) / float(n)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rng.randf_range(3.0, 4.5), height * rng.randf_range(0.7, 1.25), rng.randf_range(2.5, 4.0))
		bm.subdivide_width = 3
		bm.subdivide_height = 4
		bm.subdivide_depth = 3
		mi.mesh = bm
		var m := rock_material(veins, float(i % 5), palette)
		mi.material_override = m
		mi.position = p + Vector3(0, bm.size.y * 0.45, 0)
		mi.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
		parent.add_child(mi)


## A sandstone mesa or butte: stacked, slightly stepped drums of layered
## rock with a flat cap, the landmark of the Dry River country.
static func mesa(parent: Node3D, pos: Vector3, radius: float, height: float, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	parent.add_child(root)
	var tiers := rng.randi_range(2, 3)
	var y := 0.0
	var r := radius
	for t in tiers:
		var h := height / tiers * rng.randf_range(0.85, 1.15)
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r * rng.randf_range(0.82, 0.95)
		c.bottom_radius = r
		c.height = h
		c.radial_segments = 10
		c.rings = 3
		mi.mesh = c
		mi.material_override = rock_material(0.0, float(t + 1), "sand")
		mi.position = Vector3(rng.randf_range(-0.2, 0.2) * r, y + h * 0.5, rng.randf_range(-0.2, 0.2) * r)
		mi.scale = Vector3(1.0, 1.0, rng.randf_range(0.7, 1.0))
		root.add_child(mi)
		y += h
		r = c.top_radius * rng.randf_range(0.8, 0.95)
	# Talus: fallen blocks around the foot.
	for k in 5:
		var a := rng.randf() * TAU
		rock(root, Vector3(cos(a), 0, sin(a)) * radius * rng.randf_range(1.0, 1.3), radius * rng.randf_range(0.15, 0.3), rng, false, 0.0, "sand")
	solid(root, Vector3(radius * 1.6, height, radius * 1.6), Vector3(0, height * 0.5, 0))


## A living tree: a tapered trunk, a few limbs, and a crown of faceted leaf
## clumps (the rock shader in its leaf palette, so the crown catches light
## in planes like a painted tree). kind "olive" is low and silvery, "oak"
## tall and round, "cypress" a dark spire.
static func tree(parent: Node3D, pos: Vector3, height: float, rng: RandomNumberGenerator, kind: String = "oak", collide: bool = true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	parent.add_child(root)
	var trunk_h := height * (0.45 if kind == "oak" else 0.35)
	var trunk := cylinder(root, height * 0.035, height * 0.06, trunk_h, Vector3(0, trunk_h * 0.5, 0), "bark", 7)
	trunk.rotation.z = rng.randf_range(-0.08, 0.08)
	var leaf := rock_material(0.0, float(rng.randi_range(0, 3)), "leaf")
	var clumps: Array[Vector4] = []  # x, y, z, radius
	match kind:
		"cypress":
			for k in 4:
				var r := height * (0.16 - k * 0.025)
				clumps.append(Vector4(0, trunk_h * 0.6 + k * height * 0.18, 0, r))
		"olive":
			for k in 5:
				var a := TAU * k / 5.0 + rng.randf() * 0.5
				clumps.append(Vector4(cos(a) * height * 0.22, trunk_h + rng.randf_range(0.0, 0.2) * height, sin(a) * height * 0.22, height * 0.2))
		_:
			clumps.append(Vector4(0, trunk_h + height * 0.28, 0, height * 0.3))
			for k in 5:
				var a := TAU * k / 5.0 + rng.randf() * 0.6
				clumps.append(Vector4(cos(a) * height * 0.24, trunk_h + rng.randf_range(0.05, 0.3) * height, sin(a) * height * 0.24, height * rng.randf_range(0.18, 0.24)))
	for c: Vector4 in clumps:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = c.w
		sm.height = c.w * (2.6 if kind == "cypress" else 1.6)
		sm.radial_segments = 9
		sm.rings = 5
		mi.mesh = sm
		mi.material_override = leaf
		mi.position = Vector3(c.x, c.y, c.z)
		root.add_child(mi)
		if kind != "cypress" and c.x != 0.0:
			var limb := cylinder(root, height * 0.012, height * 0.025, Vector2(c.x, c.z).length() * 1.2, Vector3(c.x * 0.5, c.y - c.w * 0.6, c.z * 0.5), "bark", 5)
			# Aim the limb in the tree's own space (look_at_from_position would
			# set a global transform and pile every tree's limbs at the origin).
			var dir: Vector3 = (Vector3(c.x, c.y, c.z) - limb.position).normalized()
			limb.basis = Basis.looking_at(dir, Vector3.UP)
			limb.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_leaf_cards(root, clumps, rng, kind == "cypress", kind == "cypress")
	if collide:
		solid(root, Vector3(height * 0.1, 3.0, height * 0.1), Vector3(0, 1.5, 0))
	return root


static var _grass_mesh: Mesh
static var _grass_mat: ShaderMaterial
static var _leaf_mesh: Mesh
static var _leaf_mats := {}

const GRASS_CHUNK := 16.0
const FLOWER_COLORS := [Color(0.95, 0.85, 0.3), Color(0.86, 0.3, 0.34), Color(0.93, 0.92, 0.96),
	Color(0.6, 0.45, 0.85), Color(0.98, 0.62, 0.3)]


## A blade sheet for the grass shader: R is the blade shade, G marks the tip
## pixels where a flower head can sit, A cuts the blades out.
static func _blade_texture() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var g := RandomNumberGenerator.new()
	g.seed = 3
	for b in 26:
		var x := g.randf_range(6, 58)
		var lean := g.randf_range(-0.4, 0.4)
		var curve := g.randf_range(-0.006, 0.006)
		var h := g.randi_range(26, 62)
		var shade := g.randf_range(0.55, 1.0)
		for y in h:
			var t := float(y) / h
			var px := x + lean * y + curve * y * y
			var w := 2.4 * (1.0 - t) + 0.6
			for dx in range(-2, 3):
				var ix := int(px + dx)
				if ix < 0 or ix >= 64 or absf(float(dx)) > w * 0.5:
					continue
				img.set_pixel(ix, 63 - y, Color(shade * (0.8 + 0.2 * t), 0, 0, 1))
		# A head at the tip: drawn only when the tuft is a flower tuft.
		var tx := int(x + lean * h + curve * h * h)
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				var ix := tx + ox
				var iy := 63 - h + oy
				if ix >= 0 and ix < 64 and iy >= 0 and iy < 64 and b % 2 == 0:
					img.set_pixel(ix, iy, Color(1, 1, 0, 1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _grass_material() -> ShaderMaterial:
	if _grass_mat == null:
		_grass_mat = ShaderMaterial.new()
		_grass_mat.shader = load("res://shaders/grass.gdshader")
		_grass_mat.set_shader_parameter("blade_tex", _blade_texture())
	return _grass_mat


## Grass tufts and wildflowers over the given points. Each tuft is three
## crossed, wind-swayed quads. The points are thinned by the graphics
## preset's clutter density and split into chunks so the camera culls and
## fades them by distance.
static func grass(parent: Node3D, points: PackedVector3Array, rng: RandomNumberGenerator, flowers: float = 0.12,
		tint_a: Color = Color(0.34, 0.5, 0.17), tint_b: Color = Color(0.56, 0.62, 0.24)) -> int:
	if _grass_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 3:
			var a := PI / 3.0 * k + 0.4
			var d := Vector3(cos(a), 0, sin(a)) * 0.42
			var v := [-d, d, d + Vector3(0, 0.7, 0), -d + Vector3(0, 0.7, 0)]
			var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_uv(uv[i])
				st.add_vertex(v[i])
		_grass_mesh = st.commit()
	var density := Graphics.clutter_density()
	var chunks := {}
	for p: Vector3 in points:
		if rng.randf() > density:
			continue
		var key := Vector2i(floori(p.x / GRASS_CHUNK), floori(p.z / GRASS_CHUNK))
		if not chunks.has(key):
			chunks[key] = PackedVector3Array()
		var arr: PackedVector3Array = chunks[key]
		arr.append(p)
		chunks[key] = arr
	var total := 0
	for key: Vector2i in chunks.keys():
		var pts: PackedVector3Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _grass_mesh
		mm.instance_count = pts.size()
		var origin := Vector3((key.x + 0.5) * GRASS_CHUNK, 0.0, (key.y + 0.5) * GRASS_CHUNK)
		for i in pts.size():
			var s := rng.randf_range(0.7, 1.4)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.75, 1.35), s))
			mm.set_instance_transform(i, Transform3D(basis, pts[i] - origin))
			mm.set_instance_color(i, tint_a.lerp(tint_b, rng.randf()))
			var fc := Color(0, 0, 0, 0)
			if rng.randf() < flowers:
				fc = FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
				fc.a = 1.0
			mm.set_instance_custom_data(i, fc)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _grass_material()
		mmi.position = origin
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = Graphics.clutter_range()
		mmi.visibility_range_end_margin = 12.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.name = "Grass"
		mmi.add_to_group("grass")
		parent.add_child(mmi)
		total += pts.size()
	return total


## Leaf cards: small quads of painted leaves scattered over a tree's crown so
## its silhouette breaks up instead of reading as smooth spheres.
static func _leaf_material(dark: bool) -> ShaderMaterial:
	if not _leaf_mats.has(dark):
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var g := RandomNumberGenerator.new()
		g.seed = 11 if dark else 7
		for k in 16:
			var c := Vector2(g.randf_range(6, 26), g.randf_range(6, 26))
			var ang := g.randf() * TAU
			var dir := Vector2(cos(ang), sin(ang))
			var shade := g.randf_range(0.6, 1.0)
			for y in 32:
				for x in 32:
					var q := Vector2(x, y) - c
					var along := q.dot(dir)
					var across := q.dot(Vector2(-dir.y, dir.x))
					if absf(along) < 4.5 and absf(across) < 2.2 * (1.0 - absf(along) / 4.5) + 0.4:
						img.set_pixel(x, y, Color(shade, 0, 0, 1))
		img.generate_mipmaps()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/grass.gdshader")
		m.set_shader_parameter("blade_tex", ImageTexture.create_from_image(img))
		m.set_shader_parameter("wind_strength", 0.05)
		m.set_shader_parameter("root_dark", 0.8)
		m.set_shader_parameter("translucency", 0.35)
		_leaf_mats[dark] = m
	return _leaf_mats[dark]


static func _leaf_cards(root: Node3D, clumps: Array[Vector4], rng: RandomNumberGenerator, dark: bool, tall: bool) -> void:
	if _leaf_mesh == null:
		var qm := QuadMesh.new()
		qm.size = Vector2(1, 1)
		_leaf_mesh = qm
	var per := int(round(lerpf(6.0, 16.0, Graphics.clutter_density())))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _leaf_mesh
	mm.instance_count = clumps.size() * per
	var base := Color(0.17, 0.3, 0.12) if dark else Color(0.26, 0.4, 0.15)
	var hi := Color(0.25, 0.4, 0.16) if dark else Color(0.44, 0.55, 0.2)
	var i := 0
	for c: Vector4 in clumps:
		for k in per:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1.0), rng.randf_range(-1, 1)).normalized()
			var off := dir * c.w * Vector3(1.0, 1.3 if tall else 0.8, 1.0) * rng.randf_range(0.85, 1.05)
			var s := c.w * rng.randf_range(0.55, 0.85)
			var basis := Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.3), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * s)
			mm.set_instance_transform(i, Transform3D(basis, Vector3(c.x, c.y, c.z) + off))
			# Lighter on top where the sun falls.
			mm.set_instance_color(i, base.lerp(hi, clampf(dir.y * 0.6 + 0.4 + rng.randf_range(-0.2, 0.2), 0.0, 1.0)))
			i += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _leaf_material(dark)
	root.add_child(mmi)


static func ground(parent: Node3D, size: Vector2, center: Vector3) -> void:
	cavern_floor(parent, size, center)


static func plane(parent: Node3D, size: Vector2, center: Vector3, mat_id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material(mat_id)
	mi.position = center
	parent.add_child(mi)
	return mi


static func cavern_floor(parent: Node3D, size: Vector2, center: Vector3) -> void:
	plane(parent, size, center, "hell_floor")


# --- architecture ------------------------------------------------------------------------

## A gothic column: stepped plinth, clustered shaft, carved capital.
static func pillar(parent: Node3D, pos: Vector3, height: float, mat_id: String = "dark_ashlar", broken: bool = false) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	box(root, Vector3(2.0, 0.5, 2.0), Vector3(0, 0.25, 0), mat_id)
	box(root, Vector3(1.6, 0.5, 1.6), Vector3(0, 0.75, 0), mat_id)
	var shaft_h := height * (0.6 if broken else 1.0) - 2.0
	cylinder(root, 0.55, 0.6, shaft_h, Vector3(0, 1.0 + shaft_h * 0.5, 0), mat_id, 8)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		cylinder(root, 0.18, 0.2, shaft_h, Vector3(cos(a) * 0.6, 1.0 + shaft_h * 0.5, sin(a) * 0.6), mat_id, 6)
	if not broken:
		cylinder(root, 1.0, 0.65, 0.6, Vector3(0, 1.0 + shaft_h + 0.3, 0), mat_id, 8)
		box(root, Vector3(2.1, 0.4, 2.1), Vector3(0, 1.0 + shaft_h + 0.8, 0), mat_id)
	solid(root, Vector3(1.6, 4.0, 1.6), Vector3(0, 2.0, 0))
	return root


## A pointed (equilateral) gothic arch spanning `width`, with its two jambs,
## facing +z before `rot_y`. The arch ring is a chain of stone voussoirs.
static func arch(parent: Node3D, pos: Vector3, width: float, height: float, depth: float = 1.6, rot_y: float = 0.0, mat_id: String = "dark_ashlar") -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var thick := 1.1
	var ri := width * 0.5
	var rise := ri * sqrt(3.0)
	var spring := maxf(1.0, height - rise)
	for side: int in [-1, 1]:
		box(root, Vector3(thick, spring, depth), Vector3(side * (ri + thick * 0.5), spring * 0.5, 0), mat_id)
		solid(root, Vector3(thick, spring, depth), Vector3(side * (ri + thick * 0.5), spring * 0.5, 0))
	# Each half is a circle arc centred on the opposite springing point.
	var rm := 2.0 * ri + thick * 0.5
	var seg := 7
	for side: int in [-1, 1]:
		var theta_max := acos(ri / rm)
		for i in seg:
			var t0 := theta_max * i / seg
			var t1 := theta_max * (i + 1) / seg
			var p0 := Vector2(-ri + rm * cos(t0), rm * sin(t0))
			var p1 := Vector2(-ri + rm * cos(t1), rm * sin(t1))
			var mid := (p0 + p1) * 0.5
			var seg_len := p0.distance_to(p1) + 0.12
			var mi := box(root, Vector3(thick, seg_len, depth), Vector3(side * mid.x, spring + mid.y, 0), mat_id)
			var dir := p1 - p0
			mi.rotation.z = -side * atan2(dir.x, dir.y)
	# Keystone.
	box(root, Vector3(0.9, 1.3, depth + 0.3), Vector3(0, spring + rm * sin(acos(ri / rm)) + 0.1, 0), mat_id)
	return root


## A pitched roof (triangular prism) over a w x d footprint, ridge along x.
static func roof(parent: Node3D, pos: Vector3, w: float, d: float, h: float, rot_y: float = 0.0, mat_id: String = "shingles") -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var hw := w * 0.5 + 0.35
	var hd := d * 0.5 + 0.45
	var pts := [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(hw, 0, hd), Vector3(-hw, 0, hd)]
	var r0 := Vector3(-hw, h, 0)
	var r1 := Vector3(hw, h, 0)
	# Two slopes.
	for tri: Array in [[pts[0], r0, r1], [pts[0], r1, pts[1]], [pts[3], r1, r0], [pts[3], pts[2], r1]]:
		for v: Vector3 in tri:
			st.add_vertex(v)
	# Gables.
	for tri: Array in [[pts[0], pts[3], r0], [pts[1], r1, pts[2]]]:
		for v: Vector3 in tri:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material(mat_id)
	var m: Material = mi.material_override
	if m is ShaderMaterial:
		# Roofs are seen from both sides in the shadow pass.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi


## A hanging chain of `links` iron links from `top` downward.
static func chain(parent: Node3D, top: Vector3, length: float) -> void:
	var mat := material("iron")
	var n := int(length / 0.32)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var t := TorusMesh.new()
	t.inner_radius = 0.07
	t.outer_radius = 0.13
	t.rings = 6
	t.ring_segments = 4
	mm.mesh = t
	mm.instance_count = n
	for i in n:
		var b := Basis(Vector3.RIGHT, PI * 0.5)
		if i % 2 == 1:
			b = Basis(Vector3.UP, PI * 0.5) * b
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3(1, 1.5, 1)), Vector3(0, -i * 0.32, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.position = top
	parent.add_child(mmi)


## An iron gibbet cage hanging on a chain.
static func cage(parent: Node3D, pos: Vector3, chain_len: float = 3.0) -> void:
	chain(parent, pos + Vector3(0, chain_len + 2.0, 0), chain_len)
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	for k in 8:
		var a := TAU * k / 8.0
		box(root, Vector3(0.06, 1.8, 0.06), Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55), "iron")
	cylinder(root, 0.6, 0.6, 0.08, Vector3(0, 0.1, 0), "iron", 8)
	cylinder(root, 0.6, 0.6, 0.08, Vector3(0, 1.9, 0), "iron", 8)
	cylinder(root, 0.1, 0.6, 0.4, Vector3(0, 2.1, 0), "iron", 8)


## A tattered banner on an iron pole.
static func banner(parent: Node3D, pos: Vector3, rot_y: float, mat_id: String = "cloth_red", h: float = 4.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	box(root, Vector3(1.8, 0.08, 0.08), Vector3(0, h, 0), "iron")
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	# A cloth with a swallowtail bottom.
	var pts := [Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0), Vector3(0.8, -h * 0.75, 0.05), Vector3(0.0, -h * 0.6, 0.0), Vector3(-0.8, -h * 0.75, 0.05)]
	for tri: Array in [[pts[0], pts[1], pts[3]], [pts[1], pts[2], pts[3]], [pts[0], pts[3], pts[4]]]:
		for v: Vector3 in tri:
			st.add_vertex(v)
	st.generate_normals()
	mi.mesh = st.commit()
	mi.material_override = material(mat_id)
	mi.position = Vector3(0, h - 0.05, 0)
	root.add_child(mi)
	# A gold sigil: the Concord star or a shepherd's crook, as a small plate.
	box(root, Vector3(0.5, 0.5, 0.04), Vector3(0, h - 1.0, 0.04), "gold")


# --- fire and light -------------------------------------------------------------------

static func flame(parent: Node3D, pos: Vector3, size: float = 1.0, seed_: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 1.4) * size
	q.center_offset = Vector3(0, 0.55 * size, 0)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = FLAME
	m.set_shader_parameter("seed", seed_)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	return mi


static func fire_light(parent: Node3D, pos: Vector3, energy: float, range_: float, shadows: bool) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.24)
	light.light_energy = energy
	light.omni_range = range_
	light.omni_attenuation = 1.2
	light.shadow_enabled = shadows
	light.light_volumetric_fog_energy = 1.6
	light.position = pos
	parent.add_child(light)
	return light


## An iron fire basket on a tripod. Returns its light so callers can flicker it.
static func brazier(parent: Node3D, pos: Vector3, shadows: bool = false) -> OmniLight3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	for k in 3:
		var a := TAU * k / 3.0
		var leg := box(root, Vector3(0.08, 1.4, 0.08), Vector3(cos(a) * 0.32, 0.65, sin(a) * 0.32), "iron")
		leg.rotation = Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25)
	cylinder(root, 0.6, 0.32, 0.45, Vector3(0, 1.35, 0), "iron", 10)
	var coal := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.4
	coal.mesh = sm
	coal.material_override = material("wellspring")
	coal.position = Vector3(0, 1.55, 0)
	root.add_child(coal)
	flame(root, Vector3(0, 1.5, 0), 1.1, pos.x * 0.37 + pos.z * 0.11)
	root.add_child(embers(Vector3(0, 1.8, 0), Vector3(0.3, 0.1, 0.3), 20))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.5
	cs.height = 2.0
	shape.shape = cs
	shape.position.y = 1.0
	body.add_child(shape)
	root.add_child(body)
	return fire_light(parent, pos + Vector3(0, 2.3, 0), 3.4, 12.0, shadows)


## A torch in an iron bracket on a wall facing +z (before rot_y).
static func wall_torch(parent: Node3D, pos: Vector3, rot_y: float = 0.0, shadows: bool = false) -> OmniLight3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	box(root, Vector3(0.12, 0.12, 0.5), Vector3(0, 0, 0.25), "iron")
	cylinder(root, 0.09, 0.06, 0.6, Vector3(0, 0.25, 0.5), "rig_dark", 6)
	flame(root, Vector3(0, 0.5, 0.5), 0.55, pos.x + pos.z)
	return fire_light(root, Vector3(0, 0.9, 0.9), 2.2, 8.0, shadows)


static func embers(pos: Vector3, extents: Vector3, amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 2.6
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.4, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.8, 0.4, 1.0), Color(1.0, 0.2, 0.05, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	q.material = material("ember")
	p.draw_pass_1 = q
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 10, 8))
	return p


## Slow grey smoke (chimneys, the crater).
static func smoke(pos: Vector3, extents: Vector3, amount: int, color: Color = Color(0.25, 0.22, 0.22, 0.35), size: float = 1.6) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0.2, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.15, 0.1, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.6))
	var gt := CurveTexture.new()
	gt.curve = grow
	pm.scale_curve = gt
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(color.r, color.g, color.b, 0.0), color, Color(color.r, color.g, color.b, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = material("smoke")
	p.draw_pass_1 = q
	p.visibility_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 20, 16))
	return p


## A sunken river of lava from a to b, with crusted rock banks and lights.
static func lava_channel(parent: Node3D, a: Vector3, b: Vector3, width: float) -> void:
	var d := b - a
	var length := d.length()
	var mid := a + d * 0.5
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, length)
	mi.mesh = pm
	mi.material_override = lava_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = mid + Vector3(0, -0.15, 0)
	mi.rotation.y = atan2(d.x, d.z)
	parent.add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 13.0 + a.z * 7.0)
	var side := Vector3(-d.z, 0, d.x).normalized()
	var steps := maxi(2, int(length / 2.2))
	for i in steps:
		var p := a + d * (float(i) + 0.5) / steps
		for s: int in [-1, 1]:
			rock(parent, p + side * s * (width * 0.5 + 0.3) + Vector3(0, -0.2, 0), rng.randf_range(0.5, 0.9), rng, false, 1.2)
	var lights := maxi(1, int(length / 9.0))
	for i in lights:
		var p := a + d * (float(i) + 0.5) / lights
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.38, 0.1)
		l.light_energy = 2.6
		l.omni_range = width * 2.6 + 4.0
		l.light_volumetric_fog_energy = 2.0
		l.position = p + Vector3(0, 0.8, 0)
		parent.add_child(l)
	parent.add_child(embers(mid + Vector3(0, 0.3, 0), Vector3(width * 0.4, 0.2, length * 0.45), int(length * 2.0)))


static func sun(parent: Node3D, energy: float = 0.55, color: Color = Color(0.5, 0.58, 0.95)) -> DirectionalLight3D:
	var d := DirectionalLight3D.new()
	d.light_color = color
	d.light_energy = energy
	d.shadow_enabled = true
	d.rotation_degrees = Vector3(-58, 28, 0)
	d.directional_shadow_max_distance = 80.0
	parent.add_child(d)
	return d


# --- the Gates of Hades -----------------------------------------------------------------

## The bronze-black Gates of Hades with a Concord drilling rig welded across.
## Returns the node so callers can animate the warning lights.
static func gates(parent: Node3D, z: float, width: float = 24.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Gates"
	root.position = Vector3(0, 0, z)
	parent.add_child(root)
	var door_w := width * 0.5
	var h := 30.0
	for side: int in [-1, 1]:
		var x := side * door_w * 0.5
		box(root, Vector3(door_w - 0.3, h, 1.6), Vector3(x, h * 0.5, 0), "bronze_panels")
		# Iron bands and great rivets.
		for k in 6:
			box(root, Vector3(door_w - 0.6, 0.45, 0.4), Vector3(x, 2.0 + k * 4.6, 0.95), "iron")
			for r in 5:
				var rv := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.22
				sm.height = 0.3
				rv.mesh = sm
				rv.material_override = material("gold")
				rv.position = Vector3(x - door_w * 0.4 + r * door_w * 0.2, 2.0 + k * 4.6, 1.15)
				root.add_child(rv)
		# A huge ring knocker on each leaf.
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.0
		tm.outer_radius = 1.35
		ring.mesh = tm
		ring.material_override = material("iron")
		ring.rotation.x = PI * 0.5
		ring.position = Vector3(side * 1.8, 9.0, 1.3)
		root.add_child(ring)
	# Jambs and lintel carved into the rock face, with a pointed arch over all.
	for side: int in [-1, 1]:
		pillar(root, Vector3(side * (door_w + 2.2), 0, 1.5), h + 2.0)
		box(root, Vector3(3.0, h + 10.0, 4.0), Vector3(side * (door_w + 1.5), (h + 10.0) * 0.5, -1.0), "dark_ashlar")
	box(root, Vector3(width + 6.0, 4.0, 4.0), Vector3(0, h + 2.0, -1.0), "dark_ashlar")
	# The cavern wall the gates are set into.
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	cliff(root, Vector3(-width - 20.0, 0, -3.0), Vector3(-width * 0.5 - 4.0, 0, -3.0), 40.0, rng, 0.7)
	cliff(root, Vector3(width * 0.5 + 4.0, 0, -3.0), Vector3(width + 20.0, 0, -3.0), 40.0, rng, 0.7)
	box(root, Vector3(width + 60.0, 30.0, 6.0), Vector3(0, h + 18.0, -4.0), "dark_ashlar")
	# Rig: braces welded across both doors, struts, a drill head at the seam.
	for y: float in [5.0, 13.0, 21.0]:
		box(root, Vector3(width + 2.0, 0.9, 0.9), Vector3(0, y, 1.9), "rig")
		for x in range(-int(width * 0.5), int(width * 0.5) + 1, 3):
			var diag := box(root, Vector3(0.25, 4.2, 0.25), Vector3(x, y + 2.0, 2.1), "rig_dark")
			diag.rotation.z = 0.6 if x % 2 == 0 else -0.6
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		box(root, Vector3(0.7, 22.0, 0.7), Vector3(x, 11.0, 2.2), "rig_dark")
	var drill := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.6
	cyl.bottom_radius = 0.4
	cyl.height = 6.0
	drill.mesh = cyl
	drill.material_override = material("iron")
	drill.position = Vector3(0, 9.0, 2.6)
	root.add_child(drill)
	var tip := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.42
	tc.bottom_radius = 0.05
	tc.height = 0.9
	tip.mesh = tc
	tip.material_override = material("wellspring")
	tip.position = Vector3(0, 5.6, 2.6)
	root.add_child(tip)
	for side: int in [-1, 1]:
		chain(root, Vector3(side * 6.0, 26.0, 2.6), 10.0)
		chain(root, Vector3(side * 11.0, 28.0, 2.4), 14.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.4, 0.15)
	glow.light_energy = 2.5
	glow.omni_range = 16.0
	glow.position = Vector3(0, 8.0, 5.0)
	glow.shadow_enabled = true
	glow.light_volumetric_fog_energy = 2.0
	root.add_child(glow)
	var lights := Node3D.new()
	lights.name = "WarningLights"
	root.add_child(lights)
	for x: float in [-10.0, 10.0]:
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.7
		bulb.mesh = sm
		bulb.material_override = material("warning")
		bulb.position = Vector3(x, 22.5, 2.4)
		lights.add_child(bulb)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.12, 0.08)
		l.light_energy = 3.0
		l.omni_range = 10.0
		l.position = Vector3(x, 21.5, 3.5)
		lights.add_child(l)
	return root
