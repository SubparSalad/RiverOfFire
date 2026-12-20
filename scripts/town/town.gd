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

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const Npc := preload("res://scripts/town/npc.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const Chatter := preload("res://scripts/ui/chatter.gd")

const EXIT_Z := -25.0
const INN_COST := 10
## The town's waystone by the north gate [G]: once the party has prayed at the
## Gates' waystone, it carries them straight back down (script 21(m), return routes).
const WAYSTONE := Vector3(5.5, 0, -19.0)

## id: [sprite sheet, name, position, persona for AI dialogue]
const PEOPLE := {
	"miriam": ["npc_elder", "Elder Miriam", Vector3(11.0, 0, -6.0),
		"Elder Miriam, white-haired keeper of Bethabara's chapel. Steady, kind, plain-spoken. Knows scripture and the old pilgrim roads. She knows the old pilgrims set waystones even on the road down, and that prayer at them steadies a frightened heart. She distrusts the seraphs because they demand worship."],
	"hosea": ["npc_innkeeper", "Hosea", Vector3(-10.5, 0, -3.5),
		"Hosea, Bethabara's innkeeper. Big, warm, grumbles while giving away soup to refugees for free. Makes jokes about Rhys's Concord manners. Rents beds for ten denarii."],
	"lydia": ["npc_merchant", "Lydia", Vector3(-2.0, 0, -12.5),
		"Lydia, a seller of purple cloth who also trades bread, lamp oil and medicine at the market. Shrewd, generous, a believer. Has a sharp eye for a bargain and for liars."],
	"bram": ["npc_child", "Bram", Vector3(3.2, 0, 2.6),
		"Bram, a boy of nine from one of Harrowmere's outlying farms. His mother Hannah, who wears a red shawl, was at the Harrowmere market when the ground opened. He has been feeding the family goats alone. Brave, hopeful, frightened underneath."],
	"joss": ["npc_deserter", "Joss", Vector3(-7.0, 0, 3.5),
		"Joss, a Concord rig welder who deserted the drilling crew at the crater. Nervous, cynical, decent. He knows the bright one at the gates calls himself the Porter, runs the Concord prisons and the rig, and that his light hums because projectors hum: someone who looks straight through it will see a man in a harness. He also knows the rig drones flash red before they fire, and that stepping back right at the flash makes the shot miss."],
	"pell": ["pell", "Pell", Vector3(14.5, 0, 4.0),
		"Pell Ashgrove, twelve, a salvage scavenger from Harrowmere's outskirts who builds bombs out of Concord wreckage. Blunt, curious, fearless, asks the questions adults avoid. Wants Concord iron scrap and wants to come along."],
	"ezra": ["npc_kneeler", "Ezra", Vector3(6.5, 0, -18.5),
		"Ezra, a townsman kneeling in the street toward the seraph light on the horizon. He believes the shining angels will heal the land; he saw a neighbour's sight restored. Defensive, sincere, a little ashamed."],
}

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


func _ready() -> void:
	GameState.location = "town"
	_rng.seed = 31
	_build_world()
	_spawn_people()
	_spawn_party()
	_build_hud()
	menu = CampMenu.new()
	add_child(menu)
	if GameState.flags.get("prologue", false):
		GameState.area_banner("Bethabara")
	_place_camera(true)
	if not GameState.flags.get("prologue", false):
		_prologue.call_deferred()
	elif GameState.flags.get("epilogue", false) and not GameState.flags.get("reunion", false):
		_reunion.call_deferred()


# --- world --------------------------------------------------------------------

func _build_world() -> void:
	add_child(EnvBuilder.make_environment("town"))
	var sun := EnvBuilder.sun(self, 1.5, Color(1.0, 0.86, 0.66))
	sun.rotation_degrees = Vector3(-32, -50, 0)
	_sky_dressing()
	EnvBuilder.plane(self, Vector2(90, 90), Vector3(0, -0.02, 0), "grass")
	EnvBuilder.plane(self, Vector2(22, 22), Vector3(0, 0.0, -4), "cobble")
	EnvBuilder.plane(self, Vector2(6, 26), Vector3(0, 0.0, -20), "cobble")

	# Houses around the square: [position, footprint, rotation, door side].
	var houses := [
		[Vector3(-14, 0, -12), Vector2(7, 6), 0.0], [Vector3(-15, 0, 8), Vector2(6, 7), 0.0],
		[Vector3(14, 0, 8), Vector2(7, 6), 0.0], [Vector3(-7, 0, 21), Vector2(8, 5), 0.0],
		[Vector3(8, 0, 21), Vector2(6, 5), 0.0], [Vector3(15, 0, -16), Vector2(6, 6), 0.0],
	]
	for h: Array in houses:
		_house(h[0], h[1], h[2], 4.2)
	_inn(Vector3(-16, 0, -2))
	_chapel(Vector3(16, 0, -5))
	_well(Vector3(0, 0, -2))
	_stall(Vector3(-2, 0, -15.5))
	_waystone()
	_walls()
	# Lamp posts and torches.
	for p: Vector3 in [Vector3(-5, 0, 4), Vector3(5, 0, 4), Vector3(-5, 0, -9), Vector3(5, 0, -9), Vector3(-2.5, 0, -22), Vector3(2.5, 0, -23)]:
		_lamp_post(p)
	_greenery()


## Olive and fig trees in the yards, cypresses along the walls, grass and
## wildflowers wherever the cobbles stop, and a few beyond the walls.
func _greenery() -> void:
	var trees := [[Vector3(-9, 0, -18), "olive"], [Vector3(9.5, 0, -11), "oak"], [Vector3(-20, 0, 15), "oak"],
		[Vector3(20, 0, 16), "olive"], [Vector3(-8, 0, 9), "olive"], [Vector3(21, 0, -21), "oak"],
		[Vector3(-21, 0, -21), "oak"], [Vector3(3.5, 0, 13), "olive"]]
	for t: Array in trees:
		EnvBuilder.tree(self, t[0], _rng.randf_range(4.5, 6.5), _rng, t[1])
	for k in 9:
		var x := -24.0 + k * 6.0
		if absf(x) > 6.0:
			EnvBuilder.tree(self, Vector3(x, 0, -23.5), 7.0, _rng, "cypress", false)
	for k in 10:
		var z := -40.0 - k * 4.5
		EnvBuilder.tree(self, Vector3(-9.0 + _rng.randf_range(-2, 2), 0, z), _rng.randf_range(5, 8), _rng, "oak", false)
		EnvBuilder.tree(self, Vector3(9.0 + _rng.randf_range(-2, 2), 0, z), _rng.randf_range(5, 8), _rng, "cypress", false)
	var pts := PackedVector3Array()
	var tries := 0
	while pts.size() < 5200 and tries < 30000:
		tries += 1
		var p := Vector3(_rng.randf_range(-25, 25), 0.0, _rng.randf_range(-25, 25))
		var on_square := absf(p.x) < 11.5 and p.z > -15.5 and p.z < 7.5
		var on_road := absf(p.x) < 3.5 and p.z < -15.0
		if on_square or on_road:
			continue
		pts.append(p)
	for i in 2400:
		var q := Vector3(_rng.randf_range(-45, 45), 0.0, _rng.randf_range(-70, -28))
		if absf(q.x) > 3.5:
			pts.append(q)
	EnvBuilder.grass(self, pts, _rng, 0.14)


func _sky_dressing() -> void:
	# Aurelion, the Concord's city, hanging in the sky to the north.
	_sky_city(self, Vector3(50, 55, -150), 1.0)
	# The false seraph light on the southern horizon, where Ezra kneels.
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
	beam.position = Vector3(30, 40, -120)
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


func _house(pos: Vector3, size: Vector2, rot: float, wall_h: float, mat: String = "plaster") -> Node3D:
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
	EnvBuilder.roof(root, Vector3(0, wall_h + 0.4, 0), size.x, size.y, size.y * 0.55)
	# Windows glowing with lamplight, and a door on the front (+z).
	for k: int in [-1, 1]:
		var w := EnvBuilder.box(root, Vector3(0.9, 1.0, 0.1), Vector3(k * size.x * 0.28, wall_h * 0.45 + 0.6, size.y * 0.5 + 0.06), "window")
		w.name = "Window"
		EnvBuilder.box(root, Vector3(0.9, 1.0, 0.1), Vector3(k * size.x * 0.28, wall_h * 0.45 + 0.6, -size.y * 0.5 - 0.06), "window")
	EnvBuilder.box(root, Vector3(1.2, 2.2, 0.15), Vector3(0, 1.5, size.y * 0.5 + 0.08), "planks")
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


func _inn(pos: Vector3) -> void:
	var root := _house(pos, Vector2(8, 9), PI * 0.5, 6.5, "ashlar")
	# A hanging sign: a loaf and a cup.
	EnvBuilder.box(root, Vector3(0.12, 0.12, 2.0), Vector3(3.0, 4.2, 5.4), "iron")
	var sign_ := EnvBuilder.box(root, Vector3(1.3, 0.9, 0.08), Vector3(3.0, 3.5, 6.2), "planks")
	sign_.rotation.y = PI * 0.5
	EnvBuilder.wall_torch(root, Vector3(-2.2, 3.0, 4.6), 0.0, Graphics.want("shadows_many"))
	EnvBuilder.wall_torch(root, Vector3(2.2, 3.0, 4.6), 0.0)


func _chapel(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = -PI * 0.5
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


func _well(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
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


func _waystone() -> void:
	var body := StaticBody3D.new()
	body.position = WAYSTONE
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


func _near_waystone() -> bool:
	return leader.position.distance_to(WAYSTONE) < 2.6


## Down the return route to the Gates' waystone, once it has been found.
func waystone_travel() -> void:
	_busy = true
	if not GameState.flags.get("waystone_seen", false):
		await GameState.say([["", "A pilgrim's waystone, its top worn smooth by hands. The road it marks runs north, to the crater."]])
		_busy = false
		return
	var pick := await GameState.choose("Take the return route down to the Gates' waystone?", ["Descend", "Not now"])
	if pick == 0:
		GameState.leader_pos = GameState.WAYSTONE_POS + Vector3(0, 0, 2.5)
		GameState.go_to("gates")
		return
	_busy = false


func _stall(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	EnvBuilder.box(root, Vector3(4.0, 1.0, 1.4), Vector3(0, 0.5, -0.8), "planks", true)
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


static var _purple_mat: StandardMaterial3D

static func _purple() -> StandardMaterial3D:
	if _purple_mat == null:
		_purple_mat = StandardMaterial3D.new()
		_purple_mat.albedo_color = Color(0.36, 0.08, 0.34)
		_purple_mat.roughness = 0.9
	return _purple_mat


func _walls() -> void:
	# A rough stone wall with a gatehouse on the north side.
	var half := 26.0
	for side: int in [-1, 1]:
		EnvBuilder.box(self, Vector3(1.5, 4.5, half * 2.0), Vector3(side * half, 2.25, 0), "ashlar", true)
	# Gap in the north wall for the gate: cover it with gate towers.
	EnvBuilder.box(self, Vector3(half - 3.0, 4.5, 1.5), Vector3(-(half + 3.0) * 0.5, 2.25, -half), "ashlar", true)
	EnvBuilder.box(self, Vector3(half - 3.0, 4.5, 1.5), Vector3((half + 3.0) * 0.5, 2.25, -half), "ashlar", true)
	for k: int in [-1, 1]:
		EnvBuilder.box(self, Vector3(3, 7, 3), Vector3(k * 4.5, 3.5, -half), "ashlar", true)
		EnvBuilder.wall_torch(self, Vector3(k * 4.5, 4.0, -half + 1.6), 0.0, k < 0 and Graphics.want("shadows_many"))
	EnvBuilder.arch(self, Vector3(0, 0, -half), 6.0, 8.0, 3.0)
	# The south wall is solid.
	EnvBuilder.box(self, Vector3(half * 2.0, 4.5, 1.5), Vector3(0, 2.25, half), "ashlar", true)
	EnvBuilder.solid(self, Vector3(6, 6, 1), Vector3(0, 3, -half - 3.0))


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
	if GameState.flags.get("epilogue", false):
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


# --- loop ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_place_camera(false)
	for i in lights.size():
		lights[i].light_energy = lights[i].light_energy * 0.9 + (1.5 + sin(_time * 7.0 + i * 2.3) * 0.15) * 0.1
	_update_prompt()
	if _busy or not GameState.can_interact():
		return
	if leader.position.z < EXIT_Z:
		_busy = true
		GameState.town_pos = Vector3(0, 0, EXIT_Z + 3.0)
		GameState.go_to("world")


func _place_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.fov = 42.0
		camera.attributes = EnvBuilder.make_camera_attributes(20.0)
		add_child(camera)
	# The camera never backs into the houses along the south wall.
	var at := Vector3(leader.position.x, 0.0, minf(leader.position.z, 7.5))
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
	if not GameState.flags.get("fellowship_inn", false):
		GameState.flags["fellowship_inn"] = true
		GameState.change_resolve(5)
		GameState.change_affection("rhys", "ilka", 3)
		await GameState.say_banter("fellowship_inn", "Late at night by the inn's fire, over Hosea's free soup, the evening before they go down into the crater.", [
			["", "That night, by the inn's fire."],
			["Ilka", "You eat like a soldier. Elbows out, guarding the bowl."],
			["Rhys", "Fleet mess. If you don't guard it, a lieutenant takes it."],
			["Ilka", "Nobody here is going to take your soup, Rhys."],
			["Rhys", "...I'm starting to notice that."],
			["", "Fellowship  ·  Rhys and Ilka grow closer. Resolve +5."],
		])
	elif _recruit_scene() != "":
		await _play_recruit_scene(_recruit_scene())
	else:
		await GameState.say([["", "The party rests. HP and Vigor restored."]])
	var save := await GameState.choose("Record your journey?", ["Save", "Not now"])
	if save == 0:
		GameState.save_game()
		Sfx.play("bell")
		await GameState.say([["", "Your journey has been recorded."]])


## Fellowship at the inn for the slice's recruits [G] (script/side/37-slice-recruits.md).
## Each plays once, on a later rest, while that recruit is in the party.
## Order matters: Pell's comes first if both are waiting.
const RECRUIT_SCENES := {
	"fellowship_pell_1": {
		"member": "pell", "with": "rhys",
		"situation": "Late at night by the inn's fire in Bethabara. Pell, twelve, can't sit still and pesters Rhys, her toy soldier, while Ilka, her big sister in all but blood, eats.",
		"lines": [
			["", "That night, Pell can't sit still by the fire."],
			["Pell", "Rhys. Rhys. Do Concord soldiers sleep in their boots? Is that a rule? Who checks?"],
			["Rhys", "Nobody checks. You just learn to."],
			["Pell", "Ilka, he sleeps in his boots. Like a tin soldier in a box. Wind him up and he marches."],
			["Ilka", "Leave him be, Pell. Eat your soup."],
			["Pell", "I'm going to make him a key. For his back. A big brass clinkwhistle key."],
			["Rhys", "...Can it be a small one?"],
			["", "Fellowship  ·  Pell and Rhys grow closer."],
		],
	},
	"fellowship_tamsin_1": {
		"member": "tamsin", "with": "rhys",
		"situation": "Late at night by the inn's fire in Bethabara. Tamsin, a huntress who lost her village of Reedwater, sits with her back to the wall and does not trust Rhys's Concord coat.",
		"lines": [
			["", "That night, Tamsin sits with her back to the wall, where she can see the door."],
			["Rhys", "You can sit nearer the fire. Nobody here bites."],
			["Tamsin", "You wear their coat. I've watched a fox walk like a dog before. It still takes the hens."],
			["Rhys", "Fair. Watch me, then. See which way I run."],
			["Tamsin", "...I will."],
			["Ilka", "She watched you all through supper, Rhys. That's how she says thank you."],
			["Tamsin", "It isn't. ...Pass the bread."],
			["", "Fellowship  ·  Tamsin and Rhys grow closer."],
		],
	},
}


## The first recruit scene not yet seen whose recruit is in the party, or "".
func _recruit_scene() -> String:
	for flag: String in RECRUIT_SCENES:
		var sc: Dictionary = RECRUIT_SCENES[flag]
		var member: String = sc["member"]
		if GameState.party.has(member) and not GameState.flags.get(flag, false):
			return flag
	return ""


func _play_recruit_scene(flag: String) -> void:
	var sc: Dictionary = RECRUIT_SCENES[flag]
	GameState.flags[flag] = true
	GameState.change_affection(sc["member"], sc["with"], 3)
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
	vb.add_child(UiTheme.title_label("Lydia's Stall", 40))
	var purse := UiTheme.label("", 28, UiTheme.GOLD)
	vb.add_child(purse)
	var desc := UiTheme.label("", 24, UiTheme.DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var first: Button = null
	var buttons := {}
	var refresh := func() -> void:
		purse.text = "Denarii  %d" % GameState.denarii
		for iid: String in buttons:
			var it: Dictionary = GameState.ITEMS[iid]
			buttons[iid].text = "%s   %d d   (have %d)" % [it["name"], it["price"], GameState.item_count(iid)]
	for iid: String in GameState.ITEMS:
		var it: Dictionary = GameState.ITEMS[iid]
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
		vb.add_child(b)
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
		var quest: bool = (id == "bram" and (not GameState.quests.has("lost_ewe") or GameState.quest_active("lost_ewe", 1))) \
			or (id == "pell" and not GameState.quest_done("pells_junk_run"))
		var col := UiTheme.GOLD if quest else (Color(0.62, 0.42, 0.85) if id == "lydia" else UiTheme.PARCHMENT)
		out.append([n.global_position, col, "star" if quest else "dot"])
	out.append([Vector3(0, 0, EXIT_Z), Color(0.55, 0.8, 0.95), "door"])
	out.append([WAYSTONE, Color(0.65, 0.8, 1.0), "dot"])
	return out


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	_hud.add_child(UiTheme.vignette())
	var title := UiTheme.label("Bethabara", 30, UiTheme.GOLD, "bold")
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
	var chatter := Chatter.new()
	add_child(chatter)
	chatter.setup("town", leader, _walkers, people)
	var hint := UiTheme.label("%s  Camp menu     %s  Map     North gate: the Dry River" % [GameState.btn("menu"), GameState.btn("minimap")], 24, UiTheme.DIM)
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
