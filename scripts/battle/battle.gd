extends Node3D
## Real-time battle, in the style of the inspiration: the encounter plays out
## in its own arena, the player drives one party member (Tab switches) and the
## rest act on their own. Gifts draw on the shared Prayer meter, which fills
## as the party endures hits and lands blows.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const PartyFighter := preload("res://scripts/battle/party_fighter.gd")
const EnemyFighter := preload("res://scripts/battle/enemy_fighter.gd")
const BossGall := preload("res://scripts/battle/boss_gall.gd")
const BattleHud := preload("res://scripts/ui/battle_hud.gd")

signal battle_finished(result: String)

const ARENA_X := 12.0
const ARENA_Z_MIN := -7.0
const ARENA_Z_MAX := 6.0
const BUFFERED := ["attack", "gift_1", "gift_2", "dodge"]

## Set before adding to the tree to override GameState.current_encounter.
var encounter := ""
## When false the battle only emits battle_finished (tests).
var auto_return := true
## When true every party member is AI-driven (tests, auto-battle).
var all_ai := false

var party: Array = []
var enemies: Array = []
var boss = null
var controlled = null
var prayer := 0.0
var party_shield := 0.0
## 0..1 while the Porter channels "Shut the Gates", -1 when hidden.
var gate_pressure := -1.0
var gate_hits_needed := 7
var phase := "intro"
var hud
var camera: Camera3D

var _buffer := {}
var _shield_fx: Array[Node3D] = []
var _ring: MeshInstance3D
var _target_marker: Label3D
var _shake := 0.0
var _shake_time := 0.0
var _base_time_scale := 1.0
var _hitstop_until := 0
var _time := 0.0
var _braziers: Array[OmniLight3D] = []
var _exp_earned := 0


func _ready() -> void:
	if encounter == "":
		encounter = GameState.current_encounter
	if encounter == "" or not GameState.ENCOUNTERS.has(encounter):
		encounter = "drones_a"
	_base_time_scale = Engine.time_scale
	prayer = GameState.prayer
	_build_arena()
	_spawn_party()
	_spawn_enemies()
	hud = BattleHud.new()
	add_child(hud)
	hud.setup(self)
	_build_markers()
	_update_camera(true)
	_intro()


func _intro() -> void:
	phase = "intro"
	if boss:
		hud.announce("TADDEUS GALL  ·  THE PORTER", 2.0)
		hud.bark("Ilka", "Rhys, that's not an angel. Let me get close enough to see through it.")
	else:
		hud.announce("BATTLE", 1.0)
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
	var is_boss := encounter == "boss_gall"
	if is_boss:
		EnvBuilder.gates(self, -13.0)
		add_child(EnvBuilder.embers(Vector3(0, 0.5, -6), Vector3(12, 0.5, 5), 120))
	for p: Vector3 in [Vector3(-13, 0, -8), Vector3(13, 0, -8), Vector3(-13, 0, 7), Vector3(13, 0, 7)]:
		_braziers.append(EnvBuilder.brazier(self, p, p.z < 0.0))


func clamp_to_arena(p: Vector3, r: float) -> Vector3:
	p.x = clampf(p.x, -ARENA_X + r, ARENA_X - r)
	p.z = clampf(p.z, ARENA_Z_MIN + r, ARENA_Z_MAX - r)
	p.y = 0.0
	return p


func _spawn_party() -> void:
	var spots := [Vector3(-6, 0, -1.5), Vector3(-7.5, 0, 2.0), Vector3(-8, 0, -4.0)]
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
	var lead = _party_by_id(GameState.leader_id)
	set_controlled(lead if lead else party[0])


func _spawn_enemies() -> void:
	var kinds: Array = GameState.ENCOUNTERS[encounter]
	var spots := [Vector3(6, 0, -2), Vector3(7.5, 0, 2.5), Vector3(8, 0, -5), Vector3(4.5, 0, 3.5)]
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
			boss = b
			enemies.append(b)
		else:
			spawn_enemy(kinds[i], spots[i % spots.size()])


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


func _party_by_id(id: String):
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


func boss_channeling() -> bool:
	return boss != null and boss.is_alive() and (boss.state == "channel" or boss.state == "warn")


func party_hp_ratio() -> float:
	var hp_sum := 0
	var max_sum := 0
	for f in party:
		hp_sum += f.hp
		max_sum += f.max_hp
	return float(hp_sum) / maxf(1.0, float(max_sum))


func incoming_multiplier(victim) -> float:
	if victim.team == 0 and party_shield > 0.0:
		return 0.5
	return 1.0


func add_prayer(amount: float) -> void:
	prayer = clampf(prayer + amount, 0.0, 100.0)


func on_damage(attacker, victim, dmg: int) -> void:
	var color := Color(1.0, 0.95, 0.8) if victim.team == 1 else Color(1.0, 0.45, 0.4)
	var txt := str(dmg)
	if victim.team == 1 and victim.damage_taken_mult < 0.5:
		txt += "  absorbed"
		color = Color(1.0, 0.85, 0.45)
	popup_number(victim, txt, color)
	if victim.team == 0:
		# Enduring together fills the Prayer meter (James 5:16).
		add_prayer(dmg * 0.18)
	elif attacker.team == 0:
		add_prayer(0.6)


# --- input --------------------------------------------------------------------------

func consume(action: String) -> bool:
	if _buffer.get(action, 0.0) > 0.0:
		_buffer.erase(action)
		return true
	return false


func set_controlled(f) -> void:
	for p in party:
		p.controlled = false
	controlled = f
	if f and not all_ai:
		f.controlled = true
		GameState.leader_id = f.member_id


