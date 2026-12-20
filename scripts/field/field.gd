extends Node3D
## Field: the Gates of Hades, under the Dry River (realm one).
##
## A pillared hall cut into the cavern, rivers of molten rock along both
## sides, Concord work lights and chains. The party walks down it in a line,
## meets visible enemy groups, prays at a waystone, opens a Concord bulkhead
## with a Resolve check (it opens when the party stands firm, never by force),
## and faces Taddeus Gall, the Porter, at the gates. Walking back up the stair
## at the south end returns to the world map.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const FieldEnemy := preload("res://scripts/field/field_enemy.gd")
const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const SeraphVeil := preload("res://scripts/visual/seraph_veil.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const TownScript := preload("res://scripts/town/town.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const Chatter := preload("res://scripts/ui/chatter.gd")
const Places := preload("res://scripts/data/places.gd")
const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
const HiddenFinds := preload("res://scripts/field/hidden_finds.gd")
const Collectibles := preload("res://scripts/data/collectibles.gd")
const SideStories := preload("res://scripts/data/side_stories.gd")

## This dungeon's file (data/places/gates.tres): its name, encounter area and
## chatter place.
static var PLACE: Dictionary = Places.PLACES.get("gates", {})

const GATES_Z := -50.0
const DOOR_Z := -22.0
const BOSS_TRIGGER_Z := -36.0
const EXIT_Z := 46.0

## Regular fights in the Gates are random encounters (content scope), at
## the dungeon rate. The waystone camp and the entrance are safe.
const SAFE_ZONES := [[Vector3(-4.5, 0, 33.0), 6.0], [Vector3(0, 0, 42.0), 6.0]]

var leader: FieldWalker
var followers: Array[FieldWalker] = []
var enemies: Array[FieldEnemy] = []
var camera: Camera3D
var door: Node3D
var warning_lights: Node3D
var braziers: Array[OmniLight3D] = []
var menu: CampMenu

var _hud: CanvasLayer
var _status: Label
var _prompt: Label
var _busy := false
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _last_pos := Vector3.INF
## The Lost Coins lying in the Gates (data/collectibles/).
var finds: HiddenFinds


func _ready() -> void:
	GameState.location = "gates"
	GameState.place_name = PLACE.get("name", "The Gates of Hades")
	GameState.flags["descended"] = true
	_rng.seed = 7
	GameState.quest_complete("expedition")
	if not GameState.boss_defeated:
		GameState.quest_start("the_seal")
	SideStories.open_due(GameState, "gates")
	_build_world()
	_spawn_party()
	_spawn_enemies()
	_build_hud()
	_add_finds()
	menu = CampMenu.new()
	add_child(menu)
	_place_camera(true)
	if GameState.boss_defeated and not GameState.flags.get("epilogue", false):
		_epilogue.call_deferred()
	elif not GameState.flags.get("intro", false):
		_intro.call_deferred()


# --- world --------------------------------------------------------------------

func _build_world() -> void:
	add_child(EnvBuilder.make_environment("gates"))
	EnvBuilder.sun(self, 0.35, Color(0.55, 0.45, 0.6))
	EnvBuilder.cavern_floor(self, Vector2(30, 112), Vector3(0, 0, -4))

	# Rivers of fire between the colonnade and the cavern walls.
	for side: int in [-1, 1]:
		EnvBuilder.lava_channel(self, Vector3(side * 13.5, 0, 46), Vector3(side * 13.5, 0, GATES_Z + 3.0), 3.2)
		EnvBuilder.cliff(self, Vector3(side * 17.5, 0, 50), Vector3(side * 17.5, 0, GATES_Z - 2.0), 18.0, _rng, 0.5)
		EnvBuilder.plane(self, Vector2(6, 112), Vector3(side * 18.0, -0.05, -4), "hell_floor")
	# The colonnade: gothic pillars every 12 m, linked by pointed arches.
	var z := 40.0
	while z > GATES_Z + 6.0:
		for side: int in [-1, 1]:
			EnvBuilder.pillar(self, Vector3(side * 10.0, 0, z), 11.0, "dark_ashlar", _rng.randf() < 0.15)
		z -= 12.0
	for az: float in [28.0, 4.0, DOOR_Z]:
		EnvBuilder.arch(self, Vector3(0, 0, az), 16.0, 16.0, 1.8)
	# Chains and gibbet cages hang from the dark above.
	for p: Vector3 in [Vector3(-6, 6, 22), Vector3(7, 7, 12), Vector3(-7, 5, -4), Vector3(6, 6, -14), Vector3(-4, 8, -30)]:
		EnvBuilder.chain(self, p + Vector3(0, 12, 0), 12.0)
	for p: Vector3 in [Vector3(7.5, 3.4, 34), Vector3(-7.5, 3.0, -12)]:
		EnvBuilder.cage(self, p, 6.0)
	# Concord banners where the rig crews made camp.
	for p: Vector3 in [Vector3(-9.2, 0, -26), Vector3(9.2, 0, -26), Vector3(-9.2, 0, -38), Vector3(9.2, 0, -38)]:
		EnvBuilder.banner(self, p, PI * 0.5 if p.x < 0 else -PI * 0.5, "cloth_blue", 6.0)
	# Rubble and boulders for composition.
	for p: Vector3 in [Vector3(-6, 0, 24), Vector3(7, 0, 8), Vector3(-7, 0, -6), Vector3(6.5, 0, -30)]:
		EnvBuilder.rock(self, p, 1.1, _rng, true, 0.3)
	# The stair back up to the crater at the south end.
	for i in 6:
		EnvBuilder.box(self, Vector3(9.0 - i * 0.4, 0.4, 1.2), Vector3(0, 0.2 + i * 0.4, 46.5 + i * 1.2), "dark_ashlar")
	# Invisible bounds.
	_wall(Vector3(1, 6, 110), Vector3(-8.6, 3, -2))
	_wall(Vector3(1, 6, 110), Vector3(8.6, 3, -2))
	_wall(Vector3(26, 6, 1), Vector3(0, 3, 50))

	var gates := EnvBuilder.gates(self, GATES_Z)
	warning_lights = gates.get_node("WarningLights")
	_wall(Vector3(26, 10, 1), Vector3(0, 5, GATES_Z + 2.0))

	var brazier_spots := [
		Vector3(-7, 0, 36), Vector3(7, 0, 28), Vector3(-7, 0, 14), Vector3(7, 0, 0),
		Vector3(-7, 0, -14), Vector3(7, 0, -28), Vector3(-7, 0, -42), Vector3(7, 0, -42),
	]
	for i in brazier_spots.size():
		braziers.append(EnvBuilder.brazier(self, brazier_spots[i], i % 3 == 0 and Graphics.want("shadows_many")))
	add_child(EnvBuilder.embers(Vector3(0, 0.5, GATES_Z + 6.0), Vector3(10, 0.5, 4), 120))
	add_child(EnvBuilder.embers(Vector3(0, 0.5, 10), Vector3(8, 0.5, 30), 60))

	_build_waystone()
	_build_door()


func _wall(size: Vector3, pos: Vector3) -> void:
	EnvBuilder.solid(self, size, pos)


func _build_waystone() -> void:
	var body := StaticBody3D.new()
	body.position = GameState.WAYSTONE_POS
	add_child(body)
	EnvBuilder.box(body, Vector3(1.6, 0.4, 1.6), Vector3(0, 0.2, 0), "ashlar")
	var mi := EnvBuilder.cylinder(body, 0.35, 0.6, 2.2, Vector3(0, 1.5, 0), "waystone", 6)
	mi.rotation.y = 0.3
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.7
	cs.height = 2.0
	shape.shape = cs
	shape.position.y = 1.0
	body.add_child(shape)
	var light := OmniLight3D.new()
	light.light_color = Color(0.65, 0.8, 1.0)
	light.light_energy = 2.2
	light.omni_range = 7.0
	light.light_volumetric_fog_energy = 2.0
	light.position.y = 2.6
	body.add_child(light)


func _build_door() -> void:
	door = EnvBuilder.box(self, Vector3(16, 9, 1.2), Vector3(0, 4.5, DOOR_Z), "rig_dark", true)
	for k in 5:
		EnvBuilder.box(door, Vector3(1.0, 9.05, 1.3), Vector3(-6 + k * 3, 0, 0), "rig")
	EnvBuilder.box(door, Vector3(16.05, 0.6, 1.35), Vector3(0, 2.5, 0), "iron")
	if GameState.door_open:
		door.position.y = -4.6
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
	# No visible patrols any more: the hall's fights come at random.
	pass


func terrain_at(p: Vector3) -> String:
	for z: Array in SAFE_ZONES:
		if p.distance_to(z[0]) < float(z[1]):
			return "safe"
	if GameState.boss_defeated or p.z < BOSS_TRIGGER_Z + 4.0:
		return "safe"
	return "dungeon"


func _track_steps() -> void:
	var p := Vector3(leader.position.x, 0, leader.position.z)
	if _last_pos == Vector3.INF:
		_last_pos = p
		return
	var moved := p.distance_to(_last_pos)
	_last_pos = p
	if moved > 2.0 or moved < 0.001:
		return
	if GameState.walk_steps(PLACE.get("area", "gates"), terrain_at(p), moved):
		_busy = true
		GameState.start_battle("random", leader.position)


func _on_enemy_touched(encounter: String) -> void:
	if _busy:
		return
	_busy = true
	GameState.start_battle(encounter, leader.position)


## The Lost Coins in the Gates (scripts/field/hidden_finds.gd). Their
## prompts share the hall's prompt line, after the waystone and the door.
func _add_finds() -> void:
	finds = HiddenFinds.new()
	finds.name = "HiddenFinds"
	add_child(finds)
	var busy := func() -> bool: return _busy
	finds.setup(GameState.location, Collectibles.place_id(PLACE), leader, Callable(), _prompt, busy)


# --- loop -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_place_camera(false)
	# Torch flicker and blinking rig warnings.
	for i in braziers.size():
		braziers[i].light_energy = 3.2 + sin(_time * 9.0 + i * 1.7) * 0.3 + sin(_time * 23.0 + i) * 0.15
	if warning_lights:
		warning_lights.visible = fmod(_time, 1.2) < 0.7
	_update_hud()
	if _busy or not GameState.can_interact():
		return
	_track_steps()
	if _busy:
		return
	var z := leader.position.z
	if not GameState.boss_defeated and z < BOSS_TRIGGER_Z:
		_boss_intro()
	elif z > EXIT_Z:
		_busy = true
		GameState.leader_pos = Vector3(0, 0, EXIT_Z - 2.5)
		GameState.go_to("world")
	elif z < 24.0 and not GameState.flags.get("banter_drones", false):
		GameState.flags["banter_drones"] = true
		_banter("banter_drones", "They spot Concord rig drones patrolling the hall ahead.", [
			["Rhys", "Those are rig security drones. Concord. They'll fire on anything that moves without a beacon."],
			["Ilka", "Good thing I'm not a thing, then."],
			["Rhys", "That's... not how targeting works."],
			["Ilka", "It is if I hit it with a rock first."],
		])
	elif z < -8.0 and not GameState.flags.get("banter_swallowed", false):
		GameState.flags["banter_swallowed"] = true
		_banter("banter_swallowed", "Walking deeper, Ilka thinks about her brother Tobin and the swallowed.", [
			["Ilka", "Rhys. The ones the ground took. Do you think they're frightened?"],
			["Rhys", "I think they're alive. Frightened is what alive feels like down here."],
			["Ilka", "...That's the kindest thing you've said since you fell out of the sky."],
		])


func _banter(id: String, situation: String, lines: Array) -> void:
	_busy = true
	await GameState.say_banter(id, situation, lines)
	_busy = false


func _place_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 42.0
		camera.attributes = EnvBuilder.make_camera_attributes(18.0)
		add_child(camera)
	# Close on the party like a classic action JRPG's field camera; pull back as the
	# gates (30 m tall) come into view.
	var near_gates := clampf((-leader.position.z - 22.0) / 14.0, 0.0, 1.0)
	var focus := leader.position + Vector3(0, 1.6, -3.5).lerp(Vector3(0, 6.0, -10.0), near_gates)
	var want := leader.position + Vector3(0, 7.0, 9.5).lerp(Vector3(0, 9.0, 14.0), near_gates)
	if snap:
		camera.position = want
	else:
		camera.position = camera.position.lerp(want, 0.08)
	camera.look_at(camera.position + (focus - want).normalized(), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if _busy or not GameState.can_interact():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		menu.open()
	elif event.is_action_pressed("interact"):
		var near := _nearby_interaction()
		if near == "waystone":
			get_viewport().set_input_as_handled()
			_pray()
		elif near == "door":
			get_viewport().set_input_as_handled()
			_try_door()
		elif near.begins_with("story:"):
			get_viewport().set_input_as_handled()
			_busy = true
			await SideStories.play(GameState, near.substr(6))
			_busy = false


func _nearby_interaction() -> String:
	var p := leader.position
	if p.distance_to(GameState.WAYSTONE_POS) < 2.4:
		return "waystone"
	if not GameState.door_open and absf(p.z - DOOR_Z) < 2.6:
		return "door"
	var story := SideStories.near(GameState, "gates", p)
	return "story:" + story if story != "" else ""


# --- events ---------------------------------------------------------------------

func _intro() -> void:
	_busy = true
	GameState.flags["intro"] = true
	await _area_card("I.  THE GATES OF HADES")
	await GameState.say([
		["", "Below the crater the earth opens into a hall no human hands cut. Molten rock runs along both sides of it. At the far end, firelight on bronze."],
		["Ilka", "Smell that? Iron and smoke. Harrowmere went down this way. Tobin went down this way."],
		["Rhys", "Those are Concord work lights. And that hum is a rig generator. Someone has been drilling down here for months."],
		["Ilka", "Months. So the Concord knew where the ground would open before it opened."],
		["Rhys", "We know they did. Joss welded the bracing. ...Stay close."],
	])
	_busy = false


func _pray() -> void:
	_busy = true
	GameState.attune_waystone("gates_camp")
	var lines: Array = []
	if not GameState.flags.get("waystone_seen", false):
		GameState.flags["waystone_seen"] = true
		lines.append_array([
			["", "A pilgrim's waystone, its top worn smooth by hands. Someone has scratched fresh letters into the side: TOBIN V."],
			["Ilka", "He was here. He was alive when he wrote that. He was alive, Rhys."],
			# [S] Ps 23:4, KJV (script 21(j); continuity B4).
			["Ilka", "\"Yea, though I walk through the valley of the shadow of death, I will fear no evil.\" Say it with me."],
			["Rhys", "\"...For thou art with me.\" I know that one now. You read it to me enough times."],
			["Ilka", "Then say the ones you know. He hears those too."],
		])
	else:
		lines.append(["", "The waystone is warm under their hands."])
		lines.append(["Ilka", "\"The LORD is my shepherd; I shall not want.\""])
	lines.append(["", "The party prays. HP and Vigor restored. Resolve +10. Prayer +40."])
	await GameState.say(lines)
	GameState.restore_party()
	GameState.change_resolve(10)
	SideStories.open_due(GameState, "gates")
	await _offer_return_route()
	GameState.add_prayer(40)
	if not GameState.is_transitioning():
		var travelled := await _offer_waystone_travel()
		if travelled:
			return
	_busy = false


func _try_door() -> void:
	_busy = true
	var lines := [["", "A Concord bulkhead has been bolted into the arch. Its lock answers to no key the party carries."]]
	var passed := GameState.resolve >= GameState.RESOLVE_DOOR_CHECK
	if passed:
		lines.append(["Ilka", "\"The gates of Hades shall not prevail.\" Not against us. Not against them."])
		lines.append(["", "Rhys and Ilka stand firm together. (Resolve %d / %d)  The bolts shear, and the bulkhead sinks into the floor." % [GameState.resolve, GameState.RESOLVE_DOOR_CHECK]])
	else:
		lines.append(["Rhys", "It won't move. And honestly... neither will I. Not yet."])
		lines.append(["", "Their resolve wavers. (Resolve %d / %d)  Pray at the waystone to steady yourselves." % [GameState.resolve, GameState.RESOLVE_DOOR_CHECK]])
	await GameState.say(lines)
	if passed:
		GameState.door_open = true
		GameState.quest_set("the_seal", 1)
		_disable_collision(door)
		Sfx.play("slam", 1.4, -6.0)
		var t := create_tween()
		t.tween_property(door, "position:y", -4.6, 1.6).set_trans(Tween.TRANS_SINE)
		await t.finished
	_busy = false


func _boss_intro() -> void:
	_busy = true
	leader.input_enabled = false
	GameState.flags["met_porter"] = true
	var gall := Node3D.new()
	gall.position = Vector3(0, 0, GATES_Z + 7.0)
	add_child(gall)
	var veil := SeraphVeil.new()
	gall.add_child(veil)
	veil.setup(8.0, 3.2)
	var rig := SpriteRig.new()
	gall.add_child(rig)
	rig.setup(PixelArt.sheet("gall"), 0.03, 1.0)
	rig.hold(0)
	rig.set_tint(Color(1.4, 1.25, 0.9))
	rig.set_glow(0.5)
	await GameState.say([
		["", "Light pours down the face of the gates. Wings unfold out of it, six of them, too bright to look at."],
		["???", "Children of Harrowmere. You came all this way to find your people?"],
		["The Porter", "Kneel to me, and I will carry them back up into the sun. All four hundred and twelve."],
		["Ilka", "You'd let us kneel, wouldn't you? A real angel would stop us. \"Do not do that. Worship God.\""],
		["Rhys", "And seraphs don't hum at sixty cycles. That's a Concord projector rig. Joss was right."],
		["The Porter", "Clever lambs. Then you will stay down here with the rest of the flock. These gates are mine to shut."],
	])
	GameState.start_battle("boss_gall", leader.position)


func _epilogue() -> void:
	_busy = true
	GameState.flags["epilogue"] = true
	GameState.swallowed_rescued += 12
	await GameState.say([
		["Taddeus Gall", "Why won't they close? They were built to hold the dead. Why won't they close on you?"],
		["", "The rig shrieks and gives way. Gall tears himself out of the harness and flees upward on the crane line, toward the surface."],
		["Ilka", "Rhys, behind the gates! People! Those are our people!"],
		["", "Twelve of the swallowed stumble out of the dark: thin, filthy, and alive. Among them, a woman in a torn red shawl."],
		["Rhys", "Twelve. That leaves four hundred."],
		["Ilka", "Then we keep going. Not one lost, Rhys. Not one."],
		["", "Rescued 12 of the Swallowed.  (12 / 412)"],
		["Hannah", "Ilka Venn? Ilka? Is it day up there? Is it still... my boy. Bram. Is my boy..."],
		["Ilka", "He fed the goats. Every day. He told me to tell you."],
		["", "Hannah sits down on the stone floor and laughs and cries at the same time."],
		["Widow Ada", "I held on to the bucket rope all the way down. ...Couldn't think what else to do."],
		["Ilka", "Tobin. Tobin Venn. Did you see him?"],
		["Widow Ada", "He went on ahead. Down. They herded the little ones first. ...He was carving marks on the walls. Clever boy. So you'd find the way."],
	])
	await _show_end_card()


# --- HUD ------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	_hud.add_child(UiTheme.vignette())
	var panel := PanelContainer.new()
	panel.position = Vector2(28, 24)
	_hud.add_child(panel)
	_status = UiTheme.label("", 26)
	panel.add_child(_status)
	var obj := GameState.objective_label()
	obj.position = Vector2(36, 0)
	obj.anchor_top = 0.9
	obj.anchor_bottom = 0.9
	_hud.add_child(obj)
	_prompt = UiTheme.label("", 30, Color(1.0, 0.88, 0.6), "bold")
	_prompt.anchor_left = 0.0
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.66
	_prompt.anchor_bottom = 0.7
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_prompt)
	var mm := Minimap.new()
	_hud.add_child(mm)
	mm.setup(leader, 48.0)
	mm.markers_fn = _minimap_markers
	var marker := ObjectiveMarker.new()
	_hud.add_child(marker)
	marker.setup(self, leader)
	var chatter := Chatter.new()
	add_child(chatter)
	chatter.setup(PLACE.get("chatter", "gates"), leader, _walkers, {})
	var hint := UiTheme.label("%s  Camp menu     %s  Map" % [GameState.btn("menu"), GameState.btn("minimap")], 24, UiTheme.DIM)
	hint.anchor_left = 0.0
	hint.anchor_right = 0.98
	hint.anchor_top = 0.95
	hint.anchor_bottom = 0.99
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(hint)


## Minimap markers: the waystone, the sealed door, the gates and the way out.
func _minimap_markers() -> Array:
	var out: Array = [[GameState.WAYSTONE_POS, UiTheme.GOLD, "dot"], [Vector3(0, 0, EXIT_Z), Color(0.55, 0.8, 0.95), "door"]]
	if not GameState.door_open:
		out.append([Vector3(0, 0, DOOR_Z), Color(0.6, 0.6, 0.66), "door"])
	if not GameState.boss_defeated:
		out.append([Vector3(0, 0, GATES_Z), Color(0.93, 0.45, 0.2), "star"])
	for e in enemies:
		if is_instance_valid(e):
			out.append([(e as Node3D).global_position, Color(0.9, 0.25, 0.2), "dot"])
	var stories := SideStories.spots(GameState, "gates")
	for id: String in stories:
		out.append([stories[id]["pos"], UiTheme.GOLD, "star"])
	var goal: Variant = objective_target()
	if goal is Vector3:
		out.append([goal, UiTheme.GOLD, "objective"])
	return out


## The objective marker's point in the Gates (scripts/ui/objective_marker.gd):
## the waystone, the sealed door or the gates the objective names (the
## waystone first while the party has not prayed there: the door answers to
## Resolve), or the way out toward a target above ground: the waystone once
## its return route is open after the Porter, else the entrance. null when
## there is no target, or it is the Gates themselves.
func objective_target() -> Variant:
	var target := GameState.current_target()
	if target == "":
		return null
	var here: Variant = ObjectiveMarker.in_place(target, "gates", objective_spots())
	if here is Vector3:
		if target == "spot:sealed_door" and not GameState.flags.get("waystone_seen", false):
			return GameState.WAYSTONE_POS
		return here
	if not ObjectiveMarker.is_elsewhere(target, "gates"):
		return null
	return GameState.WAYSTONE_POS if GameState.boss_defeated else Vector3(0, 0, EXIT_Z)


## The spots a stage target can name in the Gates ("spot:<id>"), id -> position.
func objective_spots() -> Dictionary:
	return {"waystone": GameState.WAYSTONE_POS, "sealed_door": Vector3(0, 0, DOOR_Z), "gates": Vector3(0, 0, GATES_Z)}


func _update_hud() -> void:
	var lines: Array[String] = []
	for id: String in GameState.party_order:
		var m: Dictionary = GameState.party[id]
		lines.append("%s   Lv %d   HP %d / %d" % [m["name"], m["level"], m["hp"], GameState.stats(id)["max_hp"]])
	lines.append("Resolve %d    Prayer %d / 300" % [GameState.resolve, int(GameState.prayer)])
	lines.append("Swallowed rescued  %d / 412" % GameState.swallowed_rescued)
	_status.text = "\n".join(lines)
	var near := "" if _busy or not GameState.can_interact() else _nearby_interaction()
	match near:
		"waystone":
			_prompt.text = "%s  Pray at the waystone" % GameState.btn("interact")
		"door":
			_prompt.text = "%s  Stand firm  (Resolve check)" % GameState.btn("interact")
		"":
			_prompt.text = ""
		_:
			var s: Dictionary = SideStories.spots(GameState, "gates").get(near.substr(6), {})
			_prompt.text = "%s  %s" % [GameState.btn("interact"), s.get("prompt", "Look closer")]


func _area_card(text: String) -> void:
	var l := UiTheme.title_label(text, 72, UiTheme.GOLD)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 0.36
	l.anchor_bottom = 0.5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_hud.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.8)
	t.tween_interval(1.4 if not GameState.auto_advance else 0.05)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	await t.finished
	l.queue_free()


