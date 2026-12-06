extends "res://scripts/battle/combatant.gd"
## Common enemies, Leaders and Uniques (content scope, "Enemy classes").
##
## Every enemy has a family (Concord, Fallen spirit, Marked, Beast) and a
## tier (Common, Veteran, Leader, Unique). A kind string like
## "warder@leader" picks the tier. Behaviours:
##   shooter  hovers at range and fires bolts (rig drone)
##   lunger   drifts or runs in, winds up and lunges (spirit, jackal, locust)
##   brute    walks in and swings a heavy, telegraphed blow (warder)
##   caster   keeps its distance and throws slow grey sorcery (inquisitor)
## Every counterable attack flashes red 12 ticks before it can hit (the
## Stand Firm cue), per the combat spec's "telegraph first" rule.
##
## AI: targets are scored by the battle (distance, who hurt them, wounds,
## kneeling casters) and spread so the pack doesn't all chase one member.
## Lungers take turns: at most two wind up on the same member at once, the
## rest circle. Shooters kite to keep their range, back off when hurt, and
## aim a little ahead of a moving target. The Marked can yield when beaten
## down, and sparing them is mercy (content scope: "Mercy").

const Projectile := preload("res://scripts/battle/projectile.gd")

const FLASH_LEAD := 12
## Tags: [S] scripture, [T] tradition, [G] invented by the game.
const KINDS := {
	# Concord rig drone [G].
	"drone": {"name": "Rig Drone", "family": "concord", "ai": "shooter", "hp": 170, "atk": 34, "def": 6, "speed": 2.6,
		"exp": 40, "pips": 2, "hover": 0.7, "money": [6, 14], "drops": [["iron_scrap", 0.35]]},
	# Unclean spirit, "wandering through waterless places" (Matt 12:43) [S].
	"spirit": {"name": "Unclean Spirit", "family": "spirit", "ai": "lunger", "hp": 140, "atk": 38, "def": 3, "speed": 3.3,
		"exp": 35, "pips": 1, "hover": 0.25, "money": [4, 10], "drops": [["ash_cloth", 0.15]]},
	# Jackals of the ruins (Isa 13:22) [S]; the beast is [G].
	"jackal": {"name": "Jackal", "family": "beast", "ai": "lunger", "hp": 110, "atk": 30, "def": 2, "speed": 5.0,
		"exp": 22, "pips": 1, "hover": 0.0, "lunge_speed": 11.0, "windup": 28, "money": [2, 6],
		"drops": [["jackal_hide", 0.45], ["reed_bundle", 0.2]]},
	# Concord warder [G]: prison guard with a shock baton.
	"warder": {"name": "Concord Warder", "family": "concord", "ai": "brute", "hp": 260, "atk": 40, "def": 10, "speed": 3.0,
		"exp": 45, "pips": 3, "hover": 0.0, "humanoid": true, "money": [10, 22], "drops": [["iron_scrap", 0.5], ["flint", 0.25]]},
	# Locust from the pit, crowned, scorpion-tailed (Rev 9:3-10) [S].
	"locust": {"name": "Pit Locust", "family": "spirit", "ai": "lunger", "hp": 70, "atk": 26, "def": 1, "speed": 4.4,
		"exp": 16, "pips": 1, "hover": 0.9, "lunge_speed": 12.0, "windup": 26, "money": [1, 4], "drops": [["locust_wing", 0.35]]},
	# Inquisitor of the Marked [G]; sorcery belongs to the enemy (Deut 18:10-12) [S].
	"inquisitor": {"name": "Marked Inquisitor", "family": "marked", "ai": "caster", "hp": 200, "atk": 36, "def": 6, "speed": 2.8,
		"exp": 50, "pips": 2, "hover": 0.0, "humanoid": true, "money": [14, 30], "drops": [["ash_cloth", 0.5], ["oil", 0.2]]},
	# --- Uniques (content scope, "Uniques") [G] --------------------------------------
	"u_waited": {"name": "The One Who Waited", "family": "spirit", "ai": "lunger", "sheet": "spirit", "hp": 950, "atk": 44, "def": 6,
		"speed": 3.6, "exp": 400, "pips": 4, "hover": 0.35, "unique": true, "tint": Color(0.7, 0.85, 1.0),
		"start": "I thought you had gone.", "end": "...You came back, though.", "money": [80, 80], "drops": [["sabbath_stone", 1.0]]},
	"u_tally": {"name": "Tally", "family": "concord", "ai": "shooter", "sheet": "drone", "hp": 820, "atk": 42, "def": 10,
		"speed": 3.0, "exp": 380, "pips": 4, "hover": 0.8, "unique": true, "tint": Color(1.0, 0.86, 0.45),
		"start": "Ten thousand steps. You're looking for something.", "end": "Ten thousand and one.", "money": [120, 120],
		"drops": [["pedometer_charm", 1.0]]},
	"u_again": {"name": "Again", "family": "spirit", "ai": "lunger", "sheet": "spirit", "hp": 520, "atk": 40, "def": 4,
		"speed": 3.8, "exp": 300, "pips": 3, "hover": 0.3, "unique": true, "tint": Color(0.85, 0.7, 1.0),
		"start": "Again? All right. Again.", "end": "...Again?", "money": [60, 60], "drops": [["patience_band", 1.0]]},
	"u_grinder": {"name": "The Grinder", "family": "marked", "ai": "caster", "sheet": "inquisitor", "hp": 1100, "atk": 46, "def": 10,
		"speed": 3.0, "exp": 500, "pips": 4, "hover": 0.0, "humanoid": true, "unique": true, "tint": Color(1.0, 0.75, 0.6),
		"start": "Oh. You again. Still here, killing the same drones?", "end": "Fine. Keep it. I've had worse.",
		"money": [150, 150], "drops": [["humility_band", 1.0]]},
}

