extends Node3D
## A sprite put into a scene for one cutscene (Cutscene.spawn): a king, an
## angel, someone who does not stand there in play. Walks with the sheet's
## walk rows when it has them, else idles and turns.

const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

var sprite: SpriteRig
var sheet_id := ""
var _walks := false
var _facing := "front"
var _flip := false


func setup(sheet: String) -> void:
	sheet_id = sheet
	var s: Dictionary = PixelArt.sheet(sheet)
	sprite = SpriteRig.new()
	add_child(sprite)
	sprite.setup(s, PixelArt.PIXEL_SIZE, 0.45)
	_walks = int(s.get("vframes", 1)) * int(s.get("hframes", 1)) > PixelArt.SIDE_WALK.max()
	sprite.hold(0)


## Cutscene.walk() calls this every frame with the direction, ZERO to stop.
func stage_move(dir: Vector3) -> void:
	if dir == Vector3.ZERO:
		_hold()
		return
	_facing = SpriteRig.facing_for(dir) if _walks else "front"
	_flip = dir.x < 0.0
	match _facing:
		"back":
			sprite.play(PixelArt.BACK_WALK, 8.0)
		"side":
			sprite.play(PixelArt.SIDE_WALK, 8.0)
		_:
			sprite.play(PixelArt.FRONT_WALK if _walks else [0], 8.0)
	sprite.set_flip(_flip)


func face_dir(dir: Vector3) -> void:
	if dir == Vector3.ZERO:
		return
	_facing = SpriteRig.facing_for(dir) if _walks else "front"
	_flip = dir.x < 0.0
	_hold()


func _hold() -> void:
	match _facing:
		"back":
			sprite.hold(PixelArt.BACK_WALK[0])
		"side":
			sprite.hold(PixelArt.SIDE_WALK[0])
		_:
			sprite.hold(PixelArt.FRONT_WALK[0] if _walks else 0)
	sprite.set_flip(_flip)
