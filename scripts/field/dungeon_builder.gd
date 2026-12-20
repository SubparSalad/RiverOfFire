extends RefCounted
## Builds a dungeon file's pieces (data/dungeons/, scripts/data/res/dungeon_data.gd)
## out of the same primitives as the rest of the game (EnvBuilder boxes,
## lights, flames, smoke and embers): floors and walls from the rooms, doors,
## dressing, lights, hazards, and the look of a battle arena for the
## dungeon's fights. The scene that runs it is scripts/field/dungeon.gd.
##
## Surfaces come from the file's materials, every colour named by palette
## ramp and step ("concord:4"), so the dungeon stays on the master palette
## (CLAUDE.md rule 3).

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const Dungeons := preload("res://scripts/data/dungeons.gd")
const SURFACE := preload("res://shaders/surface.gdshader")

## Cold Concord panel light and the red of the emergency strobes (style
## guide, "The Daystar": red emergency strobes over cyan panels).
const STRIP_COLOR := Color(0.55, 0.88, 0.95)
const ALARM_COLOR := Color(1.0, 0.16, 0.1)
const FIRE_COLOR := Color(1.0, 0.55, 0.24)

static var _mats := {}


## A palette colour from "ramp:step" ("concord:4"); grey for anything else.
static func color(spec: String) -> Color:
	var parts := spec.split(":")
	if parts.size() != 2 or not PixelArt.RAMP_NAMES.has(parts[0]) or not parts[1].is_valid_int():
		return Color(0.5, 0.5, 0.5)
	return PixelArt.ramp_color(parts[0], int(parts[1]))


## True when a colour spec names a ramp and a step (the smoke test checks
## every one in every dungeon file).
static func is_color(spec: Variant) -> bool:
	if not spec is String:
		return false
	var parts := String(spec).split(":")
	return parts.size() == 2 and PixelArt.RAMP_NAMES.has(parts[0]) and parts[1].is_valid_int() \
		and int(parts[1]) >= 0 and int(parts[1]) < PixelArt.RAMP_STEPS


## The material a dungeon file names by key, built once per dungeon. An
## unknown key falls back to EnvBuilder's own material of that name.
static func material(d: Dictionary, key: String) -> Material:
	var cache_key := "%s/%s" % [String(d.get("id", "")), key]
	if _mats.has(cache_key):
		return _mats[cache_key]
	var specs: Dictionary = d.get("materials", {})
	if not specs.has(key):
		return EnvBuilder.material(key)
	var s: Dictionary = specs[key]
	var m: Material
	if s.get("flat", false):
		var sm := StandardMaterial3D.new()
		sm.albedo_color = color(String(s.get("a", "ash:2")))
		sm.metallic = float(s.get("metallic", 0.0))
		sm.roughness = float(s.get("roughness", 0.8))
		if s.has("emit"):
			sm.emission_enabled = true
			sm.emission = color(String(s["emit"]))
			sm.emission_energy_multiplier = float(s.get("energy", 2.0))
		m = sm
	else:
		var shm := ShaderMaterial.new()
		shm.shader = SURFACE
		shm.set_shader_parameter("pattern", int(s.get("pattern", 6)))
		shm.set_shader_parameter("scale", float(s.get("scale", 0.5)))
		shm.set_shader_parameter("color_a", color(String(s.get("a", "ash:3"))))
		shm.set_shader_parameter("color_b", color(String(s.get("b", "ash:1"))))
		shm.set_shader_parameter("mortar_color", color(String(s.get("mortar", "ash:0"))))
		shm.set_shader_parameter("mortar", float(s.get("mortar_width", 0.05)))
		shm.set_shader_parameter("grime", float(s.get("grime", 0.5)))
		shm.set_shader_parameter("bump", float(s.get("bump", 1.0)))
		shm.set_shader_parameter("metallic_base", float(s.get("metallic", 0.0)))
		shm.set_shader_parameter("roughness_base", float(s.get("roughness", 0.85)))
		if s.has("glow"):
			shm.set_shader_parameter("glow", float(s["glow"]))
			shm.set_shader_parameter("glow_color", color(String(s.get("glow_color", "ember:3"))))
		m = shm
	_mats[cache_key] = m
	return m


