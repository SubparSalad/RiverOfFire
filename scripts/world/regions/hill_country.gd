extends "res://scripts/world/region.gd"
## The Hill Country [G name] south of the Dry River, "the hill country" of
## Luke 1:39 and Josh 21:11 [S] (script 11(a)): terraced hills, olive groves
## gone grey and vine terraces, and a stone road climbing south from the
## valley pass to Ebenhold [G], the walled town of the Way on its ridge with
## the scriptorium's great stone tower. The world-wide river course winds on
## through the hills, a dry bed under the dust and a stream in the slice's
## living look. Beside the road stands the Ebenezer stone, "Hitherto hath the
## LORD helped us" (1 Sam 7:12) [S] (content scope, Memorials).
##
## Ebenhold's own scene is Phase 2: the model here marks where its entrance
## will stand, and the ground round it stays clear of scatter.

## The town of the Way on its ridge [G]; its north gate faces the road.
const EBENHOLD_POS := Vector3(-24, 0, 150)
const EBENHOLD_R := 9.0
## The memorial stone beside the hill road [S] 1 Sam 7:12.
const EBENEZER_POS := Vector3(-14, 0, 116)
## The stone road from the valley pass to Ebenhold's gate, and the cross
## road from the Coast pass to the Ash Wastes pass by the gate [G].
const ROAD_NORTH := [Vector3(4, 0, 62), Vector3(10, 0, 96), Vector3(-2, 0, 124), Vector3(-16, 0, 136), Vector3(-24, 0, 141)]
const ROAD_WEST := [Vector3(-62, 0, 134), Vector3(-40, 0, 136), Vector3(-28, 0, 141)]
const ROAD_EAST := [Vector3(-12, 0, 137), Vector3(20, 0, 140), Vector3(42, 0, 149), Vector3(62, 0, 150)]
const ROADS := [ROAD_NORTH, ROAD_WEST, ROAD_EAST]
## Terraced hillsides [G]: centre, and TERRACE_STEPS levels of TERRACE_STEP
## metres each, every ring TERRACE_RING metres wide.
const TERRACES := [Vector3(34, 0, 112), Vector3(-36, 0, 106), Vector3(-2, 0, 176)]
const TERRACE_STEPS := 4
const TERRACE_RING := 3.25
const TERRACE_STEP := 1.4
const CENTER := Vector3(0, 0, 140)
## The stream stops this far south of the tile's centre, before the wall.
const WALL_STOP := 50.0

static var _hills: FastNoiseLite = _make_noise()

var _grass := PackedVector3Array()
var _tries := 0


static func _make_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 902
	n.frequency = 0.03
	n.fractal_octaves = 3
	return n


## The river's course (WorldTerrain.river_x; the smoke test checks they agree).
static func river_x(z: float) -> float:
	return 6.0 + sin(z * 0.045) * 16.0 + sin(z * 0.11 + 1.3) * 4.0


static func road_dist(x: float, z: float) -> float:
	return paths_dist(ROADS, x, z)


## Height of a terraced hillside above the ground at distance d from its
## centre: TERRACE_STEPS flat steps with short risers between them.
static func terrace_height(d: float) -> float:
	var outer := TERRACE_STEPS * TERRACE_RING
	if d >= outer:
		return 0.0
	var ring := (outer - d) / TERRACE_RING
	var k := floorf(ring)
	return (k + smoothstep(0.82, 1.0, ring - k)) * TERRACE_STEP


## Rolling hills between the road and the river, terraced hillsides, and
## Ebenhold's ridge, fading out before the walls.
static func shape(x: float, z: float, h: float) -> float:
	var e := maxf(absf(x - CENTER.x), absf(z - CENTER.z))
	var fade := 1.0 - smoothstep(44.0, 54.0, e)
	if fade <= 0.0:
		return h
	var keep := smoothstep(5.0, 16.0, road_dist(x, z)) * smoothstep(6.0, 16.0, absf(x - river_x(z)))
	var r := _hills.get_noise_2d(x, z) * 0.5 + 0.5
	var out := h + r * r * 7.0 * keep
	for t: Vector3 in TERRACES:
		out += terrace_height(Vector2(x - t.x, z - t.z).length())
	var td := Vector2(x - EBENHOLD_POS.x, z - EBENHOLD_POS.z).length()
	out = lerpf(3.0, out, smoothstep(13.0, 22.0, td))
	return lerpf(h, out, fade)