## Tier rules (content scope): Veteran +50% HP, one more Ward pip; Leader
## buffs its allies until it is Broken and always drops a Fine item.
const TIERS := {
	"veteran": {"prefix": "Veteran ", "hp": 1.5, "pips": 1, "exp": 1.6},
	"leader": {"prefix": "", "suffix": " Leader", "hp": 2.0, "pips": 1, "exp": 2.5},
}
const FINE_LOOT := ["leather_girdle", "scale_coat", "pilgrim_boots", "oxhide_shield", "bronze_helm", "olive_token"]

var kind := "drone"
var tier := "common"
var family := "concord"
var ai := "shooter"
var data: Dictionary = {}
var exp_value := 30
var target = null
var spared := false
var _cd := 1.0
var _hit_done := false
var _flashed := false
var _strafe := 1.0
var _retarget := 0.0
var _asked_mercy := false
var _burn_time := 0.0
var _burn_tick := 0.0
var _burn_by = null
var _burn_fx: Node3D


func setup_kind(k: String) -> void:
	var parts := k.split("@")
	kind = parts[0]
	tier = parts[1] if parts.size() > 1 else ("unique" if KINDS[kind].get("unique", false) else "common")
	data = KINDS[kind]
	family = data["family"]
	ai = data["ai"]
	team = 1
	var hp_k := 1.0
	var extra_pips := 0
	var exp_k := 1.0
	display_name = data["name"]
	if TIERS.has(tier):
		var t: Dictionary = TIERS[tier]
		hp_k = t["hp"]
		extra_pips = t["pips"]
		exp_k = t["exp"]
		display_name = String(t.get("prefix", "")) + display_name + String(t.get("suffix", ""))
	max_hp = int(data["hp"] * hp_k)
	hp = max_hp
	atk = data["atk"]
	defense = data["def"]
	move_speed = data["speed"]
	exp_value = int(data["exp"] * exp_k)
	set_ward_pips(int(data["pips"]) + extra_pips)
	radius = 0.5
	var sheet: String = data.get("sheet", kind)
	if data.get("humanoid", false):
		make_sprite(sheet, PixelArt.PIXEL_SIZE, 0.45)
		sprite.play(PixelArt.SIDE_WALK, 8.0)
	else:
		make_sprite(sheet, 0.06, 0.4)
		sprite.play([0, 1], 9.0 if kind == "locust" else 6.0)
	sprite.set_hover(float(data.get("hover", 0.3)))
	if tier == "unique":
		sprite.set_tint(data.get("tint", Color.WHITE))
		sprite.set_rim(Color(1.0, 0.8, 0.3), 1.6)
	elif tier == "leader":
		sprite.set_rim(Color(1.0, 0.75, 0.25), 1.4)
		scale = Vector3.ONE * 1.15
	elif tier == "veteran":
		sprite.set_rim(Color(0.9, 0.35, 0.9), 1.2)
	else:
		sprite.set_rim(Color(0.77, 0.29, 0.18), 1.1)
	_cd = randf_range(0.8, 2.0)
	_strafe = 1.0 if randf() < 0.5 else -1.0


## Money and items this enemy leaves behind. Leaders always drop a Fine item.
func roll_loot() -> Dictionary:
	var out := {"money": 0, "items": []}
	var m: Array = data.get("money", [0, 0])
	out["money"] = randi_range(int(m[0]), int(m[1])) * (2 if tier == "leader" else 1)
	for d: Array in data.get("drops", []):
		if randf() < float(d[1]) * (1.5 if tier == "veteran" else 1.0):
			out["items"].append(d[0])
	if tier == "leader":
		out["items"].append(FINE_LOOT[randi() % FINE_LOOT.size()])
	return out