## A box with a dungeon material (and collision when asked).
static func box(parent: Node3D, d: Dictionary, size: Vector3, pos: Vector3, mat: String, collide: bool = false, rot_y: float = 0.0) -> Node3D:
	var n := EnvBuilder.box(parent, size, pos, "rig_dark", collide, rot_y)
	var mi: MeshInstance3D = n as MeshInstance3D if n is MeshInstance3D else n.get_child(1) as MeshInstance3D
	if mi != null:
		mi.material_override = material(d, mat)
	return n


# --- rooms ---------------------------------------------------------------------------

## Floors, one plane per room, and the walls around them (Dungeons.wall_segments).
## Walls on a room's south side face the camera and are drawn `cutaway` high;
## every wall blocks at the room's full height.
static func build_rooms(parent: Node3D, d: Dictionary) -> void:
	var rooms: Array = d.get("rooms", [])
	var floors := Node3D.new()
	floors.name = "Floors"
	parent.add_child(floors)
	for i in rooms.size():
		var r: Rect2 = rooms[i]["rect"]
		var mi := MeshInstance3D.new()
		mi.name = "Floor_%s" % String(rooms[i].get("id", str(i)))
		var pm := PlaneMesh.new()
		pm.size = r.size
		mi.mesh = pm
		mi.material_override = material(d, String(rooms[i].get("floor", "deck")))
		mi.position = Vector3(r.get_center().x, 0.002 * i, r.get_center().y)
		floors.add_child(mi)
	var walls := Node3D.new()
	walls.name = "Walls"
	parent.add_child(walls)
	var cut := float(d.get("cutaway", 1.1))
	var n := 0
	for w: Dictionary in Dungeons.wall_segments(d):
		var room: Dictionary = rooms[int(w["room"])]
		var h := float(room.get("height", 4.0))
		var length: float = float(w["to"]) - float(w["from"]) + Dungeons.WALL
		var mid: float = (float(w["to"]) + float(w["from"])) * 0.5
		var line: float = w["line"]
		var size := Vector3(length, h, Dungeons.WALL)
		var at := Vector3(mid, 0.0, line)
		if w["side"] == "west" or w["side"] == "east":
			size = Vector3(Dungeons.WALL, h, length)
			at = Vector3(line, 0.0, mid)
		var seg := StaticBody3D.new()
		seg.name = "Wall%d" % n
		seg.position = at + Vector3(0, h * 0.5, 0)
		walls.add_child(seg)
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		seg.add_child(shape)
		var vis_h := minf(h, cut) if w["side"] == "south" else h
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size.x, vis_h, size.z)
		mi.mesh = bm
		mi.material_override = material(d, String(room.get("wall", "panel")))
		mi.position = Vector3(0, vis_h * 0.5 - h * 0.5, 0)
		seg.add_child(mi)
		# A trim band along the top of the tall walls (gold trim on white
		# corridors), and a skirting along every foot.
		if vis_h > 2.0 and d.get("materials", {}).has("trim"):
			var trim := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(size.x + 0.02, 0.12, size.z + 0.02)
			trim.mesh = tm
			trim.material_override = material(d, "trim")
			trim.position = Vector3(0, vis_h - h * 0.5 - 0.5, 0)
			seg.add_child(trim)
		n += 1


# --- doors ---------------------------------------------------------------------------

