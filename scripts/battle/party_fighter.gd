extends "res://scripts/battle/combatant.gd"
## A party member in battle (combat spec, "Core combat").
##
## The controlled member reads input; the others run a utility AI steered by a
## tactic from GameState.TACTICS (see the AI section below). Moves:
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
const Fx := preload("res://scripts/visual/fx.gd")
const Gear := preload("res://scripts/data/gear.gd")
## Members who fight from range at every distance: Tamsin's bow, Pell's bombs.
const RANGED := ["tamsin", "pell"]
const SHOT_COOLDOWN := {"ilka": 0.5, "tamsin": 0.42, "pell": 0.85}

const CHAIN_POWER := [1.0, 1.0, 1.5]
const ART_RANGE := 6.0
const BACKSTEP_TICKS := 22
const STAND_WINDOW := 10
## Resource tuning (see docs/design/tuning.md for the comparison with genre archetypes).
## Vigor is breath: it comes back on its own, fastest when you stop swinging
## (as a modern action JRPG's technique gauge refills more slowly while attacking).
## The battery is a generator: a slow trickle, but every landed basic hit
## charges it (as an action RPG's rage resource builds from basic attacks).
## Stand Firm is the big refill (as a team strike refills a technique gauge).
const REGEN_VIGOR := 5.0
const REGEN_BATTERY := 1.5
const HIT_GAIN := 2.0
const BATTERY_HIT_GAIN := 6.0
## Multipliers on regen by state: standing or moving, attacking, using an Art.
const REGEN_IDLE := 1.5
const REGEN_BUSY := 0.5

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
var _stand_bonus := 0
## Abilities learned from gear [G] (GameState.stats): Vigor regen bonus,
## share of max HP healed on landing a Break, damage bonus on a Broken target.
var vigor_regen_bonus := 0.0
var break_heal := 0.0
var broken_damage := 0.0


func setup_member(id: String, data: Dictionary) -> void:
	member_id = id
	display_name = data["name"]
	team = 0
	# Gear adds to the member's own stats (scripts/data/gear.gd).
	var st: Dictionary = GameState.stats(id) if GameState.party.has(id) else {
		"max_hp": data["max_hp"], "atk": data["atk"], "def": data["def"], "faith": data["faith"],
		"speed": data["speed"], "stand_window": 0}
	max_hp = st["max_hp"]
	hp = clampi(data["hp"], 1, max_hp)
	atk = st["atk"]
	defense = st["def"]
	faith = st["faith"]
	move_speed = st["speed"]
	_stand_bonus = int(st["stand_window"])
	gifts = data["gifts"]
	tactic = data["tactic"]
	max_vigor = data["max_vigor"]
	vigor = data["vigor"]
	art_resource = data["art_resource"]
	set_ward_pips(int(data["ward_pips"]) + int(st.get("ward_bonus", 0)))
	_apply_abilities(st)
	radius = 0.45
	reach = 2.2 if id == "rhys" else (2.6 if id == "ilka" else 2.0)
	ward_per_hit = 20.0 if id == "rhys" else 15.0
	_ai_offset = randi() % 15
	make_sprite(id, 0.045, 0.45, GameState.party_look())
	# Characters carry a small lamp so they never vanish in the dark.
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 0.6
	lamp.omni_range = 3.5
	lamp.position = Vector3(0.4, 1.8, 0.6)
	add_child(lamp)


## Ability effects that are not plain stats (combat spec, "Abilities learned
## from gear").
func _apply_abilities(st: Dictionary) -> void:
	vigor_regen_bonus = float(st.get("vigor_regen", 0.0))
	break_heal = float(st.get("break_heal", 0.0))
	broken_damage = float(st.get("broken_damage", 0.0))
	vigor = minf(float(max_vigor), vigor + float(st.get("start_vigor", 0)))


## Damage multiplier against a target (Through a Troop on a Broken foe).
func damage_mult_vs(t) -> float:
	return 1.0 + broken_damage if t != null and t.is_broken() else 1.0


