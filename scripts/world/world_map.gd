extends Node3D
## The world map: the Cradle's regions (data/regions/) on one grid, streamed
## around the party (scripts/world/world_streamer.gd). The slice opens in the
## valley of the Dry River, the last living country before the descent; the
## Lake lies through the pass in the north wall and the Wilderness of Tombs
## through the pass in the east. Each region wears the look its file names
## for the act (data/dressings/), so the debug room's act picker re-dresses
## the land in place.
##
## A classic action JRPG overworld: a high camera over a small-scale
## landscape, the party walking it as a column, places marked by miniature
## models you walk into. The Concord's sky city hangs on the northern
## horizon. Regular fights are random encounters; Uniques and quest quarry
## stand on the map.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const FieldEnemy := preload("res://scripts/field/field_enemy.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Town := preload("res://scripts/town/town.gd")
const EnemyKinds := preload("res://scripts/battle/enemy_fighter.gd")
const Encounters := preload("res://scripts/data/encounters.gd")
const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const Chatter := preload("res://scripts/ui/chatter.gd")
const WorldTerrain := preload("res://scripts/world/world_terrain.gd")
const WorldStreamer := preload("res://scripts/world/world_streamer.gd")
const DryRiver := preload("res://scripts/world/regions/dry_river.gd")

const Places := preload("res://scripts/data/places.gd")
const Waystones := preload("res://scripts/data/waystones.gd")
const Fellowship := preload("res://scripts/data/fellowship.gd")
## How close the party must stand to a waystone to pray at it.
const WAYSTONE_RADIUS := 3.2
## The world map's waystones (data/waystones/), id -> waystone.
static var STONES: Dictionary = Waystones.in_location("world")
const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
const FishingGame := preload("res://scripts/ui/fishing.gd")
## How close the party must stand to a fishing spot to cast there.
const FISHING_RADIUS := 2.6
const HiddenFinds := preload("res://scripts/field/hidden_finds.gd")
const SideStories := preload("res://scripts/data/side_stories.gd")

const TOWN_POS := DryRiver.TOWN_POS
const CRATER_POS := DryRiver.CRATER_POS
const START := DryRiver.START

## Where things are in the valley [G].
const WOODS_NORTH := DryRiver.WOODS_NORTH
const TAMSIN_CAMP := DryRiver.TAMSIN_CAMP
const EWE_POS := DryRiver.EWE_POS
const PACK_POS := DryRiver.PACK_POS
const SAFE_RADIUS := 15.0

## The parts of a dressing the sky and light blend between as the party
## crosses from one region into the next.
const LOOK_KEYS := ["sky_top", "sky_horizon", "cloud_lit", "cloud_shade", "cloud_cover", "sun_color",
	"sun_energy", "ambient_energy", "fog_color", "fog_density", "saturation"]

var leader: FieldWalker
var followers: Array[FieldWalker] = []
var camera: Camera3D
var menu: CampMenu
var enemies: Array[FieldEnemy] = []
var terrain: WorldTerrain
var streamer: WorldStreamer
## The region the leader stands in.
var region := ""
## Towns and dungeons that can be entered from the map now (data/places/,
## in open regions): id -> PlaceData.to_dict().
var places := {}

var _hud: CanvasLayer
var _title: Label
var _prompt: Label
var _place_label: Label
var _busy := false
var _time := 0.0
var _last_pos := Vector3.INF
var _last_ok := Vector3.INF
var _env: Environment
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
## The look on screen now, and the one it is blending toward.
var _look := {}
var _look_to := {}
## Quest and Unique spots: id -> [label, position, prompt]. Rebuilt as quests move.
var spots := {}
var _spot_nodes := {}
## The Lost Coins and Empty Jars lying in open regions (data/collectibles/).
var finds: HiddenFinds


func _ready() -> void:
	GameState.location = "world"
	terrain = _new_terrain()
	streamer = WorldStreamer.new()
	streamer.name = "Regions"
	add_child(streamer)
	streamer.setup(terrain)
	_build_sky()
	var at := _spawn_point()
	region = terrain.region_at(at.x, at.z)
	GameState.place_name = region_name()
	streamer.build_now(region)
	streamer.update(at)
	_find_places()
	_spawn_party(at)
	_spawn_enemies()
	_build_hud()
	_add_finds()
	menu = CampMenu.new()
	add_child(menu)
	_show_look(terrain.dressing_of(region), true)
	_place_camera(true)
	GameState.area_banner(region_name())


