extends "res://scripts/world/region.gd"
## The Lake [G name] north of the Dry River: the sea of Chinnereth (Num
## 34:11), the lake of Gennesaret (Luke 5:1) [S] geography, where the river
## that runs south through the valley is born, as the Jordan runs out of
## Galilee. Fishing country (story bible: Kinneret Landing, Cast on the
## Right Side). The village itself comes in Phase 2; for now its shore holds
## a jetty and the fishermen's boats drawn up beside it (Luke 5:2) [S].
##
## The lake keeps its water when the river dries in Act I: the Wellspring
## drains the river, not the lake, but the shore shows a band of mud.

const LAKE := Vector3(12, 0, -152)
const LAKE_R := 30.0
const WATER_Y := -1.1
## The low flat shore where Kinneret Landing will stand.
const LANDING := Vector3(-24, 0, -146)
## Fishing spots [G] (content scope, Fishing; the fishermen of Luke 5:2 [S]):
## on the jetty's landward planks, and on the open east shore, at the first
## dry ground out from the water (found once from the height field).
const FISH_JETTY := Vector3(-16.4, 0, -148.3)

var _shore := Vector3.INF
var _grass := PackedVector3Array()
var _reeds := PackedVector3Array()
var _tries := 0


static func shape(x: float, z: float, h: float) -> float:
	var dl := Vector2(x - LAKE.x, z - LAKE.z).length()
	h = lerpf(-3.4, h, smoothstep(LAKE_R - 6.0, LAKE_R + 5.0, dl))
	var dd := Vector2(x - LANDING.x, z - LANDING.z).length()
	return lerpf(0.3, h, smoothstep(6.0, 12.0, dd))


## The party cannot wade into the lake.
static func blocks(x: float, z: float) -> bool:
	return Vector2(x - LAKE.x, z - LAKE.z).length() < LAKE_R - 3.0


func steps() -> Array[Callable]:
	var out := terrain_steps()
	out.append_array([_water, _river, _jetty, build_walls.bind("sand"), _boulders, _shore_trees, _groves, _points, pass_markers, locust_swarms])
	out.append(build_waystones)
	out.append(build_fishing_spots)
	return out


## The lake keeps its water in every act, so both spots are always there.
func fishing_spots() -> Dictionary:
	return {
		"lake_jetty": {"pos": FISH_JETTY, "water": "lake", "name": "The jetty"},
		"lake_shore": {"pos": shore_spot(), "water": "lake", "name": "The east shore"},
	}


## Due east of the lake's middle, the first ground a little above the water
## (and past where the party may not wade).
func shore_spot() -> Vector3:
	if _shore != Vector3.INF:
		return _shore
	var d := LAKE_R - 2.5
	_shore = LAKE + Vector3(LAKE_R + 1.5, 0, 0)
	while d < LAKE_R + 10.0:
		var p := LAKE + Vector3(d, 0, 0)
		if height(p.x, p.z) >= water_level() + 0.25:
			_shore = p
			break
		d += 0.25
	return _shore


func water_level() -> float:
	return WATER_Y - (0.7 if look("water", "stream") == "dry" else 0.0)


## Shore sand and mud ring the water; the lake bed is dark under it.
func ground_color(x: float, z: float, h: float) -> Color:
	var c := super.ground_color(x, z, h)
	var shore := 1.0 - smoothstep(water_level() + 0.3, water_level() + 1.1, h)
	c = c.lerp(Color(0.5, 0.46, 0.36), shore * 0.85)
	var under := 1.0 - smoothstep(water_level() - 0.6, water_level(), h)
	c = c.lerp(Color(0.24, 0.24, 0.2), under)
	var dd := Vector2(x - LANDING.x, z - LANDING.z).length()
	return c.lerp(look("road", Color(0.52, 0.44, 0.32)), (1.0 - smoothstep(4.0, 7.0, dd)) * 0.6)


