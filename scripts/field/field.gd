extends Node3D
## Field: the approach to the Gates of Hades, under the Dry River.
##
## Walk down a lit cavern with the party in a line, meet visible enemy groups,
## pray at a waystone, open a Concord bulkhead with a Resolve check (it opens
## when the party stands firm, never by force), and face Taddeus Gall at the
## gates.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const FieldEnemy := preload("res://scripts/field/field_enemy.gd")
const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const SeraphVeil := preload("res://scripts/visual/seraph_veil.gd")

const GATES_Z := -50.0
const DOOR_Z := -22.0
const BOSS_TRIGGER_Z := -36.0

const FIELD_GROUPS := [
	{"encounter": "drones_a", "kind": "drone", "pos": Vector3(5, 0, 18)},
	{"encounter": "spirits_a", "kind": "spirit", "pos": Vector3(-5, 0, 4)},
	{"encounter": "mixed_a", "kind": "drone", "pos": Vector3(3, 0, -10)},
]

var leader: FieldWalker
var followers: Array[FieldWalker] = []
var enemies: Array[FieldEnemy] = []
var camera: Camera3D
var door: Node3D
var warning_lights: Node3D
var braziers: Array[OmniLight3D] = []

var _hud: CanvasLayer
var _status: Label
var _prompt: Label
var _busy := false
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	_build_world()
	_spawn_party()
	_spawn_enemies()
	_build_hud()
	_place_camera(true)
	if GameState.boss_defeated and not GameState.flags.get("epilogue", false):
		_epilogue.call_deferred()
	elif not GameState.flags.get("intro", false):
		_intro.call_deferred()


# --- world --------------------------------------------------------------------

func _build_world() -> void:
	add_child(EnvBuilder.make_environment())
	EnvBuilder.sun(self)
	EnvBuilder.ground(self, Vector2(44, 124), Vector3(0, 0, -4))

	# Cavern walls: boulders down both sides and behind the start.
	var z := 48.0
	while z > GATES_Z - 2.0:
		for side: int in [-1, 1]:
			EnvBuilder.rock(self, Vector3(side * _rng.randf_range(13.0, 15.5), 0, z), _rng.randf_range(2.2, 3.6), _rng)
			if _rng.randf() < 0.5:
				EnvBuilder.rock(self, Vector3(side * _rng.randf_range(17.0, 20.0), 2.0, z), _rng.randf_range(3.0, 5.0), _rng, false)
		z -= _rng.randf_range(2.6, 3.6)
	for x in range(-12, 13, 4):
		EnvBuilder.rock(self, Vector3(x, 0, 50.0 + _rng.randf_range(0, 2)), _rng.randf_range(2.5, 3.5), _rng)
	# A few boulders in the path for composition.
	for p: Vector3 in [Vector3(-6, 0, 24), Vector3(7, 0, 8), Vector3(-7, 0, -6), Vector3(6.5, 0, -30)]:
		EnvBuilder.rock(self, p, 1.2, _rng)
	# Invisible bounds so nobody slips between boulders.
	_wall(Vector3(1, 6, 110), Vector3(-12.6, 3, -2))
	_wall(Vector3(1, 6, 110), Vector3(12.6, 3, -2))
	_wall(Vector3(26, 6, 1), Vector3(0, 3, 47))

	var gates := EnvBuilder.gates(self, GATES_Z)
	warning_lights = gates.get_node("WarningLights")
	_wall(Vector3(26, 10, 1), Vector3(0, 5, GATES_Z + 2.0))

	var brazier_spots := [
		Vector3(-8, 0, 36), Vector3(8, 0, 28), Vector3(-8, 0, 14), Vector3(8, 0, 0),
		Vector3(-8, 0, -14), Vector3(8, 0, -28), Vector3(-8, 0, -40), Vector3(8, 0, -40),
	]
	for i in brazier_spots.size():
		braziers.append(EnvBuilder.brazier(self, brazier_spots[i], i % 3 == 0))
	add_child(EnvBuilder.embers(Vector3(0, 0.5, GATES_Z + 6.0), Vector3(10, 0.5, 4), 120))
	add_child(EnvBuilder.embers(Vector3(0, 0.5, 10), Vector3(10, 0.5, 30), 60))

	_build_waystone()
	_build_door()


func _wall(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	add_child(body)


func _build_waystone() -> void:
	var body := StaticBody3D.new()
	body.position = GameState.WAYSTONE_POS
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.7
	cyl.height = 1.9
	cyl.radial_segments = 6
	mi.mesh = cyl
	mi.material_override = EnvBuilder.material("waystone")
	mi.position.y = 0.95
	body.add_child(mi)
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.7
	cs.height = 2.0
	shape.shape = cs
	shape.position.y = 1.0
	body.add_child(shape)
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 0.85, 1.0)
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position.y = 2.4
	body.add_child(light)
	add_child(body)


