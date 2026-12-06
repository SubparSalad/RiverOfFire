extends Node3D
## The world map: the Dry River country between Bethabara and Harrowmere.
##
## A Star Ocean style overworld: a high camera over a small-scale landscape,
## the party walking it as a column, places marked by miniature models you
## walk into. Bethabara sits on its plateau to the south west; the crater
## where the market fell smokes to the north east; the Concord's sky city
## hangs on the northern horizon. One band of warders roams the riverbed.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const FieldEnemy := preload("res://scripts/field/field_enemy.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Town := preload("res://scripts/town/town.gd")

const HALF := 70.0
const GRID := 140
const TOWN_POS := Vector3(-30, 0, 30)
const CRATER_POS := Vector3(35, 0, -35)
const ENTER_RADIUS := 6.0
const START := Vector3(-30, 0, 21)

## [display name, where, what entering does]
const PLACES := {
	"town": ["Bethabara", TOWN_POS, "Enter Bethabara"],
	"crater": ["Harrowmere Crater", CRATER_POS, "Descend into the crater"],
}

var leader: FieldWalker
var followers: Array[FieldWalker] = []
var camera: Camera3D
var menu: CampMenu
var enemies: Array[FieldEnemy] = []

var _noise := FastNoiseLite.new()
var _hud: CanvasLayer
var _prompt: Label
var _place_label: Label
var _busy := false
var _time := 0.0
var _crater_light: OmniLight3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	GameState.location = "world"
	_rng.seed = 77
	_noise.seed = 1844
	_noise.frequency = 0.022
	_noise.fractal_octaves = 4
	_build_world()
	_spawn_party()
	_spawn_enemies()
	_build_hud()
	menu = CampMenu.new()
	add_child(menu)
	_place_camera(true)


# --- terrain ----------------------------------------------------------------------

## Course of the dry river, as x for a given z.
static func river_x(z: float) -> float:
	return 6.0 + sin(z * 0.045) * 16.0 + sin(z * 0.11 + 1.3) * 4.0


func height(x: float, z: float) -> float:
	var h := _noise.get_noise_2d(x, z) * 3.2 + 0.8
	# The riverbed: a broad cut with a flat sandy floor.
	var rd := absf(x - river_x(z))
	h -= 2.6 * (1.0 - smoothstep(3.0, 9.0, rd))
	# Bethabara's plateau.
	var td := Vector2(x - TOWN_POS.x, z - TOWN_POS.z).length()
	h = lerpf(1.2, h, smoothstep(9.0, 16.0, td))
	# The crater: a raised rim around a sunken bowl.
	var cd := Vector2(x - CRATER_POS.x, z - CRATER_POS.z).length()
	h += 3.2 * exp(-pow((cd - 9.0) / 3.5, 2.0))
	h -= 4.5 * (1.0 - smoothstep(0.0, 8.0, cd))
	# Mountains at the edge of the map keep the party in.
	var edge := maxf(absf(x), absf(z))
	h += pow(maxf(edge - 52.0, 0.0), 1.5) * 0.9
	return h


## Terrain colour at a point: dust and ochre, pale sand in the riverbed, ash
## and ember near the crater, a worn road between the two places.
func _ground_color(x: float, z: float, h: float) -> Color:
	var dust := Color(0.33, 0.29, 0.24)
	var ochre := Color(0.45, 0.37, 0.26)
	var n := _noise.get_noise_2d(x * 3.0 + 50.0, z * 3.0) * 0.5 + 0.5
	var c := dust.lerp(ochre, n)
	var rd := absf(x - river_x(z))
	c = c.lerp(Color(0.6, 0.55, 0.46), 1.0 - smoothstep(2.0, 6.0, rd))
	var cd := Vector2(x - CRATER_POS.x, z - CRATER_POS.z).length()
	c = c.lerp(Color(0.12, 0.1, 0.1), 1.0 - smoothstep(8.0, 22.0, cd))
	c = c.lerp(Color(0.55, 0.16, 0.06), 1.0 - smoothstep(3.0, 7.0, cd))
	# Road: distance to the segment between the town gate and the crater rim.
	var a := Vector2(TOWN_POS.x, TOWN_POS.z - 9.0)
	var b := Vector2(CRATER_POS.x - 8.0, CRATER_POS.z + 8.0)
	var p := Vector2(x, z)
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	var road := (p - (a + (b - a) * t)).length()
	c = c.lerp(Color(0.56, 0.45, 0.32), (1.0 - smoothstep(0.8, 1.8, road)) * 0.7)
	# Slopes darken; mountain peaks go grey.
	c = c.lerp(Color(0.25, 0.22, 0.22), smoothstep(5.0, 14.0, h))
	return c