func _switch_member() -> void:
	var alive := opponents_of(1)
	if alive.size() < 2:
		return
	var idx := alive.find(controlled)
	set_controlled(alive[(idx + 1) % alive.size()])
	hud.bark(controlled.display_name, "I've got this.")


# --- loop ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	for a: String in BUFFERED:
		if Input.is_action_just_pressed(a):
			_buffer[a] = 0.3
	for a: String in _buffer.keys():
		_buffer[a] -= delta
		if _buffer[a] <= 0.0:
			_buffer.erase(a)
	if Input.is_action_just_pressed("switch_member") and phase == "fight":
		_switch_member()
	if controlled == null or not controlled.is_alive():
		var alive := opponents_of(1)
		if not alive.is_empty():
			set_controlled(alive[0])
	if party_shield > 0.0:
		party_shield -= delta
		if party_shield <= 0.0:
			_clear_shield()
	if _hitstop_until > 0 and Time.get_ticks_msec() >= _hitstop_until:
		_hitstop_until = 0
		Engine.time_scale = _base_time_scale
	for i in _braziers.size():
		_braziers[i].light_energy = 2.4 + sin(_time * 9.0 + i * 1.7) * 0.25
	_update_markers()
	_update_camera(false)
	_check_end()


func _update_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 40.0
		camera.attributes = EnvBuilder.make_camera_attributes()
		add_child(camera)
	var focus := Vector3(0, 1.2, -1.0)
	if controlled and is_instance_valid(controlled):
		focus = focus.lerp(controlled.position + Vector3(0, 1.2, 0), 0.45)
	var want := focus + Vector3(0, 8.0, 13.5)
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
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.68
	_ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.8, 0.35)
	_ring.material_override = m
	_ring.scale = Vector3(1, 0.1, 1)
	add_child(_ring)
	_target_marker = Label3D.new()
	_target_marker.text = "▼"
	_target_marker.font_size = 64
	_target_marker.outline_size = 12
	_target_marker.modulate = Color(1.0, 0.35, 0.3)
	_target_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_target_marker.no_depth_test = true
	_target_marker.pixel_size = 0.008
	add_child(_target_marker)


func _update_markers() -> void:
	var c = controlled
	_ring.visible = c != null and is_instance_valid(c) and c.is_alive() and not all_ai
	if _ring.visible:
		_ring.position = c.position + Vector3(0, 0.05, 0)
	var t = c.target if c != null and is_instance_valid(c) else null
	_target_marker.visible = t != null and is_instance_valid(t) and t.is_alive()
	if _target_marker.visible:
		var h: float = t.sprite.height if t.sprite else 2.0
		_target_marker.position = t.position + Vector3(0, h + 0.4 + sin(_time * 6.0) * 0.08, 0)


# --- feedback -------------------------------------------------------------------------

func popup_number(who: Node3D, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 56
	l.outline_size = 14
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.008
	var h := 2.2
	if who.get("sprite") and who.sprite:
		h = who.sprite.height
	l.position = who.position + Vector3(randf_range(-0.3, 0.3), h + 0.2, 0)
	add_child(l)
	var t := create_tween().set_parallel(true)
	t.tween_property(l, "position:y", l.position.y + 1.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.45)
	t.chain().tween_callback(l.queue_free)


func bark(speaker: String, text: String) -> void:
	if hud:
		hud.bark(speaker, text)


func announce(text: String) -> void:
	if hud:
		hud.announce(text, 1.4)


func show_skill_name(who, skill: String) -> void:
	if hud:
		hud.skill_name(who.display_name, skill)


## Ilka's gift of prophecy: she warns the party before the Porter's big move.
func prophecy(text: String) -> void:
	var ilka = _party_by_id("ilka")
	if ilka and ilka.is_alive():
		bark("Ilka  (prophecy)", text)


func flash_screen(color: Color, time: float) -> void:
	if hud:
		hud.flash(color, time)


func shake(amount: float, time: float) -> void:
	_shake = maxf(_shake, amount)
	_shake_time = maxf(_shake_time, time)


func hitstop(time: float) -> void:
	Engine.time_scale = _base_time_scale * 0.05
	_hitstop_until = Time.get_ticks_msec() + int(time * 1000.0)


func raise_shield(time: float) -> void:
	_clear_shield()
	party_shield = time
	for f in opponents_of(1):
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.2
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.0, 0.8, 0.35, 0.22)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0, 1.1, 0)
		f.add_child(mi)
		_shield_fx.append(mi)
	bark("Rhys", "Behind me! Hold the line!")


func _clear_shield() -> void:
	for n in _shield_fx:
		if is_instance_valid(n):
			n.queue_free()
	_shield_fx.clear()


func telegraph_circle(at: Vector3, r: float, time: float) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	cyl.radial_segments = 32
	mi.mesh = cyl
	_telegraph(mi, Vector3(at.x, 0.04, at.z), time)


func telegraph_line(from: Vector3, to: Vector3, width: float, time: float) -> void:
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
	m.albedo_color = Color(1.0, 0.12, 0.08, 0.2)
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
	_hitstop_until = 0
	Engine.time_scale = _base_time_scale
	gate_pressure = -1.0
	for f in party:
		GameState.party[f.member_id]["hp"] = maxi(f.hp, 1)
	GameState.prayer = prayer
	if result == "victory":
		var total := _exp_earned
		var ups := GameState.award_exp(total)
		var lines: Array[String] = ["EXP  +%d" % total]
		for n in ups:
			lines.append("%s reached a new level!" % n)
		hud.show_result("VICTORY", lines)
	else:
		hud.show_result("THE PARTY HAS FALLEN", ["You wake at the waystone.  Resolve -10."])
	await get_tree().create_timer(2.6).timeout
	battle_finished.emit(result)
	if auto_return:
		GameState.finish_battle(result)
