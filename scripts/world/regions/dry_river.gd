extends "res://scripts/world/region.gd"
## The valley of the Dry River between Bethabara and Harrowmere Crater [G],
## after the Euphrates dried in Rev 16:12 [S] (story bible, "The surface").
## In the slice it is the last living country before the descent: meadows,
## olive groves, a thin stream in the riverbed, and near the crater the
## grass burns out to ash and dead trees where the dark shows through.
##
## Bethabara sits on its plateau to the south west, Bethabara beyond Jordan
## [S] John 1:28; the crater where the market fell smokes to the north east.
## The river comes down from the Lake through the pass in the north wall,
## and the Wilderness of Tombs lies through the pass to the east.
##
## One set, several looks (style guide): the dressing swaps the grass, the
## water (a full river in the Prelude, a stream, a cracked bed in Act I), the
## ground colours and the share of dead trees.

const TOWN_POS := Vector3(-30, 0, 30)
const CRATER_POS := Vector3(35, 0, -35)
const START := Vector3(-30, 0, 21)
## Where things are in the valley [G].
const WOODS_NORTH := Vector3(-6, 0, -50)
const TAMSIN_CAMP := Vector3(-10, 0, -40)
const EWE_POS := Vector3(14, 0, -24)
const PACK_POS := Vector3(44, 0, 8)
## Fishing [G]: a pool on the stream's west bank, north of Bethabara, in the
## acts the river has water (a stream in the slice, the full river in the
## Prelude). The spot stands back from the water as far as the river is wide.
const FISH_POOL_Z := 20.0
const WOODS := [Vector3(-48, 0, -44), Vector3(-50, 0, 6), Vector3(8, 0, 50), Vector3(48, 0, 46), WOODS_NORTH]
## Mesas on the horizon (the north one stands aside of the pass to the Lake).
const MESAS := [Vector3(-46, 0, -38), Vector3(-20, 0, -50), Vector3(48, 0, 18), Vector3(22, 0, 46),
	Vector3(-50, 0, 4), Vector3(27, 0, -57)]

var crater_light: OmniLight3D
var _time := 0.0
var _lush := PackedVector3Array()
var _dry := PackedVector3Array()
var _tries := 0


## Bethabara's plateau and the crater: a raised rim around a sunken bowl.
## Before the ground opens (`crater` false: the Opening and Act I until the
## swallowing) Harrowmere stands there on a low, level rise instead.
static func shape(x: float, z: float, h: float, crater: bool = true) -> float:
	var td := Vector2(x - TOWN_POS.x, z - TOWN_POS.z).length()
	h = lerpf(1.2, h, smoothstep(9.0, 16.0, td))
	var cd := Vector2(x - CRATER_POS.x, z - CRATER_POS.z).length()
	if not crater:
		return lerpf(1.4, h, smoothstep(9.0, 16.0, cd))
	h += 3.2 * exp(-pow((cd - 9.0) / 3.5, 2.0))
	h -= 4.5 * (1.0 - smoothstep(0.0, 8.0, cd))
	return h


## Distance to the old pilgrim road from Bethabara's gate to the crater rim.
static func road_dist(p: Vector3) -> float:
	var a := Vector2(TOWN_POS.x, TOWN_POS.z - 9.0)
	var b := Vector2(CRATER_POS.x - 8.0, CRATER_POS.z + 8.0)
	var q := Vector2(p.x, p.z)
	var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return (q - (a + (b - a) * t)).length()


func steps() -> Array[Callable]:
	var out := terrain_steps()
	out.append_array([_stream, _bethabara_model, _crater_or_town, _mesas_and_walls, _boulders, _stream_trees, _groves,
		_woods, _shingle, _scrub, _meadow_points, _road, pass_markers, locust_swarms])
	out.append(build_waystones)
	out.append(build_fishing_spots)
	return out


func fishing_spots() -> Dictionary:
	var water: String = look("water", "stream")
	if water == "dry":
		return {}
	var cx: float = terrain.river_x(FISH_POOL_Z)
	var back := 6.4 if water == "full" else 3.6
	return {"stream_pool": {"pos": Vector3(cx - back, 0, FISH_POOL_Z), "water": "stream", "name": "A pool in the stream"}}


