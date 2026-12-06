extends RefCounted
## Particle spell effects, after the style guide's "one look per family":
##   warm gold light   healing gifts and Faith shields      holy_light()
##   white flare       Discernment exposing a disguise      white_flare()
##   red ring          Stand Firm (with the anvil ring sfx)  stand_ring()
##   blue light        Rhys's Concord tech Arts             tech_burst()
##   grey swirl        enemy sorcery                        swirl()
## plus arrows, trails, sparks and bomb bursts. Everything here is
## CPUParticles3D, so it renders the same on every preset and on the Deck,
## and frees itself when it is done.

static var _dot_mat := {}
static var _quad: QuadMesh


## A node that frees itself after `life` seconds, fading an optional light.
class Timed extends Node3D:
	var life := 1.0
	var light: OmniLight3D
	var _t := 0.0
	var _e0 := 0.0

	func _ready() -> void:
		if light:
			_e0 = light.light_energy

	func _process(delta: float) -> void:
		_t += delta
		if light:
			light.light_energy = _e0 * maxf(0.0, 1.0 - _t / life)
		if _t >= life:
			queue_free()


static func _mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _dot_mat.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_color = c
		m.albedo_texture = _soft_dot()
		_dot_mat[key] = m
	return _dot_mat[key]


static var _dot_tex: Texture2D


static func _soft_dot() -> Texture2D:
	if _dot_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 32
		t.height = 32
		_dot_tex = t
	return _dot_tex


static func _particles(c: Color, size: float, amount: int, life: float) -> CPUParticles3D:
	if _quad == null:
		_quad = QuadMesh.new()
	var p := CPUParticles3D.new()
	var q := _quad.duplicate() as QuadMesh
	q.size = Vector2(size, size)
	q.material = _mat(c)
	p.mesh = q
	p.amount = amount
	p.lifetime = life
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	return p


## A glowing trail left behind a moving projectile.
static func trail(c: Color, size: float, amount: int) -> CPUParticles3D:
	var p := _particles(c, size * 2.0, amount, 0.35)
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.5
	return p


## Slow grey motes circling a bolt of sorcery.
static func swirl(c: Color) -> CPUParticles3D:
	var p := _particles(Color(c.r, c.g, c.b, 0.8), 0.16, 30, 0.9)
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.FORWARD
	p.emission_ring_radius = 0.35
	p.emission_ring_inner_radius = 0.2
	p.emission_ring_height = 0.05
	p.tangential_accel_min = 2.0
	p.tangential_accel_max = 3.0
	p.gravity = Vector3(0, 0.3, 0)
	return p


## A one-shot burst of sparks at a point.
static func sparks(at: Vector3, c: Color, amount: int = 16) -> Node3D:
	var root := Timed.new()
	root.life = 0.8
	root.position = at
	var p := _particles(c, 0.12, amount, 0.5)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -6, 0)
	p.emitting = true
	root.add_child(p)
	return root


## A bomb burst: an orange flash, flying embers and a puff of smoke.
static func explosion(at: Vector3, radius: float) -> Node3D:
	var root := Timed.new()
	root.life = 1.2
	root.position = at + Vector3(0, 0.4, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)
	l.light_energy = 6.0
	l.omni_range = radius * 3.0
	root.add_child(l)
	root.light = l
	var fire := _particles(Color(1.0, 0.6, 0.25), 0.5, 40, 0.5)
	fire.one_shot = true
	fire.explosiveness = 1.0
	fire.spread = 180.0
	fire.initial_velocity_min = radius * 1.5
	fire.initial_velocity_max = radius * 3.0
	fire.damping_min = 6.0
	fire.damping_max = 8.0
	fire.gravity = Vector3.ZERO
	fire.emitting = true
	root.add_child(fire)
	var smoke := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = _soft_dot()
	sm.albedo_color = Color(0.3, 0.28, 0.26, 0.6)
	q.material = sm
	smoke.mesh = q
	smoke.amount = 14
	smoke.lifetime = 1.1
	smoke.one_shot = true
	smoke.explosiveness = 0.9
	smoke.spread = 180.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.6
	smoke.gravity = Vector3(0, 0.8, 0)
	smoke.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.8))
	fade.set_color(1, Color(1, 1, 1, 0))
	smoke.color_ramp = fade
	smoke.emitting = true
	root.add_child(smoke)
	return root


