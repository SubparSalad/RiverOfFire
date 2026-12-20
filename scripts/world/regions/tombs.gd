extends "res://scripts/world/region.gd"
## The Wilderness of Tombs [G name] east of the Dry River, outside
## Harrowmere: the tombs where the man with an unclean spirit lived, whom no
## chain could hold (Mark 5:2-5) [S] (story bible: Grael's tombs). Dry
## limestone hills cut with tomb doors, rolling stones beside them (Mark
## 16:3-4) [S], dead trees and a few cypress, along a worn track from the
## valley pass. Grael's tombs and the giant's lair are Phase 2 dungeons.

const CENTER := Vector3(140, 0, 0)
## The track through the hollow, from the pass to the far hills.
const TRACK := [Vector3(62, 0, -12), Vector3(112, 0, -8), Vector3(146, 0, 4), Vector3(178, 0, 30)]
## Where tomb doors face the track: [index along TRACK, t along that leg, side].
const TOMB_SITES := [[0, 0.72, 1.0], [1, 0.25, -1.0], [1, 0.55, 1.0], [1, 0.8, -1.0], [2, 0.4, 1.0], [2, 0.7, -1.0]]

static var _hills: FastNoiseLite = _make_noise()

var _grass := PackedVector3Array()
var _tries := 0


static func _make_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 316
	n.frequency = 0.035
	n.fractal_octaves = 3
	return n


static func track_dist(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var best := INF
	for i in TRACK.size() - 1:
		var a := Vector2(TRACK[i].x, TRACK[i].z)
		var b := Vector2(TRACK[i + 1].x, TRACK[i + 1].z)
		var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, (q - (a + (b - a) * t)).length())
	return best


## Ridged limestone hills on both sides of the track, fading out before the
## walls so the region meets its neighbours on the shared ground.
static func shape(x: float, z: float, h: float) -> float:
	var e := maxf(absf(x - CENTER.x), absf(z - CENTER.z))
	var fade := 1.0 - smoothstep(40.0, 50.0, e)
	if fade <= 0.0:
		return h
	var r := 1.0 - absf(_hills.get_noise_2d(x, z))
	return h + r * r * 9.0 * smoothstep(7.0, 22.0, track_dist(x, z)) * fade


## Pale dust and bare rock with a little of the dressing's green in it.
func ground_color(x: float, z: float, h: float) -> Color:
	var base := super.ground_color(x, z, h)
	var n: float = terrain.noise.get_noise_2d(x * 2.0 - 30.0, z * 2.0) * 0.5 + 0.5
	var c := Color(0.46, 0.41, 0.33).lerp(base, float(data.get("greenery", 1.0)) * (0.5 + 0.5 * n))
	c = c.lerp(Color(0.5, 0.47, 0.42), smoothstep(3.0, 8.0, h) * 0.6)
	return c.lerp(look("road", Color(0.52, 0.44, 0.32)), (1.0 - smoothstep(1.0, 2.2, track_dist(x, z))) * 0.7)


func steps() -> Array[Callable]:
	var out := terrain_steps()
	out.append_array([build_walls.bind("sand"), _tombs, _boulders, _trees, _points, pass_markers, locust_swarms])
	out.append(build_waystones)
	return out


func clear(p: Vector3, pad: float = 0.0) -> bool:
	return track_dist(p.x, p.z) > 4.0 + pad and clear_of_passes(p, pad) and clear_of_waystones(p, pad)


func _track_point(i: int, t: float) -> Vector3:
	return (TRACK[i] as Vector3).lerp(TRACK[i + 1], t)


## Tomb doors cut in rock faces beside the track, each with its rolling stone.
func _tombs() -> void:
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.03, 0.025, 0.025)
	door_mat.roughness = 1.0
	for n in TOMB_SITES.size():
		var site: Array = TOMB_SITES[n]
		var i: int = site[0]
		var a: Vector3 = TRACK[i]
		var b: Vector3 = TRACK[i + 1]
		var along := (b - a).normalized()
		var out := along.cross(Vector3.UP) * float(site[2])
		var p := _track_point(i, site[1]) + out * 12.0
		var root := Node3D.new()
		root.name = "Tomb%d" % n
		root.position = _y(p) + Vector3(0, -0.4, 0)
		root.rotation.y = atan2(-out.x, -out.z)
		add_child(root)
		# The rock face, the dark doorway in it, and the stone rolled aside.
		EnvBuilder.box(root, Vector3(5.0, 3.6, 2.6), Vector3(0, 1.8, -0.4), "rock", true)
		var door := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(1.1, 1.5, 0.2)
		door.mesh = dm
		door.material_override = door_mat
		door.position = Vector3(0.3, 1.15, 0.92)
		root.add_child(door)
		EnvBuilder.box(root, Vector3(1.5, 0.25, 0.5), Vector3(0.3, 2.05, 0.95), "ashlar")
		var stone := EnvBuilder.cylinder(root, 0.85, 0.85, 0.32, Vector3(-1.4, 0.85, 1.1), "ashlar", 14)
		stone.rotation = Vector3(PI * 0.5, 0, 0)
		EnvBuilder.rock(self, root.position + out * -1.5 + along * 3.0, rng.randf_range(0.5, 0.9), rng, false, 0.0, "sand")


func _boulders() -> void:
	var placed := 0
	var tries := 0
	while placed < 34 and tries < 500:
		tries += 1
		var c := center + Vector3(rng.randf_range(-52, 52), 0, rng.randf_range(-52, 52))
		if not clear(c, 1.0):
			continue
		placed += 1
		for k in rng.randi_range(2, 4):
			var p := c + Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-1.8, 1.8))
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.1, 0), rng.randf_range(0.4, 1.0) * (1.7 if k == 0 else 1.0),
				rng, k == 0, 0.0, "sand")


## Mostly dead snags, a few olives and dark cypress spires.
func _trees() -> void:
	for i in 26:
		var p := center + Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-50, 50))
		if not clear(p, 1.0):
			continue
		if rng.randf() < 0.55:
			dead_tree(_y(p))
		else:
			tree_or_snag(_y(p), rng.randf_range(3.6, 5.0), "cypress" if i % 3 == 0 else "olive")


## Thin, dry grass in the hollows.
func _points() -> void:
	var want := int(16000 * float(look("grass", 1.0)) * float(data.get("greenery", 1.0)))
	var stop := _tries + SAMPLE_BATCH
	while _grass.size() < want and _tries < want * 6 and _tries < stop:
		_tries += 1
		var p := center + Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		if track_dist(p.x, p.z) < 1.4 or height(p.x, p.z) > 5.0:
			continue
		var n: float = terrain.noise.get_noise_2d(p.x * 1.3, p.z * 1.3)
		if rng.randf() > clampf(0.6 + n * 1.4, 0.1, 1.0):
			continue
		_grass.append(_y(p))
	if _grass.size() < want and _tries < want * 6:
		more.append(_points)
		return
	var tint_a: Color = look("grass_a", Color(0.34, 0.5, 0.17))
	var tint_b: Color = look("grass_b", Color(0.56, 0.62, 0.24))
	more.append_array(grass_steps(_grass, 0.02, tint_a.lerp(Color(0.5, 0.46, 0.26), 0.5), tint_b.lerp(Color(0.64, 0.56, 0.32), 0.5)))
	_grass = PackedVector3Array()
