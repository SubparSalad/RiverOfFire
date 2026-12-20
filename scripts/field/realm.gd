extends Node3D
## A realm below the Gates of Hades (content scope, Phase 4: the realm kit),
## built from its file in data/realms/ (the one named by GameState.location).
##
## Every realm is one long descent on the Gates' plan, so the camera, the
## waystone camp and the minimap read the same in each: the way up at the
## south end (back to the realm above, or the Gates), a waystone camp just
## below it (pray, rest, attune, travel), the walk down through the realm's
## encounter area, and the way down at the north end into the next realm.
## The realm's look (fog, light, floor, walls, what runs along the sides)
## comes from its file. Kings, realm rules and the swallowed come with later
## builds; the file already names the king and the rule.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const Chatter := preload("res://scripts/ui/chatter.gd")
const Realms := preload("res://scripts/data/realms.gd")
const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")

## The way up (south) and the way down (north), on the Gates' plan.
const EXIT_Z := 46.0
const WAY_DOWN_Z := -46.0
const START_POS := Vector3(0, 0, 40.0)
## The waystone camp and the two ways are safe from random fights.
const SAFE_ZONES := [[Vector3(-4.5, 0, 33.0), 6.0], [Vector3(0, 0, 42.0), 6.0], [Vector3(0, 0, WAY_DOWN_Z), 5.0]]

var id := ""
var realm: Dictionary = {}
var leader: FieldWalker
var followers: Array[FieldWalker] = []
var camera: Camera3D
var lights: Array[OmniLight3D] = []
var menu: CampMenu

var _hud: CanvasLayer
var _status: Label
var _prompt: Label
var _busy := false
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _last_pos := Vector3.INF


func _ready() -> void:
	id = GameState.location if Realms.is_realm(GameState.location) else Realms.first()
	GameState.location = id
	realm = Realms.REALMS.get(id, {})
	GameState.place_name = String(realm.get("name", ""))
	GameState.flags["descended"] = true
	GameState.flags["realm_" + id] = true
	_rng.seed = 11 + Realms.depth(id)
	# The Descent (data/quests/the_descent.tres): stage 1 is Sheol, and so on.
	if not GameState.quest_done("the_descent"):
		if not GameState.quests.has("the_descent"):
			GameState.quest_start("the_descent")
		if GameState.quest_stage("the_descent") < Realms.depth(id):
			GameState.quest_set("the_descent", Realms.depth(id))
	if GameState.leader_pos.z > EXIT_Z or GameState.leader_pos.z < WAY_DOWN_Z - 4.0:
		GameState.leader_pos = START_POS
	_build_world()
	_spawn_party()
	_build_hud()
	menu = CampMenu.new()
	add_child(menu)
	_place_camera(true)
	if not GameState.flags.get("intro_" + id, false):
		_intro.call_deferred()


# --- world --------------------------------------------------------------------

