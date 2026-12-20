extends Node3D
## Bethabara: a walled town of the Way on the Dry River, on a golden late
## afternoon. The prologue is the last green, living place the party sees:
## every realm below is darker than the one before.
##
## The hub of the slice, in the classic action JRPG manner: walk the party around,
## talk to people (AI-written lines when that option is on), buy supplies
## from Lydia, rest and save at Hosea's inn (with a Fellowship scene the
## first night), and leave by the north gate onto the world map.
## The prologue plays the first time a new game arrives here.
##
## The same scene builds any town of the Way (content scope, Phase 2:
## generic towns): GameState.town_id names the place (data/places/), and the
## scene builds its layout (data/town_layouts/) and townsfolk (data/npcs/).
## Bethabara's prologue, inn, shop, waystone and hand-written talk run only
## in Bethabara; townsfolk elsewhere speak the lines in their files.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const Npc := preload("res://scripts/town/npc.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const Chatter := preload("res://scripts/ui/chatter.gd")
const Content := preload("res://scripts/data/content.gd")
const Places := preload("res://scripts/data/places.gd")
const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
const LayoutData := preload("res://scripts/data/res/town_layout_data.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const HiddenFinds := preload("res://scripts/field/hidden_finds.gd")
const Collectibles := preload("res://scripts/data/collectibles.gd")

## This town's file (data/places/bethabara.tres): its name, townsfolk, shop,
## inn price, Fellowship scenes and chatter place.
static var PLACE: Dictionary = Places.PLACES.get("bethabara", {})
static var INN_COST: int = int(PLACE.get("inn_cost", 10))
## This town's layout (data/town_layouts/, named by the place file's
## `layout`): ground, buildings, props, walls and gates, lamps, trees and
## grass, its exit and its waystone. _build_world() builds whatever it lists.
## EXIT_Z and WAYSTONE below match it (the smoke test checks they do).
static var LAYOUT: Dictionary = Content.town_layout(String(PLACE.get("layout", "bethabara")))

const EXIT_Z := -25.0
## The town's waystone by the north gate [G]: once the party has prayed at the
## Gates' waystone, it carries them straight back down (script 21(m), return routes).
const WAYSTONE := Vector3(5.5, 0, -19.0)

## id: [sprite sheet, name, position, persona for AI dialogue], loaded from
## the resource files in res://data/npcs/bethabara/ (one NpcData per file),
## the folder the town's place file names.
var PEOPLE: Dictionary = Content.npcs(PLACE.get("npcs", "bethabara"))

## Townsfolk whose lines Bethabara's script writes by hand (they turn on
## story flags). Everyone else, and everyone in other towns, speaks from
## their file (NpcData.talk and post).
const HAND_WRITTEN := ["miriam", "hosea", "lydia", "bram", "pell", "joss", "ezra", "hannah"]

## The town this scene built (GameState.town_id, or Bethabara for an unknown
## id), where its way out is (the first exit's line, in z), its waystone
## (Vector3.INF when it has none), how far south the camera follows, and what
## its townsfolk say from their files: id -> NpcData.to_talk().
var town_id := "bethabara"
var exit_z := EXIT_Z
var waystone_at := WAYSTONE
var camera_max_z := 7.5
var folk_talk := {}

var leader: FieldWalker
var followers: Array[FieldWalker] = []
var people := {}
var camera: Camera3D
var menu: CampMenu
var lights: Array[OmniLight3D] = []

var _hud: CanvasLayer
var _prompt: Label
var _busy := false
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _shop: Control
## The Lost Coins and Empty Jars in this town (data/collectibles/).
var finds: HiddenFinds


func _ready() -> void:
	load_town(GameState.town_id)
	GameState.location = "town"
	GameState.place_name = PLACE.get("name", "Bethabara")
	_rng.seed = 31
	_build_world()
	_spawn_people()
	_spawn_party()
	_build_hud()
	_add_finds()
	menu = CampMenu.new()
	add_child(menu)
	if GameState.flags.get("prologue", false) or not is_bethabara():
		GameState.area_banner(GameState.place_name)
	_place_camera(true)
	if not is_bethabara():
		return
	if not GameState.flags.get("prologue", false):
		_prologue.call_deferred()
	elif GameState.flags.get("epilogue", false) and not GameState.flags.get("reunion", false):
		_reunion.call_deferred()


## Switches the town tables (PLACE, INN_COST, LAYOUT, FELLOWSHIP) to a town
## place's files; Bethabara's for an id that names no town. The scene calls
## it as it starts (load_town); the tables hold Bethabara's until then.
static func use_town(id: String) -> void:
	var place: Dictionary = Places.PLACES.get(id, {})
	if place.get("location", "") != "town":
		place = Places.PLACES.get("bethabara", {})
	PLACE = place
	INN_COST = int(PLACE.get("inn_cost", 10))
	LAYOUT = Content.town_layout(String(PLACE.get("layout", "")))
	FELLOWSHIP = Content.fellowship(String(PLACE.get("fellowship", "")))


## Loads the town to build: its tables (use_town), townsfolk and their
## lines, way out, waystone and camera limit.
func load_town(id: String) -> void:
	use_town(id)
	var place: Dictionary = Places.PLACES.get(id, {})
	town_id = id if place.get("location", "") == "town" else "bethabara"
	var folk := String(PLACE.get("npcs", ""))
	PEOPLE = Content.npcs(folk)
	folk_talk = Content.npc_talk(folk)
	exit_z = EXIT_Z
	var exits: Array = LAYOUT.get("exits", [])
	if not exits.is_empty():
		var first: Dictionary = exits[0]
		var line: Vector3 = first.get("pos", Vector3(0, 0, EXIT_Z))
		exit_z = line.z
	waystone_at = LayoutData.waystone(LAYOUT)
	camera_max_z = float(LAYOUT.get("camera_max_z", 7.5))


func is_bethabara() -> bool:
	return town_id == "bethabara"


# --- world --------------------------------------------------------------------

## Which way a piece looks, as a turn about y: every building, stall and gate
## is drawn with its door, front or inner face toward the south (+z, away from
## the north gate) and turned from there.
const FACING := {"south": 0.0, "east": PI * 0.5, "north": PI, "west": -PI * 0.5}


## Builds the town from its layout file (LAYOUT, data/town_layouts/): the sky
## and sun, the ground, buildings, props, walls, gates and lamps, then the
## trees and grass, each list in its file's order. Pieces with an id are named
## after it ("inn" -> Inn, "north_gate" -> NorthGate), the rest by kind and
## number (House0, Tree12), so scripts and tests can find them.
func _build_world() -> void:
	var lay: Dictionary = LAYOUT
	_rng.seed = int(lay.get("rng_seed", 31))
	add_child(EnvBuilder.make_environment(String(lay.get("environment", "town"))))
	var sun_color: Color = lay.get("sun_color", Color(1.0, 0.86, 0.66))
	var sun := EnvBuilder.sun(self, float(lay.get("sun_energy", 1.5)), sun_color)
	var sun_rot: Vector3 = lay.get("sun_rotation", Vector3(-32, -50, 0))
	sun.rotation_degrees = sun_rot
	_sky_dressing()
	for g: Dictionary in lay.get("grounds", []):
		EnvBuilder.plane(self, g["size"], g["pos"], String(g.get("mat", "grass")))
	var counts := {}
	for b: Dictionary in lay.get("buildings", []):
		_name_piece(_building(b), b, String(b.get("style", "house")), counts)
	for p: Dictionary in lay.get("props", []):
		_name_piece(_prop(p), p, String(p.get("kind", "prop")), counts)
	for w: Dictionary in lay.get("walls", []):
		var size: Vector3 = w["size"]
		var foot: Vector3 = w["pos"]
		EnvBuilder.box(self, size, foot + Vector3(0, size.y * 0.5, 0), String(w.get("mat", "ashlar")), true)
	for g: Dictionary in lay.get("gates", []):
		_name_piece(_gate(g), g, "gate", counts)
	for l: Dictionary in lay.get("lamps", []):
		match String(l.get("kind", "lamp_post")):
			"lamp_post":
				_lamp_post(l["pos"])
			_:
				push_warning("town layout: unknown lamp kind %s" % l.get("kind", ""))
	_greenery(lay)


## The layout's trees, then its grass and wildflowers wherever the cobbles
## stop (olive yards, cypresses along the walls, an avenue beyond the gate).
func _greenery(lay: Dictionary) -> void:
	var n := 0
	for e: Dictionary in lay.get("trees", []):
		var at: Vector3 = e["pos"]
		var jitter: Vector2 = e.get("jitter", Vector2.ZERO)
		if jitter.x != 0.0:
			at.x += _rng.randf_range(-jitter.x, jitter.x)
		if jitter.y != 0.0:
			at.z += _rng.randf_range(-jitter.y, jitter.y)
		var h: Variant = e.get("height", 6.0)
		var height: float = _rng.randf_range(h.x, h.y) if h is Vector2 else float(h)
		var tree := EnvBuilder.tree(self, at, height, _rng, String(e.get("kind", "oak")), bool(e.get("collide", true)))
		tree.name = "Tree%d" % n
		n += 1
	var clear: Array = lay.get("clearings", [])
	var pts := PackedVector3Array()
	for patch: Dictionary in lay.get("grass", []):
		var area: Rect2 = patch["area"]
		var want := int(patch.get("count", 0))
		var most := int(patch.get("tries", want))
		var kept := 0
		var tries := 0
		while kept < want and tries < most:
			tries += 1
			var p := Vector3(_rng.randf_range(area.position.x, area.end.x), 0.0, _rng.randf_range(area.position.y, area.end.y))
			if _in_clearing(p, clear):
				continue
			pts.append(p)
			kept += 1
	if not pts.is_empty():
		EnvBuilder.grass(self, pts, _rng, float(lay.get("flowers", 0.12)))


## Whether a point stands strictly inside any of the clearings (Rect2s in x and z).
static func _in_clearing(p: Vector3, clearings: Array) -> bool:
	for r: Rect2 in clearings:
		if p.x > r.position.x and p.x < r.end.x and p.z > r.position.y and p.z < r.end.y:
			return true
	return false


## Names a built piece after its layout entry's id, or its kind and a number.
func _name_piece(node: Node, entry: Dictionary, kind: String, counts: Dictionary) -> void:
	if node == null:
		return
	var id := String(entry.get("id", ""))
	if id != "":
		node.name = id.to_pascal_case()
		return
	var k: int = counts.get(kind, 0)
	counts[kind] = k + 1
	node.name = "%s%d" % [kind.to_pascal_case(), k]


## One building from its layout entry (house, inn or chapel).
func _building(b: Dictionary) -> Node3D:
	var pos: Vector3 = b["pos"]
	var rot: float = FACING.get(b.get("faces", "south"), 0.0)
	var size: Vector2 = b.get("size", Vector2(6, 6))
	var roof := String(b.get("roof", "shingles"))
	match String(b.get("style", "house")):
		"inn":
			return _inn(pos, size, rot, float(b.get("wall_h", 6.5)), String(b.get("wall", "ashlar")), roof)
		"chapel":
			return _chapel(pos, rot)
		"house":
			return _house(pos, size, rot, float(b.get("wall_h", 4.2)), String(b.get("wall", "plaster")), roof)
	push_warning("town layout: unknown building style %s" % b.get("style", ""))
	return null


## One prop from its layout entry (well, stall, waystone, sheepfold, junk
## heap, sling targets or loom).
func _prop(p: Dictionary) -> Node3D:
	var pos: Vector3 = p["pos"]
	var rot: float = FACING.get(p.get("faces", "south"), 0.0)
	match String(p.get("kind", "")):
		"well":
			return _well(pos, rot)
		"stall":
			return _stall(pos, rot)
		"waystone":
			return _waystone(pos)
		"fold":
			return _fold(pos, rot, float(p.get("radius", 4.0)), int(p.get("sheep", 6)))
		"junk":
			return _junk(pos, rot)
		"targets":
			return _targets(pos, rot)
		"loom":
			return _loom(pos, rot)
	push_warning("town layout: unknown prop kind %s" % p.get("kind", ""))
	return null


## What the layout hangs in the sky: a floating city, a false seraph's light.
func _sky_dressing() -> void:
	for s: Dictionary in LAYOUT.get("sky", []):
		match String(s.get("kind", "")):
			"city":
				# Aurelion, the Concord's city, hanging in the sky to the north [G].
				_sky_city(self, s["pos"], float(s.get("scale", 1.0)))
			"beam":
				_seraph_beam(s["pos"])


## The false seraph light on the southern horizon, where Ezra kneels [G].
func _seraph_beam(pos: Vector3) -> void:
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 3.0
	cyl.height = 90.0
	beam.mesh = cyl
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.albedo_color = Color(1.0, 0.95, 0.8, 0.25)
	beam.material_override = bm
	beam.position = pos
	add_child(beam)


## A floating Concord city: a lit spire cluster on an inverted cone.
static func _sky_city(parent: Node3D, pos: Vector3, scale_k: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_k
	parent.add_child(root)
	var hull := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 14.0
	cone.bottom_radius = 1.0
	cone.height = 12.0
	hull.mesh = cone
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.07)
	dark.emission_enabled = true
	dark.emission = Color(0.1, 0.12, 0.2)
	dark.emission_energy_multiplier = 0.4
	hull.material_override = dark
	root.add_child(hull)
	var lit := StandardMaterial3D.new()
	lit.albedo_color = Color(0.2, 0.2, 0.25)
	lit.emission_enabled = true
	lit.emission = Color(0.75, 0.85, 1.0)
	lit.emission_energy_multiplier = 2.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 18:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 11.0)
		var h := rng.randf_range(3.0, 16.0)
		var tower := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(rng.randf_range(1.0, 2.4), h, rng.randf_range(1.0, 2.4))
		tower.mesh = bx
		tower.material_override = lit if i % 3 == 0 else dark
		tower.position = Vector3(cos(a) * r, 6.0 + h * 0.5, sin(a) * r)
		root.add_child(tower)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.7, 0.8, 1.0)
	glow.light_energy = 2.0
	glow.omni_range = 40.0
	glow.position = Vector3(0, -6, 0)
	root.add_child(glow)