func _build_door() -> void:
	door = EnvBuilder.box(self, Vector3(25, 7, 1.2), Vector3(0, 3.5, DOOR_Z), "rig_dark", true)
	for k in 7:
		EnvBuilder.box(door, Vector3(1.2, 7.05, 1.3), Vector3(-9 + k * 3, 0, 0), "rig")
	if GameState.door_open:
		door.position.y = -3.6
		_disable_collision(door)


func _disable_collision(n: Node) -> void:
	for c in n.get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)


# --- party and enemies -----------------------------------------------------------

func _spawn_party() -> void:
	var ids: Array[String] = GameState.party_order
	leader = FieldWalker.new()
	leader.name = "Leader"
	add_child(leader)
	leader.setup(GameState.leader_id, true)
	leader.position = GameState.leader_pos
	leader.seed_trail(Vector3(0, 0, 1))
	var slot := 1
	for id in ids:
		if id == GameState.leader_id:
			continue
		var f := FieldWalker.new()
		add_child(f)
		f.setup(id, false, leader, slot)
		f.position = leader.position + Vector3(0, 0, slot * 1.3)
		followers.append(f)
		slot += 1


func _spawn_enemies() -> void:
	for g: Dictionary in FIELD_GROUPS:
		if GameState.defeated.has(g["encounter"]):
			continue
		var e := FieldEnemy.new()
		add_child(e)
		e.setup(g["encounter"], g["kind"], g["pos"])
		e.target = leader
		e.touched.connect(_on_enemy_touched)
		enemies.append(e)


func _on_enemy_touched(encounter: String) -> void:
	if _busy:
		return
	_busy = true
	GameState.start_battle(encounter, leader.position)


# --- loop -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_place_camera(false)
	# Torch flicker and blinking rig warnings.
	for i in braziers.size():
		braziers[i].light_energy = 3.0 + sin(_time * 9.0 + i * 1.7) * 0.25 + sin(_time * 23.0 + i) * 0.12
	if warning_lights:
		warning_lights.visible = fmod(_time, 1.2) < 0.7
	_update_hud()
	if not _busy and not GameState.boss_defeated and leader.position.z < BOSS_TRIGGER_Z:
		_boss_intro()