## A Leader's aura: allies hit harder while it stands unbroken.
func leader_aura() -> float:
	return 1.2 if tier == "leader" and is_alive() and not is_broken() else 1.0


## Burning (fire arrows): damage every half second for a few seconds.
func ignite(by, seconds: float) -> void:
	_burn_time = maxf(_burn_time, seconds)
	_burn_by = by
	if _burn_fx == null:
		_burn_fx = Node3D.new()
		add_child(_burn_fx)
		var fl := preload("res://scripts/visual/env_builder.gd").flame(_burn_fx, Vector3(0, 0.6, 0), 0.7, randf())
		fl.scale = Vector3.ONE * 0.8


func _physics_process(delta: float) -> void:
	super(delta)
	if _burn_time > 0.0 and is_alive():
		_burn_time -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			var dmg := maxi(1, int(max_hp * 0.025))
			hp = maxi(hp - dmg, 1 if _burn_time > 0.0 else 0)
			battle.popup_number(self, str(dmg), Color(1.0, 0.6, 0.2))
			if hp == 0:
				_die()
		if _burn_time <= 0.0 and _burn_fx != null:
			_burn_fx.queue_free()
			_burn_fx = null


func _hurt_frame() -> int:
	return PixelArt.F_HURT if data.get("humanoid", false) else 1


## Call once per windup when `ticks` reaches windup - FLASH_LEAD.
func _flash_check(windup_ticks: int) -> void:
	if not _flashed and ticks >= windup_ticks - FLASH_LEAD:
		_flashed = true
		battle.red_flash(self, target)


func _start_windup() -> void:
	set_state("windup")
	_flashed = false


func _think(delta: float) -> void:
	if spared:
		velocity = Vector3.ZERO
		return
	_cd -= delta
	_retarget -= delta
	if target == null or not is_instance_valid(target) or not target.is_alive() \
			or (_retarget <= 0.0 and (state == "idle" or state == "recover")):
		_retarget = randf_range(1.5, 2.5)
		target = battle.pick_target(self, 1.0 if ai == "lunger" else 0.6)
	if target == null:
		velocity = Vector3.ZERO
		return
	face_toward(target.position)
	var to: Vector3 = target.position - position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else Vector3.LEFT
	# The Marked can yield once they are beaten down (mercy).
	if family == "marked" and tier != "unique" and not _asked_mercy and hp < max_hp * 0.25:
		_asked_mercy = true
		if randf() < 0.6:
			_yield()
			return
	match ai:
		"shooter":
			_drone(dist, dir)
		"brute":
			_brute(dist, dir)
		"caster":
			_caster(dist, dir)
		_:
			_spirit(dist, dir)


func _drone(dist: float, dir: Vector3) -> void:
	match state:
		"windup":
			velocity = Vector3.ZERO
			_flash_check(30)
			if ticks >= 30:
				var p := Projectile.new()
				p.battle = battle
				p.source = self
				p.team = team
				p.power = 1.0
				p.ward_damage = 25.0
				# Fast enough that the hit lands within the Stand Firm window.
				var lead: Vector3 = target.velocity * (dist / 22.0) * 0.6
				lead.y = 0.0
				var aim: Vector3 = target.position + lead - position
				aim.y = 0.0
				aim = aim.normalized() if aim.length() > 0.05 else dir
				p.velocity = aim * 22.0
				p.position = position + Vector3(0, 1.2, 0) + dir * 0.4
				battle.add_child(p)
				p.setup(Color(0.77, 0.29, 0.18), 0.13)
				_cd = randf_range(2.2, 3.2)
				set_state("idle")
		_:
			var move := Vector3.ZERO
			var hurt := float(hp) / max_hp < 0.4
			var lo := 7.0 if hurt else 5.0
			if dist > 9.0:
				move = dir
			elif dist < lo:
				move = -dir * (1.5 if hurt else 1.0)
			if randf() < 0.01:
				_strafe = -_strafe
			move += Vector3(-dir.z, 0, dir.x) * _strafe * 0.5
			# Keep inside the arena: steer back toward the middle near the walls.
			if absf(position.x) > 10.5:
				move.x -= signf(position.x)
			velocity = move.normalized() * move_speed if move.length() > 0.01 else Vector3.ZERO
			if _cd <= 0.0 and dist < 11.0:
				_start_windup()