## A door across an opening: a body with its collision and a "Panel" that
## sinks into the floor to open, a lamp over it ("Lamp", red shut, green
## open) and hazard stripes on a bulkhead. Returns the body (named
## "Door_<id>"); the scene opens and shuts it.
static func build_door(parent: Node3D, d: Dictionary, door: Dictionary) -> StaticBody3D:
	var w := float(door.get("width", 4.0))
	var h := float(door.get("height", 3.6))
	var along_x: bool = String(door.get("axis", "x")) == "x"
	var size := Vector3(w, h, 0.5) if along_x else Vector3(0.5, h, w)
	var body := StaticBody3D.new()
	body.name = "Door_%s" % String(door.get("id", "door"))
	body.position = door.get("pos", Vector3.ZERO)
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	shape.position.y = h * 0.5
	body.add_child(shape)
	var panel := Node3D.new()
	panel.name = "Panel"
	body.add_child(panel)
	var kind := String(door.get("kind", "plain"))
	box(panel, d, size, Vector3(0, h * 0.5, 0), "bulkhead" if d.get("materials", {}).has("bulkhead") else "rig_dark")
	if kind == "bulkhead":
		# Diagonal hazard stripes across the face toward the camera (Concord
		# warning stencils).
		var stripe_mat := "stripe" if d.get("materials", {}).has("stripe") else "rig"
		for k in 5:
			var off := -w * 0.4 + k * w * 0.2
			var at := Vector3(off, h * 0.5, 0.27) if along_x else Vector3(0.27, h * 0.5, off)
			var sz := Vector3(0.28, h * 0.8, 0.06) if along_x else Vector3(0.06, h * 0.8, 0.28)
			var stripe := box(panel, d, sz, at, stripe_mat)
			stripe.rotation = Vector3(0, 0, 0.35) if along_x else Vector3(0.35, 0, 0)
	elif kind == "resolve":
		box(panel, d, Vector3(w * 0.9, 0.4, 0.6) if along_x else Vector3(0.6, 0.4, w * 0.9), Vector3(0, h * 0.55, 0), "iron")
	# The frame stays when the panel sinks.
	for s: int in [-1, 1]:
		var post := Vector3(s * (w * 0.5 + 0.15), h * 0.5 + 0.1, 0) if along_x else Vector3(0, h * 0.5 + 0.1, s * (w * 0.5 + 0.15))
		box(body, d, Vector3(0.3, h + 0.2, 0.7) if along_x else Vector3(0.7, h + 0.2, 0.3), post, "bulkhead" if d.get("materials", {}).has("bulkhead") else "rig_dark")
	box(body, d, Vector3(w + 0.6, 0.3, 0.7) if along_x else Vector3(0.7, 0.3, w + 0.6), Vector3(0, h + 0.15, 0), "bulkhead" if d.get("materials", {}).has("bulkhead") else "rig_dark")
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	var lm := BoxMesh.new()
	lm.size = Vector3(0.5, 0.18, 0.18)
	lamp.mesh = lm
	lamp.position = Vector3(0, h + 0.45, 0.3 if along_x else 0.0)
	body.add_child(lamp)
	var glow := OmniLight3D.new()
	glow.name = "LampLight"
	glow.omni_range = 4.5
	glow.light_energy = 1.2
	glow.position = lamp.position + Vector3(0, 0, 0.4 if along_x else 0.0)
	body.add_child(glow)
	set_lamp(body, false)
	return body


## The door lamp: Concord cyan when the way is open, red when it is shut or
## about to shut (no Life ramp: a dungeon may lie below the Gates, rule 3).
static func set_lamp(door_body: Node3D, open: bool) -> void:
	var c := PixelArt.ramp_color("concord", 4) if open else PixelArt.ramp_color("blood", 4)
	var lamp := door_body.get_node_or_null("Lamp") as MeshInstance3D
	if lamp != null:
		var m := StandardMaterial3D.new()
		m.albedo_color = c.darkened(0.5)
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 3.0
		lamp.material_override = m
	var l := door_body.get_node_or_null("LampLight") as OmniLight3D
	if l != null:
		l.light_color = c


# --- dressing ------------------------------------------------------------------------