func _house(pos: Vector3, size: Vector2, rot: float, wall_h: float, mat: String = "plaster", roof: String = "shingles") -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	# Stone footing, plaster walls, a dark timber frame.
	EnvBuilder.box(root, Vector3(size.x + 0.3, 0.8, size.y + 0.3), Vector3(0, 0.4, 0), "ashlar", true)
	EnvBuilder.box(root, Vector3(size.x, wall_h, size.y), Vector3(0, wall_h * 0.5 + 0.4, 0), mat, true)
	for x: float in [-size.x * 0.5, 0.0, size.x * 0.5]:
		for z: float in [-size.y * 0.5, size.y * 0.5]:
			EnvBuilder.box(root, Vector3(0.3, wall_h, 0.3), Vector3(x, wall_h * 0.5 + 0.4, z), "planks")
	for z: float in [-size.y * 0.5, size.y * 0.5]:
		EnvBuilder.box(root, Vector3(size.x + 0.2, 0.3, 0.32), Vector3(0, wall_h * 0.55 + 0.4, z), "planks")
		EnvBuilder.box(root, Vector3(size.x + 0.2, 0.3, 0.32), Vector3(0, wall_h + 0.3, z), "planks")
	EnvBuilder.roof(root, Vector3(0, wall_h + 0.4, 0), size.x, size.y, size.y * 0.55, 0.0, roof)
	# Windows glowing with lamplight, and a door on the front (+z).
	for k: int in [-1, 1]:
		var w := EnvBuilder.box(root, Vector3(0.9, 1.0, 0.1), Vector3(k * size.x * 0.28, wall_h * 0.45 + 0.6, size.y * 0.5 + 0.06), "window")
		w.name = "Window"
		EnvBuilder.box(root, Vector3(0.9, 1.0, 0.1), Vector3(k * size.x * 0.28, wall_h * 0.45 + 0.6, -size.y * 0.5 - 0.06), "window")
	var door := EnvBuilder.box(root, Vector3(1.2, 2.2, 0.15), Vector3(0, 1.5, size.y * 0.5 + 0.08), "planks")
	door.name = "Door"
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 1.2
	l.omni_range = 5.0
	l.position = Vector3(0, 1.8, size.y * 0.5 + 1.0)
	root.add_child(l)
	lights.append(l)
	# A chimney with smoke.
	var cx := size.x * 0.3
	EnvBuilder.box(root, Vector3(0.8, 2.2, 0.8), Vector3(cx, wall_h + size.y * 0.4, -size.y * 0.15), "ashlar")
	root.add_child(EnvBuilder.smoke(Vector3(cx, wall_h + size.y * 0.4 + 1.3, -size.y * 0.15), Vector3(0.2, 0.1, 0.2), 10, Color(0.3, 0.3, 0.33, 0.3), 1.4))
	return root