func _build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := HALF * 2.0 / GRID
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for j in GRID + 1:
		for i in GRID + 1:
			var x := -HALF + i * step
			var z := -HALF + j * step
			var h := height(x, z)
			verts.append(Vector3(x, h, z))
			cols.append(_ground_color(x, z, h))
	for j in GRID:
		for i in GRID:
			var k := j * (GRID + 1) + i
			for idx: int in [k, k + 1, k + GRID + 1, k + 1, k + GRID + 2, k + GRID + 1]:
				st.set_color(cols[idx])
				st.set_uv(Vector2(verts[idx].x, verts[idx].z) * 0.25)
				st.add_vertex(verts[idx])
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.04
	fn.fractal_octaves = 5
	tex.noise = fn
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(0.62, 0.6, 0.58), Color(1.15, 1.1, 1.05)])
	tex.color_ramp = grad
	mat.albedo_texture = tex
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.width = 256
	nt.height = 256
	nt.noise = fn
	mat.normal_enabled = true
	mat.normal_texture = nt
	mat.normal_scale = 0.8
	mesh.material_override = mat
	add_child(mesh)


# --- world -----------------------------------------------------------------------

func _build_world() -> void:
	add_child(EnvBuilder.make_environment("world"))
	var sun := EnvBuilder.sun(self, 1.0, Color(1.0, 0.82, 0.66))
	sun.rotation_degrees = Vector3(-22, 150, 0)
	_build_terrain()
	_bethabara_model()
	_crater_model()
	Town._sky_city(self, Vector3(-10, 34, -105), 0.9)
	_scatter()


func _y(p: Vector3) -> Vector3:
	return Vector3(p.x, height(p.x, p.z), p.z)


func _bethabara_model() -> void:
	var root := Node3D.new()
	root.position = _y(TOWN_POS)
	add_child(root)
	# Ring wall with a north gate gap.
	var r := 7.0
	for i in 20:
		var a := TAU * i / 20.0
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.25:
			continue
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		EnvBuilder.box(root, Vector3(2.4, 1.6, 0.6), p + Vector3(0, 0.8, 0), "ashlar", false, -a + PI * 0.5)
	for side: float in [-1.0, 1.0]:
		EnvBuilder.box(root, Vector3(1.0, 2.6, 1.0), Vector3(side * 1.4, 1.3, -r), "ashlar")
	# Houses with roofs.
	var spots := [Vector3(-3, 0, -2), Vector3(2.5, 0, -3), Vector3(-3.5, 0, 2.5), Vector3(3.2, 0, 2.0),
		Vector3(0.2, 0, 4.4), Vector3(-0.5, 0, -4.4)]
	for s: Vector3 in spots:
		var w := _rng.randf_range(1.6, 2.4)
		var d := _rng.randf_range(1.4, 2.0)
		EnvBuilder.box(root, Vector3(w, 1.2, d), s + Vector3(0, 0.6, 0), "plaster")
		EnvBuilder.box(root, Vector3(w + 0.3, 0.5, d + 0.3), s + Vector3(0, 1.45, 0), "shingles")
		var win := EnvBuilder.box(root, Vector3(0.3, 0.3, 0.05), s + Vector3(0, 0.7, d * 0.5 + 0.03), "window")
		win.name = "Window"
	# Chapel and bell tower.
	EnvBuilder.box(root, Vector3(2.2, 1.8, 3.4), Vector3(0.6, 0.9, 0.2), "ashlar")
	EnvBuilder.box(root, Vector3(1.0, 3.6, 1.0), Vector3(0.6, 1.8, -1.8), "ashlar")
	EnvBuilder.box(root, Vector3(1.2, 0.6, 1.2), Vector3(0.6, 3.9, -1.8), "shingles")
	var glow := EnvBuilder.fire_light(root, Vector3(0, 3.0, 0), 2.2, 14.0, false)
	glow.light_color = Color(1.0, 0.65, 0.35)
	_marker(root, "Bethabara", 5.5)


