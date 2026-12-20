class_name Cutscene
extends Node
## Staged story scenes [G]: camera moves, character staging, fades, emote
## balloons and dialogue, in the classic PS1-era JRPG way. One API for every
## act: a scene is written either as code (await each call) or as data
## (run() over a list of steps), and both do the same thing.
##
##     var cs := Cutscene.begin(self)          # input locked, letterbox in
##     await cs.walk("Rhys", Vector3(0, 0, 4))
##     await cs.focus("Elder Miriam", 0.8)     # camera frames her
##     await cs.emote("Ilka", "!")             # balloon over Ilka's head
##     await cs.say([["Ilka", "You have my mother's name.", "..."]])
##     await cs.end()                          # camera eases back, input returns
##
##     await Cutscene.play(self, [
##         ["fade_out", 0.4], ["place", "Rhys", Vector3(0, 0, 6)], ["fade_in"],
##         ["walk&", "Ilka", Vector3(1, 0, 3)],      # "&": do not wait for it
##         ["focus", "Ilka"], ["join"],              # "join": wait for every "&"
##         ["say", [["Ilka", "Bethabara.", "note"]]],
##     ])
##
## Actors are named by speaker name ("Rhys", "Elder Miriam"), member id
## ("rhys"), townsfolk id, a node name or path under the scene, or a Node3D.
## A say() line is [speaker, text] or [speaker, text, emote]; the emote pops
## on the speaker's dialogue portrait (Emotes.NAMES).
##
## The scene's own camera is left alone: the cutscene flies its own camera,
## starting where the scene's camera was, and eases back to it at end().
## Townsfolk turn only left or right (their sheets have a front view only).

