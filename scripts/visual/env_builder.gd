extends RefCounted
## Builds the lit 3D set dressing shared by the field and the battle arena:
## environment and post-processing, procedural rock and bronze materials, the
## Gates of Hades with the Concord drilling rig, braziers and embers.
## Everything is primitive meshes plus noise textures, so it is a placeholder
## that already has the final lighting model.

static var _materials := {}


static func make_environment() -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.018, 0.012, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.34, 0.46)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.08, 0.06)
	env.fog_density = 0.012
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.025
	env.volumetric_fog_albedo = Color(0.7, 0.55, 0.45)
	env.volumetric_fog_emission = Color(0.035, 0.008, 0.0)
	env.volumetric_fog_emission_energy = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.08
	# Graphics presets (Graphics autoload) decide the expensive effects.
	env.ssao_enabled = Graphics.want("ssao")
	env.ssil_enabled = Graphics.want("ssil")
	env.volumetric_fog_enabled = Graphics.want("volumetric_fog")
	if not env.volumetric_fog_enabled:
		env.fog_density = 0.02
	var we := WorldEnvironment.new()
	we.environment = env
	return we


## Tilt-shift depth of field: the HD-2D diorama feel.
static func make_camera_attributes() -> CameraAttributesPractical:
	var ca := CameraAttributesPractical.new()
	ca.dof_blur_far_enabled = true
	ca.dof_blur_far_distance = 24.0
	ca.dof_blur_far_transition = 14.0
	ca.dof_blur_near_enabled = true
	ca.dof_blur_near_distance = 6.0
	ca.dof_blur_near_transition = 3.0
	ca.dof_blur_amount = 0.06
	return ca


static func _noise_tex(freq: float, seed_: int, ramp: Gradient = null, as_normal: bool = false) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.seed = seed_
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	if ramp:
		tex.color_ramp = ramp
	if as_normal:
		tex.as_normal_map = true
		tex.bump_strength = 6.0
	return tex


static func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


static func material(id: String) -> StandardMaterial3D:
	if _materials.has(id):
		return _materials[id]
	var m := StandardMaterial3D.new()
	match id:
		"ground":
			m.albedo_texture = _noise_tex(0.02, 3, _ramp(Color(0.12, 0.08, 0.06), Color(0.32, 0.22, 0.14)))
			m.normal_enabled = true
			m.normal_texture = _noise_tex(0.05, 4, null, true)
			m.roughness = 0.95
			m.uv1_scale = Vector3(14, 14, 1)
		"rock":
			m.albedo_texture = _noise_tex(0.03, 7, _ramp(Color(0.09, 0.07, 0.07), Color(0.26, 0.2, 0.17)))
			m.normal_enabled = true
			m.normal_texture = _noise_tex(0.06, 8, null, true)
			m.roughness = 0.92
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.25, 0.25, 0.25)
		"bronze":
			m.albedo_color = Color(0.2, 0.14, 0.09)
			m.metallic = 0.85
			m.roughness = 0.42
			m.normal_enabled = true
			m.normal_texture = _noise_tex(0.08, 11, null, true)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.3, 0.3, 0.3)
		"rig":
			m.albedo_color = Color(0.55, 0.44, 0.14)
			m.metallic = 0.6
			m.roughness = 0.5
		"rig_dark":
			m.albedo_color = Color(0.12, 0.11, 0.11)
			m.metallic = 0.7
			m.roughness = 0.55
		"waystone":
			m.albedo_color = Color(0.62, 0.6, 0.55)
			m.roughness = 0.8
			m.emission_enabled = true
			m.emission = Color(0.75, 0.85, 1.0)
			m.emission_energy_multiplier = 0.35
		"ember":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.55, 0.2)
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.vertex_color_use_as_albedo = true
		"wellspring":
			m.albedo_color = Color(0.1, 0.03, 0.02)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.36, 0.12)
			m.emission_energy_multiplier = 3.0
		"warning":
			m.albedo_color = Color(0.2, 0.02, 0.02)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.1, 0.05)
			m.emission_energy_multiplier = 4.0
		_:
			push_error("EnvBuilder: unknown material '%s'" % id)
	_materials[id] = m
	return m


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


