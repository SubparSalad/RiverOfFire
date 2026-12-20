extends Node3D
## Real-time battle (combat spec, "Battle flow" and "Core combat").
##
## The encounter plays out in its own arena. The player drives one party member
## (RT + LB / RB or Q / E switches) and the rest act on their own tactics.
## Gifts are cast from the Prayer ring and paid from one shared Prayer meter
## (0-300, three Petitions) that fills only by enduring.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const PartyFighter := preload("res://scripts/battle/party_fighter.gd")
const EnemyFighter := preload("res://scripts/battle/enemy_fighter.gd")
const Fx := preload("res://scripts/visual/fx.gd")
const BossGall := preload("res://scripts/battle/boss_gall.gd")
const BattleHud := preload("res://scripts/ui/battle_hud.gd")
const PrayerRing := preload("res://scripts/ui/prayer_ring.gd")
const PixelFont := preload("res://scripts/ui/pixel_font.gd")

signal battle_finished(result: String)

const ARENA_X := 12.0
const ARENA_Z_MIN := -7.0
const ARENA_Z_MAX := 6.0
const BUFFERED := ["attack", "backstep", "art_1", "art_2"]
## Input buffer: 10 ticks (combat spec, "Basic attack").
const BUFFER_TIME := 10.0 / 60.0
const PRAYER_MAX := 300.0

## Set before adding to the tree to override GameState.current_encounter.
var encounter := ""
## When false the battle only emits battle_finished (tests).
var auto_return := true
## When true every party member is AI-driven (tests, auto-battle).
var all_ai := false

var party: Array = []
var enemies: Array = []
var boss = null
## Player 1's member (camera, HUD main panel, leader). In co-op every
## player's member is in pilots, by player index.
var controlled = null
var pilots: Array = []
var prayer := 0.0
var wisdom_time := 0.0
## 0..1 while the Porter channels "Shut the Gates", -1 when hidden.
var gate_pressure := -1.0
var gate_hits_needed := 7
var phase := "intro"
var hud
var ring
var camera: Camera3D

## Buffered presses per player: player index -> {action: seconds left}.
var _buffers := {}
var _pilot_rings: Array[MeshInstance3D] = []
var _ring_marker: MeshInstance3D
var _target_marker: Label3D
var _shake := 0.0
var _shake_time := 0.0
var _base_time_scale := 1.0
var _hitstop_until := 0
var _slow_until := 0
var _time := 0.0
var _endure_t := 0.0
var _braziers: Array[OmniLight3D] = []
var _exp_earned := 0
## Ground an enemy has telegraphed: AI allies step out of it. Entries are
## {"c": Vector2, "r": float} circles or {"a", "b": Vector2, "w": float} lines,
## each with "until" in battle time.
var dangers: Array = []
## Damage each party member dealt recently (decays), for enemy targeting.
var threat := {}
## Running tallies for balance tuning: damage by source, Stand Firms, skills used.
var stats := {"taken": {}, "dealt": 0, "stand_firm": 0, "skills": {}}
## Money and items the fallen left behind, granted on victory.
var loot := {"money": 0, "items": []}
## How many of the Marked yielded and were spared this fight.
var spared := 0
## Hold Back / L this long to flee a random encounter.
const FLEE_HOLD := 1.0
var _flee_t := 0.0


func _ready() -> void:
	if encounter == "":
		encounter = GameState.current_encounter
	var dynamic := encounter == "random" or encounter.begins_with("u_") or encounter.begins_with("quest_")
	if encounter == "" or (not dynamic and not GameState.ENCOUNTERS.has(encounter)):
		encounter = "drones_a"
	_base_time_scale = Engine.time_scale
	prayer = GameState.prayer
	_build_arena()
	_spawn_party()
	_spawn_enemies()
	hud = BattleHud.new()
	add_child(hud)
	hud.setup(self)
	ring = PrayerRing.new()
	add_child(ring)
	ring.setup(self)
	_build_markers()
	_update_camera(true)
	_intro()


func _exit_tree() -> void:
	Engine.time_scale = _base_time_scale
	Coop.join_open = false
	if Coop.changed.is_connected(_assign_pilots):
		Coop.changed.disconnect(_assign_pilots)
	if get_tree():
		get_tree().paused = false