## Second Wind: heals a share of max HP after this fighter lands a Break.
func on_landed_break() -> void:
	if break_heal > 0.0 and is_alive():
		heal(maxi(1, roundi(max_hp * break_heal)))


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
	# Vigor comes back with breath; the Concord cell trickles back slower but
	# every landed blow recharges it (see _run_attack).
	if state != "pray":
		var rate := REGEN_VIGOR if art_resource == "vigor" else REGEN_BATTERY
		if state == "idle" or state == "run":
			rate *= REGEN_IDLE
		elif state == "attack" or state == "art" or state == "shoot":
			rate *= REGEN_BUSY
		rate *= 1.0 + vigor_regen_bonus
		vigor = minf(float(max_vigor), vigor + rate * delta)
	if target == null or not is_instance_valid(target) or not target.is_alive():
		target = battle.nearest_opponent(self)
	# A queued Stand Firm fires on time even from an attack's recovery.
	if not controlled and _pending_backstep >= 0:
		_pending_backstep -= 1
		if _pending_backstep < 0 and state in ["idle", "run", "attack", "shoot"]:
			start_backstep()
			return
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

func is_ranged() -> bool:
	return member_id in RANGED


func _uses_sling() -> bool:
	if target == null:
		return false
	return is_ranged() or (member_id == "ilka" and distance_to_node(target) > ART_RANGE)


func start_attack() -> void:
	if target == null:
		return
	if _uses_sling():
		if cooldown("sling") > 0.0:
			return
		_cooldowns["sling"] = SHOT_COOLDOWN.get(member_id, 0.5)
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
			vigor = minf(float(max_vigor), vigor + (BATTERY_HIT_GAIN if art_resource == "battery" else HIT_GAIN))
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
	var draw := 8 if member_id == "tamsin" else 10
	if ticks >= draw and not _hit_done:
		_hit_done = true
		sprite.hold(PixelArt.F_STRIKE)
		_shoot_ammo()
	if ticks >= draw + (14 if member_id == "tamsin" else 16):
		set_state("idle")


## One basic shot with the member's loaded ammunition (sling stone, arrow
## or bomb); special ammo is spent from the pack.
func _shoot_ammo() -> void:
	var aid := GameState.spend_ammo(member_id)
	var a: Dictionary = Gear.AMMO.get(aid, {"power": 1.0, "ward": 1.0})
	var pw: float = 0.8 * float(a["power"])
	var wd: float = 15.0 * float(a["ward"])
	var fx: String = a.get("effect", "")
	match member_id:
		"tamsin":
			var head := Color(1.0, 0.55, 0.25) if fx == "burn" else Color(0.85, 0.88, 0.9)
			var p := _fire(0.0, pw * 1.1, wd, 24.0, head, 0.08, "arrow")
			p.effect = fx
			if fx == "burn":
				p.add_child(Fx.trail(Color(1.0, 0.5, 0.2), 0.1, 20))
		"pell":
			var p := _lob(target.position if target else position + facing * 6.0, pw * 1.2, wd)
			p.effect = "blast"
			p.blast_radius = 2.0 if aid == "scrap_bomb" else 2.8
		_:
			var col := Color(0.93, 0.86, 0.63)
			if aid == "iron_stone":
				col = Color(0.7, 0.72, 0.78)
			elif aid == "flint_stone":
				col = Color(0.95, 0.8, 0.6)
			var p := _fire(0.0, pw, wd, 16.0, col, 0.1)
			p.effect = fx


## A bomb thrown in an arc to land at `at`.
func _lob(at: Vector3, power: float, ward_dmg: float) -> Projectile:
	var p := Projectile.new()
	p.battle = battle
	p.source = self
	p.team = team
	p.power = power
	p.ward_damage = ward_dmg
	p.style = "bomb"
	p.gravity = 18.0
	p.lifetime = 3.0
	var flat := at - position
	flat.y = 0.0
	var t := clampf(flat.length() / 10.0, 0.35, 1.1)
	p.velocity = flat / t
	p.velocity.y = 18.0 * t * 0.5 - 0.85 / t
	p.position = position + Vector3(0, 1.1, 0)
	battle.add_child(p)
	p.setup(Color(1.0, 0.6, 0.3), 0.16)
	return p


