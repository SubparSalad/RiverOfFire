extends Node3D
## One region of the world map, built in small steps so the streamer can
## spread the work over several frames (scripts/world/world_streamer.gd).
## A builder in scripts/world/regions/ extends this: its steps() lists what
## to make, and its static shape(x, z, h) bends the shared ground to its
## features (WorldTerrain.shape calls it), leaving h unchanged near the
## tile's edges.
##
## Everything is placed in world coordinates (the node sits at the origin),
## so freeing the node takes the whole region away.

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Waystones := preload("res://scripts/data/waystones.gd")

const TILE := 140.0
const HALF := 70.0
## One-metre terrain cells, built in strips of ROWS rows.
const GRID := 140
const ROWS := 14
## The cliff line inside the mountain wall.
const CLIFF := 60.0
const ROCK := Color(0.42, 0.38, 0.32)
## Grass sampling tries per build step: a step that samples more runs again.
const SAMPLE_BATCH := 4000
## Scatter keeps this far from a waystone, so the party can stand beside it.
const WAYSTONE_CLEAR := 6.0
## And this far from a fishing spot (the party stands on it to cast).
const FISHING_CLEAR := 3.0

signal built

var id := ""
var data: Dictionary = {}
## The dressing worn in this act (DressingData.to_dict()).
var dressing: Dictionary = {}
## The world map's WorldTerrain (untyped: it preloads the builders).
var terrain
var center := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var is_built := false
## Steps a step adds as it runs (the grass, once its points are known). The
## streamer runs them right after the step that added them.
var more: Array[Callable] = []

## This region's waystones (data/waystones/), found on first use.
var _stones: Array[Vector3] = []
var _stones_found := false
## This region's fishing spots (fishing_spots()), found on first use.
var _fish_spots: Array[Vector3] = []
var _fish_found := false

static var _terrain_mat: StandardMaterial3D
static var _strip_index: PackedInt32Array


func setup(region_id: String, region: Dictionary, look: Dictionary, world_terrain) -> void:
	id = region_id
	name = "Region_" + region_id
	data = region
	dressing = look
	terrain = world_terrain
	var t: Vector2i = region["tile"]
	center = Vector3(t.x * TILE, 0.0, t.y * TILE)
	rng.seed = int(region.get("rng_seed", 1))


## The build, in order. Builders override this and usually start with
## terrain_steps().
func steps() -> Array[Callable]:
	var out := terrain_steps()
	out.append(build_walls)
	out.append(build_waystones)
	return out


func finish() -> void:
	is_built = true
	built.emit()


func look(key: String, fallback: Variant = null) -> Variant:
	return dressing.get(key, fallback)


func height(x: float, z: float) -> float:
	return terrain.height(x, z)


func _y(p: Vector3) -> Vector3:
	return Vector3(p.x, terrain.height(p.x, p.z), p.z)


# --- terrain -------------------------------------------------------------------------

## Ground colour at a point. The default: the dressing's meadow, the
## riverbed where the Dry River runs, bare rock up the slopes.
func ground_color(x: float, z: float, h: float) -> Color:
	var n: float = terrain.noise.get_noise_2d(x * 3.0 + 50.0, z * 3.0) * 0.5 + 0.5
	var dark: Color = look("meadow_dark", Color(0.22, 0.36, 0.12))
	var c := dark.lerp(look("meadow_light", Color(0.4, 0.5, 0.18)), n)
	c = c.lerp(look("meadow_gold", Color(0.55, 0.5, 0.22)), smoothstep(0.62, 0.85, n) * 0.5)
	var rd := absf(x - terrain.river_x(z))
	c = c.lerp(look("riverbed", Color(0.56, 0.52, 0.42)), (1.0 - smoothstep(1.5, 3.8, rd)) * terrain.river_strength(z))
	return c.lerp(ROCK, smoothstep(5.0, 14.0, h))


func terrain_steps() -> Array[Callable]:
	var out: Array[Callable] = []
	for s in GRID / ROWS:
		out.append(_terrain_strip.bind(s))
	return out