const Emotes := preload("res://scripts/visual/emotes.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

## Walking speed in metres per second when a walk() names none.
const WALK_SPEED := 3.2
## Letterbox bar height as a share of the screen (each bar).
const LETTERBOX := 0.085
## How far from an actor focus() sets the camera, and how high.
const FOCUS_OFFSET := Vector3(0, 3.2, 6.0)
const FOCUS_LOOK_HEIGHT := 1.2
const EMOTE_HEIGHT := 2.25
const EMOTE_TIME := 1.1

signal finished

## The scene being staged (the town, the field, the world map, a test room).
var scene: Node
## The cutscene's own camera while it holds the shot, else null.
var shot: Camera3D
var active := false

var _game_camera: Camera3D
var _bars: CanvasLayer
var _top: ColorRect
var _bottom: ColorRect
var _pending := 0
var _staged: Array[Node3D] = []
var _spawned: Array[Node3D] = []
var _shake := 0.0
var _shake_time := 0.0
var _base_transform := Transform3D()
var _from := Transform3D()
var _to := Transform3D()


## Starts a cutscene over a scene: input stops, the letterbox slides in.
static func begin(at: Node, letterbox := true) -> Cutscene:
	var cs := Cutscene.new()
	cs.name = "Cutscene"
	cs.scene = at
	at.add_child(cs)
	cs._start(letterbox)
	return cs


## Plays a list of steps (see run()) as a whole cutscene and ends it.
static func play(at: Node, steps: Array, letterbox := true) -> void:
	var cs := begin(at, letterbox)
	await cs.run(steps)
	await cs.end()


func _start(letterbox: bool) -> void:
	active = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.cutscene_active = true
	_bars = CanvasLayer.new()
	_bars.layer = 40
	add_child(_bars)
	_top = _bar(true)
	_bottom = _bar(false)
	if letterbox:
		await set_letterbox(true)


func _bar(top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = UiTheme.ASH_1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_left = 0.0
	r.anchor_right = 1.0
	r.anchor_top = 0.0 if top else 1.0
	r.anchor_bottom = 0.0 if top else 1.0
	r.visible = false
	_bars.add_child(r)
	return r


## Slides the black bars in (true) or out (false).
func set_letterbox(on: bool, time := 0.35) -> void:
	var h: float = get_viewport().get_visible_rect().size.y * LETTERBOX
	_top.visible = true
	_bottom.visible = true
	var t := create_tween().set_parallel(true)
	t.tween_property(_top, "offset_bottom", h if on else 0.0, time)
	t.tween_property(_bottom, "offset_top", -h if on else 0.0, time)
	await t.finished
	if not on:
		_top.visible = false
		_bottom.visible = false


## True while the bars are down.
func letterboxed() -> bool:
	return _top.visible and _top.offset_bottom > 1.0


# --- steps ------------------------------------------------------------------------

## Runs steps in order. A step is [command, args...]; the command is any of
## this script's public methods (fade_out, fade_in, flash, wait, camera,
## focus, pan, shake, release, walk, place, face, emote, say, choose, cards,
## spawn, remove, letterbox). A command ending in "&" starts without
## waiting; ["join"] waits for every such step to finish.
## A step can also be a Callable, awaited in turn.
func run(steps: Array) -> void:
	for step: Variant in steps:
		if step is Callable:
			await (step as Callable).call()
			continue
		var s: Array = step
		var cmd := String(s[0])
		var args := s.slice(1)
		if cmd == "join":
			await join()
			continue
		if cmd == "letterbox":
			cmd = "set_letterbox"
		var detached := cmd.ends_with("&")
		cmd = cmd.trim_suffix("&")
		assert(has_method(cmd), "Cutscene: unknown step '%s'" % cmd)
		if detached:
			_detach(cmd, args)
		else:
			await callv(cmd, args)


func _detach(cmd: String, args: Array) -> void:
	_pending += 1
	await callv(cmd, args)
	_pending -= 1


## Waits for every step started with "&".
func join() -> void:
	while _pending > 0:
		await get_tree().process_frame


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- fades ------------------------------------------------------------------------

func fade_out(time := 0.4, color := Color(0, 0, 0)) -> void:
	await GameState.fade_out(time, color)


func fade_in(time := 0.45) -> void:
	await GameState.fade_in(time)


## A quick flash of colour (a seraph's light, a blow): out and back in.
func flash(color := Color(1, 1, 1), time := 0.25) -> void:
	await GameState.fade_out(time * 0.3, color)
	await GameState.fade_in(time * 0.7)


# --- dialogue ---------------------------------------------------------------------

## The dialogue box, as GameState.say(); lines may carry a third element,
## an emote for the speaker's portrait.
func say(lines: Array) -> void:
	await GameState.say(lines)


func choose(question: String, options: Array, speaker := "") -> int:
	return await GameState.choose(question, options, speaker)


## Full-screen caption cards ([CARD] in the script).
func cards(list: Array) -> void:
	await GameState.story_cards(list)


# --- camera -----------------------------------------------------------------------

## Takes the shot from the scene's camera the first time a camera step runs.
func _take_camera() -> Camera3D:
	if shot != null:
		return shot
	_game_camera = get_viewport().get_camera_3d()
	shot = Camera3D.new()
	shot.name = "CutsceneCamera"
	(scene if scene is Node3D else self).add_child(shot)
	if _game_camera != null:
		shot.fov = _game_camera.fov
		shot.attributes = _game_camera.attributes
		shot.global_transform = _game_camera.global_transform
	else:
		shot.fov = 42.0
	_base_transform = shot.global_transform
	shot.make_current()
	return shot


## Moves the camera to stand at `at` looking at `look` over `time` seconds
## (0 cuts). Eases in and out.
func camera(at: Vector3, look: Vector3, time := 1.0) -> void:
	var cam := _take_camera()
	var to := Transform3D(Basis(), at).looking_at(look, Vector3.UP)
	await _move_camera(cam, to, time)


## Frames an actor (or a point) from FOCUS_OFFSET, turned by `yaw` degrees
## around it, at `distance` times the usual range.
func focus(who: Variant, time := 0.8, yaw := 0.0, distance := 1.0) -> void:
	var p := _point(who)
	var off := (FOCUS_OFFSET * distance).rotated(Vector3.UP, deg_to_rad(yaw))
	await camera(p + off, p + Vector3(0, FOCUS_LOOK_HEIGHT, 0), time)


## Slides the camera by `by` metres, keeping where it looks.
func pan(by: Vector3, time := 1.0) -> void:
	var cam := _take_camera()
	var to := _base_transform
	to.origin += by
	await _move_camera(cam, to, time)


## Shakes the camera for `time` seconds by up to `strength` metres.
func shake(strength := 0.15, time := 0.4) -> void:
	_take_camera()
	_shake = strength
	_shake_time = time
	await get_tree().create_timer(time).timeout


## Eases the camera back to the scene's own camera and gives the shot back.
func release(time := 0.6) -> void:
	if shot == null:
		return
	if _game_camera != null and is_instance_valid(_game_camera):
		await _move_camera(shot, _game_camera.global_transform, time)
		_game_camera.make_current()
	shot.queue_free()
	shot = null


func _move_camera(cam: Camera3D, to: Transform3D, time: float) -> void:
	if time <= 0.0:
		_base_transform = to
		cam.global_transform = to
		return
	_from = _base_transform
	_to = to
	var t := create_tween()
	t.tween_method(_shot_step, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	_base_transform = to


func _shot_step(k: float) -> void:
	_base_transform = _from.interpolate_with(_to, k)


func _process(delta: float) -> void:
	if shot == null:
		return
	var xf := _base_transform
	if _shake_time > 0.0:
		_shake_time -= delta
		var k := _shake * clampf(_shake_time * 4.0, 0.0, 1.0)
		xf.origin += Vector3(randf_range(-k, k), randf_range(-k, k), 0.0)
	shot.global_transform = xf


# --- actors -----------------------------------------------------------------------

## Finds an actor: a Node3D, a speaker name, a member id, a townsfolk id, or
## a node name or path under the scene. Null when nobody fits.
func actor(who: Variant) -> Node3D:
	if who is Node3D:
		return who
	var key := String(who)
	var id: String = Portraits.SPEAKERS.get(key, key)
	for w: Node in get_tree().get_nodes_in_group("party_walker"):
		if scene.is_ancestor_of(w) and (String(w.get("member_id")) == id or String(w.get("member_id")) == key.to_lower()):
			return w
	var people: Variant = scene.get("people")
	if people is Dictionary:
		for pid: String in people:
			var p: Node3D = people[pid]
			if pid == key or pid == id or String(p.get("display_name")) == key:
				return p
	for s: Node3D in _spawned:
		if is_instance_valid(s) and s.name == key:
			return s
	var n := scene.get_node_or_null(NodePath(key))
	if n is Node3D:
		return n
	n = scene.find_child(key, true, false)
	return n as Node3D


func _point(who: Variant) -> Vector3:
	if who is Vector3:
		return who
	var a := actor(who)
	assert(a != null, "Cutscene: no actor '%s'" % str(who))
	return a.global_position if a != null else Vector3.ZERO


func _stage(a: Node3D) -> void:
	if not _staged.has(a):
		_staged.append(a)
	if "staged" in a:
		a.set("staged", true)


## Puts an actor somewhere at once (offscreen moves, after a fade).
func place(who: Variant, at: Vector3, facing := Vector3.ZERO) -> void:
	var a := actor(who)
	if a == null:
		return
	_stage(a)
	a.global_position = _ground(a, at)
	if facing != Vector3.ZERO:
		face(a, facing)


## Walks an actor to a point at `speed` m/s along a straight line, playing
## its walk. Party walkers and spawned actors with walk frames walk;
## townsfolk glide with their idle.
func walk(who: Variant, to: Vector3, speed := WALK_SPEED) -> void:
	var a := actor(who)
	if a == null:
		return
	_stage(a)
	var start := a.global_position
	var flat := Vector3(to.x - start.x, 0.0, to.z - start.z)
	var dist := flat.length()
	if dist < 0.01:
		return
	var dir := flat / dist
	var time := dist / maxf(speed, 0.1)
	var t := 0.0
	while t < time:
		await get_tree().process_frame
		if not is_instance_valid(a):
			return
		t += get_process_delta_time()
		var k := minf(t / time, 1.0)
		a.global_position = _ground(a, start.lerp(to, k))
		_animate(a, dir)
	_animate(a, Vector3.ZERO)


## Turns an actor to look along a direction, or toward a point or actor
## (when `toward` is not a unit-ish direction, it is read as a place).
func face(who: Variant, toward: Variant) -> void:
	var a := actor(who)
	if a == null:
		return
	_stage(a)
	var dir: Vector3
	if toward is Vector3 and (toward as Vector3).length() <= 1.01:
		dir = toward
	else:
		dir = _point(toward) - a.global_position
	dir.y = 0.0
	if a.has_method("face_dir"):
		a.call("face_dir", dir)
	elif a.has_method("face"):
		a.call("face", a.global_position + dir)


func _animate(a: Node3D, dir: Vector3) -> void:
	if a.has_method("stage_move"):
		a.call("stage_move", dir)
	elif dir != Vector3.ZERO and a.has_method("face"):
		a.call("face", a.global_position + dir)


func _ground(a: Node3D, p: Vector3) -> Vector3:
	var h: Variant = a.get("height_fn")
	if h is Callable and (h as Callable).is_valid():
		return Vector3(p.x, (h as Callable).call(p.x, p.z), p.z)
	return p


## Puts a sprite actor into the scene for this cutscene only (a king, an
## angel, someone not standing there in play). sheet is a PixelArt.sheet() id.
## It is removed at end(). Returns it; actor(name) finds it too.
func spawn(actor_name: String, sheet: String, at: Vector3, facing := Vector3.ZERO) -> Node3D:
	var body := Node3D.new()
	body.name = actor_name
	body.set_script(load("res://scripts/cutscene/stage_actor.gd"))
	(scene if scene is Node3D else self).add_child(body)
	body.call("setup", sheet)
	body.global_position = at
	_spawned.append(body)
	if facing != Vector3.ZERO:
		face(body, facing)
	return body


func remove(who: Variant) -> void:
	var a := actor(who)
	if a != null and _spawned.has(a):
		_spawned.erase(a)
		a.queue_free()


# --- emotes -----------------------------------------------------------------------

## Pops an emote balloon over an actor's head for a moment ([!], [sweat]...).
func emote(who: Variant, kind: String, time := EMOTE_TIME) -> void:
	var a := actor(who)
	var tex := Emotes.texture(kind)
	if a == null or tex == null:
		return
	var b := Sprite3D.new()
	b.name = "Emote"
	b.texture = tex
	b.pixel_size = PixelArt.PIXEL_SIZE
	b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	b.no_depth_test = true
	b.render_priority = 10
	b.shaded = false
	b.position = Vector3(0.25, EMOTE_HEIGHT, 0.0)
	b.scale = Vector3.ONE * 0.2
	a.add_child(b)
	Sfx.play("tick", 1.4, -8.0)
	var t := create_tween()
	t.tween_property(b, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if Emotes.normalize(kind) in ["anger", "sweat"]:
		t.tween_property(b, "position:x", 0.32, 0.06)
		t.tween_property(b, "position:x", 0.18, 0.06)
		t.tween_property(b, "position:x", 0.25, 0.06)
	t.tween_interval(maxf(time - 0.4, 0.05))
	t.tween_property(b, "modulate:a", 0.0, 0.18)
	await t.finished
	if is_instance_valid(b):
		b.queue_free()


# --- the end ----------------------------------------------------------------------

## Ends the cutscene: the camera eases home, the bars lift, actors go back
## to play (the leader's followers fall in behind), input returns.
func end(camera_time := 0.6) -> void:
	await join()
	await release(camera_time)
	if _top.visible:
		await set_letterbox(false, 0.25)
	for a: Node3D in _staged:
		if not is_instance_valid(a):
			continue
		if "staged" in a:
			a.set("staged", false)
		if a.has_method("seed_trail") and bool(a.get("is_leader")):
			var back: Vector3 = -(a.get("heading") as Vector3)
			a.call("seed_trail", back if back != Vector3.ZERO else Vector3(0, 0, 1))
	for s: Node3D in _spawned:
		if is_instance_valid(s):
			s.queue_free()
	_spawned.clear()
	active = false
	GameState.cutscene_active = false
	finished.emit()
	queue_free()