func _process(delta: float) -> void:
	_time += delta
	if crater_light:
		crater_light.light_energy = 4.0 + sin(_time * 3.1) * 0.6 + sin(_time * 7.7) * 0.3


## Terrain colour: the dressing's meadow, golden grass on the rises, pale
## shingle along the stream, the worn pilgrim road, rocky slopes, and the
## dead, burnt ground around the crater where the dark has broken through
## (none while Harrowmere stands).
func ground_color(x: float, z: float, h: float) -> Color:
	var n: float = terrain.noise.get_noise_2d(x * 3.0 + 50.0, z * 3.0) * 0.5 + 0.5
	var dark: Color = look("meadow_dark", Color(0.22, 0.36, 0.12))
	var c := dark.lerp(look("meadow_light", Color(0.4, 0.5, 0.18)), n)
	c = c.lerp(look("meadow_gold", Color(0.55, 0.5, 0.22)), smoothstep(0.62, 0.85, n) * 0.5)
	var rd := absf(x - terrain.river_x(z))
	c = c.lerp(look("riverbed", Color(0.56, 0.52, 0.42)), 1.0 - smoothstep(1.5, 3.8, rd))
	c = c.lerp(look("road", Color(0.52, 0.44, 0.32)), (1.0 - smoothstep(0.8, 1.8, road_dist(Vector3(x, 0, z)))) * 0.75)
	c = c.lerp(ROCK, smoothstep(5.0, 14.0, h))
	if not terrain.crater:
		return c
	var cd := Vector2(x - CRATER_POS.x, z - CRATER_POS.z).length()
	c = c.lerp(Color(0.24, 0.2, 0.14), 1.0 - smoothstep(14.0, 24.0, cd))
	c = c.lerp(Color(0.1, 0.08, 0.08), 1.0 - smoothstep(8.0, 15.0, cd))
	c = c.lerp(Color(0.55, 0.16, 0.06), 1.0 - smoothstep(3.0, 7.0, cd))
	return c


## Kept clear of scatter: the town, the crater, the start, the riverbed, the
## road, the quest spots and the passes.
func clear(p: Vector3, pad: float = 0.0) -> bool:
	if p.distance_to(TOWN_POS) <= 11.0 + pad or p.distance_to(CRATER_POS) <= 13.0 + pad:
		return false
	if p.distance_to(START) <= 5.0 + pad or absf(p.x - terrain.river_x(p.z)) <= 3.5 + pad or road_dist(p) <= 2.5 + pad:
		return false
	for spot: Vector3 in [TAMSIN_CAMP, EWE_POS, PACK_POS]:
		if p.distance_to(spot) <= 4.0 + pad:
			return false
	return clear_of_passes(p, pad) and clear_of_waystones(p, pad) and clear_of_fishing(p, pad)


# --- build steps ------------------------------------------------------------------------

## Water down the middle of the riverbed: a wide river between green banks
## in the Prelude, a thin stream in the slice, none once the river is dry.
func _stream() -> void:
	var water: String = look("water", "stream")
	if water == "dry":
		return
	var full := water == "full"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := center.z - HALF
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var first := true
	while z <= center.z + HALF:
		var cx: float = terrain.river_x(z)
		var y := maxf(height(cx, z), height(cx - 1.5, z)) + (0.95 if full else 0.4)
		var half_w := (5.0 + sin(z * 0.13) * 0.6) if full else (2.3 + sin(z * 0.17) * 0.5)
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
	mi.name = "Stream"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = look("water_color", Color(0.2, 0.38, 0.45, 0.82))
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