## One strip of the tile's terrain: ROWS rows of one-metre cells with
## vertex colours and normals taken from the shared height field, so strips
## and regions meet without a seam.
func _terrain_strip(s: int) -> void:
	var w := GRID + 1
	var ox := center.x - HALF
	var oz := center.z - HALF + s * ROWS
	var hs := PackedFloat32Array()
	hs.resize((w + 2) * (ROWS + 3))
	for j in ROWS + 3:
		for i in w + 2:
			hs[j * (w + 2) + i] = terrain.height(ox + i - 1, oz + j - 1)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(w * (ROWS + 1))
	norms.resize(verts.size())
	cols.resize(verts.size())
	uvs.resize(verts.size())
	var v := 0
	for j in ROWS + 1:
		for i in w:
			var k := (j + 1) * (w + 2) + i + 1
			var x := ox + i
			var z := oz + j
			var h := hs[k]
			verts[v] = Vector3(x, h, z)
			norms[v] = Vector3(hs[k - 1] - hs[k + 1], 2.0, hs[k - w - 2] - hs[k + w + 2]).normalized()
			cols[v] = ground_color(x, z, h)
			uvs[v] = Vector2(x, z) * 0.25
			v += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = _indices()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain%d" % s
	mi.mesh = mesh
	mi.material_override = terrain_material()
	mi.add_to_group("terrain")
	add_child(mi)


static func _indices() -> PackedInt32Array:
	if _strip_index.is_empty():
		var w := GRID + 1
		for j in ROWS:
			for i in GRID:
				var k := j * w + i
				_strip_index.append_array(PackedInt32Array([k, k + 1, k + w, k + 1, k + w + 1, k + w]))
	return _strip_index


## Vertex colours over a fine noise grain and a soft bump, shared by every
## strip of every region.
static func terrain_material() -> StandardMaterial3D:
	if _terrain_mat != null:
		return _terrain_mat
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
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
	_terrain_mat = mat
	return mat


# --- walls and passes -------------------------------------------------------------------

## The cliff line inside the mountain wall, broken where a pass opens.
func build_walls(palette: String = "sand") -> void:
	var e := CLIFF
	var sides := {"north": [Vector3(-e, 0, -e), Vector3(e, 0, -e)], "east": [Vector3(e, 0, -e), Vector3(e, 0, e)],
		"south": [Vector3(e, 0, e), Vector3(-e, 0, e)], "west": [Vector3(-e, 0, e), Vector3(-e, 0, -e)]}
	var gaps := {}
	for p: Array in terrain.passes_of(id):
		var side: String = p[2]
		var list: Array = gaps.get(side, [])
		list.append(p)
		gaps[side] = list
	for side: String in sides:
		var a: Vector3 = center + sides[side][0]
		var b: Vector3 = center + sides[side][1]
		for seg: Array in _split(a, b, gaps.get(side, [])):
			EnvBuilder.cliff(self, _y(seg[0]), _y(seg[1]), 14.0, rng, 0.0, palette)


## The wall from a to b in pieces, leaving a gap around each pass.
func _split(a: Vector3, b: Vector3, gaps: Array) -> Array:
	var length := a.distance_to(b)
	var dir := (b - a) / length
	var cuts: Array[Vector2] = []
	for g: Array in gaps:
		var at: Vector3 = g[0]
		var t := (at - a).dot(dir)
		var half: float = g[4] + 7.0
		cuts.append(Vector2(t - half, t + half))
	cuts.sort_custom(func(u: Vector2, w: Vector2) -> bool: return u.x < w.x)
	var out: Array = []
	var from := 0.0
	for c: Vector2 in cuts:
		if c.x > from + 3.0:
			out.append([a + dir * from, a + dir * c.x])
		from = maxf(from, c.y)
	if length > from + 3.0:
		out.append([a + dir * from, b])
	return out