func _build_world() -> void:
	var we := EnvBuilder.make_environment("gates")
	var env: Environment = we.environment
	env.background_color = realm.get("background", env.background_color)
	env.ambient_light_color = realm.get("ambient", env.ambient_light_color)
	env.ambient_light_energy = float(realm.get("ambient_energy", env.ambient_light_energy))
	env.fog_light_color = realm.get("fog", env.fog_light_color)
	env.fog_density = float(realm.get("fog_density", 0.014)) * (1.0 if env.volumetric_fog_enabled else 1.6)
	env.volumetric_fog_albedo = (realm.get("fog", Color.BLACK) as Color).lightened(0.4)
	add_child(we)
	EnvBuilder.sun(self, 0.3, (realm.get("ambient", Color.WHITE) as Color).darkened(0.3))
	EnvBuilder.plane(self, Vector2(30, 112), Vector3(0, 0, -4), String(realm.get("floor_material", "hell_floor")))
	var palette := String(realm.get("rock_palette", "cave"))
	var sides := String(realm.get("sides", "lava"))
	for side: int in [-1, 1]:
		match sides:
			"lava":
				EnvBuilder.lava_channel(self, Vector3(side * 13.5, 0, 46), Vector3(side * 13.5, 0, WAY_DOWN_Z - 4.0), 3.2)
			"chasm":
				# A drop into flame: the floor ends, and far below it burns.
				EnvBuilder.lava_channel(self, Vector3(side * 13.5, -6.0, 46), Vector3(side * 13.5, -6.0, WAY_DOWN_Z - 4.0), 7.0)
		EnvBuilder.cliff(self, Vector3(side * 17.5, 0, 50), Vector3(side * 17.5, 0, WAY_DOWN_Z - 6.0), 18.0, _rng, 0.3, palette)
	# The colonnade every 12 m; some broken, by the realm's decay.
	var broken := float(realm.get("broken", 0.15))
	var pillar_mat := String(realm.get("pillar_material", "dark_ashlar"))
	var z := 40.0
	while z > WAY_DOWN_Z + 4.0:
		for side: int in [-1, 1]:
			EnvBuilder.pillar(self, Vector3(side * 10.0, 0, z), 11.0, pillar_mat, _rng.randf() < broken)
		z -= 12.0
	for az: float in [28.0, -10.0]:
		EnvBuilder.arch(self, Vector3(0, 0, az), 16.0, 16.0, 1.8, 0.0, pillar_mat)
	if realm.get("chains", false):
		for p: Vector3 in [Vector3(-6, 6, 22), Vector3(7, 7, 6), Vector3(-7, 5, -18), Vector3(6, 8, -32)]:
			EnvBuilder.chain(self, p + Vector3(0, 12, 0), 12.0)
		EnvBuilder.cage(self, Vector3(7.5, 3.4, 14), 6.0)
	if realm.get("banners", false):
		for p: Vector3 in [Vector3(-9.2, 0, -2), Vector3(9.2, 0, -26)]:
			EnvBuilder.banner(self, p, PI * 0.5 if p.x < 0 else -PI * 0.5, "cloth_blue", 6.0)
	for p: Vector3 in [Vector3(-6, 0, 18), Vector3(7, 0, 2), Vector3(-6.5, 0, -22), Vector3(6, 0, -36)]:
		EnvBuilder.rock(self, p, 1.0 + _rng.randf() * 0.4, _rng, true, 0.3, palette)
	# The stair up at the south end, the dark way down at the north.
	for i in 6:
		EnvBuilder.box(self, Vector3(9.0 - i * 0.4, 0.4, 1.2), Vector3(0, 0.2 + i * 0.4, 46.5 + i * 1.2), "dark_ashlar")
	EnvBuilder.arch(self, Vector3(0, 0, WAY_DOWN_Z - 2.0), 8.0, 9.0, 1.8, 0.0, pillar_mat)
	EnvBuilder.box(self, Vector3(7.0, 0.1, 4.0), Vector3(0, -0.02, WAY_DOWN_Z - 3.0), "rig_dark")
	# Bounds.
	EnvBuilder.solid(self, Vector3(1, 6, 110), Vector3(-8.6, 3, -2))
	EnvBuilder.solid(self, Vector3(1, 6, 110), Vector3(8.6, 3, -2))
	EnvBuilder.solid(self, Vector3(26, 6, 1), Vector3(0, 3, 50))
	EnvBuilder.solid(self, Vector3(26, 6, 1), Vector3(0, 3, WAY_DOWN_Z - 5.0))
	# Light is hope (style guide): a few warm lights in the realm's colour.
	var light_color: Color = realm.get("light", Color(1.0, 0.6, 0.3))
	var energy := float(realm.get("light_energy", 3.0))
	for i in 6:
		var at := Vector3(-7.0 if i % 2 == 0 else 7.0, 0, 36.0 - i * 15.0)
		var l := EnvBuilder.brazier(self, at, i == 0 and Graphics.want("shadows_many"))
		l.light_color = light_color
		l.light_energy = energy
		lights.append(l)
	var embers := int(realm.get("embers", 0))
	if embers > 0:
		add_child(EnvBuilder.embers(Vector3(0, 0.5, 0), Vector3(9, 0.5, 40), embers))
	if realm.get("smoke", false):
		add_child(EnvBuilder.smoke(Vector3(0, 2.0, -10), Vector3(10, 1.5, 36), 40, (realm.get("fog", Color.BLACK) as Color).lightened(0.25)))
	_build_waystone()


func _build_waystone() -> void:
	var body := StaticBody3D.new()
	body.name = "Waystone"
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
	light.position.y = 2.6
	body.add_child(light)


# --- party ------------------------------------------------------------------------

func _spawn_party() -> void:
	leader = FieldWalker.new()
	leader.name = "Leader"
	add_child(leader)
	leader.setup(GameState.leader_id, true)
	leader.position = GameState.leader_pos
	leader.seed_trail(Vector3(0, 0, 1))
	var slot := 1
	for mid: String in GameState.party_order:
		if mid == GameState.leader_id:
			continue
		var f := FieldWalker.new()
		add_child(f)
		f.setup(mid, false, leader, slot)
		f.position = leader.position + Vector3(0, 0, slot * 1.3)
		followers.append(f)
		slot += 1


func terrain_at(p: Vector3) -> String:
	for zone: Array in SAFE_ZONES:
		if p.distance_to(zone[0]) < float(zone[1]):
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
	if GameState.walk_steps(String(realm.get("area", id)), terrain_at(p), moved):
		_busy = true
		GameState.start_battle("random", leader.position)


# --- loop -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_place_camera(false)
	var energy := float(realm.get("light_energy", 3.0))
	for i in lights.size():
		lights[i].light_energy = energy + sin(_time * 9.0 + i * 1.7) * 0.3 + sin(_time * 23.0 + i) * 0.15
	_update_hud()
	if _busy or not GameState.can_interact():
		return
	_track_steps()
	if _busy:
		return
	var z := leader.position.z
	if z > EXIT_Z:
		_go_up()
	elif z < WAY_DOWN_Z:
		_go_down()


## Back up the stair: into the realm above, at its way down, or the Gates.
func _go_up() -> void:
	_busy = true
	var up := Realms.above(id)
	if up == "gates":
		GameState.leader_pos = GameState.WAYSTONE_POS + Vector3(0, 0, 2.5)
	else:
		GameState.leader_pos = Vector3(0, 0, WAY_DOWN_Z + 3.0)
	GameState.go_to(up)


