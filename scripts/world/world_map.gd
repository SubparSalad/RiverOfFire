extends Node3D
## The world map: the green valley of the Dry River between Bethabara and
## Harrowmere, the last living country before the descent. Near the crater
## the meadows burn out to ash and dead trees: the dark showing through.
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
	h -= 2.2 * (1.0 - smoothstep(2.5, 8.0, rd))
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


## Terrain colour at a point: meadow greens, pale shingle along the stream,
## the worn pilgrim road, rocky slopes, and the dead, burnt ground around
## the crater where the dark has broken through.
func _ground_color(x: float, z: float, h: float) -> Color:
	var n := _noise.get_noise_2d(x * 3.0 + 50.0, z * 3.0) * 0.5 + 0.5
	var c := Color(0.22, 0.36, 0.12).lerp(Color(0.4, 0.5, 0.18), n)
	# Meadow patches: golden grass on the rises.
	c = c.lerp(Color(0.55, 0.5, 0.22), smoothstep(0.62, 0.85, n) * 0.5)
	var rd := absf(x - river_x(z))
	c = c.lerp(Color(0.56, 0.52, 0.42), 1.0 - smoothstep(1.5, 3.8, rd))
	c = c.lerp(Color(0.52, 0.44, 0.32), (1.0 - smoothstep(0.8, 1.8, _road_dist(Vector3(x, 0, z)))) * 0.75)
	c = c.lerp(Color(0.42, 0.38, 0.32), smoothstep(5.0, 14.0, h))
	var cd := Vector2(x - CRATER_POS.x, z - CRATER_POS.z).length()
	c = c.lerp(Color(0.24, 0.2, 0.14), 1.0 - smoothstep(14.0, 24.0, cd))
	c = c.lerp(Color(0.1, 0.08, 0.08), 1.0 - smoothstep(8.0, 15.0, cd))
	c = c.lerp(Color(0.55, 0.16, 0.06), 1.0 - smoothstep(3.0, 7.0, cd))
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
	mat.roughness = 0.92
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
	var sun := EnvBuilder.sun(self, 1.5, Color(1.0, 0.86, 0.66))
	sun.rotation_degrees = Vector3(-52, 140, 0)
	_build_terrain()
	_stream()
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
	var r := 5.5
	for i in 18:
		var a := TAU * i / 18.0
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.25:
			continue
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		EnvBuilder.box(root, Vector3(2.0, 1.1, 0.5), p + Vector3(0, 0.55, 0), "ashlar", false, -a + PI * 0.5)
	for side: float in [-1.0, 1.0]:
		EnvBuilder.box(root, Vector3(0.8, 1.9, 0.8), Vector3(side * 1.2, 0.95, -r), "ashlar")
	# Houses with roofs.
	var spots := [Vector3(-2.4, 0, -1.6), Vector3(2.0, 0, -2.4), Vector3(-2.8, 0, 2.0), Vector3(2.6, 0, 1.6),
		Vector3(0.2, 0, 3.4), Vector3(-0.5, 0, -3.4)]
	for s: Vector3 in spots:
		var w := _rng.randf_range(1.2, 1.8)
		var d := _rng.randf_range(1.1, 1.5)
		EnvBuilder.box(root, Vector3(w, 0.9, d), s + Vector3(0, 0.45, 0), "plaster")
		EnvBuilder.box(root, Vector3(w + 0.25, 0.4, d + 0.25), s + Vector3(0, 1.1, 0), "shingles")
		var win := EnvBuilder.box(root, Vector3(0.24, 0.24, 0.05), s + Vector3(0, 0.5, d * 0.5 + 0.03), "window")
		win.name = "Window"
	# Chapel and bell tower.
	EnvBuilder.box(root, Vector3(1.6, 1.3, 2.5), Vector3(0.4, 0.65, 0.2), "ashlar")
	EnvBuilder.box(root, Vector3(0.75, 2.7, 0.75), Vector3(0.4, 1.35, -1.3), "ashlar")
	EnvBuilder.box(root, Vector3(0.9, 0.45, 0.9), Vector3(0.4, 2.9, -1.3), "shingles")
	var glow := EnvBuilder.fire_light(root, Vector3(0, 3.0, 0), 2.2, 14.0, false)
	glow.light_color = Color(1.0, 0.65, 0.35)
	_marker(root, "Bethabara", 4.5)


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
		EnvBuilder.rock(self, _y(p) + Vector3(0, -0.2, 0), _rng.randf_range(0.5, 0.9), _rng, false, 0.5)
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


## Mesas on the horizon, boulder clusters, dry scrub, dead trees, the old
## pilgrim road with its waystones and fallen columns, and a mountain wall.
const MESAS := [Vector3(-46, 0, -38), Vector3(-20, 0, -50), Vector3(48, 0, 18), Vector3(22, 0, 46),
	Vector3(-50, 0, 4), Vector3(10, 0, -55)]

func _clear(p: Vector3, pad: float = 0.0) -> bool:
	return p.distance_to(TOWN_POS) > 11.0 + pad and p.distance_to(CRATER_POS) > 13.0 + pad \
		and p.distance_to(START) > 5.0 + pad and absf(p.x - river_x(p.z)) > 3.5 + pad and _road_dist(p) > 2.5 + pad


