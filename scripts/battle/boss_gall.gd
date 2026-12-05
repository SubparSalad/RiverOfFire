extends "res://scripts/battle/combatant.gd"
## Taddeus Gall, the Porter. First of the seven realm kings.
##
## Warden of the Concord prisons, strapped into the crane rig welded across the
## Gates of Hades. He fights to force the gates shut on the party.
##
## - Seraph veil: while disguised he takes 10% damage. Ilka's Discernment
##   exposes the projector rig and the man underneath.
## - Hook Swing: a wide crane-hook sweep in front of him (red telegraph).
## - Chain Hook: fires a chain at a distant member and drags them in.
## - Shut the Gates: he channels the rig to slam the gates on the party. Land
##   enough hits during the channel to hold the gates open and break him;
##   otherwise the whole party takes a crushing blow. Ilka's prophecy warns
##   the party just before he starts.
## - Below half HP the projector reboots (veil returns) and two rig drones join.

const SeraphVeil := preload("res://scripts/visual/seraph_veil.gd")
const Projectile := preload("res://scripts/battle/projectile.gd")

const SHUT_INTERVAL := [16.0, 12.0]
const SHUT_CHANNEL := 4.5
const SHUT_HITS_NEEDED := [7, 9]

var disguised := true
var phase := 1
var veil: SeraphVeil
var target = null
var exp_value := 400
var gate_hits := 0
var shut_timer := 9.0

var _cd := 2.0
var _hit_done := false
var _absorb_barked := false


func setup_boss() -> void:
	display_name = "Taddeus Gall"
	team = 1
	max_hp = 1800
	hp = max_hp
	atk = 34
	defense = 8
	move_speed = 1.8
	radius = 1.3
	poise = 0.85
	veil = SeraphVeil.new()
	add_child(veil)
	veil.setup(9.0, 3.0)
	make_sprite("gall", 0.05, 1.1)
	sprite.play([0, 1], 2.5)
	sprite.set_rim(Color(1.0, 0.55, 0.3), 1.0)
	_apply_disguise_look()


func _apply_disguise_look() -> void:
	damage_taken_mult = 0.1 if disguised else 1.0
	sprite.set_tint(Color(1.4, 1.25, 0.9) if disguised else Color(1, 1, 1))
	sprite.set_glow(0.45 if disguised else 0.0)


func expose_disguise(by) -> void:
	if not disguised:
		return
	disguised = false
	_apply_disguise_look()
	veil.expose()
	battle.flash_screen(Color(1.0, 0.95, 0.8), 0.5)
	battle.bark(by.display_name, "Test the spirits! There's a man in a crane rig under that light!")
	battle.announce("SERAPH VEIL BROKEN")
	if state == "channel" or state == "warn":
		battle.gate_pressure = -1.0
		shut_timer = SHUT_INTERVAL[phase - 1]
	set_state("staggered")
	sprite.hold(4)


func _think(delta: float) -> void:
	_cd -= delta
	if state != "channel" and state != "warn":
		shut_timer -= delta
	if target == null or not is_instance_valid(target) or not target.is_alive():
		target = battle.nearest_opponent(self)
	if target == null:
		velocity = Vector3.ZERO
		return
	var to: Vector3 = target.position - position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else Vector3.LEFT
	match state:
		"staggered":
			velocity = Vector3.ZERO
			if state_time >= 1.6:
				_to_idle()
		"broken":
			velocity = Vector3.ZERO
			if state_time >= 3.0:
				damage_taken_mult = 0.1 if disguised else 1.0
				_to_idle()
		"hook_windup":
			velocity = Vector3.ZERO
			if state_time >= 0.9:
				set_state("hook")
				sprite.hold(3)
				hit_arc(4.6, 170.0, 1.6, 6.0, 0.5)
				battle.shake(0.25, 0.2)
		"hook":
			velocity = Vector3.ZERO
			if state_time >= 0.9:
				_to_idle()
		"chain_windup":
			velocity = Vector3.ZERO
			if state_time >= 0.7:
				_fire_chain(dir)
				set_state("chain")
		"chain":
			velocity = Vector3.ZERO
			if state_time >= 0.7:
				_to_idle()
		"warn":
			velocity = Vector3.ZERO
			if state_time >= 1.3:
				_begin_channel()
		"channel":
			velocity = Vector3.ZERO
			battle.gate_pressure = clampf(state_time / SHUT_CHANNEL, 0.0, 1.0)
			if gate_hits >= SHUT_HITS_NEEDED[phase - 1]:
				_channel_broken()
			elif state_time >= SHUT_CHANNEL:
				_slam_gates()
		_:
			face_toward(target.position)
			velocity = dir * move_speed if dist > 3.0 else Vector3.ZERO
			if _cd <= 0.0:
				_choose_action(dist, dir)