func steps() -> Array[Callable]:
	var out := terrain_steps()
	out.append_array([_stream, build_walls.bind("sand"), _ebenhold, _ebenezer, _terraces, _boulders, _trees, _points,
		pass_markers, locust_swarms])
	out.append(build_waystones)
	return out


## The dressing's ground, pale stone up the terraces and the paved road.
func ground_color(x: float, z: float, h: float) -> Color:
	var c := super.ground_color(x, z, h)
	c = c.lerp(Color(0.48, 0.43, 0.34), (1.0 - float(data.get("greenery", 1.0))) * 0.5)
	return c.lerp(look("road", Color(0.52, 0.44, 0.32)), (1.0 - smoothstep(1.2, 2.4, road_dist(x, z))) * 0.8)


## Kept clear: the roads, the riverbed, Ebenhold and its approach, the
## memorial, the terraces (dressed on their own), passes and waystones.
func clear(p: Vector3, pad: float = 0.0) -> bool:
	if road_dist(p.x, p.z) < 3.5 + pad or absf(p.x - terrain.river_x(p.z)) < 4.0 + pad:
		return false
	if p.distance_to(EBENHOLD_POS) < 18.0 + pad or p.distance_to(EBENEZER_POS) < 5.0 + pad:
		return false
	for t: Vector3 in TERRACES:
		if p.distance_to(t) < TERRACE_STEPS * TERRACE_RING + 2.0 + pad:
			return false
	return clear_of_passes(p, pad) and clear_of_waystones(p, pad)


## The river's water in looks that have it (the slice's stream); none under
## the dust. It ends at the south wall, where the river goes under the hills.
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
	while z <= center.z + WALL_STOP:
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
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Ebenhold [G] on its ridge: a ring of yellow stone walls with a gate to the
## north, roofs inside, and the scriptorium's great stone tower.
func _ebenhold() -> void:
	var root := Node3D.new()
	root.name = "Ebenhold"
	root.position = _y(EBENHOLD_POS)
	add_child(root)
	var r := EBENHOLD_R
	for i in 28:
		var a := TAU * i / 28.0
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.17:
			continue
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		EnvBuilder.box(root, Vector3(2.2, 2.6, 0.7), p + Vector3(0, 1.3, 0), "plaster", true, -a + PI * 0.5)
	for side: float in [-1.0, 1.0]:
		EnvBuilder.box(root, Vector3(1.2, 3.6, 1.2), Vector3(side * 1.7, 1.8, -r), "ashlar", true)
	var gate := Node3D.new()
	gate.name = "EbenholdGate"
	gate.position = Vector3(0, 0, -r - 1.5)
	root.add_child(gate)
	for s: Vector3 in [Vector3(-4.0, 0, -3.0), Vector3(3.2, 0, -3.6), Vector3(-4.6, 0, 2.6), Vector3(4.2, 0, 2.2),
			Vector3(0.6, 0, 5.2), Vector3(-1.2, 0, -5.6), Vector3(5.6, 0, -0.6)]:
		var w := rng.randf_range(1.6, 2.4)
		var dp := rng.randf_range(1.4, 2.0)
		EnvBuilder.box(root, Vector3(w, 1.4, dp), s + Vector3(0, 0.7, 0), "plaster")
		EnvBuilder.box(root, Vector3(w + 0.3, 0.45, dp + 0.3), s + Vector3(0, 1.6, 0), "shingles")
		var win := EnvBuilder.box(root, Vector3(0.28, 0.28, 0.05), s + Vector3(0, 0.8, dp * 0.5 + 0.03), "window")
		win.name = "Window"
	# The scriptorium's tower, seen from the valley pass.
	var tower := EnvBuilder.box(root, Vector3(2.4, 11.0, 2.4), Vector3(-1.0, 5.5, 0.4), "ashlar", true)
	tower.name = "ScriptoriumTower"
	EnvBuilder.box(root, Vector3(2.9, 0.6, 2.9), Vector3(-1.0, 11.2, 0.4), "ashlar")
	EnvBuilder.roof(root, Vector3(-1.0, 11.5, 0.4), 2.9, 2.9, 1.8)
	var glow := EnvBuilder.fire_light(root, Vector3(0, 4.0, 0), 2.0, 16.0, false)
	glow.light_color = Color(1.0, 0.68, 0.38)
	marker(root, "Ebenhold", 13.5)