## Where the party starts: where it left the map, or Bethabara's gate if
## that spot is not open in this act.
func _spawn_point() -> Vector3:
	var at := GameState.world_pos if GameState.world_pos != Vector3.ZERO else START
	if not terrain.walkable(at.x, at.z):
		at = START
	return at


## The towns and dungeons in regions open in this act that can be entered
## now (Places.is_open: Harrowmere until it is swallowed, then the crater).
func _find_places() -> void:
	places.clear()
	for id: String in Places.PLACES:
		if terrain.is_open(Places.PLACES[id]["region"]) and Places.is_open(id, terrain.act, GameState.flags):
			places[id] = Places.PLACES[id]


## The terrain for the act: with the crater where Harrowmere stood, or the
## town still standing there (the Opening and Act I, until the swallowing).
func _new_terrain() -> WorldTerrain:
	var t: WorldTerrain = WorldTerrain.new(GameState.act)
	t.crater = crater_open()
	return t


## Whether the ground has opened under Harrowmere: whenever its place file
## (data/places/harrowmere.tres) no longer lets the party in.
func crater_open() -> bool:
	return not Places.is_open("harrowmere", GameState.act, GameState.flags)


func region_name() -> String:
	return WorldTerrain.REGIONS[region]["name"] if WorldTerrain.REGIONS.has(region) else ""


# --- terrain and the look ---------------------------------------------------------------

## Ground height anywhere on the map, built or not.
func height(x: float, z: float) -> float:
	return terrain.height(x, z)


func _y(p: Vector3) -> Vector3:
	return Vector3(p.x, height(p.x, p.z), p.z)


## The sky, the sun and the sky city stay; the regions come and go below.
func _build_sky() -> void:
	var we := EnvBuilder.make_environment("world")
	add_child(we)
	_env = we.environment
	_sky = _env.sky.sky_material as ShaderMaterial
	_sun = EnvBuilder.sun(self, 1.5, Color(1.0, 0.86, 0.66))
	_sun.rotation_degrees = Vector3(-52, 140, 0)
	Town._sky_city(self, Vector3(-10, 34, -105), 0.9)


## Show a dressing's sky and light: at once, or blending over a second or two.
func _show_look(look: Dictionary, snap: bool) -> void:
	_look_to = {}
	for k: String in LOOK_KEYS:
		if look.has(k):
			_look_to[k] = look[k]
	if snap or _look.is_empty():
		_look = _look_to.duplicate()
		_set_look(_look)
	var lamp: bool = look.get("party_lamp", true)
	for w: Node in _walkers().values():
		var l := w.get_node_or_null("Lamp")
		if l != null:
			(l as Node3D).visible = lamp


func _blend_look(delta: float) -> void:
	if _look_to.is_empty() or _look == _look_to:
		return
	var t := clampf(delta * 1.5, 0.0, 1.0)
	for k: String in _look_to:
		var from: Variant = _look.get(k, _look_to[k])
		if from is Color:
			_look[k] = (from as Color).lerp(_look_to[k], t)
		else:
			var f: float = from
			_look[k] = lerpf(f, float(_look_to[k]), t)
		if (_look[k] is float and absf(float(_look[k]) - float(_look_to[k])) < 0.0005) or \
				(_look[k] is Color and (_look[k] as Color).is_equal_approx(_look_to[k])):
			_look[k] = _look_to[k]
	_set_look(_look)


func _set_look(l: Dictionary) -> void:
	for pair: Array in [["sky_top", "top_color"], ["sky_horizon", "horizon_color"], ["cloud_lit", "cloud_lit"],
			["cloud_shade", "cloud_shade"], ["cloud_cover", "cloud_cover"]]:
		if l.has(pair[0]) and _sky != null:
			_sky.set_shader_parameter(pair[1], l[pair[0]])
	if l.has("sun_color"):
		_sun.light_color = l["sun_color"]
	if l.has("sun_energy"):
		_sun.light_energy = l["sun_energy"]
	if l.has("ambient_energy"):
		_env.ambient_light_energy = l["ambient_energy"]
	if l.has("fog_color"):
		_env.fog_light_color = l["fog_color"]
	if l.has("fog_density"):
		# make_environment thickens the plain fog when volumetric fog is off.
		_env.fog_density = float(l["fog_density"]) * (1.0 if _env.volumetric_fog_enabled else 1.6)
	if l.has("saturation"):
		_env.adjustment_saturation = l["saturation"]


