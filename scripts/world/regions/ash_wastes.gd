extends "res://scripts/world/region.gd"
## The Ash Wastes [G name] east of the Hill Country, south of the Tombs: "a
## salt land and not inhabited" (Jer 17:6) [S], a grey desert of old ash and
## black rock where a Concord refinery burned for fifty years [G] (script
## 12(a)). Ash flats under a dim sun, burnt scrub and dead broom trees, black
## scarps, the refinery's fallen stacks, and a hunters' trail from the Hill
## Country pass to the hunters' camp [G] and on to the oracle-house [G], a
## white tower with a gold dome far out on the flats (Acts 16:16 [S], the
## damsel with a spirit of divination).
##
## The camp and the oracle-house are Phase 2 places: the models here mark
## where their entrances will stand, and the ground round them stays clear.

const CENTER := Vector3(140, 0, 140)
## The hunters' camp [G] beside the trail, and the oracle-house [G] beyond it.
const CAMP_POS := Vector3(122, 0, 148)
const ORACLE_POS := Vector3(162, 0, 118)
## The burned Concord refinery [G]: its fallen stacks smoke on the far flats.
const REFINERY_POS := Vector3(170, 0, 172)
## The hunters' trail from the west pass by the camp to the oracle-house.
const TRAIL := [Vector3(62, 0, 150), Vector3(100, 0, 153), Vector3(118, 0, 150), Vector3(140, 0, 134), Vector3(156, 0, 122)]

static var _scarps: FastNoiseLite = _make_noise()

var _grass := PackedVector3Array()
var _tries := 0


static func _make_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 1337
	n.frequency = 0.028
	n.fractal_octaves = 2
	return n


static func trail_dist(x: float, z: float) -> float:
	return path_dist(TRAIL, x, z)


## Flattened ash plains broken by steep black scarps, kept off the trail,
## the camp, the oracle-house and the refinery, and gone before the walls.
static func shape(x: float, z: float, h: float) -> float:
	var e := maxf(absf(x - CENTER.x), absf(z - CENTER.z))
	var fade := 1.0 - smoothstep(42.0, 52.0, e)
	if fade <= 0.0:
		return h
	var flat := lerpf(h, h * 0.4 + 0.5, 0.8)
	var n := _scarps.get_noise_2d(x, z)
	var keep := smoothstep(8.0, 18.0, trail_dist(x, z))
	for spot: Vector3 in [CAMP_POS, ORACLE_POS, REFINERY_POS]:
		keep *= smoothstep(14.0, 24.0, Vector2(x - spot.x, z - spot.z).length())
	var out := flat + smoothstep(0.18, 0.3, n) * 7.0 * keep
	return lerpf(h, out, fade)


func steps() -> Array[Callable]:
	var out := terrain_steps()
	out.append_array([build_walls.bind("cave"), _camp, _oracle_house, _refinery, _boulders, _broom_trees, _scrub, _points,
		pass_markers, locust_swarms])
	out.append(build_waystones)
	return out


## Grey ash, black rock on the scarps, a paler worn trail.
func ground_color(x: float, z: float, h: float) -> Color:
	var n: float = terrain.noise.get_noise_2d(x * 2.5 + 11.0, z * 2.5) * 0.5 + 0.5
	var dark: Color = look("meadow_dark", Color(0.22, 0.2, 0.19))
	var c := dark.lerp(look("meadow_light", Color(0.4, 0.37, 0.34)), n)
	c = c.lerp(Color(0.12, 0.11, 0.11), smoothstep(2.5, 6.0, h) * 0.8)
	return c.lerp(look("road", Color(0.48, 0.42, 0.34)), (1.0 - smoothstep(0.9, 2.0, trail_dist(x, z))) * 0.7)


func clear(p: Vector3, pad: float = 0.0) -> bool:
	if trail_dist(p.x, p.z) < 3.5 + pad:
		return false
	if p.distance_to(CAMP_POS) < 12.0 + pad or p.distance_to(ORACLE_POS) < 12.0 + pad or p.distance_to(REFINERY_POS) < 11.0 + pad:
		return false
	return clear_of_passes(p, pad) and clear_of_waystones(p, pad)


## The hunters' camp [G]: hide tents round a fire, drying racks, a lookout.
func _camp() -> void:
	var root := Node3D.new()
	root.name = "HuntersCamp"
	root.position = _y(CAMP_POS)
	add_child(root)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var p := Vector3(cos(a), 0, sin(a)) * 5.0
		var tent := EnvBuilder.roof(root, p + Vector3(0, 0.0, 0), 2.4, 2.8, 1.8, -a, "cloth_tan")
		tent.name = "Tent%d" % k
	for k in 2:
		var p := Vector3(-2.0 + k * 4.0, 0, -6.5)
		EnvBuilder.cylinder(root, 0.05, 0.06, 2.0, p + Vector3(-1.0, 1.0, 0), "wood", 5)
		EnvBuilder.cylinder(root, 0.05, 0.06, 2.0, p + Vector3(1.0, 1.0, 0), "wood", 5)
		EnvBuilder.box(root, Vector3(2.2, 0.08, 0.08), p + Vector3(0, 1.8, 0), "wood")
		EnvBuilder.box(root, Vector3(1.6, 0.9, 0.04), p + Vector3(0, 1.3, 0), "cloth_tan")
	for k in 6:
		var a := TAU * k / 6.0
		EnvBuilder.rock(root, Vector3(cos(a), 0.05, sin(a)) * 0.7, 0.16, rng, false, 0.0, "cave")
	EnvBuilder.flame(root, Vector3(0, 0.3, 0), 0.8)
	var fire := EnvBuilder.fire_light(root, Vector3(0, 1.2, 0), 2.4, 12.0, false)
	fire.light_color = Color(1.0, 0.6, 0.3)
	marker(root, "Hunters' camp", 4.0)