## The inn: a stone house with a sign hanging over its door and a torch on
## each side of it.
func _inn(pos: Vector3, size: Vector2 = Vector2(8, 9), rot: float = PI * 0.5, wall_h: float = 6.5, mat: String = "ashlar", roof: String = "shingles") -> Node3D:
	var root := _house(pos, size, rot, wall_h, mat, roof)
	var front := size.y * 0.5
	# A hanging sign: a loaf and a cup.
	EnvBuilder.box(root, Vector3(0.12, 0.12, 2.0), Vector3(3.0, 4.2, front + 0.9), "iron")
	var sign_ := EnvBuilder.box(root, Vector3(1.3, 0.9, 0.08), Vector3(3.0, 3.5, front + 1.7), "planks")
	sign_.rotation.y = PI * 0.5
	EnvBuilder.wall_torch(root, Vector3(-2.2, 3.0, front + 0.1), 0.0, Graphics.want("shadows_many"))
	EnvBuilder.wall_torch(root, Vector3(2.2, 3.0, front + 0.1), 0.0)
	return root


func _chapel(pos: Vector3, rot: float = -PI * 0.5) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	EnvBuilder.box(root, Vector3(8, 0.8, 12), Vector3(0, 0.4, 0), "ashlar", true)
	EnvBuilder.box(root, Vector3(7, 7, 11), Vector3(0, 4.3, 0), "ashlar", true)
	EnvBuilder.roof(root, Vector3(0, 7.8, 0), 11.0, 7.0, 5.0, PI * 0.5, "shingles")
	# Bell tower with a pointed spire and a plain cross.
	EnvBuilder.box(root, Vector3(3, 12, 3), Vector3(0, 6.4, 6.5), "ashlar", true)
	EnvBuilder.cylinder(root, 0.0, 2.1, 5.0, Vector3(0, 14.9, 6.5), "shingles", 4)
	EnvBuilder.box(root, Vector3(0.25, 2.2, 0.25), Vector3(0, 18.4, 6.5), "gold")
	EnvBuilder.box(root, Vector3(1.2, 0.25, 0.25), Vector3(0, 18.8, 6.5), "gold")
	# Lancet windows lit from inside, and a pointed doorway.
	for z: float in [-3.0, 0.0, 3.0]:
		for k: int in [-1, 1]:
			EnvBuilder.box(root, Vector3(0.1, 2.6, 0.9), Vector3(k * 3.56, 4.0, z), "window")
	EnvBuilder.arch(root, Vector3(0, 0.8, 8.1), 2.2, 4.4, 0.6, 0.0, "ashlar")
	EnvBuilder.box(root, Vector3(2.2, 3.0, 0.15), Vector3(0, 2.3, 8.05), "planks")
	EnvBuilder.wall_torch(root, Vector3(-1.9, 3.4, 8.0), 0.0, Graphics.want("shadows_many"))
	EnvBuilder.wall_torch(root, Vector3(1.9, 3.4, 8.0), 0.0)
	var inside := OmniLight3D.new()
	inside.light_color = Color(1.0, 0.75, 0.45)
	inside.light_energy = 1.5
	inside.omni_range = 9.0
	inside.position = Vector3(0, 3.0, 0)
	root.add_child(inside)
	return root