## Is a point clear of this region's passes (so scatter keeps them open)?
func clear_of_passes(p: Vector3, pad: float = 0.0) -> bool:
	for q: Array in terrain.passes_of(id):
		var at: Vector3 = q[0]
		var w: float = q[4] + 3.0 + pad
		var side: String = q[2]
		var along := absf(p.x - at.x) if side in ["north", "south"] else absf(p.z - at.z)
		var across := absf(p.z - at.z) if side in ["north", "south"] else absf(p.x - at.x)
		if along < w and across < 26.0:
			return false
	return true


## Is a point clear of this region's waystones (so scatter leaves room
## round them)?
func clear_of_waystones(p: Vector3, pad: float = 0.0) -> bool:
	if not _stones_found:
		_stones_found = true
		var list := Waystones.in_region(id)
		for wid: String in list:
			var at: Vector3 = list[wid]["position"]
			_stones.append(at)
	for at: Vector3 in _stones:
		if Vector2(p.x - at.x, p.z - at.z).length() < WAYSTONE_CLEAR + pad:
			return false
	return true


## The pilgrim's waystones [G] that stand in this region (data/waystones/):
## a worn stone on an ashlar footing with a faint blue light at its crown,
## like the Gates' and Bethabara's, on the ground. Each is a StaticBody3D
## named "Waystone_<id>" in the "waystone" group; the world map prompts the
## party to pray at it.
func build_waystones() -> void:
	var list := Waystones.in_region(id)
	for wid: String in list:
		var at: Vector3 = list[wid]["position"]
		var body := StaticBody3D.new()
		body.name = "Waystone_" + wid
		body.position = _y(at) + Vector3(0, -0.15, 0)
		body.add_to_group("waystone")
		add_child(body)
		EnvBuilder.box(body, Vector3(1.5, 0.45, 1.5), Vector3(0, 0.22, 0), "ashlar")
		var stone := EnvBuilder.cylinder(body, 0.32, 0.56, 2.0, Vector3(0, 1.45, 0), "waystone", 6)
		stone.rotation.y = 0.4
		var shape := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.7
		cs.height = 2.4
		shape.shape = cs
		shape.position.y = 1.2
		body.add_child(shape)
		var light := OmniLight3D.new()
		light.light_color = Color(0.65, 0.8, 1.0)
		light.light_energy = 1.2
		light.omni_range = 5.0
		light.position.y = 2.6
		body.add_child(light)


## A gold place name over a pass, naming the region beyond.
func pass_markers() -> void:
	for q: Array in terrain.passes_of(id):
		var beyond: String = q[1]
		var at: Vector3 = q[0]
		var dir: Vector2i = terrain.side_dir(q[2])
		var inside := at - Vector3(dir.x, 0, dir.y) * 16.0
		var root := Node3D.new()
		root.name = "Pass_" + beyond
		root.position = _y(inside)
		add_child(root)
		marker(root, q[3], 5.0)


func marker(parent: Node3D, text: String, y: float) -> Label3D:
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
	return l


# --- dressing helpers ----------------------------------------------------------------

## Grass over points, one step per 32-metre band of x (two grass chunks
## wide, so no chunk is split between steps) so no frame stalls.
func grass_steps(points: PackedVector3Array, flowers: float, tint_a: Color, tint_b: Color) -> Array[Callable]:
	var bands := {}
	for p: Vector3 in points:
		var k := floori(p.x / 32.0)
		if not bands.has(k):
			bands[k] = []
		(bands[k] as Array).append(p)
	var keys := bands.keys()
	keys.sort()
	var out: Array[Callable] = []
	for k: int in keys:
		out.append(_grass_part.bind(PackedVector3Array(bands[k]), flowers, tint_a, tint_b))
	return out


func _grass_part(points: PackedVector3Array, flowers: float, tint_a: Color, tint_b: Color) -> void:
	EnvBuilder.grass(self, points, rng, flowers, tint_a, tint_b)