func _crater_model() -> void:
	var root := Node3D.new()
	root.position = _y(CRATER_POS)
	add_child(root)
	var lava := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 4.5
	disc.bottom_radius = 4.5
	disc.height = 0.1
	lava.mesh = disc
	lava.material_override = EnvBuilder.lava_material()
	lava.position = Vector3(0, 0.25, 0)
	root.add_child(lava)
	for i in 16:
		var a := TAU * i / 16.0 + _rng.randf() * 0.3
		var p := CRATER_POS + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(8.0, 10.5)
		EnvBuilder.rock(self, _y(p) + Vector3(0, -0.2, 0), _rng.randf_range(0.5, 0.9), _rng, false, 0.7)
	# The Concord drilling rig on the rim.
	var rig := Node3D.new()
	rig.position = Vector3(-6.5, 0, 6.5) + Vector3(0, height(CRATER_POS.x - 6.5, CRATER_POS.z + 6.5) - root.position.y, 0)
	root.add_child(rig)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var leg := EnvBuilder.box(rig, Vector3(0.18, 4.5, 0.18), Vector3(c.x * 0.8, 2.25, c.y * 0.8), "iron")
		leg.rotation.x = -c.y * 0.08
		leg.rotation.z = c.x * 0.08
	for y: float in [1.5, 3.0]:
		EnvBuilder.box(rig, Vector3(1.8, 0.12, 0.12), Vector3(0, y, 0.75), "rig")
		EnvBuilder.box(rig, Vector3(1.8, 0.12, 0.12), Vector3(0, y, -0.75), "rig")
	var bulb := EnvBuilder.box(rig, Vector3(0.3, 0.3, 0.3), Vector3(0, 4.7, 0), "warning")
	bulb.name = "Warning"
	add_child(EnvBuilder.smoke(root.position + Vector3(0, 1.5, 0), Vector3(3.5, 1.0, 3.5), 40,
		Color(0.2, 0.17, 0.16, 0.45), 3.5))
	add_child(EnvBuilder.embers(root.position + Vector3(0, 1.0, 0), Vector3(4.0, 1.0, 4.0), 60))
	_crater_light = EnvBuilder.fire_light(root, Vector3(0, 3.0, 0), 4.0, 24.0, false)
	_crater_light.light_color = Color(1.0, 0.35, 0.12)
	_marker(root, "Harrowmere Crater", 7.0)


func _marker(parent: Node3D, text: String, y: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = UiTheme.font("bold")
	l.font_size = 96
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = UiTheme.GOLD
	l.outline_modulate = Color(0.05, 0.02, 0.02, 0.9)
	l.outline_size = 24
	l.no_depth_test = true
	l.position = Vector3(0, y, 0)
	parent.add_child(l)


func _scatter() -> void:
	# Boulders, dead trees and the old pilgrim waystones along the road.
	for i in 70:
		var p := Vector3(_rng.randf_range(-58, 58), 0, _rng.randf_range(-58, 58))
		if p.distance_to(TOWN_POS) < 12.0 or p.distance_to(CRATER_POS) < 13.0 or p.distance_to(START) < 5.0:
			continue
		if absf(p.x - river_x(p.z)) < 3.0:
			continue
		if i % 3 == 0:
			_dead_tree(_y(p))
		else:
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.15, 0), _rng.randf_range(0.35, 0.8), _rng, true, 0.0)
	for t: float in [0.3, 0.55, 0.8]:
		var a := Vector3(TOWN_POS.x, 0, TOWN_POS.z - 9.0)
		var b := Vector3(CRATER_POS.x - 8.0, 0, CRATER_POS.z + 8.0)
		var p := a.lerp(b, t) + Vector3(2.0, 0, 0)
		EnvBuilder.box(self, Vector3(0.5, 1.6, 0.5), _y(p) + Vector3(0, 0.8, 0), "waystone", true)


