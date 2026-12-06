extends Node3D
## A projectile: Ilka's sling stones, Tamsin's arrows, Pell's bombs, drone
## bolts, Gall's chain hook and the Marked's grey sorcery.
##
## style: "orb" (a glowing ball), "arrow" (a shaft that points where it
## flies) or "bomb" (a lobbed ball that falls with gravity and bursts).
## effect: "" | "burn" (sets the target burning) | "bleed" (extra Ward
## damage) | "blast" (hits everything within blast_radius of the burst).

const Fx := preload("res://scripts/visual/fx.gd")

var battle
var source  # the combatant that fired it
var team := 0
var velocity := Vector3.ZERO
var power := 1.0
var knockback := 1.5
var stun := 0.2
var hit_radius := 0.45
var ward_damage := 15.0
var counterable := true
var lifetime := 2.0
var style := "orb"
var effect := ""
var blast_radius := 2.4
var gravity := 0.0
var color := Color.WHITE
## Optional callable(target) run after a hit lands (the chain hook pulls).
var on_hit: Callable

var _body: Node3D


func setup(c: Color, size: float = 0.14) -> void:
	color = c
	if style == "arrow":
		_body = Fx.arrow_mesh(c)
		add_child(_body)
		_face_velocity()
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	if style == "bomb":
		m.albedo_color = Color(0.2, 0.21, 0.24)
		m.roughness = 0.5
		m.metallic = 0.6
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 3.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_body = mi
	var l := OmniLight3D.new()
	l.light_color = c if style != "bomb" else Color(1.0, 0.6, 0.25)
	l.light_energy = 1.2 if style != "bomb" else 0.6
	l.omni_range = 2.5
	add_child(l)
	if style == "bomb":
		add_child(Fx.trail(Color(1.0, 0.7, 0.3), 0.06, 18))
	else:
		add_child(Fx.trail(c, size * 0.8, 24))


## Grey sorcery: a slow swirl of motes around the bolt (style guide: "a slow
## grey swirl for enemy sorcery").
func swirl(c: Color) -> void:
	add_child(Fx.swirl(c))


func _face_velocity() -> void:
	if _body and velocity.length() > 0.1:
		_body.look_at(global_position + velocity if is_inside_tree() else position + velocity, Vector3.UP)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 or battle == null:
		if effect == "blast":
			_burst()
		queue_free()
		return
	velocity.y -= gravity * delta
	position += velocity * delta
	if style == "arrow":
		_face_velocity()
	if gravity > 0.0 and position.y <= 0.25:
		_burst()
		queue_free()
		return
	for t in battle.opponents_of(team):
		var d: Vector3 = t.position + Vector3(0, position.y, 0) - position
		if d.length() <= hit_radius + t.radius:
			if effect == "blast":
				_burst()
				queue_free()
				return
			var src = source if is_instance_valid(source) else t
			var ward := ward_damage * (1.6 if effect == "bleed" else 1.0)
			if t.take_hit(src, power, knockback, stun, ward, counterable) > 0:
				if on_hit.is_valid():
					on_hit.call(t)
				if effect == "burn" and t.has_method("ignite"):
					t.ignite(src, 3.0)
			if style == "arrow":
				battle.add_child(Fx.sparks(t.position + Vector3(0, 1.0, 0), color, 10))
			queue_free()
			return


## A bomb's burst: everything in range takes the hit, with a flash and smoke.
func _burst() -> void:
	if battle == null:
		return
	var at := Vector3(position.x, 0.0, position.z)
	battle.add_child(Fx.explosion(at, blast_radius))
	battle.shake(0.12, 0.2)
	Sfx.play("hit", 0.6)
	var src = source if is_instance_valid(source) else null
	if src == null:
		return
	for t in battle.opponents_of(team):
		var d: Vector3 = t.position - at
		d.y = 0.0
		if d.length() <= blast_radius + t.radius:
			t.take_hit(src, power, 3.0, 0.4, ward_damage, counterable)