func _fire(angle_deg: float, power: float, ward_dmg: float, speed: float, color: Color, size: float, style := "orb") -> Projectile:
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
	p.style = style
	p.position = position + Vector3(0, 1.1, 0) + aim * 0.5
	battle.add_child(p)
	p.setup(color, size)
	return p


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
				var st := "arrow" if member_id == "tamsin" else "orb"
				if kind == "fan":
					for a: float in [-15.0, 0.0, 15.0]:
						_fire(a, power, ward_dmg, 16.0 if st == "orb" else 22.0, col, 0.1, st)
				else:
					var p := _fire(0.0, power, ward_dmg, 18.0 if st == "orb" else 26.0, col, 0.2, st)
					if st == "arrow":
						p.knockback = 4.0
						p.stun = 0.7
			if ticks >= 10 + 22:
				set_state("idle")
		"rain":
			# Hail of Arrows: a fistful loosed high, falling across the target.
			velocity = Vector3.ZERO
			if ticks >= 12 and not _hit_done and target:
				_hit_done = true
				sprite.hold(PixelArt.F_STRIKE)
				for i in 7:
					var land: Vector3 = target.position + Vector3(randf_range(-2.0, 2.0), 0, randf_range(-1.6, 1.6))
					var p := Projectile.new()
					p.battle = battle
					p.source = self
					p.team = team
					p.power = power
					p.ward_damage = ward_dmg
					p.style = "arrow"
					p.lifetime = 1.6
					p.position = land + Vector3(-2.0, 9.0 + i * 0.6, 0.0)
					p.velocity = (land + Vector3(0, 0.6, 0) - p.position).normalized() * 18.0
					battle.add_child(p)
					p.setup(Color(0.9, 0.9, 0.95), 0.08)
			if ticks >= 12 + 24:
				set_state("idle")
		"volley":
			# Seventy-Seven: arrow after arrow, as fast as she can nock them.
			velocity = Vector3.ZERO
			sprite.hold(PixelArt.F_STRIKE if ticks % 6 < 3 else PixelArt.F_WINDUP)
			if ticks >= 8 and ticks <= 38 and ticks % 5 == 3:
				_fire(randf_range(-6.0, 6.0), power, ward_dmg, 26.0, Color(0.9, 0.9, 0.95), 0.08, "arrow")
			if ticks >= 50:
				set_state("idle")
		"bomb", "cluster":
			velocity = Vector3.ZERO
			if ticks >= 12 and not _hit_done:
				_hit_done = true
				sprite.hold(PixelArt.F_STRIKE)
				var at: Vector3 = target.position if target else position + facing * 6.0
				var spots: Array = [Vector3.ZERO] if kind == "bomb" else [Vector3(-1.6, 0, 0), Vector3(1.4, 0, 1.0), Vector3(0.6, 0, -1.4)]
				for o: Vector3 in spots:
					var p := _lob(at + o, power, ward_dmg)
					p.effect = "blast"
					p.blast_radius = 2.8 if kind == "bomb" else 1.8
			if ticks >= 12 + 26:
				set_state("idle")
		"decoy":
			# Decoy Smoke: a canister of rig smoke that blinds and stuns foes near it.
			velocity = Vector3.ZERO
			if ticks >= 10 and not _hit_done:
				_hit_done = true
				sprite.hold(PixelArt.F_STRIKE)
				var at: Vector3 = target.position if target else position + facing * 4.0
				battle.add_child(Fx.explosion(at, 3.0))
				for e in battle.opponents_of(team):
					if e.position.distance_to(at) < 4.0 and not e.get("is_king"):
						e.hitstun = maxf(e.hitstun, 1.8)
						e.damage_ward(30.0)
						if "target" in e:
							e.target = null
			if ticks >= 10 + 20:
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
	return STAND_WINDOW + _stand_bonus + (6 if battle.wisdom_time > 0.0 else 0)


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
	vigor = minf(max_vigor, vigor + max_vigor * (0.45 if hp < max_hp * 0.3 else 0.35))
	attacker.last_attacker = self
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
				battle.add_child(Fx.white_flare(e.position))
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
#
# Party AI is a small utility system steered by the member's tactic:
#   1. Step out of any ground an enemy has telegraphed.
#   2. Every 0.2 s re-pick a target and consider gifts.
#   3. Fight from the tactic's range band, flanking instead of stacking, and
#      spend Arts when the target is open (recovering, staggered or Broken).
#   4. When an enemy flashes red at them, Stand Firm with a chance set by the
#      tactic (higher when Vigor is low, since Stand Firm refills it).