func _well(pos: Vector3, rot: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	EnvBuilder.cylinder(root, 1.3, 1.4, 1.0, Vector3(0, 0.5, 0), "ashlar", 12)
	var water := EnvBuilder.cylinder(root, 1.05, 1.05, 0.05, Vector3(0, 0.8, 0), "iron", 12)
	water.material_override = EnvBuilder.material("rig_dark")
	for k: int in [-1, 1]:
		EnvBuilder.box(root, Vector3(0.2, 2.6, 0.2), Vector3(k * 1.2, 1.8, 0), "planks")
	EnvBuilder.box(root, Vector3(2.8, 0.2, 0.2), Vector3(0, 3.0, 0), "planks")
	# A little pitched roof of two plank boards.
	for k: int in [-1, 1]:
		var board := EnvBuilder.box(root, Vector3(3.0, 0.12, 1.5), Vector3(0, 3.45, k * 0.55), "planks")
		board.rotation.x = k * 0.62
	EnvBuilder.solid(root, Vector3(2.6, 2, 2.6), Vector3(0, 1, 0))
	return root


func _waystone(pos: Vector3 = WAYSTONE) -> Node3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_to_group("waystone")
	add_child(body)
	EnvBuilder.box(body, Vector3(1.4, 0.35, 1.4), Vector3(0, 0.17, 0), "ashlar")
	var stone := EnvBuilder.cylinder(body, 0.3, 0.52, 1.9, Vector3(0, 1.3, 0), "waystone", 6)
	stone.rotation.y = 0.5
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.6
	cs.height = 2.0
	shape.shape = cs
	shape.position.y = 1.0
	body.add_child(shape)
	var light := OmniLight3D.new()
	light.light_color = Color(0.65, 0.8, 1.0)
	light.light_energy = 1.2
	light.omni_range = 5.0
	light.position.y = 2.3
	body.add_child(light)
	return body


func _near_waystone() -> bool:
	return waystone_at != Vector3.INF and leader.position.distance_to(waystone_at) < 2.6


## Down the return route to the Gates' waystone, once it has been found.
## Using the waystone attunes it (data/waystones/bethabara.tres), and once
## other waystones are attuned it also offers Travel to them.
func waystone_travel() -> void:
	_busy = true
	GameState.attune_waystone("bethabara")
	if not GameState.flags.get("waystone_seen", false):
		await GameState.say([["", "A pilgrim's waystone, its top worn smooth by hands. The road it marks runs north, to the crater."]])
		var went := await _waystone_travel_menu()
		if not went:
			_busy = false
		return
	var options: Array = ["Descend", "Not now"]
	if _waystone_has_travel():
		options = ["Descend", "Travel", "Not now"]
	var pick := await GameState.choose("Take the return route down to the Gates' waystone?", options)
	if pick == 0:
		GameState.leader_pos = GameState.WAYSTONE_POS + Vector3(0, 0, 2.5)
		GameState.go_to("gates")
		return
	if String(options[pick]) == "Travel":
		var travelled := await _waystone_travel_menu()
		if travelled:
			return
	_busy = false


## Attuned waystones to travel to from here, besides the Gates' (which the
## return route's "Descend" already offers).
func _waystone_has_travel() -> bool:
	var dest := GameState.waystone_destinations("bethabara")
	dest.erase("gates_camp")
	return not dest.is_empty()


## The Travel list at Bethabara's waystone. True when the party leaves.
func _waystone_travel_menu() -> bool:
	var dest := await GameState.waystone_menu("bethabara", ["gates_camp"])
	if dest == "":
		return false
	GameState.travel_to_waystone(dest)
	return true


func _stall(pos: Vector3, rot: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	var counter := EnvBuilder.box(root, Vector3(4.0, 1.0, 1.4), Vector3(0, 0.5, -0.8), "planks", true)
	counter.name = "Counter"
	for k: int in [-1, 1]:
		EnvBuilder.box(root, Vector3(0.15, 2.8, 0.15), Vector3(k * 1.9, 1.4, 0.4), "planks")
		EnvBuilder.box(root, Vector3(0.15, 3.2, 0.15), Vector3(k * 1.9, 1.6, -1.4), "planks")
	var awning := EnvBuilder.box(root, Vector3(4.4, 0.08, 2.4), Vector3(0, 3.0, -0.5), "cloth_red")
	awning.rotation.x = -0.2
	# Bolts of purple cloth and baskets of bread.
	for i in 3:
		var bolt := EnvBuilder.cylinder(root, 0.22, 0.22, 1.0, Vector3(-1.2 + i * 0.5, 1.2, -0.8), "cloth_red", 8)
		bolt.rotation.z = PI * 0.5
		bolt.material_override = _purple()
	EnvBuilder.cylinder(root, 0.4, 0.3, 0.35, Vector3(1.1, 1.17, -0.8), "planks", 8)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.35)
	l.light_energy = 1.6
	l.omni_range = 6.0
	l.position = Vector3(0, 2.4, 0.5)
	root.add_child(l)
	lights.append(l)
	return root


static var _purple_mat: StandardMaterial3D

static func _purple() -> StandardMaterial3D:
	if _purple_mat == null:
		_purple_mat = StandardMaterial3D.new()
		_purple_mat.albedo_color = Color(0.36, 0.08, 0.34)
		_purple_mat.roughness = 0.9
	return _purple_mat


## A dry-stone sheepfold (script 02, 2(b)) [G]: a ring of low wall with a
## gap toward its front (+z), a post on each side of the gap and an open
## hurdle, and the flock grazing inside (the ewe's sheet; Luke 15:4 [S]).
## The flock is placed by its own generator, so the trees and grass that
## follow grow the same whatever the layout's folds hold.
func _fold(pos: Vector3, rot: float, radius: float, sheep: int) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	var n := 18
	var seg := radius * TAU / float(n) + 0.15
	for i in n:
		var a := TAU * i / float(n)
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.3:
			continue
		var at := Vector3(cos(a), 0, sin(a)) * radius
		EnvBuilder.box(root, Vector3(seg, 1.1, 0.6), at + Vector3(0, 0.55, 0), "ashlar", true, -a - PI * 0.5)
	for k: int in [-1, 1]:
		var a := PI * 0.5 + k * 0.36
		EnvBuilder.box(root, Vector3(0.22, 1.5, 0.22), Vector3(cos(a), 0, sin(a)) * radius + Vector3(0, 0.75, 0), "planks")
	var hurdle := EnvBuilder.box(root, Vector3(1.8, 0.9, 0.08), Vector3(radius * 0.55, 0.5, radius + 0.6), "planks")
	hurdle.rotation.y = 0.5
	var r := RandomNumberGenerator.new()
	r.seed = 1515
	for i in sheep:
		var ang := r.randf() * TAU
		var d := sqrt(r.randf()) * radius * 0.62
		var rig := SpriteRig.new()
		rig.name = "Sheep%d" % i
		root.add_child(rig)
		rig.setup(PixelArt.sheet("ewe"), 0.026, 0.4)
		rig.position = Vector3(cos(ang) * d, 0, sin(ang) * d)
		rig.play([0, 1], r.randf_range(0.9, 1.6))
		rig.set_flip(r.randf() < 0.5)
	return root


## The heap of Concord junk behind the smithy where Pell sits (script 02,
## 2(c)) [G]: drone legs, a cracked hull plate, a cooking pot that was a
## helmet, on a mound of scrap.
func _junk(pos: Vector3, rot: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	var mound := EnvBuilder.cylinder(root, 0.6, 1.5, 0.9, Vector3(0, 0.45, 0), "rig_dark", 7)
	mound.name = "Mound"
	EnvBuilder.solid(root, Vector3(2.8, 1.2, 2.8), Vector3(0, 0.6, 0))
	var plate := EnvBuilder.box(root, Vector3(1.8, 0.08, 1.2), Vector3(-0.3, 1.0, 0.2), "rig")
	plate.name = "HullPlate"
	plate.rotation = Vector3(0.5, 0.4, 0.25)
	for k in 3:
		var leg := EnvBuilder.cylinder(root, 0.05, 0.07, 1.4, Vector3(0.5 - k * 0.45, 1.1, -0.4 + k * 0.3), "iron", 6)
		leg.rotation = Vector3(0.6 - k * 0.5, 0.0, 0.7 - k * 0.6)
	var helm := EnvBuilder.cylinder(root, 0.22, 0.32, 0.3, Vector3(0.7, 1.0, 0.6), "rig", 8)
	helm.name = "Helmet"
	return root


## The Sling Gallery behind the chapel (content scope; script 02, 2(c))
## [G]: three straw targets on posts, their faces toward the front (+z),
## and a plank on the ground to throw from.
func _targets(pos: Vector3, rot: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	for k: int in [-1, 0, 1]:
		var x := k * 3.0
		EnvBuilder.box(root, Vector3(0.18, 1.6, 0.18), Vector3(x, 0.8, 0), "planks", true)
		var face := EnvBuilder.cylinder(root, 0.55, 0.55, 0.12, Vector3(x, 1.5, 0.12), "cloth_tan", 12)
		face.name = "Target%d" % (k + 1)
		face.rotation.x = PI * 0.5
		var eye := EnvBuilder.cylinder(root, 0.18, 0.18, 0.13, Vector3(x, 1.5, 0.13), "cloth_red", 10)
		eye.rotation.x = PI * 0.5
	EnvBuilder.box(root, Vector3(7.0, 0.08, 0.25), Vector3(0, 0.04, 2.2), "planks")
	return root


## A weaver's loom out in the street (content scope: Harrowmere's weaver)
## [G]: a timber frame with a half-woven blue cloth.
func _loom(pos: Vector3, rot: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	for k: int in [-1, 1]:
		EnvBuilder.box(root, Vector3(0.15, 1.8, 0.15), Vector3(k * 0.9, 0.9, 0), "planks")
		EnvBuilder.box(root, Vector3(0.15, 0.15, 1.0), Vector3(k * 0.9, 0.5, 0.35), "planks")
	EnvBuilder.box(root, Vector3(2.0, 0.12, 0.12), Vector3(0, 1.75, 0), "planks")
	EnvBuilder.box(root, Vector3(2.0, 0.12, 0.12), Vector3(0, 0.55, 0.7), "planks")
	var cloth := EnvBuilder.box(root, Vector3(1.6, 1.0, 0.03), Vector3(0, 1.2, 0.02), "cloth_blue")
	cloth.name = "Cloth"
	EnvBuilder.solid(root, Vector3(2.0, 1.8, 1.0), Vector3(0, 0.9, 0.3))
	return root


## A gate in the town wall from its layout entry: a pointed arch between two
## stone towers, a torch on each tower's inner face, and a solid block on the
## road outside so the party leaves by the exit instead of walking on. Pieces
## stand in the town's own space (a torch's flame flickers by where it
## stands). The block is not turned: a gate in an east or west wall gives its
## block's size already turned.
func _gate(g: Dictionary) -> Node3D:
	var at: Vector3 = g["pos"]
	var rot: float = FACING.get(g.get("faces", "south"), 0.0)
	var turn := Basis(Vector3.UP, rot)
	var tower: Vector3 = g.get("tower", Vector3(3, 7, 3))
	var tower_at := float(g.get("tower_at", 4.5))
	var torch_y := float(g.get("torch_y", 4.0))
	for k: int in [-1, 1]:
		EnvBuilder.box(self, tower, at + turn * Vector3(k * tower_at, tower.y * 0.5, 0), "ashlar", true, rot)
		EnvBuilder.wall_torch(self, at + turn * Vector3(k * tower_at, torch_y, tower.z * 0.5 + 0.1), rot, k < 0 and Graphics.want("shadows_many"))
	var arch := EnvBuilder.arch(self, at, float(g.get("width", 6.0)), float(g.get("height", 8.0)), float(g.get("depth", 3.0)), rot,
		String(g.get("mat", "dark_ashlar")))
	var block: Vector3 = g.get("block", Vector3.ZERO)
	if block != Vector3.ZERO:
		EnvBuilder.solid(self, block, at + turn * Vector3(0, block.y * 0.5, float(g.get("block_z", -3.0))))
	return arch


func _lamp_post(p: Vector3) -> void:
	EnvBuilder.box(self, Vector3(0.2, 3.0, 0.2), p + Vector3(0, 1.5, 0), "iron")
	EnvBuilder.box(self, Vector3(0.5, 0.6, 0.5), p + Vector3(0, 3.2, 0), "window")
	var l := EnvBuilder.fire_light(self, p + Vector3(0, 3.3, 0), 1.8, 8.0, false)
	lights.append(l)


# --- people and party ----------------------------------------------------------------

func _spawn_people() -> void:
	for id: String in PEOPLE:
		if id == "pell" and GameState.party.has("pell"):
			continue
		var d: Array = PEOPLE[id]
		var n := Npc.new()
		add_child(n)
		n.setup(id, d[0], d[1], d[2])
		people[id] = n
	if is_bethabara() and GameState.flags.get("epilogue", false):
		var h := Npc.new()
		add_child(h)
		h.setup("hannah", "npc_hannah", "Hannah", Vector3(4.4, 0, 2.2))
		people["hannah"] = h


func _spawn_party() -> void:
	leader = FieldWalker.new()
	leader.name = "Leader"
	add_child(leader)
	leader.setup(GameState.leader_id, true)
	leader.position = GameState.town_pos
	leader.seed_trail(Vector3(0, 0, 1))
	var slot := 1
	for id: String in GameState.party_order:
		if id == GameState.leader_id:
			continue
		var f := FieldWalker.new()
		add_child(f)
		f.setup(id, false, leader, slot)
		f.position = leader.position + Vector3(0, 0, slot * 1.3)
		followers.append(f)
		slot += 1


## Lost Coins and Empty Jars in this town (scripts/field/hidden_finds.gd).
## Their prompts share the town's prompt line, after people and the waystone.
func _add_finds() -> void:
	finds = HiddenFinds.new()
	finds.name = "HiddenFinds"
	add_child(finds)
	var busy := func() -> bool: return _busy
	finds.setup(GameState.location, Collectibles.place_id(PLACE), leader, Callable(), _prompt, busy)


# --- loop ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_place_camera(false)
	for i in lights.size():
		lights[i].light_energy = lights[i].light_energy * 0.9 + (1.5 + sin(_time * 7.0 + i * 2.3) * 0.15) * 0.1
	_update_prompt()
	if _busy or not GameState.can_interact():
		return
	if leader.position.z < exit_z:
		_busy = true
		GameState.town_pos = Vector3(0, 0, exit_z + 3.0)
		GameState.go_to("world")


func _place_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 42.0
		camera.attributes = EnvBuilder.make_camera_attributes(20.0)
		add_child(camera)
	# The camera never backs into the houses along the south wall.
	var at := Vector3(leader.position.x, 0.0, minf(leader.position.z, camera_max_z))
	var focus := at + Vector3(0, 1.5, -3.0)
	var want := at + Vector3(0, 9.0, 9.5)
	camera.position = want if snap else camera.position.lerp(want, 0.08)
	camera.look_at(camera.position + (focus - want).normalized(), Vector3.UP)


func _nearest_person() -> String:
	var best := ""
	var best_d := 2.6
	for id: String in people:
		var d: float = people[id].position.distance_to(leader.position)
		if d < best_d:
			best_d = d
			best = id
	return best


func _update_prompt() -> void:
	var near := "" if _busy or not GameState.can_interact() else _nearest_person()
	_prompt.text = "" if near == "" else "%s  Talk to %s" % [GameState.btn("interact"), people[near].display_name]
	if near == "" and not _busy and GameState.can_interact() and _near_waystone():
		_prompt.text = "%s  %s" % [GameState.btn("interact"), "Descend to the Gates" if GameState.flags.get("waystone_seen", false) else "Read the waystone"]


func _unhandled_input(event: InputEvent) -> void:
	if _busy or not GameState.can_interact():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		menu.open()
	elif event.is_action_pressed("interact"):
		var near := _nearest_person()
		if near != "":
			get_viewport().set_input_as_handled()
			talk(near)
		elif _near_waystone():
			get_viewport().set_input_as_handled()
			waystone_travel()


# --- conversations --------------------------------------------------------------------

func _prologue() -> void:
	_busy = true
	GameState.flags["prologue"] = true
	await GameState.story_cards([
		"~\"And the earth opened its mouth and swallowed them up, with their households.\"\nNumbers 16:32",
		"Centuries from now, the Concord rules the stars from its shining cities.\nEarth, the Cradle, was abandoned long ago. Its survivors keep the old faith in poor walled towns, and call it the Way.",
		"Ten blazing seraphs came down out of the sky over the Cradle, promising to heal the land.\nSome towns knelt to them.",
		"Seven days ago the ground opened under Harrowmere, a town of the Way on the Dry River.\nFour hundred and twelve people went down into the earth alive.",
		"Rhys Kade, an ensign of the Concord, whose starship fell out of the sky.\nIlka Venn, a shepherd's daughter of Harrowmere, whose little brother Tobin went down with the rest.",
		"This evening they reach Bethabara, the nearest town of the Way, green and whole.\nTomorrow they go down into the crater after the swallowed.",
	])
	await GameState.say([
		["Ilka", "Bethabara. Smell that? Bread and fig trees. Half of Harrowmere's farm folk are sleeping in its barns."],
		["Rhys", "It's green. I didn't think anything on the Cradle was still green."],
		["Ilka", "The locusts didn't touch it. \"Not any green thing.\" ...It's the last place before the crater. Everyone who's run from the dark has run here."],
		["Rhys", "Then someone here has seen the crater up close. We ask before we climb down into it."],
		["Ilka", "Lydia's here. She moved her stall from Ebenhold when the siege started. Elder Miriam keeps the chapel. And there's a man by the inn wearing a Concord coat."],
		["", "Talk to the townsfolk. When you are ready, leave by the north gate and follow the Dry River to the crater."],
	])
	_busy = false


func talk(id: String) -> void:
	_busy = true
	var n = people[id]
	n.face(leader.position)
	if not is_bethabara() or not HAND_WRITTEN.has(id):
		await _data_talk(id)
		_busy = false
		return
	match id:
		"miriam":
			await _say(id, _miriam_lines())
		"hosea":
			await _inn_talk()
		"lydia":
			await _say(id, [["Lydia", "Purple cloth won't help you where you're going. Bread and balm will. Have a look."]])
			await _open_shop()
		"bram":
			await _bram_talk()
		"pell":
			await _pell_talk()
		"joss":
			await _say(id, [
				["Joss", "Keep your voice down, Ensign. I welded on that rig for a year before I ran."],
				["Joss", "The bright one at the gates calls himself the Porter. His light hums. Projectors always hum. Get someone to look straight through it and he's a man in a harness."],
				["Joss", "And the drones: when one flashes red, step back. Time it right and the shot never touches you."],
				["Rhys", "Stand your ground by stepping back. The fleet manual would hate that."],
			])
		"ezra":
			await _say(id, [
				["Ezra", "Don't look at me like that. They healed my neighbour's eyes. I saw it."],
				["Ezra", "If angels have come down to save us, what's the harm in kneeling?"],
				["Ilka", "\"Test the spirits,\" Ezra. A true angel won't let you kneel to him."],
			] if not GameState.boss_defeated else [
				["Ezra", "They're saying the one at the gates was a man. A man in a harness, with a lamp."],
				["Ezra", "...I'm getting up off my knees now. Don't say anything."],
			])
		"hannah":
			await _say(id, [
				["Hannah", "You're the ones who held the gates. Bram says you promised him."],
				["Hannah", "There are more of us down there. Hundreds. Please don't stop."],
				["Ilka", "We won't. Not one lost."],
			])
	_busy = false


## A townsperson's lines from their file: `talk` the first time, `post`
## after (or `talk` again when there is none). Of two who share an exchange
## (NpcData.shares), the one the party talks to first speaks for both.
func _data_talk(id: String) -> void:
	var key := id
	var mine: Dictionary = folk_talk.get(id, {})
	var partner := String(mine.get("shares", ""))
	if partner != "" and has_talked(partner) and not has_talked(id):
		key = partner
	var lines := data_lines(key)
	GameState.flags["talked_%s_%s" % [town_id, key]] = true
	if not lines.is_empty():
		await _say(id, lines)


## What a townsperson says now from their file: `post` once the party has
## talked to them (when they have one), else `talk`.
func data_lines(id: String) -> Array:
	var d: Dictionary = folk_talk.get(id, {})
	var post: Array = d.get("post", [])
	if has_talked(id) and not post.is_empty():
		return post
	var first: Array = d.get("talk", [])
	return first


## Whether the party has talked to a townsperson of this town (a story flag,
## kept in saves).
func has_talked(id: String) -> bool:
	return bool(GameState.flags.get("talked_%s_%s" % [town_id, id], false))


func _say(id: String, lines: Array) -> void:
	var persona: String = PEOPLE[id][3] if PEOPLE.has(id) else "Hannah of Harrowmere, Bram's mother, rescued from behind the Gates of Hades. Exhausted, fierce, grateful."
	await GameState.say_npc(id, persona, lines)


func _miriam_lines() -> Array:
	if GameState.boss_defeated:
		return [["Elder Miriam", "Twelve came home. The Lord counts every one of them, and so will I."],
			["Elder Miriam", "Rest. Then go back down for the rest of them."]]
	return [
		["Elder Miriam", "You're going down after them. I can see it on you, child."],
		["Ilka", "...You have my mother's name."],
		["Elder Miriam", "Do I? ...Miriam Venn. The healer. Harrowmere. I knew her. She stitched my husband's hand once and wouldn't take a coin for it."],
		["Elder Miriam", "Then I'll pray for you twice. Once for me and once for her."],
		["Elder Miriam", "The old pilgrims set waystones on every road, even that one. Pray at them. A frightened heart can't open a door that fear has shut."],
		["Elder Miriam", "And if something shining asks you to kneel, remember what the angel told John: \"Do not do that. Worship God.\""],
		["Ilka", "I've met one. An angel. ...He said exactly that."],
		["Elder Miriam", "Did he. ...Then you don't need me to tell you anything. I'll tell you anyway. I'm old."],
	]


func _bram_talk() -> void:
	await _say("bram", _bram_lines())
	if GameState.quest_active("lost_ewe", 1):
		GameState.quest_complete("lost_ewe")
		# Going after the one (Luke 15:4) [S] sows toward the Way.
		GameState.change_harvest(3)
		GameState.denarii += 60
		GameState.add_item("olive_token")
		await GameState.say([
			["Bram", "Dulcie! You found Dulcie! She always goes to the water."],
			["Bram", "Mam keeps this for luck. She'd want you to have it. And the egg money."],
			["", "Received an Olive-Leaf Token and 60 denarii."],
		])
	elif not GameState.quests.has("lost_ewe"):
		await GameState.say([
			["Bram", "And... one of the ewes got out. Dulcie. She's got a black face. I counted ninety-nine this morning."],
			["Ilka", "Then we'll go after the one. Where does she wander?"],
			["Bram", "Down to the stream, north of the road. Always the water."],
		])
		GameState.quest_start("lost_ewe")


## Pell's Junk Run (content scope): she wants Concord scrap, then wants in.
func _pell_talk() -> void:
	var have := GameState.item_count("iron_scrap")
	if not GameState.quests.has("pells_junk_run"):
		await _say("pell", [
			["Pell", "Ilka! You got out! ...And you're the Concord one. Your drones out in the valley drop the best plate. I need three bits of iron scrap."],
			["Rhys", "They're not my drones."],
			["Pell", "They fall apart the same whoever owns them. Three scrap. Then I show you what I make."],
		])
		GameState.quest_start("pells_junk_run")
	elif have >= 3:
		GameState.add_item("iron_scrap", -3)
		GameState.quest_set("pells_junk_run", 1)
		GameState.quest_complete("pells_junk_run")
		GameState.recruit("pell")
		await GameState.say([
			["Pell", "Three! Good plate, too. Watch."],
			["", "She packs the scrap with nails and powder from a tin, twists a fuse, and grins."],
			["Pell", "That's a bomb. I can make them all day. You're going down the hole after the Harrowmere people, aren't you?"],
			["Ilka", "We are. It's dangerous, Pell."],
			["Pell", "Half my street's down there. And Calder. So it's dangerous for me if I stay, too."],
			["Rhys", "...She's got a point."],
			["", "Pell Ashgrove joins the party."],
		])
		people["pell"].queue_free()
		people.erase("pell")
	else:
		await _say("pell", [["Pell", "Still need iron scrap. You've got %d. Drones and warders drop it out in the valley." % have]])


func _bram_lines() -> Array:
	if GameState.flags.get("reunion", false):
		return [["Bram", "Mam's home! I told her about the goats. She said I did everything right."]]
	return [
		["Bram", "Are you going down the hole? My mam was at the market when it opened."],
		["Bram", "Her name's Hannah. She has a red shawl. If you see her, tell her I fed the goats."],
		["Ilka", "I'll tell her myself, Bram. I promise."],
	]


func _inn_talk() -> void:
	await _say("hosea", [["Hosea", "Beds are ten denarii, soup is free, and the refugees get the hayloft. Rest a while?"]])
	var pick := await GameState.choose("Rest at the inn for %d denarii?  (You have %d.)" % [INN_COST, GameState.denarii], ["Rest", "Not now"], "Hosea")
	if pick != 0:
		return
	if GameState.denarii < INN_COST:
		await GameState.say([["Hosea", "Short a few coins? ...Ah, take the bed. Pay me when you bring them home."]])
	else:
		GameState.denarii -= INN_COST
	await GameState.fade_out(0.6)
	GameState.quest_set("expedition", 1)
	GameState.restore_party()
	GameState.add_prayer(30)
	await GameState.fade_in(0.6)
	var scene := _fellowship_scene()
	if scene != "":
		await _play_fellowship(scene)
	else:
		await GameState.say([["", "The party rests. HP and Vigor restored."]])
	var save := await GameState.choose("Record your journey?", ["Save", "Not now"])
	if save == 0:
		GameState.save_game()
		Sfx.play("bell")
		await GameState.say([["", "Your journey has been recorded."]])


## Fellowship scenes at the inn, from res://data/fellowship/ (FellowshipData):
## flag -> {place, member, with, affection, resolve, situation, lines}. The
## first night plays Rhys and Ilka's (F-22); each slice recruit gets one on a
## later rest (script/side/37-slice-recruits.md). Lower order plays first.
static var FELLOWSHIP: Dictionary = Content.fellowship(PLACE.get("fellowship", "bethabara_inn"))


## The first Fellowship scene not yet seen whose pair is in the party, or "".
func _fellowship_scene() -> String:
	for flag: String in FELLOWSHIP:
		var sc: Dictionary = FELLOWSHIP[flag]
		if GameState.party.has(sc["member"]) and GameState.party.has(sc["with"]) and not GameState.flags.get(flag, false):
			return flag
	return ""


func _play_fellowship(flag: String) -> void:
	var sc: Dictionary = FELLOWSHIP[flag]
	GameState.flags[flag] = true
	if int(sc["resolve"]) != 0:
		GameState.change_resolve(int(sc["resolve"]))
	GameState.change_affection(sc["member"], sc["with"], int(sc["affection"]))
	await GameState.say_banter(flag, sc["situation"], sc["lines"])


func _reunion() -> void:
	_busy = true
	GameState.flags["reunion"] = true
	GameState.quest_complete("the_seal")
	await GameState.say([
		["Bram", "Mam! MAM!"],
		["Hannah", "Bram! Oh, my boy. My boy."],
		["Bram", "I fed the goats! Every day! I fed them every day!"],
		["Ilka", "...Told you I'd tell her myself."],
		["Rhys", "Twelve. I didn't think I'd mind the counting this much."],
	])
	_busy = false


# --- shop ------------------------------------------------------------------------------

func _open_shop() -> void:
	GameState.menu_open = true
	_shop = PanelContainer.new()
	_shop.anchor_left = 0.3
	_shop.anchor_right = 0.7
	_shop.anchor_top = 0.18
	_shop.anchor_bottom = 0.72
	_hud.add_child(_shop)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_shop.add_child(vb)
	var shop: Resource = Content.shop(PLACE.get("shop", "lydia"))
	vb.add_child(UiTheme.title_label(String(shop.get("title")), 40))
	var purse := UiTheme.label("", 28, UiTheme.GOLD)
	vb.add_child(purse)
	var desc := UiTheme.label("", 24, UiTheme.DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var first: Button = null
	var buttons := {}
	# Items and priced materials (the Act I crafts' ingredients), in a list
	# that scrolls with the focus once the stall stocks more than fit.
	var scroll := ScrollContainer.new()
	scroll.name = "Stock"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(0, 400)
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var refresh := func() -> void:
		purse.text = "Denarii  %d" % GameState.denarii
		for iid: String in buttons:
			var it: Dictionary = GameState.shop_entry(iid)
			buttons[iid].text = "%s   %d d   (have %d)" % [it["name"], it["price"], GameState.item_count(iid)]
	for iid: String in shop.get("stock"):
		if GameState.shop_entry(iid).is_empty():
			continue
		var it: Dictionary = GameState.shop_entry(iid)
		var b := UiTheme.button("", 28)
		b.pressed.connect(func() -> void:
			if GameState.denarii >= it["price"]:
				GameState.denarii -= it["price"]
				GameState.add_item(iid)
				Sfx.play("coin")
			else:
				Sfx.play("scrape", 1.0, -6.0)
			refresh.call())
		b.focus_entered.connect(func() -> void:
			desc.text = it["desc"]
			Sfx.play("tick", 1.0, -10.0))
		list.add_child(b)
		buttons[iid] = b
		if first == null:
			first = b
	refresh.call()
	vb.add_child(desc)
	var done := UiTheme.button("Done", 28)
	vb.add_child(done)
	var closed := [false]
	done.pressed.connect(func() -> void: closed[0] = true)
	first.grab_focus()
	while not closed[0]:
		await get_tree().process_frame
		if Input.is_action_just_pressed("ui_cancel"):
			closed[0] = true
	_shop.queue_free()
	_shop = null
	GameState.menu_open = false


# --- HUD -------------------------------------------------------------------------------

## Minimap markers: townsfolk, a star on anyone with a quest for you, the
## stall and the inn, and the north gate.
func _minimap_markers() -> Array:
	var out: Array = []
	for id: String in people:
		if not is_instance_valid(people[id]):
			continue
		var n: Node3D = people[id]
		var quest: bool = is_bethabara() and ((id == "bram" and (not GameState.quests.has("lost_ewe") or GameState.quest_active("lost_ewe", 1))) \
			or (id == "pell" and not GameState.quest_done("pells_junk_run")))
		var col := UiTheme.GOLD if quest else (Color(0.62, 0.42, 0.85) if id == "lydia" else UiTheme.PARCHMENT)
		out.append([n.global_position, col, "star" if quest else "dot"])
	out.append([Vector3(0, 0, exit_z), Color(0.55, 0.8, 0.95), "door"])
	if waystone_at != Vector3.INF:
		out.append([waystone_at, Color(0.65, 0.8, 1.0), "dot"])
	var goal: Variant = objective_target()
	if goal is Vector3:
		out.append([goal, UiTheme.GOLD, "objective"])
	return out


## The objective marker's point in town (scripts/ui/objective_marker.gd):
## the townsperson the objective names, or the way out toward a target
## beyond the walls: the waystone, once it leads down to the Gates, for a
## target there, and the north gate for everything else. null when there is
## no target, or it is the town itself.
func objective_target() -> Variant:
	var target := GameState.current_target()
	if target == "":
		return null
	if _in_another_town(target):
		return Vector3(0, 0, exit_z)
	var here: Variant = ObjectiveMarker.in_place(target, "town", objective_spots())
	if here is Vector3:
		return here
	if not ObjectiveMarker.is_elsewhere(target, "town"):
		return null
	if ObjectiveMarker.location_of(target) == "gates" and GameState.flags.get("waystone_seen", false) and waystone_at != Vector3.INF:
		return waystone_at
	return Vector3(0, 0, exit_z)


## Whether a target stands in a town other than this one (every town opens
## the same scene, "town"): the marker then points at the way out.
func _in_another_town(target: String) -> bool:
	var there := ObjectiveMarker.place_of(target)
	return String(there.get("location", "")) == "town" and String(there.get("layout", "")) != String(PLACE.get("layout", ""))


## Who a stage target can name in town ("npc:<town>/<id>"), id -> where they
## stand now.
func objective_spots() -> Dictionary:
	var out := {}
	for id: String in people:
		if is_instance_valid(people[id]):
			out[id] = (people[id] as Node3D).global_position
	return out


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	_hud.add_child(UiTheme.vignette())
	var title := UiTheme.label(String(PLACE.get("name", "Bethabara")), 30, UiTheme.GOLD, "bold")
	title.position = Vector2(36, 24)
	_hud.add_child(title)
	_hud.add_child(GameState.objective_label())
	_prompt = UiTheme.label("", 30, Color(1.0, 0.88, 0.6), "bold")
	_prompt.anchor_left = 0.0
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.66
	_prompt.anchor_bottom = 0.7
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_prompt)
	var mm := Minimap.new()
	_hud.add_child(mm)
	mm.setup(leader, 56.0)
	mm.markers_fn = _minimap_markers
	var marker := ObjectiveMarker.new()
	_hud.add_child(marker)
	marker.setup(self, leader)
	var chatter := Chatter.new()
	add_child(chatter)
	chatter.setup(PLACE.get("chatter", "town"), leader, _walkers, people if is_bethabara() else _mutterers())
	var hint := UiTheme.label("%s  Camp menu     %s  Map     %s" % [GameState.btn("menu"), GameState.btn("minimap"), _exit_label()], 24, UiTheme.DIM)
	hint.anchor_left = 0.0
	hint.anchor_right = 0.98
	hint.anchor_top = 0.95
	hint.anchor_bottom = 0.99
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(hint)


## The button hint's words for the way out: the first exit's label.
func _exit_label() -> String:
	var exits: Array = LAYOUT.get("exits", [])
	if exits.is_empty():
		return "North gate: the Dry River"
	var first: Dictionary = exits[0]
	return String(first.get("label", "North gate: the Dry River"))


## Townsfolk of a town built from data who mutter (their own files' lines;
## field chatter looks mutters up by id across every town), id -> node.
func _mutterers() -> Dictionary:
	var out := {}
	for id: String in people:
		var d: Dictionary = folk_talk.get(id, {})
		var lines: Array = d.get("mutters", [])
		if not lines.is_empty():
			out[id] = people[id]
	return out


## Who is walking for which party member, for chatter bubbles.
func _walkers() -> Dictionary:
	var d := {}
	if is_instance_valid(leader):
		d[leader.member_id] = leader
	for f in followers:
		if is_instance_valid(f):
			d[(f as FieldWalker).member_id] = f
	return d