func _road_dist(p: Vector3) -> float:
	var a := Vector2(TOWN_POS.x, TOWN_POS.z - 9.0)
	var b := Vector2(CRATER_POS.x - 8.0, CRATER_POS.z + 8.0)
	var q := Vector2(p.x, p.z)
	var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return (q - (a + (b - a) * t)).length()


func _scatter() -> void:
	for m: Vector3 in MESAS:
		EnvBuilder.mesa(self, _y(m) + Vector3(0, -0.5, 0), _rng.randf_range(4.0, 6.5), _rng.randf_range(7.0, 12.0), _rng)
	# Mountain wall at the map's edge.
	var e := 60.0
	for side: Array in [[Vector3(-e, 0, -e), Vector3(e, 0, -e)], [Vector3(e, 0, -e), Vector3(e, 0, e)],
			[Vector3(e, 0, e), Vector3(-e, 0, e)], [Vector3(-e, 0, e), Vector3(-e, 0, -e)]]:
		EnvBuilder.cliff(self, _y(side[0]), _y(side[1]), 14.0, _rng, 0.0, "sand")
	# Boulder clusters.
	var placed := 0
	while placed < 26:
		var c := Vector3(_rng.randf_range(-52, 52), 0, _rng.randf_range(-52, 52))
		if not _clear(c, 1.0):
			continue
		placed += 1
		for k in _rng.randi_range(2, 4):
			var p := c + Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.6, 1.6))
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.1, 0), _rng.randf_range(0.35, 0.9) * (1.6 if k == 0 else 1.0),
				_rng, k == 0, 0.0, "sand")
	# Trees: willows and oaks along the stream, olive groves on the slopes,
	# and only dead snags near the crater where the dark has reached.
	for i in 46:
		var z := _rng.randf_range(-52, 52)
		var p := Vector3(river_x(z) + (1.0 if i % 2 == 0 else -1.0) * _rng.randf_range(4.0, 9.0), 0, z)
		if not _clear(p):
			continue
		if p.distance_to(CRATER_POS) < 24.0:
			_dead_tree(_y(p))
		else:
			EnvBuilder.tree(self, _y(p) + Vector3(0, -0.1, 0), _rng.randf_range(3.0, 4.6), _rng, "oak", true)
	for g: Vector3 in [Vector3(-38, 0, 40), Vector3(-12, 0, 44), Vector3(-44, 0, -16), Vector3(30, 0, 30)]:
		for k in 7:
			var p := g + Vector3(float(k % 3) * 3.2 - 3.2, 0, float(k / 3) * 3.2 - 3.2) + Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6))
			if _clear(p):
				EnvBuilder.tree(self, _y(p), _rng.randf_range(2.2, 3.0), _rng, "olive", true)
	for i in 14:
		var p := Vector3(_rng.randf_range(-50, 50), 0, _rng.randf_range(-50, 50))
		if _clear(p, 1.0) and p.distance_to(CRATER_POS) > 22.0:
			EnvBuilder.tree(self, _y(p), _rng.randf_range(4.0, 5.0), _rng, "cypress", true)
	_woods()
	_scrub()
	_meadow()
	# The pilgrim road: waystones and fallen columns.
	var a := Vector3(TOWN_POS.x, 0, TOWN_POS.z - 9.0)
	var b := Vector3(CRATER_POS.x - 8.0, 0, CRATER_POS.z + 8.0)
	for t: float in [0.3, 0.55, 0.8]:
		_waystone(_y(a.lerp(b, t) + Vector3(2.2, 0, 0.8)))
	for t: float in [0.18, 0.42, 0.68]:
		var p := a.lerp(b, t) + Vector3(-2.4, 0, -1.0)
		var col := EnvBuilder.pillar(self, _y(p) + Vector3(0, -0.1, 0), 6.0, "ashlar", true)
		col.scale = Vector3.ONE * 0.45
		col.rotation.y = _rng.randf() * TAU
		var drum := EnvBuilder.cylinder(self, 0.27, 0.27, 1.6, _y(p + Vector3(1.3, 0, 0.6)) + Vector3(0, 0.25, 0), "ashlar", 8)
		drum.rotation = Vector3(0, _rng.randf() * TAU, PI * 0.5)


## Waist-high obelisk with a faint rune glow at its crown.
func _waystone(at: Vector3) -> void:
	EnvBuilder.box(self, Vector3(1.1, 0.25, 1.1), at + Vector3(0, 0.12, 0), "dark_ashlar")
	var shaft := EnvBuilder.cylinder(self, 0.16, 0.34, 1.9, at + Vector3(0, 1.2, 0), "dark_ashlar", 4)
	shaft.rotation.y = PI * 0.25
	var cap := EnvBuilder.cylinder(self, 0.0, 0.18, 0.3, at + Vector3(0, 2.3, 0), "waystone", 4)
	cap.rotation.y = PI * 0.25
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.7, 0.85, 1.0)
	glow.light_energy = 0.6
	glow.omni_range = 4.0
	glow.position = at + Vector3(0, 2.4, 0)
	add_child(glow)
	EnvBuilder.solid(self, Vector3(0.8, 3.0, 0.8), at + Vector3(0, 1.5, 0))