## One piece of dressing. Props that should block (consoles, crates, the
## core, pods) get collision. Returns its root.
static func build_prop(parent: Node3D, d: Dictionary, p: Dictionary, index: int) -> Node3D:
	var kind := String(p.get("kind", "crate"))
	var root := Node3D.new()
	root.name = "Prop%d_%s" % [index, kind]
	root.position = p.get("pos", Vector3.ZERO)
	root.rotation.y = deg_to_rad(float(p.get("rot_y", 0.0)))
	parent.add_child(root)
	var size: Vector3 = p.get("size", Vector3.ONE)
	var mat := String(p.get("mat", ""))
	match kind:
		"console":
			box(root, d, Vector3(size.x, size.y, size.z), Vector3(0, size.y * 0.5, 0), mat if mat != "" else "bulkhead", true)
			var screen := box(root, d, Vector3(size.x * 0.85, size.y * 0.5, 0.06), Vector3(0, size.y + 0.25, -size.z * 0.3), "screen")
			screen.rotation.x = -0.35
		"crate":
			box(root, d, size, Vector3(0, size.y * 0.5, 0), mat if mat != "" else "bulkhead", true)
			box(root, d, Vector3(size.x + 0.04, 0.12, size.z + 0.04), Vector3(0, size.y * 0.7, 0), "stripe")
		"beam":
			var b := box(root, d, size, Vector3(0, size.y * 0.5, 0), mat if mat != "" else "bulkhead")
			b.rotation.z = 0.12
		"conduit", "pipe":
			# A run of cable or pipe along a wall; a broken conduit spits sparks.
			box(root, d, size, Vector3.ZERO, mat if mat != "" else "bulkhead")
			if kind == "conduit":
				root.add_child(EnvBuilder.embers(Vector3(0, 0, 0), Vector3(0.2, 0.1, 0.2), 24))
		"glass":
			# The forward glass: the Cradle under cloud, far below.
			box(root, d, size, Vector3.ZERO, mat if mat != "" else "glass")
		"chair":
			box(root, d, Vector3(1.0, 0.5, 1.0), Vector3(0, 0.25, 0), "bulkhead", true)
			box(root, d, Vector3(1.0, 1.2, 0.2), Vector3(0, 1.0, 0.45), "bulkhead")
			box(root, d, Vector3(1.06, 0.08, 1.06), Vector3(0, 0.52, 0), "trim")
		"pod":
			# An escape pod in its cradle, hatch facing the bay.
			var shell := EnvBuilder.cylinder(root, size.x * 0.5, size.x * 0.5, size.y, Vector3(0, size.y * 0.5, 0), "rig_dark", 12)
			shell.material_override = material(d, "panel")
			box(root, d, Vector3(size.x * 0.6, size.y * 0.6, 0.1), Vector3(0, size.y * 0.5, size.x * 0.5), mat if mat != "" else "bulkhead")
			EnvBuilder.solid(root, Vector3(size.x, size.y, size.x), Vector3(0, size.y * 0.5, 0))
		"core":
			# The drive core: a cracked column of cold light.
			var column := EnvBuilder.cylinder(root, size.x * 0.5, size.x * 0.55, size.y, Vector3(0, size.y * 0.5, 0), "rig_dark", 10)
			column.material_override = material(d, "core")
			for k in 3:
				box(root, d, Vector3(size.x * 1.2, 0.3, size.x * 1.2), Vector3(0, 0.6 + k * size.y * 0.35, 0), "bulkhead")
			EnvBuilder.solid(root, Vector3(size.x, size.y, size.x), Vector3(0, size.y * 0.5, 0))
		"lever":
			box(root, d, Vector3(0.8, 1.0, 0.6), Vector3(0, 0.5, 0), "bulkhead", true)
			var arm := box(root, d, Vector3(0.12, 1.1, 0.12), Vector3(0, 1.4, 0), "stripe")
			arm.rotation.z = -0.5
		"rack":
			box(root, d, size, Vector3(0, size.y * 0.5, 0), mat if mat != "" else "bulkhead", true)
		"frame":
			# A squat maintenance frame: a box on four legs with one lens (Ys's
			# new body in the pod bay, script 1(f)).
			box(root, d, Vector3(0.7, 0.45, 0.6), Vector3(0, 0.6, 0), "panel")
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				box(root, d, Vector3(0.08, 0.4, 0.08), Vector3(s.x * 0.28, 0.2, s.y * 0.22), "bulkhead")
			box(root, d, Vector3(0.16, 0.16, 0.05), Vector3(0, 0.65, 0.31), "screen")
		"person":
			# Someone hurt and down (a pinned crewman): a sprite held on its
			# hurt frame ("sheet", "frame").
			var rig := SpriteRig.new()
			rig.name = "Sprite"
			root.add_child(rig)
			rig.setup(PixelArt.sheet(String(p.get("sheet", "crewman"))))
			rig.hold(int(p.get("frame", PixelArt.F_HURT)))
		"statue":
			box(root, d, Vector3(1.4, 0.6, 1.4), Vector3(0, 0.3, 0), "trim", true)
			EnvBuilder.cylinder(root, 0.3, 0.4, 2.2, Vector3(0, 1.7, 0), "bronze", 8)
		_:
			box(root, d, size, Vector3(0, size.y * 0.5, 0), mat if mat != "" else "bulkhead", true)
	return root