func _show_end_card() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(bg)
	var l := UiTheme.label("End of the vertical slice\n\nThe gates of Hades did not prevail.\n\nPress %s to return to Bethabara" % ("(A)" if GameState.using_pad else "Enter"), 44)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_hud.add_child(l)
	var t := create_tween().set_parallel(true)
	t.tween_property(bg, "color:a", 0.85, 1.2)
	t.tween_property(l, "modulate:a", 1.0, 1.2)
	await t.finished
	if GameState.auto_advance:
		return
	while not (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact")):
		await get_tree().process_frame
	GameState.town_id = "bethabara"
	GameState.go_to("town")


## Once the Porter has fallen, the waystone's return route opens (script
## 21(m)): the party can walk it back up to Bethabara's waystone.
func _offer_return_route() -> void:
	if not GameState.boss_defeated:
		return
	var pick := await GameState.choose("The return route is open. Go up to Bethabara?", ["Stay", "Return to Bethabara"])
	if pick == 1:
		GameState.town_pos = TownScript.WAYSTONE + Vector3(0, 0, 2.5)
		GameState.town_id = "bethabara"
		GameState.go_to("town")


## Waystone travel from the Gates' camp (data/waystones/gates_camp.tres)
## opens with the return route, once the Porter has fallen: a realm's
## waystone leads out only after its king falls. Bethabara is the return
## route's own choice, so the list holds the other attuned waystones. True
## when the party leaves.
func _offer_waystone_travel() -> bool:
	if not GameState.boss_defeated:
		return false
	var dest := await GameState.waystone_menu("gates_camp", ["bethabara"])
	if dest == "":
		return false
	GameState.travel_to_waystone(dest)
	return true


## Who is walking for which party member, for chatter bubbles.
func _walkers() -> Dictionary:
	var d := {}
	if is_instance_valid(leader):
		d[leader.member_id] = leader
	for f in followers:
		if is_instance_valid(f):
			d[(f as FieldWalker).member_id] = f
	return d