func _bethabara_model() -> void:
	var root := Node3D.new()
	root.name = "Bethabara"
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
	var houses := [Vector3(-2.4, 0, -1.6), Vector3(2.0, 0, -2.4), Vector3(-2.8, 0, 2.0), Vector3(2.6, 0, 1.6),
		Vector3(0.2, 0, 3.4), Vector3(-0.5, 0, -3.4)]
	for s: Vector3 in houses:
		var w := rng.randf_range(1.2, 1.8)
		var dp := rng.randf_range(1.1, 1.5)
		EnvBuilder.box(root, Vector3(w, 0.9, dp), s + Vector3(0, 0.45, 0), "plaster")
		EnvBuilder.box(root, Vector3(w + 0.25, 0.4, dp + 0.25), s + Vector3(0, 1.1, 0), "shingles")
		var win := EnvBuilder.box(root, Vector3(0.24, 0.24, 0.05), s + Vector3(0, 0.5, dp * 0.5 + 0.03), "window")
		win.name = "Window"
	# Chapel and bell tower.
	EnvBuilder.box(root, Vector3(1.6, 1.3, 2.5), Vector3(0.4, 0.65, 0.2), "ashlar")
	EnvBuilder.box(root, Vector3(0.75, 2.7, 0.75), Vector3(0.4, 1.35, -1.3), "ashlar")
	EnvBuilder.box(root, Vector3(0.9, 0.45, 0.9), Vector3(0.4, 2.9, -1.3), "shingles")
	var glow := EnvBuilder.fire_light(root, Vector3(0, 3.0, 0), 2.2, 14.0, false)
	glow.light_color = Color(1.0, 0.65, 0.35)
	marker(root, "Bethabara", 4.5)


## The crater where Harrowmere was, or, before the ground opens, the town
## itself (the world map's terrain says which).
func _crater_or_town() -> void:
	if terrain.crater:
		_crater_model()
	else:
		_harrowmere_model()


## Harrowmere before the swallowing [G] (script 02): stone houses round a
## square and a well, a chapel with a bell tower, the sheepfold on the slope
## with a few sheep, inside a ring of low dry-stone wall open to the north.
func _harrowmere_model() -> void:
	var root := Node3D.new()
	root.name = "Harrowmere"
	root.position = _y(CRATER_POS)
	add_child(root)
	var r := 5.2
	for i in 16:
		var a := TAU * i / 16.0
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.3:
			continue
		var p := Vector3(cos(a), 0, sin(a)) * r
		EnvBuilder.box(root, Vector3(2.1, 0.45, 0.4), p + Vector3(0, 0.22, 0), "ashlar", false, -a + PI * 0.5)
	var houses := [Vector3(-2.6, 0, -2.0), Vector3(-3.0, 0, 1.2), Vector3(2.4, 0, 2.6), Vector3(-0.4, 0, 3.4),
		Vector3(-2.2, 0, -3.6)]
	for s: Vector3 in houses:
		var w := rng.randf_range(1.1, 1.6)
		var dp := rng.randf_range(1.0, 1.4)
		EnvBuilder.box(root, Vector3(w, 0.8, dp), s + Vector3(0, 0.4, 0), "ashlar" if s.x < 0.0 else "plaster")
		EnvBuilder.box(root, Vector3(w + 0.25, 0.35, dp + 0.25), s + Vector3(0, 0.97, 0), "shingles")
		var win := EnvBuilder.box(root, Vector3(0.22, 0.22, 0.05), s + Vector3(0, 0.45, dp * 0.5 + 0.03), "window")
		win.name = "Window"
	# The chapel and its bell tower, east of the square.
	EnvBuilder.box(root, Vector3(1.4, 1.2, 2.2), Vector3(1.8, 0.6, -1.4), "ashlar")
	EnvBuilder.box(root, Vector3(0.7, 2.4, 0.7), Vector3(1.8, 1.2, -2.9), "ashlar")
	EnvBuilder.box(root, Vector3(0.85, 0.4, 0.85), Vector3(1.8, 2.6, -2.9), "shingles")
	# The well in the square, and the sheepfold to the south east.
	EnvBuilder.cylinder(root, 0.35, 0.4, 0.35, Vector3(0, 0.17, 0), "ashlar", 8)
	var fold := Vector3(3.4, 0, 0.0)
	for i in 10:
		var a := TAU * i / 10.0
		if i == 5:
			continue
		EnvBuilder.box(root, Vector3(0.75, 0.3, 0.2), fold + Vector3(cos(a), 0, sin(a)) * 1.1 + Vector3(0, 0.15, 0), "ashlar", false, -a + PI * 0.5)
	for k in 3:
		var sheep := EnvBuilder.box(root, Vector3(0.32, 0.22, 0.2), fold + Vector3(-0.4 + k * 0.4, 0.16, -0.3 + float(k % 2) * 0.5), "bone")
		sheep.name = "Sheep%d" % k
	var glow := EnvBuilder.fire_light(root, Vector3(0, 2.6, 0), 1.8, 12.0, false)
	glow.light_color = Color(1.0, 0.7, 0.4)
	marker(root, "Harrowmere", 4.5)