## The leader crossed into another region: its name, its look.
func _enter_region(id: String) -> void:
	region = id
	GameState.place_name = region_name()
	if _title != null:
		_title.text = region_name()
	GameState.area_banner(region_name())
	_show_look(terrain.dressing_of(id), false)


## The act changed (the debug room), or Harrowmere was swallowed: dress
## every region again for it.
func redress() -> void:
	terrain = _new_terrain()
	streamer.clear()
	streamer.setup(terrain)
	if not terrain.walkable(leader.position.x, leader.position.z):
		leader.position = _y(START)
		leader.seed_trail(Vector3(0, 0, 1))
	_last_ok = leader.position
	region = terrain.region_at(leader.position.x, leader.position.z)
	GameState.place_name = region_name()
	streamer.build_now(region)
	streamer.update(leader.position)
	_find_places()
	_refresh_spots()
	if _title != null:
		_title.text = region_name()
	_show_look(terrain.dressing_of(region), true)


## Keep the leader inside the open land: off the mountain walls except
## through a pass. Slides along a wall rather than stopping dead.
func _keep_on_land() -> void:
	var p := leader.position
	if terrain.walkable(p.x, p.z):
		_last_ok = p
		return
	if _last_ok == Vector3.INF:
		return
	if terrain.walkable(p.x, _last_ok.z):
		leader.position.z = _last_ok.z
	elif terrain.walkable(_last_ok.x, p.z):
		leader.position.x = _last_ok.x
	else:
		leader.position.x = _last_ok.x
		leader.position.z = _last_ok.z
	leader.position.y = height(leader.position.x, leader.position.z)


# --- party and enemies -------------------------------------------------------------

func _spawn_party(at: Vector3) -> void:
	leader = FieldWalker.new()
	leader.name = "Leader"
	leader.height_fn = height
	add_child(leader)
	leader.setup(GameState.leader_id, true)
	leader.position = _y(at)
	leader.seed_trail(Vector3(0, 0, 1))
	var slot := 1
	for id: String in GameState.party_order:
		if id == GameState.leader_id:
			continue
		var f := FieldWalker.new()
		f.height_fn = height
		add_child(f)
		f.setup(id, false, leader, slot)
		f.position = _y(leader.position + Vector3(0, 0, slot * 1.3))
		followers.append(f)
		slot += 1


## Regular fights are random encounters now (content scope). What stays
## visible: Uniques whose condition is met, and quest quarry.
func _spawn_enemies() -> void:
	if GameState.quest_active("tamsins_trail", 1):
		_visible_foe("quest_pack_leader", "jackal", PACK_POS, ["jackal@leader", "jackal", "jackal"], false)
	_check_uniques()
	_refresh_spots()


func _visible_foe(enc: String, sheet: String, at: Vector3, formation: Array, unique: bool) -> FieldEnemy:
	for e in enemies:
		if is_instance_valid(e) and e.encounter == enc:
			return e
	var e := FieldEnemy.new()
	add_child(e)
	e.setup(enc, sheet, _y(at))
	if unique:
		e.sprite.set_rim(Color(1.0, 0.8, 0.3), 1.8)
		e.sprite.set_tint(EnemyKinds.KINDS[enc].get("tint", Color.WHITE))
	else:
		e.sprite.set_rim(Color(1.0, 0.75, 0.25), 1.6)
		e.scale = Vector3.ONE * 1.25
	e.set_meta("formation", formation)
	e.target = leader
	e.touched.connect(_on_enemy_touched)
	enemies.append(e)
	return e


## Uniques (content scope): each appears only once its condition is met.
func _check_uniques() -> void:
	var u := GameState.uniques
	# The One Who Waited: the controller left idle on the map for 10 minutes.
	if not u.has("u_waited") and GameState.idle_time >= 600.0:
		_meet_unique("u_waited", leader.position + Vector3(4, 0, -3))
	elif u.get("u_waited", "") == "met":
		_meet_unique("u_waited", leader.position + Vector3(4, 0, -3))
	# Tally: ten thousand steps walked outside the walls.
	if (not u.has("u_tally") and GameState.steps_total >= 10000.0) or u.get("u_tally", "") == "met":
		_meet_unique("u_tally", leader.position + Vector3(-5, 0, -4))
	# The Grinder: 50 fights in the valley while 10 levels above it.
	var valley_lvl: int = Encounters.AREAS["valley"]["level"]
	if (not u.has("u_grinder") and int(GameState.area_fights.get("valley", 0)) >= 50
			and GameState.party_level() >= valley_lvl + 10) or u.get("u_grinder", "") == "met":
		_meet_unique("u_grinder", leader.position + Vector3(5, 0, 4))


