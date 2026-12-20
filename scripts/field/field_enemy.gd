extends Node3D
## A visible enemy group wandering the field. Touching the leader starts the
## battle for its encounter (no random encounters, as in the inspiration).

const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

signal touched(encounter: String)

var encounter := ""
var kind := "drone"
var home := Vector3.ZERO
var target: Node3D
var sprite: SpriteRig
var grace := 1.5
## Points it walks between, in order, instead of wandering (dungeon groups).
var patrol: Array = []
## Optional (Vector3) -> bool: where it may walk (a dungeon's floor), so it
## never drifts through a wall.
var walkable_fn := Callable()

var _wander_to := Vector3.ZERO
var _wander_t := 0.0
var _fired := false
var _patrol_i := 0


func setup(encounter_id: String, sprite_kind: String, at: Vector3) -> void:
	encounter = encounter_id
	kind = sprite_kind
	home = at
	position = at
	_wander_to = at
	sprite = SpriteRig.new()
	add_child(sprite)
	sprite.setup(PixelArt.sheet(kind), 0.06)
	sprite.play([0, 1], 6.0)
	# Humanoids (a warder) stand on the floor; drones float.
	sprite.set_hover(0.6 if kind == "drone" else (0.0 if PixelArt.FOES.has(kind) else 0.25))
	sprite.set_rim(Color(1.0, 0.3, 0.25), 1.2)


func _physics_process(delta: float) -> void:
	grace = maxf(grace - delta, 0.0)
	if _fired or target == null:
		return
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var vel := Vector3.ZERO
	if dist < 7.0 and grace <= 0.0:
		vel = to_target.normalized() * 3.4
	else:
		if not patrol.is_empty():
			_wander_to = patrol[_patrol_i % patrol.size()]
			var to_p: Vector3 = _wander_to - position
			to_p.y = 0.0
			if to_p.length() < 0.3:
				_patrol_i = (_patrol_i + 1) % patrol.size()
		else:
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(1.2, 2.6)
				_wander_to = home + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		var to_w := _wander_to - position
		to_w.y = 0.0
		if to_w.length() > 0.2:
			vel = to_w.normalized() * 1.4
	if walkable_fn.is_valid() and not walkable_fn.call(position + vel * delta):
		vel = Vector3.ZERO
	position += vel * delta
	if absf(vel.x) > 0.05:
		sprite.set_flip(vel.x < 0.0)
	if dist < 1.3 and grace <= 0.0:
		_fired = true
		touched.emit(encounter)