func clear(p: Vector3, pad: float = 0.0) -> bool:
	if Vector2(p.x - LAKE.x, p.z - LAKE.z).length() < LAKE_R + 4.0 + pad:
		return false
	if p.distance_to(LANDING) < 11.0 + pad:
		return false
	if absf(p.x - terrain.river_x(p.z)) < 4.0 + pad and terrain.river_strength(p.z) > 0.0:
		return false
	return clear_of_passes(p, pad) and clear_of_waystones(p, pad) and clear_of_fishing(p, pad)


func _water_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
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
	m.normal_scale = 0.4
	m.uv1_scale = Vector3(6, 6, 6)
	return m


func _water() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Lake"
	var disc := CylinderMesh.new()
	disc.top_radius = LAKE_R + 6.0
	disc.bottom_radius = LAKE_R + 6.0
	disc.height = 0.05
	disc.radial_segments = 48
	mi.mesh = disc
	mi.position = LAKE + Vector3(0, water_level(), 0)
	mi.material_override = _water_material(Color(0.18, 0.34, 0.42, 0.86))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The river leaving the lake, south to the valley pass (none once it is dry).
func _river() -> void:
	var water: String = look("water", "stream")
	if water == "dry":
		return
	var full := water == "full"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := center.z + HALF
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var first := true
	while z >= LAKE.z + LAKE_R - 8.0:
		var cx: float = terrain.river_x(z)
		var y := maxf(height(cx, z), height(cx - 1.5, z)) + (0.95 if full else 0.4)
		var half_w := (5.0 + sin(z * 0.13) * 0.6) if full else (2.3 + sin(z * 0.17) * 0.5)
		var l := Vector3(cx - half_w, y, z)
		var r := Vector3(cx + half_w, y, z)
		if not first:
			for v: Vector3 in [prev_l, r, prev_r, prev_l, l, r]:
				st.set_uv(Vector2(v.x, v.z) * 0.15)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		prev_l = l
		prev_r = r
		first = false
		z -= 1.5
	var mi := MeshInstance3D.new()
	mi.name = "Stream"
	mi.mesh = st.commit()
	mi.material_override = _water_material(look("water_color", Color(0.2, 0.38, 0.45, 0.82)))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A plank jetty out from the landing, one boat tied at its end and one
## drawn up on the shore, nets drying on poles.
func _jetty() -> void:
	var from := LANDING + Vector3(5.0, 0, -2.0)
	var dir := (LAKE - from).normalized()
	var yaw := atan2(dir.x, dir.z)
	var y := water_level() + 0.45
	for k in 9:
		var p := from + dir * (k * 1.3)
		EnvBuilder.box(self, Vector3(1.6, 0.12, 1.2), Vector3(p.x, y, p.z), "planks", false, yaw)
		if k % 2 == 0:
			for s: float in [-0.7, 0.7]:
				var post := p + dir.cross(Vector3.UP) * s
				EnvBuilder.cylinder(self, 0.07, 0.08, 2.0, Vector3(post.x, y - 0.6, post.z), "wood", 6)
	_boat("Boat1", from + dir * 12.5 + dir.cross(Vector3.UP) * 1.6, yaw, water_level() + 0.1)
	var beached := LANDING + Vector3(2.5, 0, 5.0)
	_boat("Boat2", beached, yaw + 0.6, height(beached.x, beached.z) + 0.15)
	for k in 3:
		var p := LANDING + Vector3(-3.0 + k * 2.4, 0, -4.5)
		var g := _y(p)
		EnvBuilder.cylinder(self, 0.05, 0.06, 1.8, g + Vector3(0, 0.9, 0), "wood", 6)
		if k < 2:
			var net := EnvBuilder.box(self, Vector3(2.3, 1.1, 0.03), g + Vector3(1.2, 1.15, 0), "cloth_tan")
			net.name = "Net%d" % k


## A small open fishing boat: a tapered hull of planks.
func _boat(node_name: String, at: Vector3, yaw: float, y: float) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = Vector3(at.x, y, at.z)
	root.rotation.y = yaw
	add_child(root)
	EnvBuilder.box(root, Vector3(1.3, 0.35, 3.6), Vector3(0, 0.15, 0), "planks")
	for s: float in [-1.0, 1.0]:
		var side := EnvBuilder.box(root, Vector3(0.1, 0.45, 3.6), Vector3(s * 0.65, 0.4, 0), "wood")
		side.rotation.z = s * 0.2
	EnvBuilder.box(root, Vector3(1.0, 0.08, 0.3), Vector3(0, 0.45, 0.4), "wood")