func _meet_unique(id: String, at: Vector3) -> void:
	var first: bool = not GameState.uniques.has(id)
	GameState.uniques[id] = "met"
	var sheet: String = EnemyKinds.KINDS[id].get("sheet", "spirit")
	_visible_foe(id, sheet, at, [id], true)
	if first:
		GameState.quest_start(id)


func _on_enemy_touched(encounter: String) -> void:
	if _busy:
		return
	_busy = true
	for e in enemies:
		if is_instance_valid(e) and e.encounter == encounter:
			GameState.current_formation = (e.get_meta("formation", ["drone"]) as Array).duplicate()
	await GameState.start_battle(encounter, leader.position)


# --- random encounters --------------------------------------------------------------

## Which encounter table applies here: the crater's edge, or the region's own.
func area_at(p: Vector3) -> String:
	if terrain.crater and p.distance_to(CRATER_POS) < 26.0:
		return "crater_rim"
	var id := terrain.region_at(p.x, p.z)
	return WorldTerrain.REGIONS[id]["area"] if id != "" else "valley"


## Terrain for the encounter rate (content scope: roads 0.5x, open 1x,
## forests and riverbeds 1.25x). Bethabara's surroundings are safe, and
## Harrowmere's while it stands.
func terrain_at(p: Vector3) -> String:
	var valley := terrain.region_at(p.x, p.z) == "dry_river"
	if valley and p.distance_to(TOWN_POS) < SAFE_RADIUS:
		return "safe"
	if valley and not terrain.crater and p.distance_to(CRATER_POS) < SAFE_RADIUS:
		return "safe"
	if valley and DryRiver.road_dist(p) < 2.0:
		return "road"
	if absf(p.x - WorldTerrain.river_x(p.z)) < 6.0 and WorldTerrain.river_strength(p.z) > 0.5:
		return "riverbed"
	if valley:
		for c: Vector3 in DryRiver.WOODS:
			if p.distance_to(c) < 10.0:
				return "forest"
	return "open"


func _track_steps(delta: float) -> void:
	var p := Vector3(leader.position.x, 0, leader.position.z)
	if _last_pos == Vector3.INF:
		_last_pos = p
		return
	var moved := p.distance_to(_last_pos)
	_last_pos = p
	if _busy or not GameState.can_interact():
		return
	if moved < 0.001:
		GameState.idle_time += delta
		if GameState.idle_time >= 600.0 and not GameState.uniques.has("u_waited"):
			_check_uniques()
		return
	if moved > 2.0:
		return  # a teleport (tests, scene start), not a walk
	if GameState.walk_steps(area_at(p), terrain_at(p), moved):
		random_battle()
	elif int(GameState.steps_total) % 50 == 0:
		_check_uniques()


func random_battle() -> void:
	if _busy:
		return
	_busy = true
	await GameState.start_battle("random", leader.position)


# --- quest spots -----------------------------------------------------------------------

func _refresh_spots() -> void:
	spots.clear()
	# Side stories (scripts/data/side_stories.gd): their stage points here.
	SideStories.open_due(GameState, "world")
	var stories := SideStories.spots(GameState, "world")
	for qid: String in stories:
		spots["story:" + qid] = [stories[qid]["title"], stories[qid]["pos"], stories[qid]["prompt"]]
	if GameState.quest_active("lost_ewe", 0):
		spots["ewe"] = ["A lost ewe", EWE_POS, "Pick up the ewe"]
	if GameState.boss_defeated and not GameState.party.has("tamsin"):
		spots["tamsin"] = ["Tamsin's camp", TAMSIN_CAMP, "Talk to the huntress"]
	for id: String in _spot_nodes.keys():
		if not spots.has(id):
			_spot_nodes[id].queue_free()
			_spot_nodes.erase(id)
	for id: String in spots:
		if _spot_nodes.has(id):
			continue
		var root := Node3D.new()
		root.position = _y(spots[id][1])
		add_child(root)
		_spot_nodes[id] = root
		match id:
			"ewe":
				var rig := SpriteRig.new()
				root.add_child(rig)
				rig.setup(PixelArt.sheet("ewe"), 0.05)
				rig.play([0, 1], 1.5)
			"tamsin":
				_camp(root)
			_:
				_story_mark(root)


