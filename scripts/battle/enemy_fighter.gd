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
##   sprayer  plods in, sprays a cone of burning foam and stamps; a dungeon
##            boss (the Daystar's fire-control drone), moves from its file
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
const Content := preload("res://scripts/data/content.gd")
const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const Fx := preload("res://scripts/visual/fx.gd")

const FLASH_LEAD := 12
## Enemy kinds: id -> {name, family, ai, hp, atk, def, speed, exp, pips, hover,
## money, drops, and optional sheet, lunge_speed, windup, humanoid, unique,
## tint, start, end}, from the resource files in res://data/enemies/
## (EnemyData, each tagged [S], [T] or [G]). Uniques are kinds with unique set.
static var KINDS: Dictionary = Content.enemies()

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
## Sprayer: the move it is winding up, where it aims, its Breaks so far,
## whether its tanks have ruptured, and the burning puddles it has left.
var _move := ""
var _aim := Vector3.RIGHT
var _breaks := 0
var _ruptured := false
var _puddles: Array = []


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
		make_sprite(sheet, 0.06, 1.3 if data.get("boss", false) else 0.4)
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
	if tier != "unique" and data.has("tint"):
		# A kind that shares another's sheet wears its own tint (a ship
		# sentry on the rig drone's frame).
		sprite.set_tint(data["tint"])
	_cd = randf_range(0.8, 2.0)
	_strafe = 1.0 if randf() < 0.5 else -1.0
	if data.get("boss", false):
		# A dungeon boss: heavy, hard to shove, and named on the HUD.
		radius = 1.2
		poise = 0.75
		sprite.set_rim(Color(1.0, 0.5, 0.2), 1.5)
	if ai == "sprayer":
		broken.connect(_on_sprayer_broken)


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
	if not _puddles.is_empty():
		_tick_puddles(delta)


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
		"sprayer":
			_sprayer(dist, dir)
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


# --- sprayer (the fire-control drone) -------------------------------------------------

## Sprayer [G] (story dungeon 1, the Daystar's fire-control drone): it plods
## after its target and picks one of two telegraphed moves from its file's
## "moves". Foam: it aims, the cone shows on the ground and it flashes red
## (counterable), then sprays burning foam that leaves a burning puddle.
## Stomp: when a member gets under it, a ring shows and it stamps all round
## (counterable). At the Break its file names (the third), its tanks rupture
## (script 1(d)): it takes a share of its HP and has no foam left.
func _sprayer(dist: float, dir: Vector3) -> void:
	var mv: Dictionary = data.get("moves", {})
	var foam: Dictionary = mv.get("foam", {})
	var stomp: Dictionary = mv.get("stomp", {})
	match state:
		"windup":
			velocity = Vector3.ZERO
			var spec: Dictionary = stomp if _move == "stomp" else foam
			var wind := int(spec.get("windup", 40))
			_flash_check(wind)
			if ticks >= wind:
				if _move == "stomp":
					_stomp(stomp)
				else:
					_spray(foam)
				set_state("recover")
		"recover":
			velocity = Vector3.ZERO
			if state_time >= 0.8:
				var cdr: Array = foam.get("cooldown", [1.8, 2.8])
				_cd = randf_range(float(cdr[0]), float(cdr[1]))
				set_state("idle")
		_:
			var stomp_reach := float(stomp.get("reach", 3.0))
			var keep := stomp_reach * 0.7 if _ruptured else float(foam.get("reach", 5.5)) * 0.6
			velocity = dir * move_speed if dist > keep else Vector3.ZERO
			if _cd > 0.0:
				return
			if dist < stomp_reach * 0.9:
				_move = "stomp"
			elif not _ruptured and dist < float(foam.get("reach", 5.5)) + 1.0:
				_move = "foam"
			else:
				return
			_aim = dir
			_start_windup()
			var spec2: Dictionary = stomp if _move == "stomp" else foam
			var secs := float(spec2.get("windup", 40)) / 60.0
			if _move == "stomp":
				battle.telegraph_circle(position, stomp_reach, secs)
			else:
				var reach := float(foam.get("reach", 5.5))
				var width := 2.0 * reach * tan(deg_to_rad(float(foam.get("arc", 70.0)) * 0.5)) * 0.6
				battle.telegraph_line(position, position + _aim * reach, width, secs)