func _crater_model() -> void:
	var root := Node3D.new()
	root.name = "Crater"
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
		var a := TAU * i / 16.0 + rng.randf() * 0.3
		var p := CRATER_POS + Vector3(cos(a), 0, sin(a)) * rng.randf_range(8.0, 10.5)
		EnvBuilder.rock(self, _y(p) + Vector3(0, -0.2, 0), rng.randf_range(0.5, 0.9), rng, false, 0.5)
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
	crater_light = EnvBuilder.fire_light(root, Vector3(0, 3.0, 0), 4.0, 24.0, false)
	crater_light.light_color = Color(1.0, 0.35, 0.12)
	marker(root, "Harrowmere Crater", 7.0)


func _mesas_and_walls() -> void:
	for m: Vector3 in MESAS:
		EnvBuilder.mesa(self, _y(m) + Vector3(0, -0.5, 0), rng.randf_range(4.0, 6.5), rng.randf_range(7.0, 12.0), rng)
	build_walls("sand")


func _boulders() -> void:
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 400:
		tries += 1
		var c := Vector3(rng.randf_range(-52, 52), 0, rng.randf_range(-52, 52))
		if not clear(c, 1.0):
			continue
		placed += 1
		for k in rng.randi_range(2, 4):
			var p := c + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.1, 0), rng.randf_range(0.35, 0.9) * (1.6 if k == 0 else 1.0),
				rng, k == 0, 0.0, "sand")


## Willows and oaks along the stream, and only dead snags near the crater
## where the dark has reached.
func _stream_trees() -> void:
	for i in 46:
		var z := rng.randf_range(-52, 52)
		var p := Vector3(terrain.river_x(z) + (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(4.0, 9.0), 0, z)
		if not clear(p):
			continue
		if terrain.crater and p.distance_to(CRATER_POS) < 24.0:
			dead_tree(_y(p))
		else:
			tree_or_snag(_y(p) + Vector3(0, -0.1, 0), rng.randf_range(3.0, 4.6), "oak")


## Olive groves on the slopes and cypress spires.
func _groves() -> void:
	for g: Vector3 in [Vector3(-38, 0, 40), Vector3(-12, 0, 44), Vector3(-44, 0, -16), Vector3(30, 0, 30)]:
		for k in 7:
			var p := g + Vector3(float(k % 3) * 3.2 - 3.2, 0, float(k / 3) * 3.2 - 3.2) + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
			if clear(p):
				tree_or_snag(_y(p), rng.randf_range(2.2, 3.0), "olive")
	for i in 14:
		var p := Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-50, 50))
		if clear(p, 1.0) and p.distance_to(CRATER_POS) > 22.0:
			tree_or_snag(_y(p), rng.randf_range(4.0, 5.0), "cypress")


## Copses of oak in the far corners of the valley.
func _woods() -> void:
	for c: Vector3 in WOODS:
		for k in 9:
			var p := c + Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7))
			if clear(p, 0.5) and p.distance_to(CRATER_POS) > 26.0:
				tree_or_snag(_y(p) + Vector3(0, -0.1, 0), rng.randf_range(3.4, 5.2), "oak" if k % 4 != 0 else "cypress")


