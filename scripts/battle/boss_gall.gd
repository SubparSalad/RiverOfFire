extends "res://scripts/battle/combatant.gd"
## Taddeus Gall, the Porter. First of the seven realm kings.
##
## Warden of the Concord prisons, strapped into the crane rig welded across the
## Gates of Hades. He fights to force the gates shut on the party.
##
## - Radiance (seraph disguise): 10% damage and no Ward damage. Discernment
##   exposes him for a while (expose_time); Radiance also returns at each
##   phase change.
## - Ward: 10 pips. Break stuns him 2.5 s, then he is immune to Break for 6 s.
## - Hook Swing: wide sweep in front (red flash, counterable).
## - Chain Hook: chain at a distant member that drags them in (counterable).
## - Shut the Gates: he hauls on the rig. Land enough hits during the channel
##   to hold the gates open: that Breaks him on the spot. Otherwise the gates
##   slam on the whole party (purple flash: cannot be countered).
## - Three phases (100-66-33%): drones join at phase 2, faster at phase 3.
##
## AI: each idle beat he scores his moves rather than picking by distance.
## He hooks where the party is bunched, chains whoever kneels in prayer or
## hangs back slinging, punishes whoever hurt him most, and varies his
## windups (the red flash still comes exactly 12 ticks before the hit).
## Each move has its own cooldown so he doesn't repeat himself.
##
## His numbers (HP, timings, move power) live in res://data/bosses/gall.tres
## (BossData); docs/design/tuning.md compares them with the genre.

const SeraphVeil := preload("res://scripts/visual/seraph_veil.gd")
const Projectile := preload("res://scripts/battle/projectile.gd")
const BossData := preload("res://scripts/data/res/boss_data.gd")

const FLASH_LEAD := 12
## The Porter's numbers, from his resource file.
static var NUM: BossData = load("res://data/bosses/gall.tres") as BossData

var disguised := true
var phase := 1
var veil: SeraphVeil
var target = null
var exp_value := 600
var gate_hits := 0
var shut_timer := NUM.shut_first
var exposed_time := 0.0
## The title under his name on the king bar (data/bosses/gall.tres).
var boss_title: String = NUM.title

var _cd := 2.5
var _move_cd := {"hook": 0.0, "chain": 0.0}
var _windup := 54
var _flashed := false
var _absorb_barked := false


func setup_boss() -> void:
	display_name = NUM.name
	team = 1
	is_king = true
	max_hp = NUM.hp
	hp = max_hp
	atk = NUM.atk
	defense = NUM.defense
	move_speed = NUM.speed
	exp_value = NUM.experience
	radius = 1.3
	poise = NUM.poise
	set_ward_pips(NUM.pips)
	veil = SeraphVeil.new()
	add_child(veil)
	veil.setup(9.0, 3.0)
	make_sprite("gall", 0.05, 1.1)
	sprite.play([0, 1], 2.5)
	sprite.set_rim(Color(0.93, 0.54, 0.15), 1.0)
	_apply_disguise_look()


func _hurt_frame() -> int:
	return 4


func _apply_disguise_look() -> void:
	damage_taken_mult = 0.1 if disguised else 1.0
	takes_ward = not disguised
	# The seraph disguise is the only clean, bright white in the game.
	sprite.set_tint(Color(1.5, 1.5, 1.45) if disguised else Color(1, 1, 1))
	sprite.set_glow(0.55 if disguised else 0.0)


func expose_disguise(by) -> void:
	if not disguised:
		return
	disguised = false
	exposed_time = NUM.expose_time
	_apply_disguise_look()
	veil.expose()
	battle.flash_screen(Color(1.0, 0.98, 0.92), 0.5)
	battle.bark(by.display_name, "Test the spirits! There's a man in a crane rig under that light!")
	battle.announce("RADIANCE BROKEN")
	battle.on_king_exposed()
	if state == "channel" or state == "warn":
		battle.gate_pressure = -1.0
		shut_timer = NUM.shut_interval[phase - 1]
	if not is_broken():
		set_state("staggered")
		sprite.hold(4)


func _restore_radiance(line: String) -> void:
	if disguised:
		return
	disguised = true
	veil.restore()
	_apply_disguise_look()
	battle.announce("THE PROJECTOR HUMS BACK TO LIFE")
	battle.bark("The Porter", line)
	battle.on_king_veiled()