## The Ebenezer stone [S] 1 Sam 7:12: a tall memorial on a low cairn.
func _ebenezer() -> void:
	var root := Node3D.new()
	root.name = "EbenezerStone"
	root.position = _y(EBENEZER_POS) + Vector3(0, -0.1, 0)
	add_child(root)
	EnvBuilder.box(root, Vector3(1.8, 0.4, 1.8), Vector3(0, 0.2, 0), "ashlar", true)
	var stone := EnvBuilder.box(root, Vector3(0.8, 2.6, 0.45), Vector3(0, 1.6, 0), "ashlar", true)
	stone.rotation = Vector3(0, 0.5, 0.04)
	for k in 5:
		var a := TAU * k / 5.0
		EnvBuilder.rock(self, root.position + Vector3(cos(a), 0.1, sin(a)) * 1.6, rng.randf_range(0.25, 0.4), rng, false, 0.0, "sand")


## Dry-stone walls round each terrace step, olives on the upper steps and
## rows of vine posts on the lower ones.
func _terraces() -> void:
	for n in TERRACES.size():
		var t: Vector3 = TERRACES[n]
		var root := Node3D.new()
		root.name = "Terrace%d" % n
		root.position = t
		add_child(root)
		# A wall stands at the foot of each riser, from the lower step up.
		for k in TERRACE_STEPS - 1:
			var rr := (k + 1) * TERRACE_RING + 0.3
			var segs := int(rr * 1.6) + 4
			for i in segs:
				var a := TAU * i / segs
				var dir := Vector3(cos(a), 0, sin(a))
				var low := _y(t + dir * (rr + 0.8))
				var p := t + dir * rr
				var wall := EnvBuilder.box(root, Vector3(TAU * rr / segs + 0.15, TERRACE_STEP + 0.3, 0.45),
					Vector3(p.x, low.y + TERRACE_STEP * 0.5, p.z) - t, "ashlar", false, -a + PI * 0.5)
				wall.name = "Wall"
		for k in TERRACE_STEPS:
			var mid := (k + 0.5) * TERRACE_RING
			var plants := int(mid * 1.1) + 1
			for i in plants:
				var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / plants
				var p := t + Vector3(cos(a), 0, sin(a)) * mid
				if k < 2:
					tree_or_snag(_y(p), rng.randf_range(2.0, 2.8), "olive")
				else:
					EnvBuilder.cylinder(root, 0.05, 0.06, 1.2, _y(p) - t + Vector3(0, 0.6, 0), "wood", 5)


func _boulders() -> void:
	var placed := 0
	var tries := 0
	while placed < 24 and tries < 400:
		tries += 1
		var c := center + Vector3(rng.randf_range(-52, 52), 0, rng.randf_range(-52, 52))
		if not clear(c, 1.0):
			continue
		placed += 1
		for k in rng.randi_range(2, 3):
			var p := c + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.1, 0), rng.randf_range(0.4, 0.9) * (1.6 if k == 0 else 1.0),
				rng, k == 0, 0.0, "sand")


## Grey olive groves on the slopes, oaks in the hollows, cypress on the
## ridges.
func _trees() -> void:
	for i in 60:
		var p := center + Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-50, 50))
		if not clear(p, 1.0):
			continue
		var roll := rng.randf()
		if roll < 0.55:
			tree_or_snag(_y(p), rng.randf_range(2.2, 3.0), "olive")
		elif roll < 0.8:
			tree_or_snag(_y(p), rng.randf_range(3.4, 4.6), "oak")
		else:
			tree_or_snag(_y(p), rng.randf_range(4.0, 5.2), "cypress")


## Hill grass, thinner on the heights.
func _points() -> void:
	var want := int(16000 * float(look("grass", 1.0)) * float(data.get("greenery", 1.0)))
	var stop := _tries + SAMPLE_BATCH
	while _grass.size() < want and _tries < want * 6 and _tries < stop:
		_tries += 1
		var p := center + Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		if road_dist(p.x, p.z) < 1.6 or p.distance_to(EBENHOLD_POS) < EBENHOLD_R + 1.0 or height(p.x, p.z) > 9.0:
			continue
		if absf(p.x - terrain.river_x(p.z)) < 2.2:
			continue
		var n: float = terrain.noise.get_noise_2d(p.x * 1.3, p.z * 1.3)
		if rng.randf() > clampf(0.7 + n * 1.4, 0.15, 1.0):
			continue
		_grass.append(_y(p))
	if _grass.size() < want and _tries < want * 6:
		more.append(_points)
		return
	more.append_array(grass_steps(_grass, look("flowers", 0.09), look("grass_a", Color(0.34, 0.5, 0.17)),
		look("grass_b", Color(0.56, 0.62, 0.24))))
	_grass = PackedVector3Array()
