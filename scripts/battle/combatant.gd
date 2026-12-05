extends CharacterBody3D
## Base for everything that fights in real time: party members, enemies, bosses.
## Holds stats, damage, hitstun and knockback, and arc-based melee hit checks.
## Subclasses override _think() for control (player input or AI).

const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

signal died(who: Node)

## The battle scene (battle.gd). Untyped to avoid a cyclic preload.
var battle
var display_name := ""
var team := 0  # 0 = party, 1 = enemies
var max_hp := 100
var hp := 100
var atk := 10
var defense := 5
var move_speed := 4.0
var radius := 0.5
## 0 = no knockback resistance, 1 = immovable.
var poise := 0.0
var damage_taken_mult := 1.0
var sprite: SpriteRig
var facing := Vector3.RIGHT

var state := "idle"
var state_time := 0.0
var hitstun := 0.0
var invuln := 0.0
var knock := Vector3.ZERO


func is_alive() -> bool:
	return hp > 0


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1


func make_sprite(sheet_id: String, pixel_size: float = 0.045, shadow: float = 0.45) -> void:
	sprite = SpriteRig.new()
	add_child(sprite)
	sprite.setup(PixelArt.sheet(sheet_id), pixel_size, shadow)


func set_state(s: String) -> void:
	state = s
	state_time = 0.0


func _physics_process(delta: float) -> void:
	if not is_alive() or battle == null:
		return
	state_time += delta
	invuln = maxf(invuln - delta, 0.0)
	if hitstun > 0.0:
		hitstun -= delta
		velocity = knock
		knock = knock.move_toward(Vector3.ZERO, 24.0 * delta)
		_on_hitstun(delta)
	elif battle.is_running():
		_think(delta)
	else:
		velocity = Vector3.ZERO
	velocity.y = 0.0
	move_and_slide()
	position = battle.clamp_to_arena(position, radius)


## Override: decide movement and actions. Set velocity.
func _think(_delta: float) -> void:
	velocity = Vector3.ZERO


func _on_hitstun(_delta: float) -> void:
	pass


func face_toward(p: Vector3) -> void:
	var d := p - position
	d.y = 0.0
	if d.length() > 0.05:
		facing = d.normalized()
	if sprite and absf(facing.x) > 0.1:
		sprite.set_flip(facing.x < 0.0)


func distance_to_node(n: Node3D) -> float:
	var d := n.position - position
	d.y = 0.0
	return d.length()


## Damage taken from a hit with the given power multiplier.
func compute_damage(attacker, power: float) -> int:
	var base: float = attacker.atk * power
	var mitigated := base * 100.0 / (100.0 + defense * 4.0)
	return maxi(1, int(round(mitigated * randf_range(0.9, 1.1))))


## Applies a hit. Returns the damage dealt (0 if it missed or was ignored).
func take_hit(attacker, power: float, knockback: float = 2.5, stun: float = 0.22) -> int:
	if not is_alive() or invuln > 0.0:
		return 0
	var dmg := compute_damage(attacker, power)
	dmg = maxi(1, int(round(dmg * damage_taken_mult * battle.incoming_multiplier(self))))
	hp = maxi(hp - dmg, 0)
	var away: Vector3 = position - attacker.position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	var resist := 1.0 - poise
	knock = away * knockback * 4.0 * resist
	hitstun = stun * resist
	if sprite:
		sprite.flash(Color(1.0, 0.35, 0.3), 0.9)
	battle.on_damage(attacker, self, dmg)
	_on_hurt(attacker, dmg)
	if hp == 0:
		_die()
	return dmg


func heal(amount: int) -> void:
	if not is_alive():
		return
	hp = mini(hp + amount, max_hp)
	if sprite:
		sprite.flash(Color(0.5, 1.0, 0.6), 0.8, 3.0)
	battle.popup_number(self, "+%d" % amount, Color(0.55, 1.0, 0.6))


func _on_hurt(_attacker, _dmg: int) -> void:
	pass


func _die() -> void:
	set_state("dead")
	velocity = Vector3.ZERO
	if sprite:
		var t := create_tween()
		t.tween_property(sprite, "scale", Vector3(1.2, 0.05, 1.2), 0.45)
	died.emit(self)


## Melee: hits every living opponent inside range and the facing arc once.
func hit_arc(reach: float, arc_deg: float, power: float, knockback: float = 2.5, stun: float = 0.22) -> int:
	var hits := 0
	for t in battle.opponents_of(team):
		var d: Vector3 = t.position - position
		d.y = 0.0
		var dist := d.length()
		if dist > reach + t.radius:
			continue
		if dist > 0.3 and rad_to_deg(facing.angle_to(d.normalized())) > arc_deg * 0.5:
			continue
		if t.take_hit(self, power, knockback, stun) > 0:
			hits += 1
	return hits