## A side story's point: a small warm light over a cairn, so it reads from afar.
func _story_mark(root: Node3D) -> void:
	var light := OmniLight3D.new()
	light.light_color = UiTheme.GOLD
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.position.y = 1.4
	root.add_child(light)


## Tamsin's camp: a lean-to, a fire, and the huntress herself.
func _camp(root: Node3D) -> void:
	EnvBuilder.flame(root, Vector3(1.4, 0.2, 0.8), 0.8, 0.3)
	EnvBuilder.fire_light(root, Vector3(1.4, 1.0, 0.8), 2.0, 7.0, false)
	var tent := EnvBuilder.roof(root, Vector3(-1.2, 0.0, -0.6), 2.6, 2.2, 1.6, 0.4, "cloth_red")
	tent.scale = Vector3(1, 1, 1)
	var rig := SpriteRig.new()
	root.add_child(rig)
	rig.setup(PixelArt.sheet("tamsin"), PixelArt.PIXEL_SIZE)
	rig.hold(PixelArt.FRONT_WALK[0])
	rig.position = Vector3(0.4, 0, 1.2)


func _spot_near() -> String:
	for id: String in spots:
		var p: Vector3 = spots[id][1]
		if Vector2(p.x - leader.position.x, p.z - leader.position.z).length() < 3.5:
			return id
	return ""


func use_spot(id: String) -> void:
	_busy = true
	match id:
		"ewe":
			GameState.quest_set("lost_ewe", 1)
			await GameState.say([
				["", "The ewe is caught in a thornbush by the water, bleating."],
				["Ilka", "There you are. Come on. Up on my shoulders, like the old story."],
				["Rhys", "You know that's a parable, not a carrying technique."],
				["Ilka", "It works as both."],
			])
		"tamsin":
			await _tamsin_talk()
		_:
			if id.begins_with("story:"):
				await SideStories.play(GameState, id.substr(6))
	_refresh_spots()
	_busy = false


func _tamsin_talk() -> void:
	var stage := GameState.quest_stage("tamsins_trail")
	if stage <= 0:
		GameState.quest_set("tamsins_trail", 1)
		await GameState.say([
			["Tamsin", "That's close enough. ...You're the ones who opened the gates."],
			["Tamsin", "Since then the jackals have been bold. A big dog leads them. It took two of Bethabara's goats last night."],
			["Tamsin", "The pack lairs in the scrub east of the stream. I'll track. You'll fight. Fair?"],
			["Rhys", "You don't ask, do you?"],
			["Tamsin", "I asked. You just haven't answered."],
		])
	elif stage == 1:
		await GameState.say([["Tamsin", "East of the stream, in the scrub. The big one has a torn ear. Go."]])
	else:
		GameState.quest_complete("tamsins_trail")
		GameState.recruit("tamsin")
		await GameState.say([
			["Tamsin", "Torn ear. That's him. Clean work."],
			["Ilka", "Come with us. There are four hundred people under that crater, and we could use someone who can find a track in the dark."],
			["Tamsin", "...I lost a village once. Reedwater. I didn't get anyone back."],
			["Tamsin", "All right. I'll come. Don't make me count how many times I forgive you."],
			["", "Tamsin Reed joins the party."],
		])


# --- loop --------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	if (GameState.act != terrain.act or terrain.crater != crater_open()) and not _busy and GameState.can_interact():
		redress()
	_keep_on_land()
	streamer.update(leader.position)
	var here := terrain.region_at(leader.position.x, leader.position.z)
	if here != "" and here != region:
		_enter_region(here)
	_blend_look(delta)
	_place_camera(false)
	for e in enemies:
		if is_instance_valid(e):
			e.position.y = height(e.position.x, e.position.z)
	_track_steps(delta)
	var near := _nearest_place()
	var spot := _spot_near()
	var stone := _waystone_near()
	var fishing := _fishing_near()
	var label := ""
	var action := ""
	if spot != "":
		label = spots[spot][0]
		action = spots[spot][2]
	elif near != "":
		label = places[near]["map_label"]
		action = places[near]["prompt"]
	elif stone != "":
		label = STONES[stone]["name"]
		action = "Pray at the waystone"
	elif fishing != null:
		label = String(fishing.get_meta("label", ""))
		action = "Cast a line"
	_place_label.text = label
	_prompt.text = "" if action == "" or _busy or not GameState.can_interact() \
		else "%s  %s" % [GameState.btn("interact"), action]
	GameState.world_pos = Vector3(leader.position.x, 0, leader.position.z)


