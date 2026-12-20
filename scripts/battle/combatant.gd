extends CharacterBody3D
## Base for everything that fights in real time: party members, enemies, kings.
##
## Implements the shared rules of the combat spec:
## - damage with DEF, crits (5%, always on a Broken target), variance 0.95-1.05
## - Ward pips (100 points each), Break (stun, DEF ignored, crits), Ward regen
## - hitstun / knockback, and the Stand Firm hook party members override
## Timings count physics ticks (60 Hz) via `ticks`, per the spec's rule that
## frame windows must not depend on the rendered frame rate.

const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

const WARD_PER_PIP := 100.0
const WARD_REGEN_DELAY := 5.0
const WARD_REGEN_STEP := 2.0

signal died(who: Node)
signal broken(who: Node)

## The battle scene (battle.gd). Untyped to avoid a cyclic preload.
var battle
var display_name := ""
var team := 0  # 0 = party, 1 = enemies
var max_hp := 100
var hp := 100
var atk := 10
var defense := 5
var faith := 10
var move_speed := 4.0
var radius := 0.5
## 0 = full knockback, 1 = immovable.
var poise := 0.0
## Radiance and similar: multiplies HP damage taken.
var damage_taken_mult := 1.0
## When false, hits deal no Ward damage (Radiance).
var takes_ward := true
var is_king := false
var sprite: SpriteRig
var facing := Vector3.RIGHT

var ward_pips_max := 3
var ward := 300.0
var broken_time := 0.0
var break_immune := 0.0
var _since_ward_hit := 99.0
var _ward_regen_t := 0.0

var state := "idle"
var state_time := 0.0
var ticks := 0
var hitstun := 0.0
var invuln := 0.0
var knock := Vector3.ZERO


func is_alive() -> bool:
	return hp > 0


func is_broken() -> bool:
	return broken_time > 0.0


func ward_pips() -> int:
	return int(ceil(ward / WARD_PER_PIP - 0.001))


func set_ward_pips(n: int) -> void:
	ward_pips_max = n
	ward = n * WARD_PER_PIP


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1


func make_sprite(sheet_id: String, pixel_size: float = 0.045, shadow: float = 0.45, act: int = 0) -> void:
	sprite = SpriteRig.new()
	add_child(sprite)
	sprite.setup(PixelArt.sheet_for_act(sheet_id, act), pixel_size, shadow)


func set_state(s: String) -> void:
	state = s
	state_time = 0.0
	ticks = 0


func _physics_process(delta: float) -> void:
	if not is_alive() or battle == null:
		return
	state_time += delta
	ticks += 1
	invuln = maxf(invuln - delta, 0.0)
	break_immune = maxf(break_immune - delta, 0.0)
	_tick_ward(delta)
	if broken_time > 0.0:
		broken_time -= delta
		velocity = knock
		knock = knock.move_toward(Vector3.ZERO, 24.0 * delta)
		if sprite:
			sprite.hold(_hurt_frame())
		if broken_time <= 0.0:
			_end_break()
	elif hitstun > 0.0:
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


func _tick_ward(delta: float) -> void:
	if broken_time > 0.0 or ward >= ward_pips_max * WARD_PER_PIP:
		return
	_since_ward_hit += delta
	if _since_ward_hit < WARD_REGEN_DELAY:
		return
	_ward_regen_t += delta
	if _ward_regen_t >= WARD_REGEN_STEP:
		_ward_regen_t = 0.0
		ward = minf(ward + WARD_PER_PIP, ward_pips_max * WARD_PER_PIP)


## Override: decide movement and actions. Set velocity.
func _think(_delta: float) -> void:
	velocity = Vector3.ZERO


func _on_hitstun(_delta: float) -> void:
	pass


func _hurt_frame() -> int:
	return PixelArt.F_HURT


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


## Physical damage: power is the move's power / 100 (basic hit = 1.0).
func compute_damage(attacker, power: float) -> Dictionary:
	var def_eff := 0.0 if is_broken() else float(defense)
	var crit := is_broken() or randf() < 0.05
	var base: float = attacker.atk * power * 100.0 / (100.0 + def_eff * 4.0)
	var dmg := base * (1.5 if crit else 1.0) * randf_range(0.95, 1.05)
	return {"damage": dmg, "crit": crit}


