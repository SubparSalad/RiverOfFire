extends "res://scripts/world/region.gd"
## The Coast [G name] west of the Hill Country: "the coast of the great sea"
## (Josh 9:1) [S]. Dunes and salt grass under the dust-brown haze, the sea
## along the west side, an old plank pier where ships for Tarshish once put
## in (Jonah 1:3) [S], and the road from the Hill Country pass to Port Cassia
## [G], the Concord's walled trade enclave with its shuttle tower rising out
## of the middle like a needle (script 13(a)).
##
## Port Cassia's own scene is Phase 2: the model here marks where its gate
## will stand, and the ground round it stays clear of scatter.

const CENTER := Vector3(-140, 0, 140)
## Port Cassia's outer gate [G], at the end of the coast road.
const PORT_POS := Vector3(-136, 0, 152)
const PORT_R := 10.0
## The Tarshish pier [S] Jonah 1:3, out from the beach into the sea.
const PIER_POS := Vector3(-168, 0, 112)
## The coast road from the east pass to Port Cassia's gate.
const ROAD := [Vector3(-62, 0, 134), Vector3(-90, 0, 133), Vector3(-112, 0, 138), Vector3(-128, 0, 136), Vector3(-136, 0, 140)]
## The sea: deep west of SEA_X (metres from the tile's centre), the beach
## between SEA_X and SHORE_X.
const SEA_X := -36.0
const SHORE_X := -26.0
const SEA_DEPTH := -3.4
const WATER_Y := -1.1
## The party stops here, at the waterline.
const WADE_X := -32.0

static var _dunes: FastNoiseLite = _make_noise()

var _grass := PackedVector3Array()
var _tries := 0


static func _make_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 4411
	n.frequency = 0.05
	n.fractal_octaves = 2
	return n


static func road_dist(x: float, z: float) -> float:
	return path_dist(ROAD, x, z)


## How much of the sea is at a point, 0 to 1 (gone by the tile's edges).
static func sea(x: float, z: float) -> float:
	var lx := x - CENTER.x
	var lz := z - CENTER.z
	var s := 1.0 - smoothstep(SEA_X, SHORE_X, lx)
	s *= smoothstep(-60.0, -52.0, lx)
	return s * (1.0 - smoothstep(50.0, 60.0, absf(lz)))


## The sea bed to the west, rolling dunes inland away from the road and the
## port, all gone before the walls.
static func shape(x: float, z: float, h: float) -> float:
	var lx := x - CENTER.x
	var lz := z - CENTER.z
	var e := maxf(absf(lx), absf(lz))
	var fade := 1.0 - smoothstep(44.0, 54.0, e)
	var out := h
	if fade > 0.0:
		var d := _dunes.get_noise_2d(x, z) * 0.5 + 0.5
		var keep := smoothstep(4.0, 12.0, road_dist(x, z)) * smoothstep(14.0, 22.0, Vector2(x - PORT_POS.x, z - PORT_POS.z).length())
		keep *= smoothstep(SHORE_X - 2.0, SHORE_X + 8.0, lx)
		out = lerpf(h, h + d * d * 4.5 * keep, fade)
		var pd := Vector2(x - PORT_POS.x, z - PORT_POS.z).length()
		out = lerpf(lerpf(h, 1.2, fade), out, smoothstep(PORT_R + 3.0, PORT_R + 10.0, pd))
	return lerpf(out, SEA_DEPTH, sea(x, z))


## The party cannot wade into the sea.
static func blocks(x: float, z: float) -> bool:
	return x - CENTER.x < WADE_X


func steps() -> Array[Callable]:
	var out := terrain_steps()
	out.append_array([_water, build_walls.bind("sand"), _port, _pier, _boulders, _trees, _points, pass_markers, locust_swarms])
	out.append(build_waystones)
	return out


## Pale sand on the beach and dunes, the dressing's salt meadow inland,
## dark wet sand under the water, the road.
func ground_color(x: float, z: float, h: float) -> Color:
	var c := super.ground_color(x, z, h)
	var sand := Color(0.66, 0.58, 0.44)
	var lx := x - CENTER.x
	c = c.lerp(sand, (1.0 - smoothstep(SHORE_X, SHORE_X + 14.0, lx)) * 0.9)
	c = c.lerp(sand, smoothstep(2.5, 4.5, h) * 0.5)
	c = c.lerp(Color(0.3, 0.28, 0.24), 1.0 - smoothstep(WATER_Y - 0.6, WATER_Y, h))
	return c.lerp(look("road", Color(0.55, 0.48, 0.36)), (1.0 - smoothstep(1.2, 2.4, road_dist(x, z))) * 0.75)


func clear(p: Vector3, pad: float = 0.0) -> bool:
	if p.x - CENTER.x < SHORE_X - pad or road_dist(p.x, p.z) < 3.5 + pad:
		return false
	if p.distance_to(PORT_POS) < PORT_R + 8.0 + pad or p.distance_to(PIER_POS) < 6.0 + pad:
		return false
	return clear_of_passes(p, pad) and clear_of_waystones(p, pad)


## The sea along the west side, to the foot of the cliffs.
func _water() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	var plane := PlaneMesh.new()
	var w := (SHORE_X + 2.0) - (-HALF + 6.0)
	plane.size = Vector2(w, TILE - 12.0)
	mi.mesh = plane
	mi.position = Vector3(center.x - HALF + 6.0 + w * 0.5, WATER_Y, center.z)
	var m := StandardMaterial3D.new()
	m.albedo_color = look("water_color", Color(0.2, 0.34, 0.38, 0.88))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.25
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 3.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	nt.noise = fn
	m.normal_enabled = true
	m.normal_texture = nt
	m.normal_scale = 0.5
	m.uv1_scale = Vector3(8, 8, 8)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Port Cassia's outer wall and gate [G]: white walls, a white metal arch