static func rock(parent: Node3D, pos: Vector3, radius: float, rng: RandomNumberGenerator, collide: bool = true) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * rng.randf_range(1.4, 2.6)
	mesh.radial_segments = 7
	mesh.rings = 4
	mi.mesh = mesh
	mi.material_override = material("rock")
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


static func ground(parent: Node3D, size: Vector2, center: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material("ground")
	mi.position = center
	parent.add_child(mi)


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
		box(root, Vector3(door_w - 0.3, h, 1.6), Vector3(x, h * 0.5, 0), "bronze")
		for k in 6:
			box(root, Vector3(door_w - 0.6, 0.5, 0.5), Vector3(x, 2.0 + k * 4.6, 0.9), "bronze")
		for k in 3:
			box(root, Vector3(0.6, h - 2.0, 0.5), Vector3(x + (k - 1) * door_w * 0.3, h * 0.5, 0.95), "bronze")
	# Jambs carved into the rock.
	box(root, Vector3(3.0, h + 6.0, 4.0), Vector3(-door_w - 1.5, (h + 6.0) * 0.5, 0), "rock")
	box(root, Vector3(3.0, h + 6.0, 4.0), Vector3(door_w + 1.5, (h + 6.0) * 0.5, 0), "rock")
	box(root, Vector3(width + 6.0, 4.0, 4.0), Vector3(0, h + 2.0, 0), "rock")
	# Rig: braces welded across both doors, struts, a drill head at the seam.
	for y: float in [5.0, 13.0, 21.0]:
		box(root, Vector3(width + 2.0, 0.9, 0.9), Vector3(0, y, 1.9), "rig")
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		box(root, Vector3(0.7, 22.0, 0.7), Vector3(x, 11.0, 2.2), "rig_dark")
	var drill := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.6
	cyl.bottom_radius = 0.4
	cyl.height = 6.0
	drill.mesh = cyl
	drill.material_override = material("wellspring")
	drill.position = Vector3(0, 9.0, 2.6)
	root.add_child(drill)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.4, 0.15)
	glow.light_energy = 4.0
	glow.omni_range = 14.0
	glow.position = Vector3(0, 8.0, 5.0)
	glow.shadow_enabled = true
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
		l.light_energy = 2.5
		l.omni_range = 10.0
		l.position = Vector3(x, 21.5, 3.5)
		lights.add_child(l)
	return root


static func brazier(parent: Node3D, pos: Vector3, shadows: bool = false) -> OmniLight3D:
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.3
	cyl.height = 1.1
	base.mesh = cyl
	base.material_override = material("rig_dark")
	base.position = pos + Vector3(0, 0.55, 0)
	parent.add_child(base)
	var coal := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.5
	coal.mesh = sm
	coal.material_override = material("wellspring")
	coal.position = pos + Vector3(0, 1.15, 0)
	parent.add_child(coal)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 2.6
	light.omni_range = 11.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = shadows
	light.position = pos + Vector3(0, 2.0, 0)
	parent.add_child(light)
	parent.add_child(embers(pos + Vector3(0, 1.3, 0), Vector3(0.4, 0.1, 0.4), 24))
	return light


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
	fade.set_color(0, Color(1.0, 0.8, 0.4, 1.0))
	fade.set_color(1, Color(1.0, 0.2, 0.05, 0.0))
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


static func sun(parent: Node3D) -> DirectionalLight3D:
	var d := DirectionalLight3D.new()
	d.light_color = Color(0.55, 0.62, 0.9)
	d.light_energy = 0.35
	d.shadow_enabled = true
	d.rotation_degrees = Vector3(-58, 28, 0)
	parent.add_child(d)
	return d
