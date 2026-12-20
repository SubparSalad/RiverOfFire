extends Node3D
## The Lost Coins and Empty Jars lying in one scene (data/collectibles/;
## story bible, "The four hidden sets"). The world map, a town and the Gates
## each add one beside their party and hand it the leader and their prompt
## label; it lays out the finds the party has not picked up yet.
##
## Lost Coins [S] Luke 15:8: the woman who "doth not light a candle, and sweep
## the house, and seek diligently till she find it". A coin glints only while
## the party's lamp is lit and the leader walks slowly or stands still within
## reach (GameState.glint_radius()); once its glint has been seen it can be
## picked up. A coin under rubble or ash shows only a heap until the party
## sweeps beside it (hold B / K, the "sweep" action). Empty Jars [S] 2 Kgs
## 4:3, "even empty vessels; borrow not a few": plain jars, picked up where
## they stand. Where each lies is the game's [G].
##
## A find's prompt goes in the scene's own prompt label, and only when the
## scene has nothing of its own to offer there (a person, a door, a
## waystone come first); this node runs after the scene's _process for it.

const Collectibles := preload("res://scripts/data/collectibles.gd")
const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

## The leader must move slower than this (m/s) for a coin to glint: walking
## (FieldWalker.WALK_SCALE of the 5.5 m/s run), a half-tilted stick, or
## standing still.
const SLOW_SPEED := 3.0
## How close the leader must stand to pick a find up, or to sweep a heap.
const PICK_RADIUS := 1.8
const SWEEP_RADIUS := 2.2
## The sweep button is held this long before the party sweeps (B is also
## cancel, so a tap does nothing here), and then rests a moment.
const SWEEP_HOLD := 0.35
const SWEEP_COOLDOWN := 0.8

signal found(id: String)
signal swept(ids: Array)

## The scene ("world", "town", "gates") and, for a town or a dungeon, its
## place id.
var location := ""
var place := ""
var leader: Node3D
## Ground height (x, z) -> y on uneven ground (the world map); finds sit at
## their file's y without one.
var height_fn := Callable()
## The scene's prompt label, its "is the scene busy" check, and on the world
## map "is this region open in this act".
var prompt_label: Label
var busy_fn := Callable()
var open_fn := Callable()
## The glint card's size and height above the ground, in metres (larger
## under the world map's high camera).
var glint_size := 0.5
var glint_lift := 0.35
## id -> the find's node ("Find_<id>"), for every find still lying here.
var nodes := {}
## Coins whose glint the party has seen, or swept bare, in this scene: these
## can be picked up.
var seen := {}
## The leader's ground speed (m/s), smoothed over a few frames.
var speed := 0.0
## What the prompt offers this frame: "pick:<id>", "sweep:<id>" or "".
var offer := ""

var _last := Vector3.INF
var _time := 0.0
var _hold := 0.0
var _armed := false
var _cooldown := 0.0

static var _glint_mat: StandardMaterial3D
static var _coin_mat: StandardMaterial3D
static var _jar_mat: StandardMaterial3D
static var _ash_mat: StandardMaterial3D


func setup(where: String, place_id: String, walker: Node3D, height: Callable = Callable(), prompt: Label = null,
		busy: Callable = Callable(), region_open: Callable = Callable()) -> void:
	location = where
	place = place_id
	leader = walker
	height_fn = height
	prompt_label = prompt
	busy_fn = busy
	open_fn = region_open
	if where == "world":
		glint_size = 1.0
		glint_lift = 0.6
	# After the scene's own _process, which sets its prompt first.
	process_priority = 10
	build()


## Lay out every find in this scene the party has not picked up yet (on the
## world map, only in regions open in this act).
func build() -> void:
	for id: String in nodes:
		var old: Node = nodes[id]
		if is_instance_valid(old):
			# Out of the tree now, so the new node takes the same name.
			remove_child(old)
			old.queue_free()
	nodes.clear()
	seen.clear()
	var list := Collectibles.in_scene(location, place)
	for id: String in list:
		var c: Dictionary = list[id]
		if GameState.has_found(id):
			continue
		if location == "world" and open_fn.is_valid() and not bool(open_fn.call(String(c["region"]))):
			continue
		nodes[id] = _make(id, c)
		if String(c["hidden_under"]) != "" and GameState.is_uncovered(id):
			seen[id] = true