## Healing: a column of warm gold light rising around the target.
static func holy_light(at: Vector3, radius: float = 0.8) -> Node3D:
	var root := Timed.new()
	root.life = 1.6
	root.position = at
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.5)
	l.light_energy = 3.0
	l.omni_range = 4.0
	l.position = Vector3(0, 1.2, 0)
	root.add_child(l)
	root.light = l
	var p := _particles(Color(1.0, 0.84, 0.45), 0.22, 48, 1.1)
	p.one_shot = true
	p.explosiveness = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.6
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3.ZERO
	p.emitting = true
	root.add_child(p)
	return root


## Discernment: a hard white flare that strips a disguise.
static func white_flare(at: Vector3) -> Node3D:
	var root := Timed.new()
	root.life = 0.9
	root.position = at + Vector3(0, 1.4, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 1, 1)
	l.light_energy = 10.0
	l.omni_range = 9.0
	root.add_child(l)
	root.light = l
	var p := _particles(Color(1, 1, 1), 0.3, 60, 0.6)
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 8.0
	p.damping_min = 6.0
	p.damping_max = 9.0
	p.gravity = Vector3.ZERO
	p.emitting = true
	root.add_child(p)
	return root


## Stand Firm: a ring of red light flung out along the ground.
static func stand_ring(at: Vector3) -> Node3D:
	var root := Timed.new()
	root.life = 0.6
	root.position = at + Vector3(0, 0.3, 0)
	var p := _particles(Color(1.0, 0.25, 0.2), 0.2, 36, 0.4)
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.3
	p.emission_ring_inner_radius = 0.2
	p.emission_ring_height = 0.0
	p.direction = Vector3(1, 0, 0)
	p.spread = 180.0
	p.flatness = 1.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3.ZERO
	p.emitting = true
	root.add_child(p)
	return root


## Rhys's Concord arts: a crackle of blue light.
static func tech_burst(at: Vector3) -> Node3D:
	var root := Timed.new()
	root.life = 0.7
	root.position = at + Vector3(0, 1.0, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.85, 1.0)
	l.light_energy = 4.0
	l.omni_range = 4.0
	root.add_child(l)
	root.light = l
	var p := _particles(Color(0.55, 0.9, 1.0), 0.14, 30, 0.35)
	p.one_shot = true
	p.explosiveness = 0.9
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3.ZERO
	p.emitting = true
	root.add_child(p)
	return root


## An arrow: a thin shaft with a pale head and fletching, pointing down -Z.
static func arrow_mesh(c: Color) -> Node3D:
	var root := Node3D.new()
	var shaft := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, 0.8)
	shaft.mesh = bm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.4, 0.24)
	shaft.material_override = wood
	root.add_child(shaft)
	var head := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.06
	cm.height = 0.16
	head.mesh = cm
	var hm := StandardMaterial3D.new()
	hm.albedo_color = c
	hm.emission_enabled = true
	hm.emission = c
	hm.emission_energy_multiplier = 1.5
	head.material_override = hm
	head.rotation.x = -PI * 0.5
	head.position = Vector3(0, 0, -0.46)
	root.add_child(head)
	var fl := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.16, 0.01, 0.16)
	fl.mesh = fm
	var flm := StandardMaterial3D.new()
	flm.albedo_color = Color(0.85, 0.3, 0.25)
	fl.material_override = flm
	fl.position = Vector3(0, 0, 0.34)
	root.add_child(fl)
	root.add_child(trail(Color(c.r, c.g, c.b, 0.6), 0.05, 14))
	return root