## The foam: a cone along the aim taken at the wind-up, and a puddle that
## burns where it lands.
func _spray(foam: Dictionary) -> void:
	var reach := float(foam.get("reach", 5.5))
	var keep_facing := facing
	facing = _aim
	hit_arc(reach, float(foam.get("arc", 70.0)), float(foam.get("power", 1.2)), 2.0, 0.3, float(foam.get("ward", 30.0)))
	facing = keep_facing
	battle.shake(0.06, 0.12)
	Sfx.play("scrape", 0.5, -4.0)
	for k in 3:
		var p := position + _aim * reach * (0.35 + 0.25 * k)
		var f: MeshInstance3D = EnvBuilder.flame(battle, Vector3(p.x, 0.0, p.z), 1.1, randf())
		get_tree().create_timer(0.5).timeout.connect(f.queue_free)
	_add_puddle(position + _aim * reach * 0.65, float(foam.get("radius", 1.6)), float(foam.get("burn", 4.0)))


func _stomp(stomp: Dictionary) -> void:
	var saved := facing
	hit_arc(float(stomp.get("reach", 3.0)), 360.0, float(stomp.get("power", 1.5)), float(stomp.get("knockback", 4.0)), 0.4, float(stomp.get("ward", 40.0)))
	facing = saved
	battle.shake(0.14, 0.2)
	Sfx.play("slam", 1.3, -6.0)


## A burning puddle of foam: AI allies step out of it (battle.dangers), and
## it scorches whoever stands in it every half second while it lasts.
func _add_puddle(at: Vector3, r: float, secs: float) -> void:
	at.y = 0.0
	battle.telegraph_circle(at, r, secs)
	var fx: Array = []
	for k in 4:
		var a := TAU * k / 4.0 + randf() * 0.5
		fx.append(EnvBuilder.flame(battle, at + Vector3(cos(a), 0, sin(a)) * r * 0.5, 0.75, randf()))
	_puddles.append({"at": at, "r": r, "left": secs, "tick": 0.25, "fx": fx})


func _tick_puddles(delta: float) -> void:
	var burn := float((data.get("moves", {}) as Dictionary).get("foam", {}).get("burn_power", 0.25))
	for i in range(_puddles.size() - 1, -1, -1):
		var pd: Dictionary = _puddles[i]
		pd["left"] = float(pd["left"]) - delta
		pd["tick"] = float(pd["tick"]) - delta
		if float(pd["tick"]) <= 0.0:
			pd["tick"] = 0.5
			if is_alive() and battle.is_running():
				for t in battle.opponents_of(team):
					var off: Vector3 = t.position - (pd["at"] as Vector3)
					off.y = 0.0
					if off.length() <= float(pd["r"]) + float(t.radius) * 0.5:
						t.take_hit(self, burn, 0.0, 0.0, 0.0, false)
		if float(pd["left"]) <= 0.0 or not is_alive():
			for n: Variant in pd["fx"]:
				if is_instance_valid(n):
					(n as Node).queue_free()
			_puddles.remove_at(i)


## Each Break counts; at the one its file names, the tanks rupture.
func _on_sprayer_broken(_who: Node) -> void:
	_breaks += 1
	var mv: Dictionary = data.get("moves", {})
	if _ruptured or _breaks < int(mv.get("rupture_breaks", 3)):
		return
	_ruptured = true
	var dmg := int(max_hp * float(mv.get("rupture_damage", 0.3)))
	hp = maxi(hp - dmg, 1)
	battle.popup_number(self, str(dmg), Color(1.0, 0.6, 0.2))
	battle.add_child(Fx.explosion(position + Vector3(0, 1.4, 0), 2.6))
	battle.announce("TANKS RUPTURED")
	battle.shake(0.25, 0.4)
	Sfx.play("break", 0.6)
	if sprite:
		sprite.set_tint(Color(0.72, 0.68, 0.66))


## True once the tanks have ruptured (tests and the HUD).
func ruptured() -> bool:
	return _ruptured