## Dry scrub: a few hundred low, dusty bushes in one MultiMesh.
func _scrub() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.35
	mesh.height = 0.45
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.36, 0.13)
	mat.roughness = 1.0
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	var tries := 0
	while xf.size() < 260 and tries < 4000:
		tries += 1
		var p := Vector3(_rng.randf_range(-54, 54), 0, _rng.randf_range(-54, 54))
		if not _clear(p, -2.0) or _noise.get_noise_2d(p.x * 2.0, p.z * 2.0) < -0.05:
			continue
		var s := _rng.randf_range(0.6, 1.5)
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.6, 1.0), s))
		xf.append(Transform3D(basis, _y(p) + Vector3(0, 0.08, 0)))
		var near_crater := p.distance_to(CRATER_POS) < 22.0
		cols.append(Color(0.3, 0.28, 0.2) if near_crater else Color(0.22, 0.34, 0.12).lerp(Color(0.36, 0.46, 0.16), _rng.randf()))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	mat.vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


## Grass tufts and wildflowers across the meadows, in drifts that follow a
## noise field. The grass yellows and thins toward the crater, where the dark
## has reached, and there is none on the burnt ground.
func _meadow() -> void:
	var lush := PackedVector3Array()
	var dry := PackedVector3Array()
	var tries := 0
	while lush.size() + dry.size() < 18000 and tries < 90000:
		tries += 1
		var p := Vector3(_rng.randf_range(-56, 56), 0, _rng.randf_range(-56, 56))
		var dc := p.distance_to(CRATER_POS)
		if dc < 17.0 or absf(p.x - river_x(p.z)) < 2.2 or _road_dist(p) < 1.1:
			continue
		if p.distance_to(TOWN_POS) < 6.0 or height(p.x, p.z) > 4.5:
			continue
		# Drifts: dense in the hollows of the noise, sparse on the crowns.
		var n := _noise.get_noise_2d(p.x * 1.3, p.z * 1.3)
		if _rng.randf() > clampf(0.75 + n * 1.4, 0.15, 1.0):
			continue
		if dc < 30.0 and _rng.randf() > (dc - 17.0) / 13.0:
			continue
		if dc < 34.0:
			dry.append(_y(p))
		else:
			lush.append(_y(p))
	EnvBuilder.grass(self, lush, _rng, 0.09)
	EnvBuilder.grass(self, dry, _rng, 0.0, Color(0.42, 0.42, 0.2), Color(0.6, 0.52, 0.28))


## Copses of oak in the far corners of the valley and river shingle.
func _woods() -> void:
	for c: Vector3 in [Vector3(-48, 0, -44), Vector3(-50, 0, 6), Vector3(8, 0, 50), Vector3(48, 0, 46), Vector3(-6, 0, -50)]:
		for k in 9:
			var p := c + Vector3(_rng.randf_range(-7, 7), 0, _rng.randf_range(-7, 7))
			if _clear(p, 0.5) and p.distance_to(CRATER_POS) > 26.0:
				EnvBuilder.tree(self, _y(p) + Vector3(0, -0.1, 0), _rng.randf_range(3.4, 5.2), _rng,
					"oak" if k % 4 != 0 else "cypress", true)
	# Shingle: small pale stones along both banks of the stream.
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.14
	mesh.radial_segments = 6
	mesh.rings = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var n := int(700 * Graphics.clutter_density())
	mm.instance_count = n
	for i in n:
		var z := _rng.randf_range(-56, 56)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var p := Vector3(river_x(z) + side * _rng.randf_range(1.8, 4.5), 0, z)
		var s := _rng.randf_range(0.6, 2.2)
		var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.6, 1.0), s * _rng.randf_range(0.8, 1.3)))
		mm.set_instance_transform(i, Transform3D(b, _y(p) + Vector3(0, 0.02, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = EnvBuilder.rock_material(0.0, 2.0, "sand")
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## The stream: a ribbon of water down the middle of the riverbed.
func _stream() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := -HALF
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var first := true
	while z <= HALF:
		var cx := river_x(z)
		var y := maxf(height(cx, z), height(cx - 1.5, z)) + 0.4
		var half_w := 2.3 + sin(z * 0.17) * 0.5
		var l := Vector3(cx - half_w, y, z)
		var r := Vector3(cx + half_w, y, z)
		if not first:
			for v: Vector3 in [prev_l, prev_r, r, prev_l, r, l]:
				st.set_uv(Vector2(v.x, v.z) * 0.15)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		prev_l = l
		prev_r = r
		first = false
		z += 1.5
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.38, 0.45, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.06
	m.metallic = 0.2
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 4.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.08
	nt.noise = fn
	m.normal_enabled = true
	m.normal_texture = nt
	m.normal_scale = 0.5
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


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
	var title := UiTheme.label("Valley of the Dry River", 30, UiTheme.GOLD, "bold")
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