## The oracle-house [G]: a white tower with a gold dome, far off on the flats.
func _oracle_house() -> void:
	var root := Node3D.new()
	root.name = "OracleHouse"
	root.position = _y(ORACLE_POS)
	add_child(root)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.91, 0.86, 0.75)
	white.roughness = 0.8
	var base := EnvBuilder.cylinder(root, 4.2, 4.6, 3.0, Vector3(0, 1.5, 0), "plaster", 16)
	base.material_override = white
	var tower := EnvBuilder.cylinder(root, 1.8, 2.2, 10.0, Vector3(0, 8.0, 0), "plaster", 14)
	tower.material_override = white
	tower.name = "OracleTower"
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.1
	sm.height = 2.6
	dome.mesh = sm
	dome.material_override = EnvBuilder.material("gold")
	dome.position = Vector3(0, 13.4, 0)
	dome.name = "Dome"
	root.add_child(dome)
	EnvBuilder.box(root, Vector3(1.4, 2.2, 0.3), Vector3(0, 1.1, -4.5), "planks", true)
	EnvBuilder.solid(root, Vector3(8.0, 14.0, 8.0), Vector3(0, 7.0, 0))
	marker(root, "The oracle-house", 16.0)


## The burned refinery [G]: fallen black stacks and a broken tank, still
## smoking after fifty years.
func _refinery() -> void:
	var root := Node3D.new()
	root.name = "Refinery"
	root.position = _y(REFINERY_POS)
	add_child(root)
	for k in 3:
		var stack := EnvBuilder.cylinder(root, 0.8, 1.0, 9.0 - k * 2.0, Vector3(-4.0 + k * 3.5, (9.0 - k * 2.0) * 0.5, k * 1.5), "rig_dark", 10)
		stack.name = "Stack%d" % k
		stack.rotation.z = (k - 1) * 0.12
	var fallen := EnvBuilder.cylinder(root, 0.8, 0.9, 10.0, Vector3(4.0, 0.7, -3.0), "rig_dark", 10)
	fallen.rotation = Vector3(0, 0.6, PI * 0.5)
	var tank := EnvBuilder.cylinder(root, 3.0, 3.0, 3.2, Vector3(-1.0, 1.6, -6.0), "iron", 16)
	tank.rotation.x = 0.2
	EnvBuilder.solid(root, Vector3(10.0, 6.0, 8.0), Vector3(-1.0, 3.0, -1.0))
	add_child(EnvBuilder.smoke(root.position + Vector3(-1.0, 6.0, 1.0), Vector3(2.0, 1.0, 2.0), 30, Color(0.18, 0.16, 0.15, 0.4), 3.0))
	add_child(EnvBuilder.embers(root.position + Vector3(0, 1.0, 0), Vector3(5.0, 1.0, 5.0), 30))


## Black rock heaps on the flats.
func _boulders() -> void:
	var placed := 0
	var tries := 0
	while placed < 30 and tries < 450:
		tries += 1
		var c := center + Vector3(rng.randf_range(-52, 52), 0, rng.randf_range(-52, 52))
		if not clear(c, 1.0):
			continue
		placed += 1
		for k in rng.randi_range(2, 4):
			var p := c + Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.8, 1.8))
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.1, 0), rng.randf_range(0.4, 1.0) * (1.7 if k == 0 else 1.0),
				rng, k == 0, 0.3, "cave")


## Dead broom trees (1 Kgs 19:4 [S], the juniper Elijah sat under) and
## charred snags.
func _broom_trees() -> void:
	for i in 30:
		var p := center + Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-50, 50))
		if not clear(p, 1.0):
			continue
		if rng.randf() < 0.75:
			dead_tree(_y(p))
		else:
			tree_or_snag(_y(p), rng.randf_range(2.0, 2.8), "olive")


## Burnt scrub: low dark clumps.
func _scrub() -> void:
	var dark: Color = look("scrub_dark", Color(0.2, 0.18, 0.16))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = dark
	mat.roughness = 1.0
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 600:
		tries += 1
		var p := center + Vector3(rng.randf_range(-54, 54), 0, rng.randf_range(-54, 54))
		if not clear(p, -1.5):
			continue
		placed += 1
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.3, 0.6)
		sm.height = sm.radius * 1.1
		sm.radial_segments = 6
		sm.rings = 3
		mi.mesh = sm
		mi.material_override = mat
		mi.position = _y(p) + Vector3(0, 0.1, 0)
		mi.name = "Scrub"
		add_child(mi)


## Thin grey tufts in the hollows.
func _points() -> void:
	var want := int(16000 * float(look("grass", 1.0)) * float(data.get("greenery", 1.0)))
	var stop := _tries + SAMPLE_BATCH
	while _grass.size() < want and _tries < want * 6 and _tries < stop:
		_tries += 1
		var p := center + Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		if trail_dist(p.x, p.z) < 1.4 or height(p.x, p.z) > 3.0:
			continue
		_grass.append(_y(p))
	if _grass.size() < want and _tries < want * 6:
		more.append(_points)
		return
	more.append_array(grass_steps(_grass, 0.0, look("grass_a", Color(0.36, 0.33, 0.26)), look("grass_b", Color(0.5, 0.46, 0.36))))
	_grass = PackedVector3Array()