const THREAT_CHANCE := {"aggressive": 0.4, "attack_nearest": 0.5, "same_target": 0.5,
	"protect_leader": 0.55, "stay_back_support": 0.6, "conserve": 0.6, "evade": 0.8}
const BUSY_STATES := ["recover", "hook", "chain", "staggered", "warn", "channel"]


## An enemy flashed red at this member: AI allies may Stand Firm. The backstep
## starts 5-7 ticks after the flash, so the hit lands inside the window.
func on_threat(_attacker) -> void:
	if controlled or not is_alive() or state == "pray" or state == "backstep":
		return
	var chance: float = THREAT_CHANCE.get(tactic, 0.5)
	if vigor < max_vigor * 0.3:
		chance += 0.2
	if battle.wisdom_time > 0.0:
		chance += 0.2
	if randf() < chance:
		_pending_backstep = 5 + randi() % 3


func _target_open(t) -> bool:
	if t == null or not is_instance_valid(t):
		return false
	return t.is_broken() or t.hitstun > 0.0 or BUSY_STATES.has(t.state)


func _boss_channelling() -> bool:
	return battle.boss != null and is_instance_valid(battle.boss) and battle.boss.is_alive() \
		and (battle.boss.state == "channel" or battle.boss.state == "warn")


func _ai_pick_target() -> void:
	var foes: Array = battle.opponents_of(team)
	if foes.is_empty():
		target = null
		return
	# Everyone turns on the Porter while he hauls on the gates.
	if _boss_channelling():
		target = battle.boss
		return
	var lead = battle.controlled
	var pick = null
	match tactic:
		"same_target":
			if lead != null and lead != self and lead.target != null and is_instance_valid(lead.target) and lead.target.is_alive():
				pick = lead.target
		"protect_leader":
			if lead != null and lead != self:
				pick = battle.enemy_nearest_to(lead)
		"aggressive":
			var best := -INF
			for e in foes:
				var sc: float = -distance_to_node(e) * 0.3 + (1.0 - float(e.hp) / float(e.max_hp)) * 3.0
				if e.is_broken():
					sc += 5.0
				if sc > best:
					best = sc
					pick = e
	if pick == null:
		pick = battle.nearest_opponent(self)
	# A veiled king absorbs nine blows in ten: fight his servants first.
	if pick == battle.boss and battle.boss.get("disguised") and foes.size() > 1:
		var other = null
		var od := INF
		for e in foes:
			if e != battle.boss and distance_to_node(e) < od:
				od = distance_to_node(e)
				other = e
		if other != null:
			pick = other
	target = pick


func _ai_move(move: Vector3, speed_k: float = 1.0) -> void:
	velocity = move.normalized() * move_speed * speed_k if move.length() > 0.01 else Vector3.ZERO
	if move.length() > 0.1:
		facing = move.normalized()
	_walk_anim(move)