func _place_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 40.0
		camera.far = 400.0
		camera.attributes = EnvBuilder.make_camera_attributes(60.0)
		add_child(camera)
	var focus := leader.position + Vector3(0, 0.5, -3.0)
	var want := leader.position + Vector3(0, 22.0, 17.0)
	camera.position = want if snap else camera.position.lerp(want, 0.06)
	camera.look_at(camera.position + (focus - want).normalized(), Vector3.UP)


func _nearest_place() -> String:
	for id: String in places:
		var p: Vector3 = places[id]["map_pos"]
		if Vector2(p.x - leader.position.x, p.z - leader.position.z).length() < float(places[id]["enter_radius"]):
			return id
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if _busy or not GameState.can_interact():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		menu.open()
	elif event.is_action_pressed("interact"):
		var spot := _spot_near()
		if spot != "":
			get_viewport().set_input_as_handled()
			use_spot(spot)
			return
		var near := _nearest_place()
		if near != "":
			get_viewport().set_input_as_handled()
			enter(near)
			return
		var stone := _waystone_near()
		if stone != "":
			get_viewport().set_input_as_handled()
			pray_at_waystone(stone)
			return
		var fishing := _fishing_near()
		if fishing != null:
			get_viewport().set_input_as_handled()
			start_fishing(fishing)


## Walk into a town or a dungeon: its file says where the party appears
## inside and which quest stage entering sets.
func enter(id: String) -> void:
	_busy = true
	GameState.world_pos = Vector3(leader.position.x, 0, leader.position.z)
	var p: Dictionary = places[id]
	if p["quest"] != "":
		GameState.quest_set(p["quest"], int(p["quest_stage"]))
	if p["location"] == "town":
		GameState.town_pos = p["arrive"]
		GameState.town_id = id
	else:
		GameState.leader_pos = p["arrive"]
	await GameState.go_to(p["location"])


# --- waystones -------------------------------------------------------------------------

## The world map waystone the party stands beside (in an open region), or "".
func _waystone_near() -> String:
	for id: String in STONES:
		var p: Vector3 = STONES[id]["position"]
		if Vector2(p.x - leader.position.x, p.z - leader.position.z).length() < WAYSTONE_RADIUS \
				and terrain.is_open(STONES[id]["region"]):
			return id
	return ""


## Pray at a pilgrim's waystone [G]: the first prayer attunes it. Then the
## party can make camp there (Rest here), or travel to any other attuned
## waystone open in this act. "Not now" comes first, the safe default on a
## pad. The narration is the Gates' own later-visit line (script 21(j)).
func pray_at_waystone(id: String) -> void:
	_busy = true
	var first := GameState.attune_waystone(id)
	await GameState.say([["", "The waystone is warm under their hands."]])
	if first:
		GameState.area_banner("Waystone attuned")
	var options := waystone_options(id)
	var question := "Make camp here, or travel on?" if options.has("Travel") else "Make camp here?"
	var pick := await GameState.choose(question, options)
	if pick == 1:
		await rest_at_waystone(id)
	elif pick == 2:
		var dest := await GameState.waystone_menu(id)
		if dest != "":
			var stays := await travel_to_waystone(dest)
			if not stays:
				return
	_busy = false


## What the party can do at an attuned waystone: stay, rest, and Travel
## when another attuned waystone is open in this act.
func waystone_options(id: String) -> Array:
	var options: Array = ["Not now", "Rest here"]
	if not GameState.waystone_destinations(id).is_empty():
		options.append("Travel")
	return options


## Make camp at an attuned waystone [G]: a night's rest by a small fire,
## free, like Hosea's inn without the price (full HP and Vigor, Prayer +30).
## The first camp Fellowship scene that can play here plays then
## (data/fellowship/, place "camp": its pair in the party, its act, route
## and story flags holding, and its region this one or any).
func rest_at_waystone(id: String) -> void:
	if not STONES.has(id) or not GameState.waystone_attuned(id):
		return
	var was_busy := _busy
	_busy = true
	var at: Vector3 = STONES[id]["position"]
	await GameState.fade_out(0.6)
	GameState.restore_party()
	GameState.add_prayer(30)
	var fire := _pitch_camp(at)
	await GameState.fade_in(0.6)
	var scene := GameState.fellowship_scene(Fellowship.CAMP, String(STONES[id]["region"]))
	if scene != "":
		await GameState.play_fellowship(scene)
	else:
		await GameState.say([["", "The party rests. HP and Vigor restored."]])
	fire.queue_free()
	_busy = was_busy


