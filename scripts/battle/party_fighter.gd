extends "res://scripts/battle/combatant.gd"
## A party member in battle. One member is driven by the player; the others
## run a simple role AI (Rhys presses in, Ilka keeps range and supports).
##
## Rhys: phase-blade 3-hit combo. Gift: Shield of Faith. Concord art: Arc Lunge.
## Ilka: staff combo up close, sling at range. Gifts: Healing, Discernment.
##        Passive prophecy: she calls out the Porter's big attack early.

const Projectile := preload("res://scripts/battle/projectile.gd")

var member_id := "rhys"
var controlled := false
var gifts: Array = []
var target = null

var _combo := 0
var _combo_queued := false
var _hit_done := false
var _cooldowns := {}
var _ai_retarget := 0.0
var _ai_strafe := 1.0
var _move_facing := "side"
var _pending_gift := ""


func setup_member(id: String, data: Dictionary) -> void:
	member_id = id
	display_name = data["name"]
	team = 0
	max_hp = data["max_hp"]
	hp = maxi(1, data["hp"])
	atk = data["atk"]
	defense = data["def"]
	move_speed = data["speed"]
	gifts = data["gifts"]
	radius = 0.45
	make_sprite(id)


func gift_info(slot: int) -> Dictionary:
	return gifts[slot - 1] if slot - 1 < gifts.size() else {}


func cooldown(id: String) -> float:
	return _cooldowns.get(id, 0.0)


func can_use_gift(slot: int) -> bool:
	var g := gift_info(slot)
	if g.is_empty():
		return false
	return battle.prayer >= g["cost"] and cooldown(g["id"]) <= 0.0 and _gift_has_use(g["id"])


func _gift_has_use(id: String) -> bool:
	match id:
		"discernment":
			return battle.first_disguised_enemy() != null
		"healing":
			return battle.most_hurt_ally() != null
		"shield_of_faith":
			return battle.party_shield <= 0.0
	return true


# --- control -------------------------------------------------------------------

func _think(delta: float) -> void:
	for k: String in _cooldowns.keys():
		_cooldowns[k] = maxf(_cooldowns[k] - delta, 0.0)
	if target == null or not is_instance_valid(target) or not target.is_alive():
		target = battle.nearest_opponent(self)
	match state:
		"attack":
			_run_attack(delta)
		"shoot":
			_run_shoot()
		"cast":
			_run_cast()
		"dodge":
			_run_dodge()
		"lunge":
			_run_lunge()
		_:
			if controlled:
				_player_free(delta)
			else:
				_ai_free(delta)