func _physics_process(delta: float) -> void:
	if not disguised and is_alive() and battle and battle.is_running():
		exposed_time -= delta
		if exposed_time <= 0.0:
			_restore_radiance("You looked away, lamb.")
	super._physics_process(delta)


func _think(delta: float) -> void:
	_cd -= delta
	for k: String in _move_cd.keys():
		_move_cd[k] = maxf(_move_cd[k] - delta, 0.0)
	if state != "channel" and state != "warn":
		shut_timer -= delta
	if target == null or not is_instance_valid(target) or not target.is_alive():
		target = battle.pick_target(self, 1.5)
	if target == null:
		velocity = Vector3.ZERO
		return
	var to: Vector3 = target.position - position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else Vector3.LEFT
	var speed_k := 1.0 if phase < 3 else NUM.phase3_haste
	var hook_ticks := int(_windup / speed_k)
	var chain_ticks := int(_windup * 0.8 / speed_k)
	match state:
		"staggered":
			velocity = Vector3.ZERO
			if state_time >= 1.6:
				_to_idle()
		"hook_windup":
			velocity = Vector3.ZERO
			_flash_check(hook_ticks)
			if ticks >= hook_ticks:
				set_state("hook")
				sprite.hold(3)
				hit_arc(NUM.hook_reach, NUM.hook_arc, NUM.hook_power, NUM.hook_knockback, NUM.hook_stun, NUM.hook_ward, true)
				battle.shake(0.25, 0.2)
				Sfx.play("hit", 0.6)
		"hook":
			velocity = Vector3.ZERO
			if state_time >= 0.9:
				_to_idle()
		"chain_windup":
			velocity = Vector3.ZERO
			_flash_check(chain_ticks)
			if ticks >= chain_ticks:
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
			battle.gate_pressure = clampf(state_time / NUM.shut_channel, 0.0, 1.0)
			if gate_hits >= NUM.shut_hits[phase - 1]:
				_channel_broken()
			elif state_time >= NUM.shut_channel:
				_slam_gates()
			elif not _flashed and state_time >= NUM.shut_channel - FLASH_LEAD / 60.0:
				_flashed = true
				battle.purple_flash(self)
		_:
			face_toward(target.position)
			velocity = dir * move_speed * speed_k if dist > 3.0 else Vector3.ZERO
			if _cd <= 0.0:
				_choose_action(dist, dir)


func _flash_check(windup_ticks: int) -> void:
	if not _flashed and ticks >= windup_ticks - FLASH_LEAD:
		_flashed = true
		battle.red_flash(self, target)


func _to_idle() -> void:
	set_state("idle")
	sprite.play([0, 1], 2.5)
	var beat: Vector2 = NUM.beat[phase - 1]
	_cd = randf_range(beat.x, beat.y)
	# Re-think the target each beat rather than locking on.
	target = battle.pick_target(self, 1.5)


## How many party members a hook aimed along `aim` would catch.
func _hook_catch(aim: Vector3) -> int:
	var n := 0
	for m in battle.opponents_of(team):
		var off: Vector3 = m.position - position
		off.y = 0.0
		if off.length() <= NUM.hook_reach + m.radius and (off.length() < 0.5 or rad_to_deg(aim.angle_to(off.normalized())) <= 85.0):
			n += 1
	return n


func _choose_action(dist: float, dir: Vector3) -> void:
	_flashed = false
	if shut_timer <= 0.0:
		set_state("warn")
		sprite.hold(5)
		battle.prophecy("He's going to force the gates shut! Hit him while he hauls on the rig!")
		return
	# Score the hook toward the party's centre of mass in reach.
	var aim := dir
	var near: Array = []
	for m in battle.opponents_of(team):
		if distance_to_node(m) < NUM.hook_notice:
			near.append(m)
	if near.size() > 1:
		var c := Vector3.ZERO
		for m in near:
			c += m.position
		c = c / near.size() - position
		c.y = 0.0
		if c.length() > 0.1:
			aim = c.normalized()
	var hook_score := -INF
	if _move_cd["hook"] <= 0.0 and dist < NUM.hook_notice:
		hook_score = 1.0 + _hook_catch(aim) * 1.5
	# Chain: the praying, the far and the slingers.
	var chain_score := -INF
	var chain_target = null
	if _move_cd["chain"] <= 0.0:
		for m in battle.opponents_of(team):
			var d := distance_to_node(m)
			if d < NUM.chain_min_range:
				continue
			var sc := 0.5 + minf(d / 6.0, 1.5)
			if m.state == "pray":
				sc += 3.0
			if m.state == "shoot":
				sc += 1.0
			if sc > chain_score:
				chain_score = sc
				chain_target = m
	_windup = randi_range(NUM.windup.x, NUM.windup.y)
	if hook_score > chain_score and hook_score > -INF:
		facing = aim
		set_state("hook_windup")
		sprite.hold(2)
		_move_cd["hook"] = NUM.hook_cooldown
		battle.telegraph_circle(position + aim * 2.4, 3.0, _windup / 60.0)
	elif chain_target != null:
		target = chain_target
		var to: Vector3 = chain_target.position - position
		to.y = 0.0
		face_toward(chain_target.position)
		set_state("chain_windup")
		sprite.hold(2)
		_move_cd["chain"] = NUM.chain_cooldown[phase - 1]
		battle.telegraph_line(position, position + to.normalized() * minf(to.length() + 1.0, 14.0), 0.9, _windup * 0.8 / 60.0)
	else:
		# Nothing worth throwing: lumber closer and think again soon.
		_cd = 0.4