## A light from the file. Strips and screens are cold and steady (some
## flicker), alarms pulse red, fire burns warm. "rot_y" (degrees) turns a
## strip's fitting to run along its wall.
static func build_light(parent: Node3D, l: Dictionary, index: int) -> OmniLight3D:
	var kind := String(l.get("kind", "strip"))
	var light := OmniLight3D.new()
	light.name = "Light%d_%s" % [index, kind]
	light.position = l.get("pos", Vector3.ZERO)
	light.omni_range = float(l.get("range", 7.0))
	light.light_energy = float(l.get("energy", 1.4))
	light.omni_attenuation = 1.1
	light.light_volumetric_fog_energy = 1.4
	match kind:
		"alarm":
			light.light_color = ALARM_COLOR
		"fire":
			light.light_color = FIRE_COLOR
		"screen":
			light.light_color = PixelArt.ramp_color("concord", 3)
		"green":
			light.light_color = PixelArt.ramp_color("life", 3)
		_:
			light.light_color = STRIP_COLOR
	light.set_meta("base_energy", light.light_energy)
	light.set_meta("kind", kind)
	light.set_meta("flicker", bool(l.get("flicker", false)))
	parent.add_child(light)
	# A visible fitting: a glowing strip on the wall or a strobe housing.
	var fit := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 0.08, 0.08) if kind == "strip" else Vector3(0.22, 0.22, 0.22)
	fit.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = light.light_color.darkened(0.6)
	m.emission_enabled = true
	m.emission = light.light_color
	m.emission_energy_multiplier = 2.5
	fit.material_override = m
	fit.rotation.y = deg_to_rad(float(l.get("rot_y", 0.0)))
	light.add_child(fit)
	return light


# --- hazards -------------------------------------------------------------------------