## Shingle: small pale stones along both banks of the stream.
func _shingle() -> void:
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
		var z := rng.randf_range(-56, 56)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var p := Vector3(terrain.river_x(z) + side * rng.randf_range(1.8, 4.5), 0, z)
		if not clear_of_fishing(p):
			p.x = terrain.river_x(z) * 2.0 - p.x
		var s := rng.randf_range(0.6, 2.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.0), s * rng.randf_range(0.8, 1.3)))
		mm.set_instance_transform(i, Transform3D(b, _y(p) + Vector3(0, 0.02, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Shingle"
	mmi.multimesh = mm
	mmi.material_override = EnvBuilder.rock_material(0.0, 2.0, "sand")
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## Low bushes in one MultiMesh, dusty grey near the crater.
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
	var dark: Color = look("scrub_dark", Color(0.22, 0.34, 0.12))
	var light: Color = look("scrub_light", Color(0.36, 0.46, 0.16))
	var tries := 0
	while xf.size() < 260 and tries < 4000:
		tries += 1
		var p := Vector3(rng.randf_range(-54, 54), 0, rng.randf_range(-54, 54))
		if not clear(p, -2.0) or terrain.noise.get_noise_2d(p.x * 2.0, p.z * 2.0) < -0.05:
			continue
		var s := rng.randf_range(0.6, 1.5)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.0), s))
		xf.append(Transform3D(basis, _y(p) + Vector3(0, 0.08, 0)))
		var near_crater: bool = terrain.crater and p.distance_to(CRATER_POS) < 22.0
		cols.append(Color(0.3, 0.28, 0.2) if near_crater else dark.lerp(light, rng.randf()))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Scrub"
	mmi.multimesh = mm
	add_child(mmi)


## Grass tufts and wildflowers across the meadows, in drifts that follow a
## noise field. The grass yellows and thins toward the crater, where the dark
## has reached, and there is none on the burnt ground. The dressing sets how
## much there is.
func _meadow_points() -> void:
	var want := int(18000 * float(look("grass", 1.0)))
	var stop := _tries + SAMPLE_BATCH
	while _lush.size() + _dry.size() < want and _tries < want * 5 and _tries < stop:
		_tries += 1
		var p := Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		var dc: float = p.distance_to(CRATER_POS) if terrain.crater else 99.0
		if not terrain.crater and p.distance_to(CRATER_POS) < 7.0:
			continue
		if dc < 17.0 or absf(p.x - terrain.river_x(p.z)) < 2.2 or road_dist(p) < 1.1 or not clear_of_fishing(p):
			continue
		if p.distance_to(TOWN_POS) < 6.0 or height(p.x, p.z) > 4.5:
			continue
		# Drifts: dense in the hollows of the noise, sparse on the crowns.
		var n: float = terrain.noise.get_noise_2d(p.x * 1.3, p.z * 1.3)
		if rng.randf() > clampf(0.75 + n * 1.4, 0.15, 1.0):
			continue
		if dc < 30.0 and rng.randf() > (dc - 17.0) / 13.0:
			continue
		if dc < 34.0:
			_dry.append(_y(p))
		else:
			_lush.append(_y(p))
	if _lush.size() + _dry.size() < want and _tries < want * 5:
		more.append(_meadow_points)
		return
	# The tufts themselves are built a few thousand at a time, next.
	more.append_array(grass_steps(_lush, look("flowers", 0.09), look("grass_a", Color(0.34, 0.5, 0.17)),
		look("grass_b", Color(0.56, 0.62, 0.24))))
	more.append_array(grass_steps(_dry, 0.0, Color(0.42, 0.42, 0.2), Color(0.6, 0.52, 0.28)))
	_lush = PackedVector3Array()
	_dry = PackedVector3Array()


## The old pilgrim road: waystones and fallen columns.
func _road() -> void:
	var a := Vector3(TOWN_POS.x, 0, TOWN_POS.z - 9.0)
	var b := Vector3(CRATER_POS.x - 8.0, 0, CRATER_POS.z + 8.0)
	for t: float in [0.3, 0.55, 0.8]:
		_waystone(_y(a.lerp(b, t) + Vector3(2.2, 0, 0.8)))
	for t: float in [0.18, 0.42, 0.68]:
		var p := a.lerp(b, t) + Vector3(-2.4, 0, -1.0)
		var col := EnvBuilder.pillar(self, _y(p) + Vector3(0, -0.1, 0), 6.0, "ashlar", true)
		col.scale = Vector3.ONE * 0.45
		col.rotation.y = rng.randf() * TAU
		var drum := EnvBuilder.cylinder(self, 0.27, 0.27, 1.6, _y(p + Vector3(1.3, 0, 0.6)) + Vector3(0, 0.25, 0), "ashlar", 8)
		drum.rotation = Vector3(0, rng.randf() * TAU, PI * 0.5)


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
