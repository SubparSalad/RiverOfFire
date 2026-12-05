extends "res://scripts/battle/combatant.gd"
## A party member in battle (combat spec, "Core combat").
##
## The controlled member reads input; the others run a utility AI steered by a
## tactic (Attack Nearest, Stay Back and Support). Moves:
##   Attack (A)      runs to the target if out of reach, then a 3-hit chain
##                   (100 / 100 / 150). Ilka slings when the target is past 6 m.
##   Backstep (B)    22-tick hop back. If a counterable hit would land on ticks
##                   1-10 (1-16 with Wisdom) it becomes Stand Firm: no damage,
##                   blink behind the attacker, strike off one Ward pip,
##                   +20% Vigor, +8 Prayer. Ticks 11-22: a failed Stand.
##   Arts (LB / RB)  close Art inside 6 m, far Art beyond. Rhys's run on his
##                   Concord battery, Ilka's on Vigor.
##   Gifts           cast from the Prayer ring; kneel and channel; a hit
##                   interrupts (50% refund, 3 s cooldown) unless Steadfast.

const Projectile := preload("res://scripts/battle/projectile.gd")

const CHAIN_POWER := [1.0, 1.0, 1.5]
const ART_RANGE := 6.0
const BACKSTEP_TICKS := 22
const STAND_WINDOW := 10

var member_id := "rhys"
var controlled := false
var tactic := "attack_nearest"
var gifts: Array = []
var target = null
var max_vigor := 100
var vigor := 100.0
var art_resource := "vigor"
var reach := 2.2
var ward_per_hit := 20.0

var _chain := 0
var _queued := false
var _hit_done := false
var _cooldowns := {}
var _gift := ""
var _gift_target = null
var _art: Dictionary = {}
var _failed_stand := false
var _ai_tick := 0
var _ai_offset := 0
var _ai_strafe := 1.0
var _pending_backstep := -1
var _move_facing := "side"


func setup_member(id: String, data: Dictionary) -> void:
	member_id = id
	display_name = data["name"]
	team = 0
	max_hp = data["max_hp"]
	hp = maxi(1, data["hp"])
	atk = data["atk"]
	defense = data["def"]
	faith = data["faith"]
	move_speed = data["speed"]
	gifts = data["gifts"]
	tactic = data["tactic"]
	max_vigor = data["max_vigor"]
	vigor = data["vigor"]
	art_resource = data["art_resource"]
	set_ward_pips(data["ward_pips"])
	radius = 0.45
	reach = 2.2 if id == "rhys" else 2.6
	ward_per_hit = 20.0 if id == "rhys" else 15.0
	_ai_offset = randi() % 15
	make_sprite(id)
	# Characters carry a small lamp so they never vanish in the dark.
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 0.6
	lamp.omni_range = 3.5
	lamp.position = Vector3(0.4, 1.8, 0.6)
	add_child(lamp)


func resource_name() -> String:
	return "Battery" if art_resource == "battery" else "Vigor"


func cooldown(id: String) -> float:
	return _cooldowns.get(id, 0.0)


func art_for(slot: int) -> Dictionary:
	var arts: Array = GameState.ARTS.get(member_id, [])
	if slot < 1 or slot > arts.size():
		return {}
	var far := target != null and is_instance_valid(target) and distance_to_node(target) > ART_RANGE
	return arts[slot - 1]["far" if far else "close"]


## Why a gift cannot be cast right now, or "" when it can.
func gift_block_reason(id: String) -> String:
	var g: Dictionary = GameState.GIFTS[id]
	if not is_alive():
		return "down"
	if state == "pray":
		return "praying"
	if cooldown(id) > 0.0:
		return "%.0fs" % ceil(cooldown(id))
	if battle.prayer < g["cost"] * 100.0:
		return "Prayer"
	match id:
		"discernment":
			if battle.first_disguised_enemy() == null:
				return "nothing hidden"
		"healing", "laying_on_hands":
			if battle.most_hurt_ally() == null:
				return "no wounds"
		"wisdom":
			if battle.wisdom_time > 0.0:
				return "active"
	return ""


# --- control -------------------------------------------------------------------

func _think(delta: float) -> void:
	for k: String in _cooldowns.keys():
		_cooldowns[k] = maxf(_cooldowns[k] - delta, 0.0)
	if target == null or not is_instance_valid(target) or not target.is_alive():
		target = battle.nearest_opponent(self)
	match state:
		"run":
			_run_to_target()
		"attack":
			_run_attack()
		"shoot":
			_run_shoot()
		"art":
			_run_art()
		"backstep":
			_run_backstep()
		"pray":
			_run_pray()
		"riposte":
			velocity = Vector3.ZERO
			if ticks >= 14:
				set_state("idle")
		_:
			if controlled:
				_player_free()
			else:
				_ai_free()