## A dead snag: trunk and three bare limbs.
func dead_tree(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = rng.randf() * TAU
	add_child(root)
	var h := rng.randf_range(2.0, 3.4)
	EnvBuilder.cylinder(root, 0.07, 0.16, h, Vector3(0, h * 0.5, 0), "wood", 6)
	for k in 3:
		var br := EnvBuilder.cylinder(root, 0.02, 0.06, h * 0.45, Vector3(0, h * (0.55 + k * 0.12), 0), "wood", 5)
		br.rotation = Vector3(0, k * 2.1, 0.8 + k * 0.2)
		br.position += br.basis.y * h * 0.2


## A living tree, or a dead one for the dressing's share of dead trees.
func tree_or_snag(at: Vector3, tall: float, kind: String) -> void:
	if rng.randf() < float(look("dead_trees", 0.0)):
		dead_tree(at)
	else:
		EnvBuilder.tree(self, at, tall, rng, kind, true)


## Locust swarms (Rev 9:3) wheeling on the horizon: dark specks in slow,
## churning clouds high over the region's far side.
func locust_swarms() -> void:
	if not look("locusts", false):
		return
	for off: Vector3 in [Vector3(-38, 26, -52), Vector3(44, 30, -40), Vector3(10, 34, -60)]:
		var p := GPUParticles3D.new()
		p.name = "Locusts"
		p.amount = 220
		p.lifetime = 7.0
		p.preprocess = 7.0
		p.position = center + off
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 9.0
		pm.direction = Vector3(1, 0.1, 0.3)
		pm.spread = 180.0
		pm.initial_velocity_min = 1.5
		pm.initial_velocity_max = 3.5
		pm.gravity = Vector3.ZERO
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 2.4
		pm.turbulence_noise_scale = 6.0
		pm.scale_min = 0.6
		pm.scale_max = 1.2
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.28, 0.16)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_color = Color(0.12, 0.09, 0.07)
		q.material = m
		p.draw_pass_1 = q
		p.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
		p.add_to_group("locusts")
		add_child(p)


# --- fishing spots -------------------------------------------------------------------

## Where the party can fish in this region [G] (content scope, Fishing):
## spot id -> {pos, water ("lake" or "stream"), name}. None by default;
## builders with water override it (it may depend on the act's dressing).
func fishing_spots() -> Dictionary:
	return {}


## Is a point clear of this region's fishing spots (so scatter leaves the
## water's edge open there)?
func clear_of_fishing(p: Vector3, pad: float = 0.0) -> bool:
	if not _fish_found:
		_fish_found = true
		var spots := fishing_spots()
		for sid: String in spots:
			var at: Vector3 = spots[sid]["pos"]
			_fish_spots.append(at)
	for at: Vector3 in _fish_spots:
		if Vector2(p.x - at.x, p.z - at.z).length() < FISHING_CLEAR + pad:
			return false
	return true


## A fishing spot's marker: a leaning stake with a coiled line and a wicker
## creel by the water. Each is a Node3D named "Fishing_<id>" in the
## "fishing_spot" group, carrying its id, water and name as metadata; the
## world map offers "Cast a line" beside it (scripts/ui/fishing.gd).
func build_fishing_spots() -> void:
	var spots := fishing_spots()
	for sid: String in spots:
		var s: Dictionary = spots[sid]
		var root := Node3D.new()
		root.name = "Fishing_" + sid
		root.position = _y(s["pos"])
		root.set_meta("spot", sid)
		root.set_meta("water", String(s["water"]))
		root.set_meta("label", String(s["name"]))
		root.add_to_group("fishing_spot")
		add_child(root)
		var stake := EnvBuilder.cylinder(root, 0.035, 0.05, 1.5, Vector3(0.55, 0.65, 0.0), "wood", 6)
		stake.rotation.z = -0.4
		var coil := EnvBuilder.cylinder(root, 0.16, 0.16, 0.05, Vector3(0.42, 0.95, 0.0), "cloth_tan", 10)
		coil.rotation.x = PI * 0.5
		EnvBuilder.box(root, Vector3(0.5, 0.36, 0.38), Vector3(-0.45, 0.18, 0.25), "bark")
		EnvBuilder.box(root, Vector3(0.54, 0.05, 0.42), Vector3(-0.45, 0.38, 0.25), "wood")
