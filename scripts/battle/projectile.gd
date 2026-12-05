extends Node3D
## A glowing projectile: Ilka's sling stones, drone bolts, Gall's chain hook.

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
## Optional callable(target) run after a hit lands (the chain hook pulls).
var on_hit: Callable


func setup(color: Color, size: float = 0.14) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 3.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 1.2
	l.omni_range = 2.5
	add_child(l)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 or battle == null:
		queue_free()
		return
	position += velocity * delta
	for t in battle.opponents_of(team):
		var d: Vector3 = t.position + Vector3(0, position.y, 0) - position
		if d.length() <= hit_radius + t.radius:
			var src = source if is_instance_valid(source) else t
			if t.take_hit(src, power, knockback, stun, ward_damage, counterable) > 0 and on_hit.is_valid():
				on_hit.call(t)
			queue_free()
			return