## with a scanner in it (script 13(a)), and the shuttle tower behind.
func _port() -> void:
	var root := Node3D.new()
	root.name = "PortCassia"
	root.position = _y(PORT_POS)
	add_child(root)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.91, 0.86, 0.75)
	white.roughness = 0.6
	var r := PORT_R
	for i in 30:
		var a := TAU * i / 30.0
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.2:
			continue
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var seg := EnvBuilder.box(root, Vector3(2.3, 3.2, 0.6), p + Vector3(0, 1.6, 0), "plaster", true, -a + PI * 0.5)
		(seg.get_child(1) as MeshInstance3D).material_override = white
	var arch := Node3D.new()
	arch.name = "ScannerArch"
	arch.position = Vector3(0, 0, -r - 0.6)
	root.add_child(arch)
	for s: float in [-1.0, 1.0]:
		var post := EnvBuilder.box(arch, Vector3(0.5, 3.4, 0.5), Vector3(s * 1.7, 1.7, 0), "iron")
		post.name = "Post"
	EnvBuilder.box(arch, Vector3(4.0, 0.5, 0.6), Vector3(0, 3.5, 0), "iron")
	var scan := EnvBuilder.box(arch, Vector3(3.0, 0.12, 0.1), Vector3(0, 3.2, 0), "warning")
	scan.name = "Scanner"
	# Glass towers of the enclave behind the wall.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.25, 0.64, 0.71)
	glass.metallic = 0.5
	glass.roughness = 0.15
	for s: Vector3 in [Vector3(-3, 0, -3), Vector3(3, 0, -4), Vector3(-4, 0, 3.5), Vector3(4, 0, 3)]:
		var tall := rng.randf_range(4.0, 7.0)
		var b := EnvBuilder.box(root, Vector3(2.6, tall, 2.6), s + Vector3(0, tall * 0.5, 0), "plaster")
		(b as MeshInstance3D).material_override = white if s.x < 0.0 else glass
	var tower := EnvBuilder.cylinder(root, 0.35, 1.2, 26.0, Vector3(0.5, 13.0, 0.5), "plaster", 10)
	tower.material_override = white
	tower.name = "ShuttleTower"
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(0.25, 0.64, 0.71)
	beacon.light_energy = 2.0
	beacon.omni_range = 14.0
	beacon.position = Vector3(0.5, 26.5, 0.5)
	root.add_child(beacon)
	marker(root, "Port Cassia", 8.0)


## The Tarshish pier [S] Jonah 1:3: grey planks on posts out over the water.
func _pier() -> void:
	var root := Node3D.new()
	root.name = "Pier"
	root.position = Vector3(PIER_POS.x, WATER_Y + 0.5, PIER_POS.z)
	add_child(root)
	for k in 12:
		var p := Vector3(-k * 1.3, 0, 0)
		EnvBuilder.box(root, Vector3(1.2, 0.12, 1.8), p, "planks")
		if k % 2 == 0:
			for s: float in [-0.85, 0.85]:
				EnvBuilder.cylinder(root, 0.08, 0.09, 2.4, p + Vector3(0, -0.9, s), "wood", 6)


func _boulders() -> void:
	var placed := 0
	var tries := 0
	while placed < 18 and tries < 300:
		tries += 1
		var c := center + Vector3(rng.randf_range(-24, 52), 0, rng.randf_range(-52, 52))
		if not clear(c, 1.0):
			continue
		placed += 1
		for k in rng.randi_range(1, 3):
			var p := c + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.4, 1.4))
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.15, 0), rng.randf_range(0.3, 0.8) * (1.5 if k == 0 else 1.0),
				rng, k == 0, 0.0, "sand")


## Tamarisks and a few wind-bent cypress inland.
func _trees() -> void:
	for i in 24:
		var p := center + Vector3(rng.randf_range(-20, 50), 0, rng.randf_range(-50, 50))
		if not clear(p, 1.0):
			continue
		tree_or_snag(_y(p), rng.randf_range(2.4, 3.6), "olive" if i % 4 else "cypress")


## Salt grass on the dunes and the flats, none on the wet sand.
func _points() -> void:
	var want := int(18000 * float(look("grass", 1.0)) * float(data.get("greenery", 1.0)))
	var stop := _tries + SAMPLE_BATCH
	while _grass.size() < want and _tries < want * 6 and _tries < stop:
		_tries += 1
		var p := center + Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		if p.x - CENTER.x < SHORE_X + 2.0 or road_dist(p.x, p.z) < 1.6 or p.distance_to(PORT_POS) < PORT_R + 1.0:
			continue
		var n: float = terrain.noise.get_noise_2d(p.x * 1.3, p.z * 1.3)
		if rng.randf() > clampf(0.65 + n * 1.4, 0.15, 1.0):
			continue
		_grass.append(_y(p))
	if _grass.size() < want and _tries < want * 6:
		more.append(_points)
		return
	more.append_array(grass_steps(_grass, 0.0, look("grass_a", Color(0.42, 0.44, 0.26)), look("grass_b", Color(0.6, 0.58, 0.36))))
	_grass = PackedVector3Array()