func _player_free(_delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move := Vector3(v.x, 0.0, v.y)
	velocity = move * move_speed
	if move.length() > 0.1:
		facing = move.normalized()
	_walk_anim(move)
	if battle.consume("dodge"):
		_start_dodge(move if move.length() > 0.1 else -facing)
	elif battle.consume("attack"):
		_start_attack()
	elif battle.consume("gift_1"):
		_try_gift(1)
	elif battle.consume("gift_2"):
		_try_gift(2)


func _ai_free(delta: float) -> void:
	_ai_retarget -= delta
	if _ai_retarget <= 0.0:
		_ai_retarget = randf_range(1.5, 3.0)
		_ai_strafe = -_ai_strafe
	if target == null:
		velocity = Vector3.ZERO
		_walk_anim(Vector3.ZERO)
		return
	# Support first.
	for slot in [1, 2]:
		var g := gift_info(slot)
		if not g.is_empty() and _ai_wants_gift(g["id"]) and can_use_gift(slot):
			_try_gift(slot)
			return
	var to: Vector3 = target.position - position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else Vector3.RIGHT
	var move := Vector3.ZERO
	if member_id == "ilka":
		if dist < 4.0:
			move = -dir + Vector3(0, 0, _ai_strafe * 0.5)
		elif dist > 8.0:
			move = dir
		else:
			move = Vector3(0, 0, _ai_strafe * 0.35)
			if cooldown("sling") <= 0.0:
				face_toward(target.position)
				_start_attack()
				return
	else:
		if dist > 1.5 + target.radius:
			move = dir
			if dist > 3.5 and dist < 7.0 and cooldown("arc_lunge") <= 0.0 and randf() < 0.02:
				face_toward(target.position)
				_try_gift(2)
				return
		else:
			face_toward(target.position)
			_start_attack()
			return
	if move.length() > 0.01:
		move = move.normalized()
	velocity = move * move_speed
	if move.length() > 0.1:
		facing = move
	_walk_anim(move)


func _ai_wants_gift(id: String) -> bool:
	match id:
		"discernment":
			return true
		"healing":
			var ally = battle.most_hurt_ally()
			return ally != null and float(ally.hp) / ally.max_hp < 0.45
		"shield_of_faith":
			return battle.boss_channeling() or battle.party_hp_ratio() < 0.5
	return false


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


# --- attacks ---------------------------------------------------------------------

func _uses_sling() -> bool:
	return member_id == "ilka" and (target == null or distance_to_node(target) > 2.6)


func _start_attack() -> void:
	if _uses_sling():
		if cooldown("sling") > 0.0:
			return
		_cooldowns["sling"] = 0.55
		if target:
			face_toward(target.position)
		set_state("shoot")
		_hit_done = false
		sprite.hold(PixelArt.F_WINDUP)
		_side_flip()
		return
	_combo = 0
	_combo_queued = false
	_begin_swing()


func _begin_swing() -> void:
	if target and distance_to_node(target) < 4.0:
		face_toward(target.position)
	set_state("attack")
	_hit_done = false
	sprite.hold(PixelArt.F_WINDUP)
	_side_flip()


func _side_flip() -> void:
	sprite.set_flip(facing.x < 0.0)


func _run_attack(_delta: float) -> void:
	var windup := 0.1
	var active := 0.12
	var recover := 0.2 if _combo < 2 else 0.35
	var max_combo := 3 if member_id == "rhys" else 2
	velocity = facing * (2.0 if state_time < windup + active else 0.0)
	if controlled and battle.consume("attack"):
		_combo_queued = true
	if not controlled and _combo < max_combo - 1:
		_combo_queued = true
	if state_time >= windup and not _hit_done:
		_hit_done = true
		sprite.hold(PixelArt.F_STRIKE)
		var power := 1.0 + _combo * 0.25
		var kb := 1.5 if _combo < max_combo - 1 else 4.0
		var reach := 1.9 if member_id == "rhys" else 1.6
		if hit_arc(reach, 140.0, power, kb, 0.25) > 0:
			battle.add_prayer(1.5)
			battle.hitstop(0.04)
	if state_time >= windup + active + recover:
		if _combo_queued and _combo < max_combo - 1:
			_combo += 1
			_combo_queued = false
			_begin_swing()
		else:
			set_state("idle")


func _run_shoot() -> void:
	velocity = Vector3.ZERO
	if state_time >= 0.16 and not _hit_done:
		_hit_done = true
		sprite.hold(PixelArt.F_STRIKE)
		var p := Projectile.new()
		p.battle = battle
		p.source = self
		p.team = team
		p.power = 0.8
		var aim := facing
		if target:
			aim = (target.position - position)
			aim.y = 0.0
			aim = aim.normalized()
		p.velocity = aim * 16.0
		p.position = position + Vector3(0, 1.1, 0) + aim * 0.5
		battle.add_child(p)
		p.setup(Color(1.0, 0.9, 0.6), 0.1)
	if state_time >= 0.42:
		set_state("idle")


func _start_dodge(dir: Vector3) -> void:
	if cooldown("dodge") > 0.0:
		return
	_cooldowns["dodge"] = 0.6
	facing = dir.normalized() if dir.length() > 0.01 else facing
	set_state("dodge")
	invuln = 0.3
	sprite.hold(PixelArt.F_HURT)
	sprite.set_flip(facing.x > 0.0)


func _run_dodge() -> void:
	velocity = facing * 11.0 * (1.0 - state_time / 0.3)
	if state_time >= 0.3:
		set_state("idle")


# --- gifts -----------------------------------------------------------------------

func _try_gift(slot: int) -> void:
	var g := gift_info(slot)
	if g.is_empty():
		return
	if not can_use_gift(slot):
		if controlled:
			if cooldown(g["id"]) > 0.0:
				battle.bark(display_name, "%s isn't ready." % g["name"])
			elif not _gift_has_use(g["id"]):
				battle.bark(display_name, _no_use_line(g["id"]))
			else:
				battle.bark(display_name, "Not enough Prayer for %s." % g["name"])
		return
	battle.add_prayer(-float(g["cost"]))
	if g["id"] == "arc_lunge":
		_cooldowns["arc_lunge"] = 3.5
		if target:
			face_toward(target.position)
		set_state("lunge")
		_hit_done = false
		sprite.hold(PixelArt.F_STRIKE)
		_side_flip()
		battle.show_skill_name(self, g["name"])
		return
	_pending_gift = g["id"]
	set_state("cast")
	sprite.hold(PixelArt.F_CAST)
	battle.show_skill_name(self, g["name"])


func _no_use_line(id: String) -> String:
	match id:
		"discernment":
			return "Nothing here is pretending to be what it isn't."
		"healing":
			return "Everyone's standing. Save it."
		"shield_of_faith":
			return "The shield's already up."
	return "Not now."


func _run_cast() -> void:
	velocity = Vector3.ZERO
	if state_time >= 0.35 and _pending_gift != "":
		var id := _pending_gift
		_pending_gift = ""
		match id:
			"healing":
				var ally = battle.most_hurt_ally()
				if ally:
					ally.heal(int(ally.max_hp * 0.38) + atk)
			"discernment":
				var e = battle.first_disguised_enemy()
				if e:
					e.expose_disguise(self)
			"shield_of_faith":
				battle.raise_shield(6.0)
	if state_time >= 0.6:
		set_state("idle")


func _run_lunge() -> void:
	velocity = facing * 14.0
	if not _hit_done and state_time >= 0.08:
		if hit_arc(1.6, 120.0, 1.6, 3.0, 0.3) > 0:
			_hit_done = true
			battle.hitstop(0.06)
	if state_time >= 0.3:
		set_state("idle")


func _on_hurt(_attacker, _dmg: int) -> void:
	# Prayer is not interrupted: a gift being prayed still completes.
	if state != "dodge" and state != "cast":
		set_state("idle")
		_pending_gift = ""
		sprite.hold(PixelArt.F_HURT)


func _on_hitstun(_delta: float) -> void:
	if state != "cast":
		sprite.hold(PixelArt.F_HURT)