func _intro() -> void:
	phase = "intro"
	var unique = _unique_enemy()
	if boss:
		hud.announce("TADDEUS GALL  ·  THE PORTER", 2.0)
		hud.bark("Ilka", "Rhys, that's not an angel. Let me get close enough to see through it.")
	elif unique != null:
		hud.announce(unique.display_name.to_upper(), 2.0)
	elif GameState.encounter_opening == "ambush" and encounter == "random":
		hud.announce("AMBUSH!", 1.2)
	elif GameState.encounter_opening == "first_strike" and encounter == "random":
		hud.announce("FIRST STRIKE!", 1.2)
	else:
		hud.announce("BATTLE", 1.0)
	if unique != null:
		# Uniques notice how the player plays (content scope, "Uniques").
		hud.bark(unique.display_name, String(unique.data.get("start", "")))
	await get_tree().create_timer(1.1).timeout
	if phase == "intro":
		phase = "fight"


func is_running() -> bool:
	return phase == "fight"


# --- arena ------------------------------------------------------------------------

func _build_arena() -> void:
	add_child(EnvBuilder.make_environment())
	EnvBuilder.sun(self)
	EnvBuilder.ground(self, Vector2(60, 50), Vector3(0, 0, -4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 22:
		var a := TAU * i / 22.0
		var p := Vector3(cos(a) * 19.0, 0, sin(a) * 13.0 - 2.0)
		if p.z > 8.0:
			p.z += 6.0
		EnvBuilder.rock(self, p, rng.randf_range(2.5, 4.0), rng, false)
	if encounter == "boss_gall":
		EnvBuilder.gates(self, -13.0)
		add_child(EnvBuilder.embers(Vector3(0, 0.5, -6), Vector3(12, 0.5, 5), 120))
	for p: Vector3 in [Vector3(-13, 0, -8), Vector3(13, 0, -8), Vector3(-13, 0, 7), Vector3(13, 0, 7)]:
		_braziers.append(EnvBuilder.brazier(self, p, p.z < 0.0 and Graphics.want("shadows_many")))


func clamp_to_arena(p: Vector3, r: float) -> Vector3:
	p.x = clampf(p.x, -ARENA_X + r, ARENA_X - r)
	p.z = clampf(p.z, ARENA_Z_MIN + r, ARENA_Z_MAX - r)
	p.y = 0.0
	return p


func _spawn_party() -> void:
	var spots := [Vector3(-6, 0, -1.5), Vector3(-7.5, 0, 2.0), Vector3(-8, 0, -4.0), Vector3(-9.5, 0, 0.5)]
	var i := 0
	for id: String in GameState.party_order:
		var f := PartyFighter.new()
		f.battle = self
		f.name = id.capitalize()
		add_child(f)
		f.setup_member(id, GameState.party[id])
		f.position = spots[i]
		f.facing = Vector3.RIGHT
		f.died.connect(_on_died)
		party.append(f)
		i += 1
	var lead = party_member(GameState.leader_id)
	set_controlled(lead if lead else party[0])
	_assign_pilots()
	Coop.changed.connect(_assign_pilots)


func _spawn_enemies() -> void:
	var kinds: Array = GameState.ENCOUNTERS[encounter] if GameState.ENCOUNTERS.has(encounter) else GameState.current_formation
	if kinds.is_empty():
		kinds = ["drone"]
	kinds = kinds.duplicate()
	# "Again" [G]: after the third retry of a boss, a Unique joins the fight.
	if encounter.begins_with("boss_") and int(GameState.flags.get("retries_" + encounter, 0)) >= 3 \
			and not GameState.uniques.has("u_again"):
		kinds.append("u_again")
		GameState.uniques["u_again"] = "met"
		GameState.quest_start("u_again")
	var spots := [Vector3(6, 0, -2), Vector3(7.5, 0, 2.5), Vector3(8, 0, -5), Vector3(4.5, 0, 3.5),
		Vector3(9.5, 0, 0.0), Vector3(5.0, 0, -5.5)]
	for i in kinds.size():
		if kinds[i] == "gall":
			var b := BossGall.new()
			b.battle = self
			b.name = "Gall"
			add_child(b)
			b.setup_boss()
			b.position = Vector3(5, 0, -2.5)
			b.facing = Vector3.LEFT
			b.died.connect(_on_died)
			b.broken.connect(_on_broken_signal)
			boss = b
			enemies.append(b)
		else:
			spawn_enemy(kinds[i], spots[i % spots.size()])
	# Ambush: the enemies act first and the party is caught turning round.
	# First strike: the enemies start reeling.
	if encounter == "random":
		match GameState.encounter_opening:
			"ambush":
				for f in party:
					f.hitstun = 0.9
					f.position.x += 3.0
				for e in enemies:
					e.set("_cd", 0.0)
			"first_strike":
				for e in enemies:
					e.hitstun = 2.5
					if e.sprite:
						e.sprite.flash(Color(1, 1, 1), 0.8, 2.0)


func _unique_enemy():
	for e in enemies:
		if is_instance_valid(e) and e.get("tier") == "unique":
			return e
	return null


## A Marked enemy yielded: it leaves the fight, spared. Mercy raises Resolve.
func on_spared(e) -> void:
	spared += 1
	enemies.erase(e)
	GameState.change_resolve(1)
	# Mercy to a yielding enemy (Matt 5:7) [S] raises Harvest.
	GameState.change_harvest(2)
	GameState.flags["spared_total"] = int(GameState.flags.get("spared_total", 0)) + 1
	popup_number(e, "SPARED", Color(0.75, 0.9, 1.0))
	var t := create_tween()
	t.tween_interval(1.4)
	t.tween_property(e, "scale", Vector3(1, 1, 1) * 0.01, 0.6)
	t.tween_callback(e.queue_free)


func spawn_enemy(kind: String, at: Vector3) -> Node:
	var e := EnemyFighter.new()
	e.battle = self
	add_child(e)
	e.setup_kind(kind)
	e.position = clamp_to_arena(at, 0.5)
	e.facing = Vector3.LEFT
	e.died.connect(_on_died)
	enemies.append(e)
	return e


func party_member(id: String):
	for f in party:
		if f.member_id == id:
			return f
	return null


# --- queries used by fighters -----------------------------------------------------

func opponents_of(team: int) -> Array:
	var src := enemies if team == 0 else party
	var out: Array = []
	for c in src:
		if is_instance_valid(c) and c.is_alive():
			out.append(c)
	return out


func nearest_opponent(who) -> Node:
	var best: Node = null
	var best_d := INF
	for c in opponents_of(who.team):
		var d: float = who.distance_to_node(c)
		if d < best_d:
			best_d = d
			best = c
	return best


func most_hurt_ally():
	var best = null
	var best_ratio := 1.0
	for f in opponents_of(1):
		var r := float(f.hp) / float(f.max_hp)
		if r < best_ratio - 0.001:
			best_ratio = r
			best = f
	return best


func first_disguised_enemy():
	for e in opponents_of(0):
		if "disguised" in e and e.disguised:
			return e
	return null


## Which way to step to get out of telegraphed ground, or ZERO when safe.
func escape_from_danger(p: Vector3, pad: float = 0.6) -> Vector3:
	var q := Vector2(p.x, p.z)
	var push := Vector2.ZERO
	for d: Dictionary in dangers:
		if d.has("c"):
			var off: Vector2 = q - d["c"]
			var depth: float = d["r"] + pad - off.length()
			if depth > 0.0:
				push += (off.normalized() if off.length() > 0.05 else Vector2.RIGHT) * depth
		else:
			var a: Vector2 = d["a"]
			var b: Vector2 = d["b"]
			var t := clampf((q - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
			var off: Vector2 = q - (a + (b - a) * t)
			var depth: float = d["w"] + pad - off.length()
			if depth > 0.0:
				var side := off.normalized() if off.length() > 0.05 else (b - a).orthogonal().normalized()
				push += side * depth
	return Vector3(push.x, 0.0, push.y)


## Enemy targeting: weighs distance, recent damage (threat), wounds, and
## whether the member is kneeling in prayer (an interruptible caster), and
## avoids piling every enemy onto one member.
func pick_target(who, prefer_casters: float = 1.0):
	var best = null
	var best_score := -INF
	for f in opponents_of(who.team):
		var score: float = -who.distance_to_node(f) * 0.6
		score += minf(threat.get(f, 0.0) / 60.0, 4.0)
		score += (1.0 - float(f.hp) / f.max_hp) * 2.5
		if f.state == "pray":
			score += 4.0 * prefer_casters
		var crowd := 0
		for e in opponents_of(f.team):
			if e != who and "target" in e and e.target == f:
				crowd += 1
		score -= crowd * 1.5
		if f == who.get("target"):
			score += 1.0  # some stickiness, so enemies don't dither
		if score > best_score:
			best_score = score
			best = f
	return best


## The enemy nearest to a given party member (for the Protect Leader tactic).
func enemy_nearest_to(f):
	var best = null
	var best_d := INF
	for e in opponents_of(0):
		var d: float = e.distance_to_node(f)
		if d < best_d:
			best_d = d
			best = e
	return best


## An AI ally eats from the pack: the smallest item that covers the wound.
## Shared 6 s cooldown so the party doesn't burn the whole bag at once.
var _item_cd := 0.0

func ai_use_item(user, ally) -> bool:
	if _item_cd > _time or ally == null or not ally.is_alive():
		return false
	var missing: int = ally.max_hp - ally.hp
	var pick := ""
	for id: String in ["bread", "balm"]:
		if GameState.item_count(id) > 0:
			pick = id
			if int(GameState.ITEMS[id]["hp"]) >= missing * 0.6:
				break
	if pick == "":
		return false
	GameState.add_item(pick, -1)
	_item_cd = _time + 6.0
	ally.heal(int(GameState.ITEMS[pick]["hp"]))
	show_skill_name(user, GameState.ITEMS[pick]["name"])
	Sfx.play("gift", 1.3)
	return true


func party_hp_ratio() -> float:
	var hp_sum := 0
	var max_sum := 0
	for f in party:
		hp_sum += f.hp
		max_sum += f.max_hp
	return float(hp_sum) / maxf(1.0, float(max_sum))


func incoming_multiplier(victim) -> float:
	# A standing Leader makes its allies hit harder (content scope, "Leader").
	var k := 1.0
	if victim.team == 0:
		for e in enemies:
			if is_instance_valid(e) and e.has_method("leader_aura"):
				k = maxf(k, e.leader_aura())
	return k


# --- Prayer ---------------------------------------------------------------------------

## Adds Prayer. Gains are scaled by Resolve (x0.75 at 0, x1.25 at 100);
## spending and refunds pass raw = true.
func add_prayer(amount: float, raw: bool = false) -> void:
	var before := prayer
	if amount > 0.0 and not raw:
		amount *= (0.75 + GameState.resolve / 200.0) * (1.0 + GameState.party_effect("prayer_gain"))
	prayer = clampf(prayer + amount, 0.0, PRAYER_MAX)
	if amount > 0.0 and int(prayer / 100.0) > int(before / 100.0):
		Sfx.play("bell")
		if hud:
			hud.petition_filled(int(prayer / 100.0))


func petitions() -> int:
	return int(prayer / 100.0)


func on_damage(attacker, victim, dmg: int, crit: bool = false) -> void:
	# Style guide: Bone 5 for hits, Ember 5 for criticals; Blood 5 when the
	# party is hurt.
	var color: Color = PixelFont.HIT
	var txt := str(dmg)
	if victim.team == 0:
		color = PixelFont.HURT
		# +1 Prayer per 2% of max HP lost (combat spec, "The Prayer meter").
		add_prayer(dmg * 50.0 / victim.max_hp)
	elif crit:
		color = PixelFont.CRIT
		txt += "!"
	if victim.team == 1 and victim.damage_taken_mult < 0.5:
		txt += "  absorbed"
		color = PixelFont.HIT
	popup_number(victim, txt, color)
	if attacker != null and is_instance_valid(attacker) and attacker.team == 0:
		threat[attacker] = threat.get(attacker, 0.0) + dmg
		stats["dealt"] += dmg
	if victim.team == 0:
		var src: String = attacker.display_name if attacker != null and is_instance_valid(attacker) else "?"
		if attacker != null and is_instance_valid(attacker) and "state" in attacker:
			src += ":" + String(attacker.state)
		stats["taken"][src] = stats["taken"].get(src, 0) + dmg
	if attacker != null and is_instance_valid(attacker) and attacker.team == 1:
		Sfx.play("hit", 0.7, -4.0)


func on_break(who) -> void:
	Sfx.play("break")
	popup_number(who, "BREAK", Color(1.0, 0.82, 0.48))
	if who.team == 1:
		add_prayer(10.0)
		hitstop(8)
		Engine.time_scale = _base_time_scale * 0.3
		_slow_until = Time.get_ticks_msec() + 250
	elif who == controlled:
		bark(who.display_name, "My guard's broken!")


func _on_broken_signal(_who) -> void:
	pass


func on_stand_firm(who) -> void:
	stats["stand_firm"] += 1
	add_child(Fx.stand_ring(who.position))
	add_prayer(8.0)
	hitstop(12)
	Sfx.play("ring")
	popup_number(who, "STAND FIRM", Color(1.0, 0.82, 0.48))


## An enemy's counterable attack is about to land: the 12-tick red flash.
func red_flash(attacker, target) -> void:
	if attacker.sprite:
		attacker.sprite.flash(Color(1.0, 0.1, 0.05), 1.0, 4.5)
	Sfx.play("scrape", 1.0, -6.0)
	for f in opponents_of(1):
		if f == target or target == null:
			f.on_threat(attacker)


## An unblockable attack: purple flash, cannot be met with Stand Firm.
func purple_flash(attacker) -> void:
	if attacker.sprite:
		attacker.sprite.flash(Color(0.55, 0.25, 0.85), 1.0, 3.0)
	Sfx.play("scrape", 0.6, -3.0)


func on_king_exposed() -> void:
	pass


func on_king_veiled() -> void:
	pass


func on_boss_phase(p: int) -> void:
	announce("PHASE %d" % p if p > 1 else "")


# --- input --------------------------------------------------------------------------

## Player 1's buffered press (kept for callers from before co-op).
func consume(action: String) -> bool:
	return _consume_player(0, action)


## A buffered press for the member who, if a player drives them.
func consume_for(who, action: String) -> bool:
	if all_ai or who == null or not who.controlled:
		return false
	return _consume_player(int(who.pilot), action)


func _consume_player(player: int, action: String) -> bool:
	var buf: Dictionary = _buffers.get(player, {})
	if buf.get(action, 0.0) > 0.0:
		buf.erase(action)
		return true
	return false


## The stick (or keys) of the player driving who; zero for the AI.
func move_vector_for(who) -> Vector2:
	if all_ai or who == null or not who.controlled:
		return Vector2.ZERO
	var inp = Coop.input(int(who.pilot))
	return inp.vector() if inp else Vector2.ZERO


func pilot_of(player: int):
	return pilots[player] if player >= 0 and player < pilots.size() else null


## Player 1 takes f (the classic single-player switch).
func set_controlled(f) -> void:
	set_pilot(0, f)


## Gives member f to a player. A member another player drives is not taken
## from them: the two swap.
func set_pilot(player: int, f) -> void:
	while pilots.size() <= player:
		pilots.append(null)
	var old = pilots[player]
	if f != null:
		var other := pilots.find(f)
		if other >= 0 and other != player:
			pilots[other] = old
	pilots[player] = f
	for p in party:
		p.controlled = false
		p.pilot = -1
	if all_ai:
		controlled = pilots[0]
		return
	for i in pilots.size():
		var m = pilots[i]
		if m != null and is_instance_valid(m):
			m.controlled = true
			m.pilot = i
	controlled = pilots[0]
	if controlled:
		GameState.leader_id = controlled.member_id


## Matches pilots to Coop's players: player 1 keeps their member, the others
## take the member they picked in the lobby if it is free, else the next
## living one in party order. Players beyond the living members wait.
func _assign_pilots() -> void:
	var n: int = Coop.count()
	var want: Array = pilots.slice(0, n)
	while want.size() < n:
		want.append(null)
	for i in n:
		var cur = want[i]
		if cur != null and (not is_instance_valid(cur) or not cur.is_alive()):
			want[i] = null
	for i in n:
		if want[i] != null:
			continue
		var pick = null
		var pref: String = Coop.players[i]["member"]
		var m = party_member(pref) if pref != "" else null
		if m != null and m.is_alive() and not want.has(m):
			pick = m
		if pick == null:
			for f in party:
				if f.is_alive() and not want.has(f):
					pick = f
					break
		want[i] = pick
	pilots = want
	for k: int in _buffers.keys():
		if k >= n:
			_buffers.erase(k)
	set_pilot(0, pilots[0] if n > 0 else null)


## Cycles a player through the living members nobody else drives.
func switch_member(step: int, player: int = 0) -> void:
	var cur = pilot_of(player)
	var free: Array = []
	for f in opponents_of(1):
		if f == cur or not pilots.has(f):
			free.append(f)
	if free.size() < 2:
		return
	var idx := free.find(cur)
	set_pilot(player, free[(idx + step + free.size()) % free.size()])
	_buffers.erase(player)


func cycle_target(step: int, player: int = 0) -> void:
	var who = pilot_of(player)
	if who == null or not is_instance_valid(who):
		return
	var foes := opponents_of(0)
	if foes.is_empty():
		return
	foes.sort_custom(func(a, b) -> bool: return a.position.x < b.position.x)
	var idx := foes.find(who.target)
	who.target = foes[(idx + step + foes.size()) % foes.size()]


func _read_input() -> void:
	var blocked: bool = ring.is_open() or all_ai or phase != "fight"
	var flee_held := false
	for i in Coop.count():
		var inp = Coop.input(i)
		var presses: Array[String] = inp.take_presses()
		if blocked:
			continue
		var buf: Dictionary = _buffers.get(i, {})
		_buffers[i] = buf
		var mod: bool = inp.pressed("switch_mod")
		var who = pilot_of(i)
		for a: String in presses:
			if a in BUFFERED:
				if mod and (a == "art_1" or a == "art_2"):
					switch_member(-1 if a == "art_1" else 1, i)
					continue
				buf[a] = BUFFER_TIME
			match a:
				"switch_prev":
					switch_member(-1, i)
				"switch_next":
					switch_member(1, i)
				"target_next":
					cycle_target(1, i)
				"target_prev":
					cycle_target(-1, i)
				"target_nearest":
					if who != null and is_instance_valid(who):
						who.target = nearest_opponent(who)
				"prayer_ring":
					# One ring for the whole party: any player may open it.
					if not ring.is_open():
						ring.open()
		if inp.pressed("flee"):
			flee_held = true
	if blocked:
		_buffers.clear()
		_flee_t = 0.0
		return
	# Flee: hold Back (pad) or L. Only from ordinary random encounters.
	if can_flee() and flee_held:
		_flee_t += get_process_delta_time() / maxf(Engine.time_scale, 0.001)
		if hud:
			hud.bark("", "Fleeing...  %d%%" % int(100.0 * minf(_flee_t / FLEE_HOLD, 1.0)))
		if _flee_t >= FLEE_HOLD:
			flee()
	else:
		_flee_t = 0.0


func can_flee() -> bool:
	return encounter == "random" and phase == "fight"


## Runs from a random encounter; the party drops a little money as it goes.
func flee() -> void:
	if not can_flee():
		return
	phase = "fled"
	Engine.time_scale = _base_time_scale
	for f in party:
		GameState.party[f.member_id]["hp"] = maxi(f.hp, 1)
		GameState.party[f.member_id]["vigor"] = int(f.vigor)
	GameState.prayer = prayer
	hud.announce("ESCAPED", 1.0)
	battle_finished.emit("fled")
	if auto_return:
		await get_tree().create_timer(0.8).timeout
		GameState.flee_battle()


# --- loop ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var real_delta := delta / maxf(Engine.time_scale, 0.001)
	for buf: Dictionary in _buffers.values():
		for a: String in buf.keys():
			buf[a] -= real_delta
			if buf[a] <= 0.0:
				buf.erase(a)
	Coop.join_open = phase == "fight" and not all_ai
	_read_input()
	if pilots.size() != Coop.count():
		_assign_pilots()
	else:
		for p in pilots:
			if p == null or not is_instance_valid(p) or not p.is_alive():
				_assign_pilots()
				break
	if wisdom_time > 0.0:
		wisdom_time -= delta
	# Threat halves about every 4 seconds; spent dangers drop off.
	var fade := pow(0.5, delta / 4.0)
	for k in threat.keys():
		threat[k] = threat[k] * fade
	for i in range(dangers.size() - 1, -1, -1):
		if dangers[i]["until"] < _time:
			dangers.remove_at(i)
	if phase == "fight":
		_endure_t += delta
		if _endure_t >= 5.0:
			_endure_t = 0.0
			if opponents_of(1).size() == party.size():
				add_prayer(10.0)
	var now := Time.get_ticks_msec()
	if _hitstop_until > 0 and now >= _hitstop_until:
		_hitstop_until = 0
		if _slow_until == 0 and not ring.is_slowing():
			Engine.time_scale = _base_time_scale
	if _slow_until > 0 and now >= _slow_until and _hitstop_until == 0:
		_slow_until = 0
		if not ring.is_slowing():
			Engine.time_scale = _base_time_scale
	for i in _braziers.size():
		_braziers[i].light_energy = 3.0 + sin(_time * 9.0 + i * 1.7) * 0.25
	_update_markers()
	_update_camera(false)
	_check_end()


func base_time_scale() -> float:
	return _base_time_scale


## Camera: fixed three-quarter view about 50 degrees down, never rotating,
## framing the controlled member slightly below centre.
func _update_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 36.0
		camera.attributes = EnvBuilder.make_camera_attributes()
		add_child(camera)
	var focus := Vector3(0, 1.0, -1.0)
	# Co-op: frame every player's member, pulling back as they spread.
	var sum := Vector3.ZERO
	var n := 0
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for p in pilots:
		if p != null and is_instance_valid(p) and p.is_alive():
			sum += p.position
			n += 1
			lo = Vector3(minf(lo.x, p.position.x), 0, minf(lo.z, p.position.z))
			hi = Vector3(maxf(hi.x, p.position.x), 0, maxf(hi.z, p.position.z))
	var zoom := 1.0
	if n > 0:
		focus = focus.lerp(sum / n + Vector3(0, 1.0, 0), 0.45)
		if n > 1:
			var spread: float = maxf(hi.x - lo.x, (hi.z - lo.z) * 1.4)
			zoom = 1.0 + clampf((spread - 8.0) / 14.0, 0.0, 1.0) * 0.35
	var want := focus + Vector3(0, 15.0, 12.5) * zoom
	camera.position = want if snap else camera.position.lerp(want, 0.06)
	camera.look_at(camera.position + (focus - want).normalized(), Vector3.UP)
	if _shake > 0.0:
		_shake_time -= get_process_delta_time()
		if _shake_time <= 0.0:
			_shake = 0.0
		camera.h_offset = randf_range(-_shake, _shake)
		camera.v_offset = randf_range(-_shake, _shake)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _build_markers() -> void:
	_ring_marker = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.68
	_ring_marker.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.87, 0.75, 0.48)
	_ring_marker.material_override = m
	_ring_marker.scale = Vector3(1, 0.1, 1)
	add_child(_ring_marker)
	_target_marker = Label3D.new()
	_target_marker.text = "▼"
	_target_marker.font_size = 64
	_target_marker.outline_size = 12
	_target_marker.modulate = Color(0.77, 0.29, 0.18)
	_target_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_target_marker.no_depth_test = true
	_target_marker.pixel_size = 0.008
	add_child(_target_marker)


func _update_markers() -> void:
	var c = controlled
	_ring_marker.visible = c != null and is_instance_valid(c) and c.is_alive() and not all_ai
	if _ring_marker.visible:
		_ring_marker.position = c.position + Vector3(0, 0.05, 0)
	# Co-op: a ring in each other player's colour under their member.
	while _pilot_rings.size() < pilots.size():
		var r := MeshInstance3D.new()
		r.mesh = _ring_marker.mesh
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Coop.color(_pilot_rings.size())
		r.material_override = m
		r.scale = _ring_marker.scale
		r.name = "PilotRing%d" % (_pilot_rings.size() + 1)
		add_child(r)
		_pilot_rings.append(r)
	for i in _pilot_rings.size():
		var p = pilots[i] if i < pilots.size() else null
		var ring_i := _pilot_rings[i]
		ring_i.visible = i > 0 and p != null and is_instance_valid(p) and p.is_alive() and not all_ai
		if ring_i.visible:
			ring_i.position = p.position + Vector3(0, 0.05, 0)
	var t = c.target if c != null and is_instance_valid(c) else null
	_target_marker.visible = t != null and is_instance_valid(t) and t.is_alive()
	if _target_marker.visible:
		var h: float = t.sprite.height if t.sprite else 2.0
		_target_marker.position = t.position + Vector3(0, h + 0.9 + sin(_time * 6.0) * 0.08, 0)


# --- feedback -------------------------------------------------------------------------

## Damage and heal numbers, Break, Stand Firm and the like rise over who in
## the chunky pixel font (style guide, "Damage numbers"), the colour snapped
## to the master palette.
func popup_number(who: Node3D, text: String, color: Color) -> void:
	var l: Label3D = PixelFont.label_3d(text, PixelFont.POPUP_SCALE, color)
	l.add_to_group("damage_number")
	var h := 2.2
	if who.get("sprite") and who.sprite:
		h = who.sprite.height * 0.8
	l.position = who.position + Vector3(randf_range(-0.3, 0.3), h + 0.2, 0)
	add_child(l)
	var t := create_tween().set_parallel(true)
	t.tween_property(l, "position:y", l.position.y + 1.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.45)
	t.tween_property(l, "outline_modulate:a", 0.0, 0.4).set_delay(0.45)
	t.chain().tween_callback(l.queue_free)


func bark(speaker: String, text: String) -> void:
	if hud:
		hud.bark(speaker, text)


func announce(text: String) -> void:
	if hud and text != "":
		hud.announce(text, 1.4)


func show_skill_name(who, skill: String) -> void:
	var key := "%s:%s" % [who.display_name, skill]
	stats["skills"][key] = stats["skills"].get(key, 0) + 1
	if hud:
		hud.skill_name(who.display_name, skill)
	if who.team == 0 and who.get("member_id") == "rhys":
		add_child(Fx.tech_burst(who.position))


## Ilka's passive gift of prophecy: she warns the party before the big move.
func prophecy(text: String) -> void:
	var ilka = party_member("ilka")
	if ilka and ilka.is_alive():
		bark("Ilka  (prophecy)", text)


## Gifts are quiet and warm: a column of gold dust over the kneeling member.
func gift_dust(who: Node3D) -> void:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 1.2
	p.one_shot = true
	p.explosiveness = 0.2
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_radius = 0.7
	pm.emission_ring_inner_radius = 0.2
	pm.emission_ring_height = 0.1
	pm.emission_ring_axis = Vector3.UP
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3.ZERO
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.82, 0.48, 1.0))
	fade.set_color(1, Color(0.87, 0.75, 0.48, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	q.material = EnvBuilder.material("ember")
	p.draw_pass_1 = q
	p.position = Vector3(0, 0.1, 0)
	who.add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func flash_screen(color: Color, time: float) -> void:
	if hud:
		hud.flash(color, time)


func shake(amount: float, time: float) -> void:
	_shake = maxf(_shake, amount)
	_shake_time = maxf(_shake_time, time)


## Hit-stop in frames (combat spec: basic 3, Art 5, Break 8, Stand Firm 12).
func hitstop(frames: int) -> void:
	if ring.is_open():
		return
	Engine.time_scale = _base_time_scale * 0.05
	_hitstop_until = Time.get_ticks_msec() + int(frames * 1000.0 / 60.0)


func telegraph_circle(at: Vector3, r: float, time: float) -> void:
	dangers.append({"c": Vector2(at.x, at.z), "r": r, "until": _time + time + 0.35})
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	cyl.radial_segments = 32
	mi.mesh = cyl
	_telegraph(mi, Vector3(at.x, 0.04, at.z), time)


func telegraph_line(from: Vector3, to: Vector3, width: float, time: float) -> void:
	dangers.append({"a": Vector2(from.x, from.z), "b": Vector2(to.x, to.z), "w": width * 0.5 + 0.4,
		"until": _time + time + 0.35})
	var d := to - from
	d.y = 0.0
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.02, d.length())
	mi.mesh = bm
	mi.rotation.y = atan2(d.x, d.z)
	var mid := from + d * 0.5
	_telegraph(mi, Vector3(mid.x, 0.04, mid.z), time)


func _telegraph(mi: MeshInstance3D, at: Vector3, time: float) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.77, 0.29, 0.18, 0.2)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	var t := create_tween()
	t.tween_property(m, "albedo_color:a", 0.55, time)
	t.tween_callback(mi.queue_free)


# --- end of battle --------------------------------------------------------------------

func _on_died(who) -> void:
	if who.team == 1:
		_exp_earned += int(who.exp_value)
		if who.has_method("roll_loot"):
			var l: Dictionary = who.roll_loot()
			loot["money"] += int(l["money"])
			loot["items"].append_array(l["items"])
			if who.get("tier") == "unique":
				hud.bark(who.display_name, String(who.data.get("end", "")))
	if who.team == 1 and who != boss:
		get_tree().create_timer(0.7).timeout.connect(func() -> void:
			if is_instance_valid(who):
				who.queue_free())


func _check_end() -> void:
	if phase != "fight":
		return
	if opponents_of(0).is_empty():
		_end("victory")
	elif opponents_of(1).is_empty():
		_end("defeat")


func _end(result: String) -> void:
	phase = result
	ring.close()
	_hitstop_until = 0
	_slow_until = 0
	Engine.time_scale = _base_time_scale
	gate_pressure = -1.0
	for f in party:
		GameState.party[f.member_id]["hp"] = maxi(f.hp, 1)
		GameState.party[f.member_id]["vigor"] = int(f.vigor)
	GameState.prayer = prayer
	if result == "victory":
		var total := _exp_earned
		var ups := GameState.award_exp(total)
		var lines: Array[String] = ["EXP  +%d" % total]
		if loot["money"] > 0:
			GameState.denarii += int(loot["money"])
			lines.append("Denarii  +%d" % loot["money"])
		var got := {}
		for it: String in loot["items"]:
			GameState.add_item(it, 1)
			got[it] = int(got.get(it, 0)) + 1
		for it: String in got:
			lines.append("%s  x%d" % [GameState.item_name(it), got[it]])
		if spared > 0:
			lines.append("Spared  %d   (Resolve +%d)" % [spared, spared])
		for n in ups:
			lines.append("%s reached a new level!" % n)
		hud.show_result("VICTORY", lines)
		await get_tree().create_timer(2.6).timeout
		battle_finished.emit(result)
		if auto_return:
			GameState.finish_battle(result)
		return
	var choice: String = await hud.show_defeat_menu()
	battle_finished.emit(result)
	if not auto_return:
		return
	if choice == "retry":
		GameState.retry_battle()
	else:
		GameState.finish_battle(result)