func _ai_free() -> void:
	_ai_tick += 1
	var period := 6 if _boss_channelling() else 12
	var decide := (_ai_tick + _ai_offset) % period == 0
	# 1. Out of the red.
	var escape: Vector3 = battle.escape_from_danger(position)
	if escape.length() > 0.05:
		_ai_move(escape, 1.1)
		return
	# 2. Target and gifts.
	if decide or target == null:
		_ai_pick_target()
		if decide and _ai_gifts():
			return
	if target == null:
		_ai_move(Vector3.ZERO)
		return
	var dist := distance_to_node(target)
	var to: Vector3 = target.position - position
	to.y = 0.0
	var dir := to.normalized() if dist > 0.01 else Vector3.RIGHT
	var side := Vector3(-dir.z, 0, dir.x)
	var open := _target_open(target)
	var art_floor := 25.0
	match tactic:
		"conserve":
			art_floor = max_vigor * 0.7
		"aggressive":
			art_floor = 10.0
	var can_art: bool = vigor >= art_floor and (tactic != "conserve" or bool(target.is_broken()))
	if decide and randf() < 0.25:
		_ai_strafe = -_ai_strafe
	# 3a. Ranged bands: support slings from 6.5-10 m; evade keeps clear and
	# only steps in to punish an opening.
	if tactic == "stay_back_support" or tactic == "evade":
		var lo := 6.5 if tactic == "stay_back_support" else 4.5
		var hi := 10.0 if tactic == "stay_back_support" else 7.5
		if tactic == "evade" and open and not _boss_channelling() and member_id == "rhys":
			pass  # fall through to melee below, to punish
		else:
			var move := side * _ai_strafe * 0.35
			if dist < lo:
				move += -dir
			elif dist > hi:
				move += dir
			if decide and dist >= lo - 1.0:
				if member_id == "ilka" or is_ranged() or dist <= reach + target.radius:
					if can_art and (open or randf() < 0.2):
						start_art(1 if randf() < 0.6 else 2)
					else:
						start_attack()
					return
			_ai_move(move)
			return
	# 3b. Melee: approach a flank slot so allies don't stack in one place.
	var flank := 1.0 if (_ai_offset % 2) == 0 else -1.0
	var slot: Vector3 = target.position - dir * (reach + target.radius - 0.3) + side * flank * 0.8
	if dist > reach + target.radius:
		var move := slot - position
		move.y = 0.0
		if decide and can_art and dist > 3.0 and dist < 7.0 and (open or randf() < 0.3):
			start_art(1)
			return
		_ai_move(move, 1.05)
		return
	if decide or ticks % 6 == 0:
		if can_art and (open or tactic == "aggressive") and randf() < 0.6:
			start_art(2 if randf() < 0.5 else 1)
		else:
			start_attack()
		return
	_ai_move(Vector3.ZERO)


## AI gifts: heal early under Support or Evade, otherwise when it matters;
## Discernment only on a veiled king; never kneel inside a winding-up enemy's
## reach unless the gift is Steadfast. The last Petition is left to the
## player except to save a life.
func _ai_gifts() -> bool:
	var careful := tactic == "stay_back_support" or tactic == "evade"
	for id: String in gifts:
		var g: Dictionary = GameState.GIFTS[id]
		if gift_block_reason(id) != "":
			continue
		var want := false
		var urgent := false
		match id:
			"discernment":
				want = battle.first_disguised_enemy() != null
				urgent = want  # nothing else matters while the king is veiled
			"healing":
				var a = battle.most_hurt_ally()
				if a != null:
					var r: float = float(a.hp) / float(a.max_hp)
					want = r < (0.55 if careful else 0.4)
					urgent = r < 0.4
			"laying_on_hands":
				var hurt := 0
				for f in battle.opponents_of(1):
					if float(f.hp) / f.max_hp < 0.6:
						hurt += 1
				want = hurt >= 2 or battle.party_hp_ratio() < 0.45
			"wisdom":
				want = battle.boss != null and battle.boss.is_alive() and (battle.boss.phase >= 2 or careful)
		if not want:
			continue
		if battle.prayer - g["cost"] * 100.0 < 100.0 and not urgent:
			continue
		if not g["steadfast"] and _threatened(3.5):
			continue
		if cast_gift(id):
			return true
	# No gift to spare: someone badly hurt gets bread or balm from the pack.
	var hurt = battle.most_hurt_ally()
	if hurt != null and float(hurt.hp) / float(hurt.max_hp) < (0.4 if careful else 0.3):
		return battle.ai_use_item(self, hurt)
	return false


## True when an enemy within `r` metres is winding up an attack.
func _threatened(r: float) -> bool:
	for e in battle.opponents_of(team):
		if distance_to_node(e) <= r + e.radius and String(e.state).contains("windup"):
			return true
	return false