func _player_free() -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move := Vector3(v.x, 0.0, v.y)
	var run := move_speed if v.length() > 0.5 else move_speed * 0.4
	velocity = move.normalized() * run if move.length() > 0.1 else Vector3.ZERO
	if move.length() > 0.1:
		facing = move.normalized()
	_walk_anim(move)
	if battle.consume("backstep"):
		start_backstep()
	elif battle.consume("attack"):
		start_attack()
	elif battle.consume("art_1"):
		start_art(1)
	elif battle.consume("art_2"):
		start_art(2)


func _walk_anim(move: Vector3) -> void:
	if move.length() < 0.1:
		match _move_facing:
			"back":
				sprite.hold(PixelArt.BACK_WALK[0])
			"front":
				sprite.hold(PixelArt.FRONT_WALK[0])
			_:
				sprite.hold(PixelArt.SIDE_WALK[0])
		if target:
			face_toward(target.position)
		return
	_move_facing = SpriteRig.facing_for(move)
	match _move_facing:
		"back":
			sprite.play(PixelArt.BACK_WALK, 10.0)
		"front":
			sprite.play(PixelArt.FRONT_WALK, 10.0)
		_:
			sprite.play(PixelArt.SIDE_WALK, 10.0)
	sprite.set_flip(_move_facing == "side" and move.x < 0.0)


# --- attack chain ---------------------------------------------------------------

func _uses_sling() -> bool:
	return member_id == "ilka" and target != null and distance_to_node(target) > ART_RANGE


func start_attack() -> void:
	if target == null:
		return
	if _uses_sling():
		if cooldown("sling") > 0.0:
			return
		_cooldowns["sling"] = 0.5
		face_toward(target.position)
		set_state("shoot")
		_hit_done = false
		sprite.hold(PixelArt.F_WINDUP)
		return
	_chain = 0
	_queued = false
	if distance_to_node(target) > reach + target.radius:
		set_state("run")
		sprite.play(PixelArt.SIDE_WALK, 14.0)
	else:
		_begin_swing()


func _run_to_target() -> void:
	if target == null:
		set_state("idle")
		return
	if controlled and Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.6 and ticks > 6:
		set_state("idle")
		return
	var d := distance_to_node(target)
	if d <= reach + target.radius - 0.2:
		_begin_swing()
		return
	face_toward(target.position)
	velocity = facing * move_speed * 1.15
	sprite.set_flip(facing.x < 0.0)
	if state_time > 3.0:
		set_state("idle")


func _begin_swing() -> void:
	if target:
		face_toward(target.position)
	set_state("attack")
	_hit_done = false
	sprite.hold(PixelArt.F_WINDUP)
	sprite.set_flip(facing.x < 0.0)


func _run_attack() -> void:
	var recover := 20 if _chain == 2 else 12
	velocity = facing * (1.5 if ticks < 10 else 0.0)
	if battle.consume_for(self, "attack"):
		_queued = true
	if ticks >= 6 and not _hit_done:
		_hit_done = true
		sprite.hold(PixelArt.F_STRIKE)
		var power: float = CHAIN_POWER[_chain] * (0.9 if member_id == "ilka" else 1.0)
		var kb := 1.0 if _chain < 2 else 3.0
		if hit_arc(reach, 140.0, power, kb, 0.25, ward_per_hit) > 0:
			battle.hitstop(3)
			Sfx.play("hit", 1.1)
	# Hits 1 and 2 cancel into an Art or a Backstep after they land.
	if _hit_done and _chain < 2 and controlled:
		if battle.consume("backstep"):
			start_backstep()
			return
		for slot in [1, 2]:
			if battle.consume("art_%d" % slot):
				start_art(slot)
				return
	if ticks >= 6 + recover:
		if _queued and _chain < 2:
			_chain += 1
			_queued = false
			_begin_swing()
		else:
			set_state("idle")


func _run_shoot() -> void:
	velocity = Vector3.ZERO
	if ticks >= 10 and not _hit_done:
		_hit_done = true
		sprite.hold(PixelArt.F_STRIKE)
		_fire(0.0, 0.8, 15.0, 16.0, Color(0.93, 0.86, 0.63), 0.1)
	if ticks >= 26:
		set_state("idle")


func _fire(angle_deg: float, power: float, ward_dmg: float, speed: float, color: Color, size: float) -> void:
	var aim := facing
	if target and is_instance_valid(target):
		aim = target.position - position
		aim.y = 0.0
		aim = aim.normalized()
	aim = aim.rotated(Vector3.UP, deg_to_rad(angle_deg))
	var p := Projectile.new()
	p.battle = battle
	p.source = self
	p.team = team
	p.power = power
	p.ward_damage = ward_dmg
	p.velocity = aim * speed
	p.position = position + Vector3(0, 1.1, 0) + aim * 0.5
	battle.add_child(p)
	p.setup(color, size)