## Down into the next realm; from the last, the road up to Bethabara.
func _go_down() -> void:
	_busy = true
	var down := String(realm.get("next", ""))
	GameState.flags["realm_crossed_" + id] = true
	if down == "":
		GameState.quest_complete("the_descent")
		await GameState.say([["", "A long road climbs out of the yellow glare. At its top, the crater's lip, and wind, and the sky."]])
		GameState.go_to("town")
		return
	GameState.leader_pos = START_POS
	GameState.go_to(down)


func _place_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 42.0
		camera.attributes = EnvBuilder.make_camera_attributes(18.0)
		add_child(camera)
	var focus := leader.position + Vector3(0, 1.6, -3.5)
	var want := leader.position + Vector3(0, 7.0, 9.5)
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
	elif event.is_action_pressed("interact") and _nearby_interaction() == "waystone":
		get_viewport().set_input_as_handled()
		_pray()


func _nearby_interaction() -> String:
	if leader.position.distance_to(GameState.WAYSTONE_POS) < 2.4:
		return "waystone"
	return ""


# --- events ---------------------------------------------------------------------

func _intro() -> void:
	_busy = true
	GameState.flags["intro_" + id] = true
	await _area_card("%s.  %s" % [realm.get("numeral", ""), String(realm.get("name", "")).to_upper()])
	var lines: Array = []
	for l: Variant in realm.get("intro", []):
		lines.append(l)
	if String(realm.get("rule", "")) != "":
		lines.append(["", String(realm["rule"])])
	if not lines.is_empty():
		await GameState.say(lines)
	_busy = false


## The waystone camp: attune, pray (HP, Vigor, Resolve and Prayer as at the
## Gates), then travel to any other attuned waystone.
func _pray() -> void:
	_busy = true
	GameState.attune_waystone(String(realm.get("waystone", "")))
	await GameState.say([
		["", "A pilgrim's waystone, here too. Someone has scratched a small sheep into its side."],
		["", "The party prays. HP and Vigor restored. Resolve +10. Prayer +40."],
	])
	GameState.restore_party()
	GameState.change_resolve(10)
	GameState.add_prayer(40)
	if not GameState.is_transitioning():
		var dest := await GameState.waystone_menu(String(realm.get("waystone", "")))
		if dest != "":
			GameState.travel_to_waystone(dest)
			return
	_busy = false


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
	chatter.setup(String(realm.get("chatter", id)), leader, _walkers, {})
	var hint := UiTheme.label("%s  Camp menu     %s  Map" % [GameState.btn("menu"), GameState.btn("minimap")], 24, UiTheme.DIM)
	hint.anchor_left = 0.0
	hint.anchor_right = 0.98
	hint.anchor_top = 0.95
	hint.anchor_bottom = 0.99
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(hint)


func _minimap_markers() -> Array:
	var out: Array = [[GameState.WAYSTONE_POS, UiTheme.GOLD, "dot"], [Vector3(0, 0, EXIT_Z), Color(0.55, 0.8, 0.95), "door"],
		[Vector3(0, 0, WAY_DOWN_Z), Color(0.93, 0.45, 0.2), "door"]]
	var goal: Variant = objective_target()
	if goal is Vector3:
		out.append([goal, UiTheme.GOLD, "objective"])
	return out


## The objective marker's point here: this realm's way down when the stage
## names it, else the way up toward a target in a scene above.
func objective_target() -> Variant:
	var target := GameState.current_target()
	if target == "":
		return null
	var here: Variant = ObjectiveMarker.in_place(target, id, objective_spots())
	if here is Vector3:
		return here
	if not ObjectiveMarker.is_elsewhere(target, id):
		return null
	return Vector3(0, 0, EXIT_Z)


## The spots a stage target can name in this realm ("spot:<realm>_way").
func objective_spots() -> Dictionary:
	return {id + "_way": Vector3(0, 0, WAY_DOWN_Z), id + "_camp": GameState.WAYSTONE_POS}


func _update_hud() -> void:
	var lines: Array[String] = []
	for mid: String in GameState.party_order:
		var m: Dictionary = GameState.party[mid]
		lines.append("%s   Lv %d   HP %d / %d" % [m["name"], m["level"], m["hp"], GameState.stats(mid)["max_hp"]])
	lines.append("Resolve %d    Prayer %d / 300" % [GameState.resolve, int(GameState.prayer)])
	lines.append("Swallowed rescued  %d / 412" % GameState.swallowed_rescued)
	_status.text = "\n".join(lines)
	var near := "" if _busy or not GameState.can_interact() else _nearby_interaction()
	_prompt.text = "%s  Pray at the waystone" % GameState.btn("interact") if near == "waystone" else ""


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


func _walkers() -> Dictionary:
	var d := {}
	if is_instance_valid(leader):
		d[leader.member_id] = leader
	for f in followers:
		if is_instance_valid(f):
			d[(f as FieldWalker).member_id] = f
	return d