func _boulders() -> void:
	var placed := 0
	var tries := 0
	while placed < 16 and tries < 300:
		tries += 1
		var c := center + Vector3(rng.randf_range(-52, 52), 0, rng.randf_range(-52, 52))
		if not clear(c, 1.0):
			continue
		placed += 1
		for k in rng.randi_range(2, 3):
			var p := c + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.4, 1.4))
			EnvBuilder.rock(self, _y(p) + Vector3(0, -0.1, 0), rng.randf_range(0.3, 0.8) * (1.5 if k == 0 else 1.0),
				rng, k == 0, 0.0, "sand")


## Oaks on the hills round the lake.
func _shore_trees() -> void:
	for i in 40:
		var a := rng.randf() * TAU
		var p := LAKE + Vector3(cos(a), 0, sin(a)) * rng.randf_range(LAKE_R + 6.0, LAKE_R + 18.0)
		if clear(p) and absf(p.x - center.x) < 52.0 and absf(p.z - center.z) < 52.0:
			tree_or_snag(_y(p) + Vector3(0, -0.1, 0), rng.randf_range(3.2, 4.8), "oak")


## Olive groves on the slopes and cypress on the ridges.
func _groves() -> void:
	for g: Vector3 in [Vector3(-40, 0, -112), Vector3(36, 0, -104), Vector3(-44, 0, -184)]:
		for k in 7:
			var p := g + Vector3(float(k % 3) * 3.2 - 3.2, 0, float(k / 3) * 3.2 - 3.2) + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
			if clear(p):
				tree_or_snag(_y(p), rng.randf_range(2.2, 3.0), "olive")
	for i in 10:
		var p := center + Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-50, 50))
		if clear(p, 1.0):
			tree_or_snag(_y(p), rng.randf_range(4.0, 5.0), "cypress")


## Meadow grass on the hills, and reeds in a band along the waterline.
func _points() -> void:
	var want := int(14000 * float(look("grass", 1.0)) * float(data.get("greenery", 1.0)))
	var stop := _tries + SAMPLE_BATCH
	while _grass.size() < want and _tries < want * 5 and _tries < stop:
		_tries += 1
		var p := center + Vector3(rng.randf_range(-56, 56), 0, rng.randf_range(-56, 56))
		var dl := Vector2(p.x - LAKE.x, p.z - LAKE.z).length()
		if dl < LAKE_R + 2.0 or p.distance_to(LANDING) < 6.0 or height(p.x, p.z) > 4.5 or not clear_of_fishing(p):
			continue
		if absf(p.x - terrain.river_x(p.z)) < 2.2 and terrain.river_strength(p.z) > 0.0:
			continue
		var n: float = terrain.noise.get_noise_2d(p.x * 1.3, p.z * 1.3)
		if rng.randf() > clampf(0.75 + n * 1.4, 0.15, 1.0):
			continue
		_grass.append(_y(p))
	if _grass.size() < want and _tries < want * 5:
		more.append(_points)
		return
	for i in int(1600 * float(look("grass", 1.0))):
		var a := rng.randf() * TAU
		var p := LAKE + Vector3(cos(a), 0, sin(a)) * rng.randf_range(LAKE_R - 1.0, LAKE_R + 3.0)
		var g := _y(p)
		if g.y > water_level() - 0.1 and g.y < water_level() + 0.9 and p.distance_to(LANDING) > 9.0 and clear_of_fishing(p):
			_reeds.append(g)
	more.append_array(grass_steps(_grass, look("flowers", 0.09), look("grass_a", Color(0.34, 0.5, 0.17)),
		look("grass_b", Color(0.56, 0.62, 0.24))))
	more.append_array(grass_steps(_reeds, 0.0, Color(0.3, 0.42, 0.16), Color(0.5, 0.52, 0.24)))
	_grass = PackedVector3Array()
	_reeds = PackedVector3Array()