func _dead_tree(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = _rng.randf() * TAU
	add_child(root)
	var h := _rng.randf_range(2.0, 3.4)
	EnvBuilder.cylinder(root, 0.07, 0.16, h, Vector3(0, h * 0.5, 0), "wood", 6)
	for k in 3:
		var br := EnvBuilder.cylinder(root, 0.02, 0.06, h * 0.45, Vector3(0, h * (0.55 + k * 0.12), 0), "wood", 5)
		br.rotation = Vector3(0, k * 2.1, 0.8 + k * 0.2)
		br.position += br.basis.y * h * 0.2


# --- party and enemies -------------------------------------------------------------

func _spawn_party() -> void:
	var at := GameState.world_pos if GameState.world_pos != Vector3.ZERO else START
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


func _spawn_enemies() -> void:
	if GameState.defeated.has("warders_a"):
		return
	var e := FieldEnemy.new()
	add_child(e)
	var p := Vector3(river_x(-5.0), 0, -5.0)
	e.setup("warders_a", "spirit", _y(p))
	e.target = leader
	e.touched.connect(_on_enemy_touched)
	enemies.append(e)


func _on_enemy_touched(encounter: String) -> void:
	if _busy:
		return
	_busy = true
	await GameState.start_battle(encounter, leader.position)


# --- loop --------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_place_camera(false)
	if _crater_light:
		_crater_light.light_energy = 4.0 + sin(_time * 3.1) * 0.6 + sin(_time * 7.7) * 0.3
	leader.position.x = clampf(leader.position.x, -54.0, 54.0)
	leader.position.z = clampf(leader.position.z, -54.0, 54.0)
	for e in enemies:
		if is_instance_valid(e):
			e.position.y = height(e.position.x, e.position.z)
	var near := _nearest_place()
	_place_label.text = "" if near == "" else PLACES[near][0]
	_prompt.text = "" if near == "" or _busy or not GameState.can_interact() \
		else "%s  %s" % [GameState.btn("interact"), PLACES[near][2]]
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
	for id: String in PLACES:
		var p: Vector3 = PLACES[id][1]
		if Vector2(p.x - leader.position.x, p.z - leader.position.z).length() < ENTER_RADIUS + (6.0 if id == "crater" else 4.0):
			return id
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if _busy or not GameState.can_interact():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		menu.open()
	elif event.is_action_pressed("interact"):
		var near := _nearest_place()
		if near != "":
			get_viewport().set_input_as_handled()
			enter(near)


func enter(id: String) -> void:
	_busy = true
	GameState.world_pos = Vector3(leader.position.x, 0, leader.position.z)
	if id == "town":
		GameState.town_pos = Vector3(0, 0, -20.0)
		await GameState.go_to("town")
	else:
		GameState.leader_pos = GameState.START_POS
		await GameState.go_to("gates")


# --- HUD ----------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	_hud.add_child(UiTheme.vignette())
	var title := UiTheme.label("The Dry River", 30, UiTheme.GOLD, "bold")
	title.position = Vector2(36, 24)
	_hud.add_child(title)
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
	var hint := UiTheme.label("%s  Camp menu" % GameState.btn("menu"), 24, UiTheme.DIM)
	hint.anchor_left = 0.0
	hint.anchor_right = 0.98
	hint.anchor_top = 0.95
	hint.anchor_bottom = 0.99
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(hint)