# --- arts --------------------------------------------------------------------------

func start_art(slot: int) -> void:
	var art := art_for(slot)
	if art.is_empty():
		return
	if vigor < art["cost"]:
		if controlled:
			battle.bark(display_name, "My %s is spent." % resource_name().to_lower())
		return
	vigor -= art["cost"]
	_art = art
	_hit_done = false
	if target:
		face_toward(target.position)
	set_state("art")
	sprite.hold(PixelArt.F_WINDUP)
	sprite.set_flip(facing.x < 0.0)
	battle.show_skill_name(self, art["name"])


func _run_art() -> void:
	var kind: String = _art["kind"]
	var power: float = _art["power"]
	var ward_dmg: float = _art["ward"]
	match kind:
		"dash":
			sprite.hold(PixelArt.F_STRIKE)
			velocity = facing * 15.0 if ticks < 18 else Vector3.ZERO
			if not _hit_done and ticks >= 4 and hit_arc(1.7, 120.0, power, 3.0, 0.3, ward_dmg) > 0:
				_hit_done = true
				battle.hitstop(5)
				Sfx.play("hit", 0.9)
			if ticks >= 18 + 16:
				set_state("idle")
		"heavy", "spin":
			velocity = Vector3.ZERO
			if ticks >= 14 and not _hit_done:
				_hit_done = true
				sprite.hold(PixelArt.F_STRIKE)
				var arc := 360.0 if kind == "spin" else 160.0
				var r := 2.8 if kind == "spin" else reach + 0.4
				if hit_arc(r, arc, power, 4.0, 0.4, ward_dmg) > 0:
					battle.hitstop(5)
					Sfx.play("hit", 0.75)
				battle.shake(0.12, 0.15)
			if ticks >= 14 + 24:
				set_state("idle")
		"projectile", "fan":
			velocity = Vector3.ZERO
			if ticks >= 10 and not _hit_done:
				_hit_done = true
				sprite.hold(PixelArt.F_STRIKE)
				var col := Color(0.72, 0.95, 0.96) if member_id == "rhys" else Color(0.9, 0.82, 0.6)
				if kind == "fan":
					for a: float in [-15.0, 0.0, 15.0]:
						_fire(a, power, ward_dmg, 16.0, col, 0.1)
				else:
					_fire(0.0, power, ward_dmg, 18.0, col, 0.2)
			if ticks >= 10 + 22:
				set_state("idle")


# --- backstep and Stand Firm -------------------------------------------------------

func start_backstep() -> void:
	if state == "backstep":
		return
	var away := -facing
	if target and is_instance_valid(target):
		away = position - target.position
		away.y = 0.0
	facing = -away.normalized() if away.length() > 0.01 else facing
	set_state("backstep")
	_failed_stand = false
	sprite.hold(PixelArt.F_HURT)
	sprite.set_flip(facing.x < 0.0)


func _run_backstep() -> void:
	# About 3 m over 22 ticks, easing out.
	var k := 1.0 - float(ticks) / BACKSTEP_TICKS
	velocity = -facing * 12.0 * maxf(k, 0.0)
	if ticks >= BACKSTEP_TICKS:
		set_state("idle")


func stand_window() -> int:
	return STAND_WINDOW + (6 if battle.wisdom_time > 0.0 else 0)


func _try_stand_firm(attacker, counterable: bool) -> bool:
	if state != "backstep" or not counterable:
		return false
	if ticks >= 1 and ticks <= stand_window():
		_stand_firm(attacker)
		return true
	_failed_stand = true
	return false


func _stand_firm(attacker) -> void:
	invuln = 0.5
	var dir: Vector3 = attacker.position - position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else facing
	position = battle.clamp_to_arena(attacker.position + dir * (attacker.radius + 0.9), radius)
	face_toward(attacker.position)
	set_state("riposte")
	sprite.hold(PixelArt.F_STRIKE)
	vigor = minf(max_vigor, vigor + max_vigor * (0.3 if hp < max_hp * 0.3 else 0.2))
	attacker.remove_pip()
	attacker.take_hit(self, 1.0, 1.0, 0.3, 0.0, false)
	battle.on_stand_firm(self)


# --- gifts ---------------------------------------------------------------------------

## Starts praying a gift. Returns false if it cannot be cast.
func cast_gift(id: String, on = null) -> bool:
	if gift_block_reason(id) != "":
		return false
	var g: Dictionary = GameState.GIFTS[id]
	battle.add_prayer(-g["cost"] * 100.0, true)
	_gift = id
	_gift_target = on
	velocity = Vector3.ZERO
	set_state("pray")
	sprite.hold(PixelArt.F_CAST)
	battle.show_skill_name(self, g["name"])
	battle.gift_dust(self)
	return true