## Where a find lies in this scene: on the ground under its file's x and z.
func ground(at: Vector3) -> Vector3:
	if height_fn.is_valid():
		return Vector3(at.x, float(height_fn.call(at.x, at.z)), at.z)
	return at


func _make(id: String, c: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Find_" + id
	root.set_meta("find", id)
	var at: Vector3 = c["position"]
	root.position = ground(at)
	add_child(root)
	if c["kind"] == "jar":
		_jar(root)
		return root
	var coin := MeshInstance3D.new()
	coin.name = "Coin"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.09
	cm.height = 0.02
	cm.radial_segments = 10
	cm.rings = 1
	coin.mesh = cm
	coin.material_override = _coin_material()
	coin.position = Vector3(0, 0.03, 0)
	coin.rotation = Vector3(0.25, float(hash(id) % 628) * 0.01, 0.1)
	root.add_child(coin)
	var glint := MeshInstance3D.new()
	glint.name = "Glint"
	var q := QuadMesh.new()
	q.size = Vector2(glint_size, glint_size)
	glint.mesh = q
	glint.material_override = _glint_material()
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glint.position = Vector3(0, glint_lift, 0)
	glint.visible = false
	root.add_child(glint)
	if not GameState.is_uncovered(id):
		coin.visible = false
		_heap(root, String(c["hidden_under"]), id)
	return root


## The heap a coin lies under: loose stones, or a low mound of ash with a few
## cinders in it.
func _heap(root: Node3D, under: String, id: String) -> void:
	var heap := Node3D.new()
	heap.name = "Heap"
	root.add_child(heap)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	if under == "ash":
		var mound := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.6
		sm.height = 0.36
		sm.radial_segments = 12
		sm.rings = 5
		mound.mesh = sm
		mound.material_override = _ash_material()
		mound.scale = Vector3(1.0, 1.0, 0.85)
		heap.add_child(mound)
		for _k in 3:
			EnvBuilder.rock(heap, Vector3(rng.randf_range(-0.4, 0.4), 0.1, rng.randf_range(-0.3, 0.3)),
				rng.randf_range(0.07, 0.12), rng, false, 0.0, "cave")
		return
	var palette := "cave" if location == "gates" else "sand"
	for k in 6:
		var a: float = TAU * float(k) / 6.0 + rng.randf_range(-0.3, 0.3)
		var r: float = 0.0 if k == 0 else rng.randf_range(0.25, 0.45)
		var size: float = rng.randf_range(0.14, 0.22) * (1.5 if k == 0 else 1.0)
		EnvBuilder.rock(heap, Vector3(cos(a) * r, 0.05, sin(a) * r), size, rng, false, 0.0, palette)


## A plain clay jar: a swelling body, a short neck and a lip.
func _jar(root: Node3D) -> void:
	var jar := Node3D.new()
	jar.name = "Jar"
	root.add_child(jar)
	# [top radius, bottom radius, height, centre y]
	for part: Array in [[0.2, 0.14, 0.22, 0.11], [0.12, 0.2, 0.24, 0.34], [0.1, 0.12, 0.08, 0.5], [0.12, 0.11, 0.04, 0.56]]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = float(part[0])
		cm.bottom_radius = float(part[1])
		cm.height = float(part[2])
		cm.radial_segments = 12
		cm.rings = 1
		mi.mesh = cm
		mi.material_override = _jar_material()
		mi.position = Vector3(0, float(part[3]), 0)
		jar.add_child(mi)


# --- each frame -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	if leader == null or not is_instance_valid(leader):
		return
	var p := Vector3(leader.global_position.x, 0.0, leader.global_position.z)
	var step := 0.0
	if _last != Vector3.INF and delta > 0.0:
		step = p.distance_to(_last) / delta
		if step > 30.0:
			step = 0.0  # a jump (waystone travel, a scene start), not a walk
	_last = p
	speed = lerpf(speed, step, clampf(delta * 10.0, 0.0, 1.0))
	refresh(p, speed, lamp_lit())
	_pulse()
	_update_offer(p)
	_sweep_input(delta)


## Is the party's lamp lit? The leader carries it (FieldWalker's "Lamp"); the
## world map puts it out where the region's look has no party lamp.
func lamp_lit() -> bool:
	if leader == null or not is_instance_valid(leader):
		return false
	var l := leader.get_node_or_null("Lamp") as Node3D
	return l != null and l.visible


## Show each coin's glint: lamp lit, the leader at a walk or standing still,
## within glint reach, and not buried. A glint seen once lets the coin be
## picked up.
func refresh(at: Vector3, spd: float, lamp: bool) -> void:
	var reach := GameState.glint_radius()
	for id: String in nodes:
		var root: Node3D = nodes[id]
		var g := root.get_node_or_null("Glint") as Node3D
		if g == null:
			continue
		var on: bool = lamp and spd < SLOW_SPEED and GameState.is_uncovered(id) and _flat(root.position, at) < reach
		g.visible = on
		if on:
			seen[id] = true


## Is a coin's glint showing now?
func glinting(id: String) -> bool:
	if not nodes.has(id):
		return false
	var g := (nodes[id] as Node3D).get_node_or_null("Glint") as Node3D
	return g != null and g.visible


func _pulse() -> void:
	for id: String in nodes:
		var g := (nodes[id] as Node3D).get_node_or_null("Glint") as Node3D
		if g == null or not g.visible:
			continue
		var phase := float(hash(id) % 100) * 0.07
		var s := 0.7 + 0.2 * sin(_time * 5.0 + phase) + 0.35 * maxf(0.0, sin(_time * 1.6 + phase))
		g.scale = Vector3.ONE * s


## The nearest find the leader can act on: a heap to sweep, a coin whose
## glint was seen, or a jar. Its prompt shows only when the scene's own
## prompt is empty.
func _update_offer(p: Vector3) -> void:
	offer = ""
	if not GameState.can_interact() or _busy():
		return
	var text := ""
	var best := INF
	for id: String in nodes:
		var root: Node3D = nodes[id]
		var d := _flat(root.position, p)
		if d >= best:
			continue
		var c: Dictionary = Collectibles.ALL[id]
		if not GameState.is_uncovered(id):
			if d < SWEEP_RADIUS:
				best = d
				offer = "sweep:" + id
				text = "%s  Sweep the %s" % [GameState.btn("sweep"), c["hidden_under"]]
		elif d < PICK_RADIUS and (c["kind"] == "jar" or seen.has(id)):
			best = d
			offer = "pick:" + id
			text = "%s  %s" % [GameState.btn("interact"), "Take the empty jar" if c["kind"] == "jar" else "Pick up the lost coin"]
	if offer == "" or prompt_label == null:
		return
	if prompt_label.text == "":
		prompt_label.text = text
	else:
		offer = ""


func _busy() -> bool:
	return busy_fn.is_valid() and bool(busy_fn.call())


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the sweep and picking up ---------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not GameState.can_interact() or _busy():
		return
	if event.is_action_pressed("sweep"):
		_armed = true
		_hold = 0.0
	elif event.is_action_pressed("interact") and offer.begins_with("pick:"):
		get_viewport().set_input_as_handled()
		pick(offer.trim_prefix("pick:"))


## Hold to sweep: a press that starts in the field and is held SWEEP_HOLD
## seconds sweeps once; let go to sweep again.
func _sweep_input(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if not _armed:
		return
	if not Input.is_action_pressed("sweep") or not GameState.can_interact() or _busy():
		_armed = false
		_hold = 0.0
		return
	_hold += delta
	if _hold >= SWEEP_HOLD and _cooldown <= 0.0:
		_armed = false
		_hold = 0.0
		sweep()


## The sweep field action: a puff of dust at the leader's feet, and every
## buried coin within reach turned up. Returns the ids it uncovered.
func sweep() -> Array[String]:
	_cooldown = SWEEP_COOLDOWN
	var at: Vector3 = leader.global_position if leader != null and is_instance_valid(leader) else global_position
	add_child(_dust(at, 0.6))
	Sfx.play("scrape", 0.5, -12.0)
	return sweep_at(at)


## Turn up every buried coin within SWEEP_RADIUS of a point: its heap is
## swept flat and the coin lies bare (GameState keeps it swept).
func sweep_at(at: Vector3) -> Array[String]:
	var out: Array[String] = []
	for id: String in nodes:
		var root: Node3D = nodes[id]
		if _flat(root.position, at) > SWEEP_RADIUS or not GameState.sweep_find(id):
			continue
		out.append(id)
		seen[id] = true
		var heap := root.get_node_or_null("Heap") as Node3D
		if heap != null:
			heap.name = "HeapSwept"
			var t := heap.create_tween()
			t.tween_property(heap, "scale", Vector3(1.4, 0.05, 1.4), 0.35)
			t.tween_callback(heap.queue_free)
		var coin := root.get_node_or_null("Coin") as Node3D
		if coin != null:
			coin.visible = true
		add_child(_dust(root.position, 1.0))
	if not out.is_empty():
		swept.emit(out)
	return out


## Pick a find up: GameState counts it and shows a toast, and it leaves the
## scene. False if it is not here, still buried, or already found.
func pick(id: String) -> bool:
	if not nodes.has(id) or not GameState.collect(id):
		return false
	var root: Node3D = nodes[id]
	nodes.erase(id)
	seen.erase(id)
	offer = ""
	Sfx.play("coin", 1.0 if Collectibles.ALL[id]["kind"] == "coin" else 0.6, -6.0)
	var t := root.create_tween()
	t.set_parallel(true)
	t.tween_property(root, "position:y", root.position.y + 0.6, 0.35)
	t.tween_property(root, "scale", Vector3.ONE * 0.05, 0.35)
	t.chain().tween_callback(root.queue_free)
	found.emit(id)
	return true


## A short puff of dust where the party sweeps.
func _dust(at: Vector3, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "SweepDust"
	p.position = at + Vector3(0, 0.15, 0)
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 18
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45 * size
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, -1.5, 0)
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.0 * size
	var dust := PixelArt.ramp_color("bone", 2)
	p.color = Color(dust.r, dust.g, dust.b, 0.55)
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	q.material = EnvBuilder.material("smoke")
	p.mesh = q
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)
	return p


# --- looks ------------------------------------------------------------------------------

static func _coin_material() -> StandardMaterial3D:
	if _coin_mat == null:
		_coin_mat = StandardMaterial3D.new()
		_coin_mat.albedo_color = PixelArt.ramp_color("bronze", 3)
		_coin_mat.metallic = 0.85
		_coin_mat.roughness = 0.35
	return _coin_mat


## Fired clay, between the Bone and Ember ramps.
static func _jar_material() -> StandardMaterial3D:
	if _jar_mat == null:
		_jar_mat = StandardMaterial3D.new()
		_jar_mat.albedo_color = PixelArt.ramp_color("bone", 1).lerp(PixelArt.ramp_color("ember", 1), 0.3)
		_jar_mat.roughness = 0.9
	return _jar_mat


static func _ash_material() -> StandardMaterial3D:
	if _ash_mat == null:
		_ash_mat = StandardMaterial3D.new()
		_ash_mat.albedo_color = PixelArt.ramp_color("ash", 2)
		_ash_mat.roughness = 1.0
	return _ash_mat


## The glint: a small four-point star of lamplight, always facing the camera.
static func _glint_material() -> StandardMaterial3D:
	if _glint_mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = star_texture()
		_glint_mat = m
	return _glint_mat


## The glint's star, painted in the master palette: a Holy white core, Holy
## rays and Ember tips, with a short diagonal sparkle.
static func star_texture() -> ImageTexture:
	var img := Image.create_empty(15, 15, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var core := PixelArt.ramp_color("holy", 4)
	var ray := PixelArt.ramp_color("holy", 3)
	var tip := PixelArt.ramp_color("ember", 4)
	var c := 7
	for i: int in range(1, 8):
		var col: Color = core if i <= 1 else (ray if i <= 4 else tip)
		col.a = 1.0 if i <= 4 else 0.7
		for p: Vector2i in [Vector2i(c + i, c), Vector2i(c - i, c), Vector2i(c, c + i), Vector2i(c, c - i)]:
			img.set_pixelv(p, col)
	for d: int in [1, 2]:
		var col: Color = ray if d == 1 else tip
		col.a = 0.85 if d == 1 else 0.45
		for p: Vector2i in [Vector2i(c + d, c + d), Vector2i(c - d, c - d), Vector2i(c + d, c - d), Vector2i(c - d, c + d)]:
			img.set_pixelv(p, col)
	img.set_pixel(c, c, core)
	return ImageTexture.create_from_image(img)
