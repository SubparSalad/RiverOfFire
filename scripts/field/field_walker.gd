extends CharacterBody3D
## A party member walking in the field.
##
## The leader reads input and records a breadcrumb trail; followers walk the
## trail a few steps behind, the classic JRPG caravan. Movement is on the
## ground plane only (floating motion mode, y stays 0).

const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

const CRUMB_SPACING := 0.22
const MAX_CRUMBS := 200

var member_id := "rhys"
var is_leader := false
var leader  # field_walker.gd (untyped: reads trail and speed)
var follow_slot := 1
var speed := 5.5
var input_enabled := true
var sprite: SpriteRig
var trail: PackedVector3Array = PackedVector3Array()

## Scripted movement direction used by tests and cutscenes (overrides input).
var scripted_dir := Vector3.ZERO
## Optional ground height (x, z) -> y, for uneven ground like the world map.
var height_fn := Callable()
## Set by a Cutscene: the walker stops reading input and following the
## trail, and only animates the way the cutscene moves it (stage_move()).
var staged := false
var _stage_dir := Vector3.ZERO

var _facing := "front"
## The last direction moved on the ground plane (the minimap arrow).
var heading := Vector3(0, 0, 1)
var _flip := false


func setup(id: String, lead: bool, leader_body: CharacterBody3D = null, slot: int = 1) -> void:
	member_id = id
	is_leader = lead
	leader = leader_body
	follow_slot = slot
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	if lead:
		collision_layer = 2
		collision_mask = 1
		var shape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.6
		shape.shape = cap
		shape.position.y = 0.8
		add_child(shape)
	else:
		collision_layer = 0
		collision_mask = 0
	sprite = SpriteRig.new()
	add_child(sprite)
	sprite.setup(PixelArt.sheet_for_act(id, GameState.party_look()))
	add_to_group("party_walker")
	sprite.play(PixelArt.FRONT_WALK.slice(0, 1))
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 0.6
	lamp.omni_range = 3.5
	lamp.position = Vector3(0.4, 1.8, 0.6)
	add_child(lamp)



## Re-read the party's look for the act (the debug room's act picker).
func refresh_look() -> void:
	sprite.set_albedo(PixelArt.sheet_for_act(member_id, GameState.party_look()))

func _physics_process(delta: float) -> void:
	if staged:
		_animate(_stage_dir)
		return
	var move := Vector3.ZERO
	if is_leader:
		move = _leader_move()
		velocity = move * speed
		move_and_slide()
		position.y = height_fn.call(position.x, position.z) if height_fn.is_valid() else 0.0
		if trail.is_empty() or trail[trail.size() - 1].distance_to(position) >= CRUMB_SPACING:
			trail.append(position)
			if trail.size() > MAX_CRUMBS:
				trail.remove_at(0)
	elif leader:
		move = _follow_move(delta)
		if height_fn.is_valid():
			position.y = height_fn.call(position.x, position.z)
	_animate(move)


func _leader_move() -> Vector3:
	if scripted_dir != Vector3.ZERO:
		return scripted_dir.normalized()
	if not input_enabled or not GameState.can_interact():
		return Vector3.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return Vector3(v.x, 0.0, v.y)


func _follow_move(delta: float) -> Vector3:
	var crumbs: PackedVector3Array = leader.trail
	var back := follow_slot * 6
	var target: Vector3
	if crumbs.size() > back:
		target = crumbs[crumbs.size() - 1 - back]
	elif not crumbs.is_empty():
		target = crumbs[0]
	else:
		return Vector3.ZERO
	var to := target - position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.05:
		return Vector3.ZERO
	var step := minf(dist, leader.speed * 1.15 * delta)
	if dist > 4.0:
		step = dist - 4.0 + step
	position += to / dist * step
	return to / dist


func _animate(move: Vector3) -> void:
	if move.length() < 0.05:
		match _facing:
			"back":
				sprite.hold(PixelArt.BACK_WALK[0])
			"side":
				sprite.hold(PixelArt.SIDE_WALK[0])
			_:
				sprite.hold(PixelArt.FRONT_WALK[0])
		return
	heading = Vector3(move.x, 0.0, move.z).normalized()
	_facing = SpriteRig.facing_for(move)
	match _facing:
		"back":
			sprite.play(PixelArt.BACK_WALK, 8.0)
		"side":
			_flip = move.x < 0.0
			sprite.play(PixelArt.SIDE_WALK, 8.0)
		_:
			sprite.play(PixelArt.FRONT_WALK, 8.0)
	sprite.set_flip(_flip and _facing == "side")


## Cutscene.walk() calls this every frame with the way it moves the walker,
## ZERO to stand.
func stage_move(dir: Vector3) -> void:
	_stage_dir = dir


## Turns to look along a direction while standing (cutscenes).
func face_dir(dir: Vector3) -> void:
	if dir.length() < 0.01:
		return
	heading = Vector3(dir.x, 0.0, dir.z).normalized()
	_facing = SpriteRig.facing_for(dir)
	_flip = dir.x < 0.0
	sprite.set_flip(_flip and _facing == "side")
	_stage_dir = Vector3.ZERO
	_animate(Vector3.ZERO)


## Snap the trail so followers start lined up behind the leader.
func seed_trail(dir_back: Vector3) -> void:
	trail = PackedVector3Array()
	for i in range(40, 0, -1):
		trail.append(position + dir_back * (i * CRUMB_SPACING))
	trail.append(position)