func _spirit(dist: float, dir: Vector3) -> void:
	var wind: int = data.get("windup", 33)
	match state:
		"windup":
			velocity = -dir * 0.6
			_flash_check(wind)
			if ticks >= wind:
				set_state("lunge")
				_hit_done = false
		"lunge":
			velocity = facing * float(data.get("lunge_speed", 9.0))
			if not _hit_done and hit_arc(1.2, 120.0, 1.0, 2.5, 0.3, 25.0) > 0:
				_hit_done = true
			if ticks >= 17:
				set_state("recover")
		"recover":
			velocity = Vector3.ZERO
			if state_time >= 0.8:
				_cd = randf_range(0.8, 1.6)
				set_state("idle")
		_:
			var side := Vector3(-dir.z, 0, dir.x) * _strafe
			if dist > 3.6:
				velocity = (dir + side * 0.35).normalized() * move_speed
			elif _attackers_on(target) >= 2:
				# Wait a turn: circle at the edge of reach.
				velocity = (side * 1.0 - dir * 0.3).normalized() * move_speed * 0.6
			else:
				velocity = dir * move_speed if dist > 2.2 else side * 1.5
				if _cd <= 0.0 and dist < 3.0:
					_start_windup()


## Other spirits already winding up or lunging at `who`.
func _attackers_on(who) -> int:
	var n := 0
	for e in battle.opponents_of(0):
		if e != self and e.get("target") == who and (e.state == "windup" or e.state == "lunge"):
			n += 1
	return n


func _on_hurt(_attacker, _dmg: int) -> void:
	if state == "windup" and ai == "lunger" and tier != "unique":
		set_state("idle")
		_cd = 0.6


## Brute: walk in, raise the baton (red flash), and bring it down hard.
func _brute(dist: float, dir: Vector3) -> void:
	match state:
		"windup":
			velocity = Vector3.ZERO
			sprite.hold(PixelArt.F_WINDUP)
			_flash_check(40)
			if ticks >= 40:
				set_state("swing")
				_hit_done = false
				sprite.hold(PixelArt.F_STRIKE)
		"swing":
			velocity = facing * (4.0 if ticks < 6 else 0.0)
			if not _hit_done and ticks >= 3:
				_hit_done = true
				hit_arc(2.4, 150.0, 1.5, 3.5, 0.4, 45.0)
				battle.shake(0.08, 0.12)
			if ticks >= 30:
				_cd = randf_range(1.4, 2.4)
				set_state("idle")
				sprite.play(PixelArt.SIDE_WALK, 8.0)
		_:
			if dist > 2.0:
				velocity = dir * move_speed
				sprite.play(PixelArt.SIDE_WALK, 8.0)
			else:
				velocity = Vector3.ZERO
				sprite.hold(PixelArt.SIDE_WALK[0])
				if _cd <= 0.0:
					_start_windup()


## Caster: keep 6-9 m away and throw a slow, grey swirl of sorcery that
## leaves its victim staggered. It is counterable like every attack.
func _caster(dist: float, dir: Vector3) -> void:
	match state:
		"windup":
			velocity = Vector3.ZERO
			sprite.hold(PixelArt.F_CAST)
			_flash_check(45)
			if ticks >= 45:
				var p := Projectile.new()
				p.battle = battle
				p.source = self
				p.team = team
				p.power = 1.3
				p.ward_damage = 35.0
				p.stun = 0.6
				p.lifetime = 2.6
				var aim: Vector3 = target.position - position
				aim.y = 0.0
				p.velocity = aim.normalized() * 12.0
				p.position = position + Vector3(0, 1.3, 0) + dir * 0.5
				battle.add_child(p)
				p.setup(Color(0.55, 0.52, 0.6), 0.22)
				p.swirl(Color(0.45, 0.42, 0.5))
				_cd = randf_range(2.6, 3.6)
				set_state("idle")
				sprite.play(PixelArt.SIDE_WALK, 8.0)
		_:
			var move := Vector3.ZERO
			if dist > 9.0:
				move = dir
			elif dist < 6.0:
				move = -dir
			move += Vector3(-dir.z, 0, dir.x) * _strafe * 0.4
			if absf(position.x) > 10.5:
				move.x -= signf(position.x)
			velocity = move.normalized() * move_speed if move.length() > 0.05 else Vector3.ZERO
			if velocity.length() > 0.1:
				sprite.play(PixelArt.SIDE_WALK, 8.0)
			else:
				sprite.hold(PixelArt.SIDE_WALK[0])
			if _cd <= 0.0 and dist < 11.0:
				_start_windup()


## The Marked yield: they kneel, drop their weapon and are spared.
func _yield() -> void:
	spared = true
	set_state("yield")
	velocity = Vector3.ZERO
	sprite.hold(PixelArt.F_CAST)
	battle.bark(display_name, ["Mercy! I yield!", "Enough... enough. I yield.", "Don't. Please. I'll go."][randi() % 3])
	battle.on_spared(self)