func _to_idle() -> void:
	set_state("idle")
	sprite.play([0, 1], 2.5)
	_cd = randf_range(1.0, 1.8) if phase == 1 else randf_range(0.6, 1.2)


func _choose_action(dist: float, dir: Vector3) -> void:
	if shut_timer <= 0.0:
		set_state("warn")
		sprite.hold(5)
		battle.prophecy("He's going to force the gates shut! Hit him while he hauls on the rig!")
		return
	if dist < 5.0:
		set_state("hook_windup")
		sprite.hold(2)
		battle.telegraph_circle(position + facing * 2.4, 3.0, 0.9)
	else:
		set_state("chain_windup")
		sprite.hold(2)
		battle.telegraph_line(position, position + dir * minf(dist + 1.0, 14.0), 0.9, 0.7)


func _fire_chain(dir: Vector3) -> void:
	sprite.hold(3)
	var p := Projectile.new()
	p.battle = battle
	p.source = self
	p.team = team
	p.power = 1.2
	p.knockback = 0.0
	p.stun = 0.5
	p.lifetime = 0.9
	p.velocity = dir * 18.0
	p.position = position + Vector3(0, 1.6, 0) + dir * 1.2
	p.on_hit = _chain_pull
	battle.add_child(p)
	p.setup(Color(1.0, 0.6, 0.25), 0.18)


func _chain_pull(victim) -> void:
	if not is_instance_valid(victim) or not victim.is_alive():
		return
	var pull: Vector3 = position - victim.position
	pull.y = 0.0
	var d := pull.length()
	if d > 2.0:
		victim.knock = pull.normalized() * minf(d - 2.0, 8.0) * 3.0
		victim.hitstun = 0.45
	battle.bark("Gall", "Come here, lamb.")


func _begin_channel() -> void:
	set_state("channel")
	gate_hits = 0
	battle.gate_pressure = 0.0
	battle.gate_hits_needed = SHUT_HITS_NEEDED[phase - 1]
	battle.announce("THE GATES ARE CLOSING")
	battle.bark("The Porter", "These gates are mine. Let them shut on you!")


func _channel_broken() -> void:
	battle.gate_pressure = -1.0
	shut_timer = SHUT_INTERVAL[phase - 1]
	set_state("broken")
	sprite.hold(4)
	damage_taken_mult = (0.1 if disguised else 1.0) * 1.5
	battle.announce("THE GATES HOLD")
	battle.bark("Ilka", "They can't shut on us! Now, while he's open!")
	battle.add_prayer(20.0)
	battle.shake(0.35, 0.3)


func _slam_gates() -> void:
	battle.gate_pressure = -1.0
	shut_timer = SHUT_INTERVAL[phase - 1]
	sprite.hold(3)
	battle.shake(0.8, 0.6)
	battle.flash_screen(Color(1.0, 0.4, 0.2), 0.4)
	battle.announce("THE GATES SLAM")
	for m in battle.opponents_of(team):
		m.take_hit(self, 3.0, 3.0, 0.6)
	_to_idle()


func take_hit(attacker, power: float, knockback: float = 2.5, stun: float = 0.22) -> int:
	if state == "channel" and attacker.team != team:
		gate_hits += 1
	var dmg := super.take_hit(attacker, power, knockback, stun)
	if dmg > 0 and disguised and not _absorb_barked:
		_absorb_barked = true
		battle.bark("Rhys", "The light's eating every hit! Ilka, can you see through it?")
	if phase == 1 and hp > 0 and hp <= max_hp / 2:
		_enter_phase_two()
	return dmg


func _enter_phase_two() -> void:
	phase = 2
	shut_timer = minf(shut_timer, 6.0)
	battle.announce("THE PROJECTOR REBOOTS")
	battle.bark("The Porter", "Did you think one light was all I had?")
	if not disguised:
		disguised = true
		veil.restore()
		_apply_disguise_look()
	battle.spawn_enemy("drone", position + Vector3(-2.0, 0, 3.0))
	battle.spawn_enemy("drone", position + Vector3(2.0, 0, -3.0))


func _on_hitstun(_delta: float) -> void:
	pass


func _die() -> void:
	super._die()
	veil.visible = false
	battle.gate_pressure = -1.0