## A fire hazard: a scorched patch, flames (named "Flame<n>") and a fire
## light ("Glow"). The scene sizes the flames as the fire pulses and spreads.
static func build_hazard(parent: Node3D, d: Dictionary, hz: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Hazard_%s" % String(hz.get("id", "fire"))
	var c := Dungeons.hazard_center(hz)
	root.position = c
	parent.add_child(root)
	var spots: Array[Vector3] = []
	var patch := Vector2(2, 2)
	if hz.has("rect"):
		var r: Rect2 = hz["rect"]
		patch = r.size
		var nx := maxi(1, int(round(r.size.x / 1.2)))
		var nz := maxi(1, int(round(r.size.y / 1.2)))
		for i in nx:
			for k in nz:
				spots.append(Vector3((i + 0.5) / nx * r.size.x - r.size.x * 0.5, 0, (k + 0.5) / nz * r.size.y - r.size.y * 0.5))
	else:
		var rad := maxf(float(hz.get("max_radius", 0.0)), float(hz.get("radius", 1.0)))
		patch = Vector2(rad * 2.2, rad * 2.2)
		spots.append(Vector3.ZERO)
		for k in 6:
			var a := TAU * k / 6.0
			spots.append(Vector3(cos(a), 0, sin(a)) * 0.75)
	var scorch := MeshInstance3D.new()
	scorch.name = "Scorch"
	var pm := PlaneMesh.new()
	pm.size = patch
	scorch.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = PixelArt.ramp_color("ash", 0)
	sm.roughness = 1.0
	sm.emission_enabled = true
	sm.emission = PixelArt.ramp_color("ember", 1)
	sm.emission_energy_multiplier = 0.4
	scorch.material_override = sm
	scorch.position.y = 0.012
	root.add_child(scorch)
	for i in spots.size():
		var f := EnvBuilder.flame(root, spots[i], 0.9, c.x * 0.31 + c.z * 0.17 + i * 0.7)
		f.name = "Flame%d" % i
		f.set_meta("spot", spots[i])
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = FIRE_COLOR
	glow.light_energy = 2.4
	glow.omni_range = maxf(patch.x, patch.y) + 4.0
	glow.light_volumetric_fog_energy = 1.6
	glow.position.y = 1.3
	root.add_child(glow)
	root.add_child(EnvBuilder.embers(Vector3(0, 0.4, 0), Vector3(patch.x * 0.4, 0.2, patch.y * 0.4), 30))
	return root


# --- battle arena --------------------------------------------------------------------

## The look of a dungeon fight's arena (battle.gd, encounters "dungeon:..."):
## the dungeon's environment, its deck and walls around the fighting space,
## alarm strobes and burning wreckage. The arena's bounds stay the battle's own.
static func build_arena(parent: Node3D, d: Dictionary) -> Array[OmniLight3D]:
	var lights: Array[OmniLight3D] = []
	parent.add_child(EnvBuilder.make_environment(String(d.get("environment", "ship"))))
	EnvBuilder.sun(parent, 0.18, Color(0.55, 0.75, 0.9))
	var a: Dictionary = d.get("arena", {})
	var floor_mat := String(a.get("floor", "deck"))
	var wall_mat := String(a.get("wall", "panel"))
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 50)
	fl.mesh = pm
	fl.material_override = material(d, floor_mat)
	fl.position = Vector3(0, 0, -4)
	parent.add_child(fl)
	# Walls on three sides, and a low rail toward the camera.
	box(parent, d, Vector3(36, 6, 0.4), Vector3(0, 3, -10.5), wall_mat)
	for s: int in [-1, 1]:
		box(parent, d, Vector3(0.4, 6, 20), Vector3(s * 15.5, 3, -1), wall_mat)
		for k in 3:
			box(parent, d, Vector3(1.2, 6.2, 1.2), Vector3(s * 15.2, 3.1, -9 + k * 6.0), "bulkhead")
	box(parent, d, Vector3(36, 0.8, 0.3), Vector3(0, 0.4, 9.5), wall_mat)
	for k in 4:
		var l := build_light(parent, {"kind": "strip", "pos": Vector3(-10.5 + k * 7.0, 4.2, -10.1), "energy": 1.6, "range": 9.0}, 100 + k)
		lights.append(l)
	for p: Vector3 in [Vector3(-14, 5.2, -9.5), Vector3(14, 5.2, -9.5)]:
		var alarm := build_light(parent, {"kind": "alarm", "pos": p, "energy": 2.6, "range": 14.0}, 110 + lights.size())
		lights.append(alarm)
		# The strobes pulse on their own; the battle runs no light loop for them.
		var tw := alarm.create_tween().set_loops()
		tw.tween_property(alarm, "light_energy", 0.3, 0.45)
		tw.tween_property(alarm, "light_energy", 2.6, 0.45)
	var fires := int(a.get("fires", 2))
	for i in fires:
		var p := Vector3(-12.5 + 25.0 * float(i) / maxf(fires - 1, 1), 0, -9.0 + (i % 2) * 1.0)
		EnvBuilder.flame(parent, p, 1.4, float(i) * 1.3)
		var fl2 := EnvBuilder.fire_light(parent, p + Vector3(0, 1.6, 0.6), 2.4, 8.0, false)
		lights.append(fl2)
	return lights