## Applies a hit. Returns the HP damage dealt (0 when avoided or ignored).
## ward_damage is in Ward points (one pip = 100). counterable attacks can be
## met with Stand Firm.
func take_hit(attacker, power: float, knockback: float = 2.5, stun: float = 0.22,
		ward_damage: float = 20.0, counterable: bool = true) -> int:
	if not is_alive() or invuln > 0.0:
		return 0
	if _try_stand_firm(attacker, counterable):
		return 0
	var r := compute_damage(attacker, power)
	var raw: float = r["damage"]
	var dmg := clampi(int(round(raw * damage_taken_mult * battle.incoming_multiplier(self) * difficulty_mult(attacker))), 1, 9999)
	hp = maxi(hp - dmg, 0)
	var away: Vector3 = position - attacker.position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	var resist := 1.0 - poise
	knock = away * knockback * 4.0 * resist
	hitstun = maxf(hitstun, stun * resist)
	if sprite:
		sprite.flash(Color(1.0, 0.35, 0.3), 0.9)
	battle.on_damage(attacker, self, dmg, r["crit"])
	if hp == 0:
		_die()
		return dmg
	damage_ward(ward_damage)
	_on_hurt(attacker, dmg)
	return dmg


## The difficulty setting's share of a hit on this fighter: the party takes
## Settings.damage_taken_mult(), enemies take Settings.damage_dealt_mult()
## from the party. Normal is 1.0 both ways (the tuned game).
func difficulty_mult(attacker = null) -> float:
	if team == 0:
		return Settings.damage_taken_mult()
	if attacker == null or int(attacker.team) == 0:
		return Settings.damage_dealt_mult()
	return 1.0


## Party members override this to turn a well-timed Backstep into Stand Firm.
func _try_stand_firm(_attacker, _counterable: bool) -> bool:
	return false


func damage_ward(amount: float) -> void:
	if amount <= 0.0 or not takes_ward or is_broken() or break_immune > 0.0:
		return
	_since_ward_hit = 0.0
	_ward_regen_t = 0.0
	ward = maxf(ward - amount, 0.0)
	if ward <= 0.0:
		apply_break()


## Removes exactly one pip (Stand Firm's riposte).
func remove_pip() -> void:
	if not takes_ward or is_broken() or break_immune > 0.0:
		return
	var pips := ward_pips()
	damage_ward(ward - (pips - 1) * WARD_PER_PIP)


func apply_break() -> void:
	ward = 0.0
	broken_time = 2.5 if is_king else (1.5 if team == 0 else 4.0)
	hitstun = 0.0
	set_state("broken")
	broken.emit(self)
	battle.on_break(self)


func _end_break() -> void:
	ward = ward_pips_max * WARD_PER_PIP
	if is_king:
		break_immune = 6.0
	set_state("idle")


func heal(amount: int) -> void:
	if not is_alive():
		return
	var real := mini(amount, max_hp - hp)
	hp += real
	battle.add_child(preload("res://scripts/visual/fx.gd").holy_light(position))
	if sprite:
		sprite.flash(Color(1.0, 0.85, 0.4), 0.8, 3.0)
	# Healing shows in Holy 5 (style guide, "Damage numbers").
	battle.popup_number(self, "+%d" % real, preload("res://scripts/ui/pixel_font.gd").HEAL)


func _on_hurt(_attacker, _dmg: int) -> void:
	pass


func _die() -> void:
	set_state("dead")
	broken_time = 0.0
	velocity = Vector3.ZERO
	if sprite:
		var t := create_tween()
		t.tween_property(sprite, "scale", Vector3(1.2, 0.05, 1.2), 0.45)
	died.emit(self)


## Melee: hits every living opponent inside reach and the facing arc once.
func hit_arc(reach: float, arc_deg: float, power: float, knockback: float = 2.5, stun: float = 0.22,
		ward_damage: float = 20.0, counterable: bool = true) -> int:
	var hits := 0
	for t in battle.opponents_of(team):
		var d: Vector3 = t.position - position
		d.y = 0.0
		var dist := d.length()
		if dist > reach + t.radius:
			continue
		if dist > 0.3 and rad_to_deg(facing.angle_to(d.normalized())) > arc_deg * 0.5:
			continue
		if t.take_hit(self, power, knockback, stun, ward_damage, counterable) > 0:
			hits += 1
	return hits