## The camp's fire beside the party at a waystone, put out when they move on.
func _pitch_camp(stone_at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "CampRest"
	root.position = _y(stone_at + Vector3(2.2, 0, 2.0))
	add_child(root)
	EnvBuilder.flame(root, Vector3(0, 0.05, 0), 0.7, 0.6)
	EnvBuilder.fire_light(root, Vector3(0, 0.9, 0), 2.2, 8.0, false)
	return root


## Travel to a waystone. On the world map the party just moves there (the
## land around it is built first, behind a fade); a town or the Gates
## changes the scene. True when the party stays on this map.
func travel_to_waystone(id: String) -> bool:
	if not Waystones.WAYSTONES.has(id):
		return true
	if Waystones.WAYSTONES[id]["location"] != "world":
		GameState.travel_to_waystone(id)
		return false
	await GameState.fade_out(0.35)
	jump_to(Waystones.arrival(id))
	await GameState.fade_in(0.45)
	return true


## Put the party at a point on the map at once: the region under it is
## built now, the streamer loads its neighbours, and the camera, the look
## and the region's name follow.
func jump_to(at: Vector3) -> void:
	leader.position = _y(at)
	leader.seed_trail(Vector3(0, 0, 1))
	var slot := 1
	for f in followers:
		if is_instance_valid(f):
			f.position = _y(leader.position + Vector3(0, 0, slot * 1.3))
		slot += 1
	_last_ok = leader.position
	_last_pos = Vector3.INF
	var here := terrain.region_at(at.x, at.z)
	streamer.update(leader.position)
	if here != "":
		streamer.build_now(here)
		if here != region:
			_enter_region(here)
		_show_look(terrain.dressing_of(here), true)
	_place_camera(true)
	GameState.world_pos = Vector3(leader.position.x, 0, leader.position.z)


# --- fishing -----------------------------------------------------------------------------

## The fishing spot the party stands beside (a Fishing_<id> marker that a
## region builder raised, scripts/world/region.gd), or null.
func _fishing_near() -> Node3D:
	if leader == null:
		return null
	for n: Node in get_tree().get_nodes_in_group("fishing_spot"):
		var s := n as Node3D
		if s != null and is_ancestor_of(s) and Vector2(s.global_position.x - leader.position.x,
				s.global_position.z - leader.position.z).length() < FISHING_RADIUS:
			return s
	return null


## Cast a line at a spot [G] (content scope, Fishing): the minigame runs over
## the map (scripts/ui/fishing.gd), and the party stays put until it closes.
func start_fishing(spot: Node3D) -> FishingGame:
	_busy = true
	var game: FishingGame = FishingGame.new()
	game.name = "Fishing"
	game.water = String(spot.get_meta("water", "lake"))
	game.spot_name = String(spot.get_meta("label", ""))
	game.finished.connect(_on_fishing_done)
	add_child(game)
	return game


func _on_fishing_done(_result: String, _fish: String) -> void:
	_busy = false


# --- hidden sets -------------------------------------------------------------------------

## Lost Coins and Empty Jars on the map (scripts/field/hidden_finds.gd), in
## the regions open in this act. Their prompts share the map's prompt line.
func _add_finds() -> void:
	finds = HiddenFinds.new()
	finds.name = "HiddenFinds"
	add_child(finds)
	var busy := func() -> bool: return _busy
	var region_open := func(r: String) -> bool: return terrain.is_open(r)
	finds.setup("world", "", leader, height, _prompt, busy, region_open)


# --- HUD ----------------------------------------------------------------------------

## Minimap markers: Bethabara and the crater, the passes out of the
## region, quest spots, and anything standing on the map that wants a word
## (Uniques, the pack leader).
func _minimap_markers() -> Array:
	var out: Array = []
	for id: String in places:
		out.append([places[id]["map_pos"], places[id]["marker_color"], "door"])
	if region != "":
		for p: Array in terrain.passes_of(region):
			out.append([p[0], UiTheme.PARCHMENT, "door"])
	for id: String in spots:
		out.append([spots[id][1], UiTheme.GOLD, "star"])
	for e in enemies:
		if is_instance_valid(e):
			out.append([(e as Node3D).global_position, Color(0.9, 0.25, 0.2), "star"])
	# Waystones in open regions: pale blue once attuned, grey before.
	for id: String in STONES:
		if terrain.is_open(STONES[id]["region"]):
			out.append([STONES[id]["position"], Color(0.65, 0.8, 1.0) if GameState.waystone_attuned(id) else Color(0.5, 0.52, 0.56), "dot"])
	# Fishing spots in the regions built around the party.
	for n: Node in get_tree().get_nodes_in_group("fishing_spot"):
		if is_ancestor_of(n):
			out.append([(n as Node3D).global_position, PixelArt.ramp_color("sky", 3), "dot"])
	var goal: Variant = objective_target()
	if goal is Vector3:
		out.append([goal, UiTheme.GOLD, "objective"])
	return out


## The objective marker's point on the map (scripts/ui/objective_marker.gd):
## where the current objective's stage target stands, the place's model for
## a target inside a town or dungeon, or the pass toward it when it lies in
## a neighbouring region (the cliffs are in the way). null when there is no
## target, or the target is the region the party already stands in.
func objective_target() -> Variant:
	var target := GameState.current_target()
	if target == "" or leader == null:
		return null
	var parts := ObjectiveMarker.parse(target)
	var there := ""
	var at := Vector3.INF
	if parts[0] == "region" and parts.size() == 2:
		there = parts[1]
		if there == region or not WorldTerrain.REGIONS.has(there):
			return null
		at = WorldTerrain.tile_center(WorldTerrain.REGIONS[there]["tile"])
	else:
		var p: Variant = ObjectiveMarker.world_point(target, objective_spots())
		if not (p is Vector3):
			return null
		at = p
		there = terrain.region_at(at.x, at.z)
	if there != region and region != "":
		for ps: Array in terrain.passes_of(region):
			if ps[1] == there:
				at = ps[0]
				break
	return _y(at)


## The quest spots a stage target can name on the map ("spot:<id>"), id ->
## position: where the lost ewe strays, Tamsin's camp, and the pack leader
## (where it prowls now, while it stands on the map).
func objective_spots() -> Dictionary:
	var out := {"ewe": EWE_POS, "tamsin": TAMSIN_CAMP, "pack_leader": PACK_POS}
	for e in enemies:
		if is_instance_valid(e) and e.encounter == "quest_pack_leader":
			out["pack_leader"] = (e as Node3D).global_position
	return out


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	_hud.add_child(UiTheme.vignette())
	_title = UiTheme.label(region_name(), 30, UiTheme.GOLD, "bold")
	_title.position = Vector2(36, 24)
	_hud.add_child(_title)
	_hud.add_child(GameState.objective_label())
	_place_label = UiTheme.label("", 36, UiTheme.PARCHMENT, "bold")
	_place_label.anchor_left = 0.0
	_place_label.anchor_right = 1.0
	_place_label.anchor_top = 0.6
	_place_label.anchor_bottom = 0.65
	_place_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_place_label)
	_prompt = UiTheme.label("", 30, Color(1.0, 0.88, 0.6), "bold")
	_prompt.anchor_left = 0.0
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.66
	_prompt.anchor_bottom = 0.7
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_prompt)
	var mm := Minimap.new()
	_hud.add_child(mm)
	mm.setup(leader, 70.0)
	mm.markers_fn = _minimap_markers
	var marker := ObjectiveMarker.new()
	_hud.add_child(marker)
	marker.setup(self, leader)
	var chatter := Chatter.new()
	add_child(chatter)
	chatter.setup("world", leader, _walkers, {})
	var hint := UiTheme.label("%s  Camp menu     %s  Map" % [GameState.btn("menu"), GameState.btn("minimap")], 24, UiTheme.DIM)
	hint.anchor_left = 0.0
	hint.anchor_right = 0.98
	hint.anchor_top = 0.95
	hint.anchor_bottom = 0.99
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(hint)


## Who is walking for which party member, for chatter bubbles.
func _walkers() -> Dictionary:
	var d := {}
	if is_instance_valid(leader):
		d[leader.member_id] = leader
	for f in followers:
		if is_instance_valid(f):
			d[(f as FieldWalker).member_id] = f
	return d