func _place_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 40.0
		camera.attributes = EnvBuilder.make_camera_attributes()
		add_child(camera)
	# Look a few metres ahead of the party so the way forward (and the gates,
	# 30 m tall) stays in frame.
	var focus := leader.position + Vector3(0, 2.0, -5.0)
	var want := leader.position + Vector3(0, 10.0, 11.0)
	if snap:
		camera.position = want
	else:
		camera.position = camera.position.lerp(want, 0.08)
	camera.look_at(camera.position + (focus - want).normalized(), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if _busy or not GameState.can_interact():
		return
	if event.is_action_pressed("interact"):
		var near := _nearby_interaction()
		if near == "waystone":
			get_viewport().set_input_as_handled()
			_pray()
		elif near == "door":
			get_viewport().set_input_as_handled()
			_try_door()


func _nearby_interaction() -> String:
	var p := leader.position
	if p.distance_to(GameState.WAYSTONE_POS) < 2.4:
		return "waystone"
	if not GameState.door_open and absf(p.z - DOOR_Z) < 2.6:
		return "door"
	return ""


# --- events ---------------------------------------------------------------------

func _intro() -> void:
	_busy = true
	GameState.flags["intro"] = true
	await _area_card("I.  THE GATES OF HADES")
	await GameState.say([
		["Ilka", "The Gates of Hades. Harrowmere went down into the earth somewhere past these."],
		["Rhys", "And the Concord welded a drill across them. Of course they did."],
		["Ilka", "Tobin's down there. All four hundred and twelve of them are."],
		["Rhys", "Then we go and get them. Stay close."],
	])
	_busy = false


func _pray() -> void:
	_busy = true
	await GameState.say([
		["", "A waystone, worn smooth by every hand that rested on it before theirs."],
		["Ilka", "\"The Lord is my shepherd...\" Say it with me, Rhys. Even if you don't mean it yet."],
		["", "The party prays. HP restored. Resolve rises."],
	])
	GameState.restore_party()
	GameState.change_resolve(10)
	GameState.add_prayer(40)
	_busy = false


func _try_door() -> void:
	_busy = true
	var lines := [["", "A Concord bulkhead seals the passage. Its lock answers to no key the party carries."]]
	var passed := GameState.resolve >= GameState.RESOLVE_DOOR_CHECK
	if passed:
		lines.append(["Ilka", "These gates don't get to close on us. Not here."])
		lines.append(["", "Rhys and Ilka stand firm. (Resolve %d / %d) The bulkhead grinds open." % [GameState.resolve, GameState.RESOLVE_DOOR_CHECK]])
	else:
		lines.append(["", "Their resolve wavers. (Resolve %d / %d) Pray at the waystone to steady yourselves." % [GameState.resolve, GameState.RESOLVE_DOOR_CHECK]])
	await GameState.say(lines)
	if passed:
		GameState.door_open = true
		_disable_collision(door)
		var t := create_tween()
		t.tween_property(door, "position:y", -3.6, 1.6).set_trans(Tween.TRANS_SINE)
		await t.finished
	_busy = false


func _boss_intro() -> void:
	_busy = true
	leader.input_enabled = false
	var gall := Node3D.new()
	gall.position = Vector3(0, 0, GATES_Z + 7.0)
	add_child(gall)
	var veil := SeraphVeil.new()
	gall.add_child(veil)
	veil.setup(8.0, 3.2)
	var rig := SpriteRig.new()
	gall.add_child(rig)
	rig.setup(PixelArt.sheet("gall"), 0.05, 1.0)
	rig.hold(0)
	rig.set_tint(Color(1.4, 1.25, 0.9))
	rig.set_glow(0.5)
	await GameState.say([
		["???", "Little lambs. You have come such a long way down."],
		["The Porter", "Kneel, and I will carry you back up into the light."],
		["Ilka", "A true angel won't take worship. You keep asking for it."],
		["Rhys", "And that light has a hum. I stood watch beside a projector rig for two years."],
		["The Porter", "Then stand watch over your graves. These gates are mine to shut."],
	])
	GameState.start_battle("boss_gall", leader.position)


func _epilogue() -> void:
	_busy = true
	GameState.flags["epilogue"] = true
	GameState.swallowed_rescued += 12
	await GameState.say([
		["Taddeus Gall", "They will not close. Why will they not close on you?"],
		["", "The Porter tears himself free of the rig and flees upward, toward the surface and the gathering armies."],
		["Ilka", "Rhys. There are people behind the gate. Twelve of ours. They're alive."],
		["Rhys", "Twelve. Four hundred to go."],
		["", "Rescued 12 of the Swallowed. (12 / 412)"],
	])
	_show_end_card()


# --- HUD ------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GameState.panel_style())
	panel.position = Vector2(28, 24)
	_hud.add_child(panel)
	_status = GameState.label("", 30)
	panel.add_child(_status)
	_prompt = GameState.label("", 28, Color(1.0, 0.88, 0.6))
	_prompt.anchor_left = 0.0
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.66
	_prompt.anchor_bottom = 0.7
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_prompt)


func _update_hud() -> void:
	var lines: Array[String] = []
	for id: String in GameState.party_order:
		var m: Dictionary = GameState.party[id]
		lines.append("%s  Lv %d   HP %d / %d" % [m["name"], m["level"], m["hp"], m["max_hp"]])
	lines.append("Resolve %d    Prayer %d / 300" % [GameState.resolve, int(GameState.prayer)])
	lines.append("Swallowed rescued  %d / 412" % GameState.swallowed_rescued)
	_status.text = "\n".join(lines)
	var near := "" if _busy or not GameState.can_interact() else _nearby_interaction()
	match near:
		"waystone":
			_prompt.text = "%s  Pray at the waystone" % GameState.btn("interact")
		"door":
			_prompt.text = "%s  Stand firm  (Resolve check)" % GameState.btn("interact")
		_:
			_prompt.text = ""


func _area_card(text: String) -> void:
	var l := GameState.label(text, 64, Color(1.0, 0.82, 0.5))
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 0.38
	l.anchor_bottom = 0.5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_hud.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.8)
	t.tween_interval(1.4)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	await t.finished
	l.queue_free()


func _show_end_card() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(bg)
	var l := GameState.label("End of the vertical slice\n\nThe gates of Hades did not prevail.\n\nPress %s to return to the title" % ("(A)" if GameState.using_pad else "Enter"), 44)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_hud.add_child(l)
	var t := create_tween().set_parallel(true)
	t.tween_property(bg, "color:a", 0.85, 1.2)
	t.tween_property(l, "modulate:a", 1.0, 1.2)
	await t.finished
	while not (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact")):
		await get_tree().process_frame
	GameState.return_to_title()