func _fire_chain(dir: Vector3) -> void:
	sprite.hold(3)
	var p := Projectile.new()
	p.battle = battle
	p.source = self
	p.team = team
	p.power = NUM.chain_power
	p.knockback = 0.0
	p.stun = NUM.chain_stun
	p.ward_damage = NUM.chain_ward
	p.lifetime = 0.9
	p.velocity = dir * NUM.chain_speed
	p.position = position + Vector3(0, 1.6, 0) + dir * 1.2
	p.on_hit = _chain_pull
	battle.add_child(p)
	p.setup(Color(0.93, 0.54, 0.15), 0.18)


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
	_flashed = false
	gate_hits = 0
	battle.gate_pressure = 0.0
	battle.gate_hits_needed = NUM.shut_hits[phase - 1]
	battle.announce("THE GATES ARE CLOSING")
	battle.bark("The Porter", "These gates are mine. Let them shut on you!")


func _channel_broken() -> void:
	battle.gate_pressure = -1.0
	shut_timer = NUM.shut_interval[phase - 1]
	battle.announce("THE GATES HOLD")
	battle.bark("Ilka", "They can't shut on us! Now, while he's open!")
	battle.shake(0.35, 0.3)
	# Holding the gates open Breaks him, even through Radiance.
	break_immune = 0.0
	apply_break()


func _slam_gates() -> void:
	battle.gate_pressure = -1.0
	shut_timer = NUM.shut_interval[phase - 1]
	sprite.hold(3)
	battle.shake(0.8, 0.6)
	battle.flash_screen(Color(0.77, 0.29, 0.18), 0.4)
	battle.announce("THE GATES SLAM")
	Sfx.play("slam")
	for m in battle.opponents_of(team):
		m.take_hit(self, NUM.slam_power, NUM.slam_knockback, NUM.slam_stun, NUM.slam_ward, false)
	_to_idle()


func take_hit(attacker, power: float, knockback: float = 2.5, stun: float = 0.22,
		ward_damage: float = 20.0, counterable: bool = true) -> int:
	if state == "channel" and attacker.team != team:
		gate_hits += 1
	var dmg := super.take_hit(attacker, power, knockback, stun, ward_damage, counterable)
	if dmg > 0 and disguised and not _absorb_barked:
		_absorb_barked = true
		battle.bark("Rhys", "The light's eating every hit! Ilka, can you see through it?")
	if hp > 0:
		if phase == 1 and hp * 3 <= max_hp * 2:
			_enter_phase(2)
		elif phase == 2 and hp * 3 <= max_hp:
			_enter_phase(3)
	return dmg


func _enter_phase(p: int) -> void:
	phase = p
	shut_timer = minf(shut_timer, NUM.shut_phase_cap)
	battle.on_boss_phase(p)
	if p == 2:
		_restore_radiance("Did you think one light was all I had?")
		battle.spawn_enemy("drone", position + Vector3(-2.0, 0, 3.0))
		battle.spawn_enemy("drone", position + Vector3(2.0, 0, -3.0))
	else:
		_restore_radiance("The gates were built to hold the dead. They will hold you.")
		battle.spawn_enemy("spirit", position + Vector3(-3.0, 0, 2.0))


func _on_hitstun(_delta: float) -> void:
	pass


func _die() -> void:
	super._die()
	veil.visible = false
	battle.gate_pressure = -1.0