func _run_pray() -> void:
	velocity = Vector3.ZERO
	var g: Dictionary = GameState.GIFTS[_gift]
	if state_time >= g["channel"]:
		_resolve_gift(_gift)
		_cooldowns[_gift] = g["cooldown"]
		_gift = ""
		set_state("idle")


func _resolve_gift(id: String) -> void:
	Sfx.play("gift")
	match id:
		"healing":
			var ally = _gift_target if _gift_target != null and is_instance_valid(_gift_target) and _gift_target.is_alive() else battle.most_hurt_ally()
			if ally:
				ally.heal(faith * 2 + 120)
		"laying_on_hands":
			for a in battle.opponents_of(1):
				if a.distance_to_node(self) <= 8.0:
					a.heal(int(faith * 1.4) + 80)
		"discernment":
			var e = battle.first_disguised_enemy()
			if e:
				e.expose_disguise(self)
		"wisdom":
			battle.wisdom_time = 15.0
			battle.bark(display_name, "Wait for it... now. We'll see their blows coming.")


func _on_hurt(_attacker, _dmg: int) -> void:
	if state == "pray":
		var g: Dictionary = GameState.GIFTS[_gift]
		if g["steadfast"]:
			return
		battle.add_prayer(g["cost"] * 50.0, true)
		_cooldowns[_gift] = 3.0
		_gift = ""
		battle.popup_number(self, "Interrupted", Color(0.85, 0.75, 0.6))
	if _failed_stand:
		_failed_stand = false
		hitstun = maxf(hitstun, 0.8)
		battle.popup_number(self, "Faltered", Color(0.85, 0.5, 0.4))
	set_state("idle")
	sprite.hold(PixelArt.F_HURT)


func _on_hitstun(_delta: float) -> void:
	sprite.hold(PixelArt.F_HURT)


# --- AI ------------------------------------------------------------------------------

## An enemy flashed red at this member: AI allies sometimes Stand Firm.
func on_threat(_attacker) -> void:
	if controlled or not is_alive() or state == "pray" or state == "backstep":
		return
	if randf() < 0.4:
		_pending_backstep = 4 + randi() % 5


func _ai_free() -> void:
	if _pending_backstep >= 0:
		_pending_backstep -= 1
		if _pending_backstep < 0:
			start_backstep()
			return
	_ai_tick += 1
	var decide := (_ai_tick + _ai_offset) % 15 == 0
	if target == null:
		velocity = Vector3.ZERO
		_walk_anim(Vector3.ZERO)
		return
	if decide and _ai_gifts():
		return
	var dist := distance_to_node(target)
	var to: Vector3 = target.position - position
	to.y = 0.0
	var dir := to.normalized() if dist > 0.01 else Vector3.RIGHT
	var move := Vector3.ZERO
	if tactic == "stay_back_support":
		if decide and randf() < 0.3:
			_ai_strafe = -_ai_strafe
		if dist < 7.0:
			move = -dir + Vector3(-dir.z, 0, dir.x) * _ai_strafe * 0.4
		elif dist > 11.0:
			move = dir
		else:
			move = Vector3(-dir.z, 0, dir.x) * _ai_strafe * 0.3
			if decide:
				if vigor >= 30 and randf() < 0.2:
					start_art(1 if randf() < 0.6 else 2)
					return
				start_attack()
				return
	else:
		if dist > reach + target.radius:
			move = dir
			if decide and dist > 3.0 and dist < 7.0 and vigor >= 12 and randf() < 0.25:
				start_art(1)
				return
		elif decide or ticks % 6 == 0:
			if vigor >= 30 and randf() < 0.2:
				start_art(2)
			else:
				start_attack()
			return
	velocity = move.normalized() * move_speed if move.length() > 0.01 else Vector3.ZERO
	if move.length() > 0.1:
		facing = move.normalized()
	_walk_anim(move)


## AI casts only what its tactic allows, and leaves the player the last Petition.
func _ai_gifts() -> bool:
	for id: String in gifts:
		var g: Dictionary = GameState.GIFTS[id]
		if battle.prayer - g["cost"] * 100.0 < 100.0:
			continue
		if gift_block_reason(id) != "":
			continue
		var want := false
		match id:
			"discernment":
				want = true
			"healing":
				var a = battle.most_hurt_ally()
				want = a != null and float(a.hp) / a.max_hp < 0.4
			"laying_on_hands":
				want = battle.party_hp_ratio() < 0.45
			"wisdom":
				want = battle.boss != null and battle.boss.is_alive()
		if want and cast_gift(id):
			return true
	return false
