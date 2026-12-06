extends StaticBody3D
## A townsperson: a lit pixel sprite that idles, faces whoever talks to it,
## and blocks the way like any solid thing.

const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

var npc_id := ""
var display_name := ""
var sprite: SpriteRig
var talk_radius := 2.4


func setup(id: String, sheet_id: String, display: String, at: Vector3) -> void:
	npc_id = id
	display_name = display
	position = at
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.6
	shape.shape = cap
	shape.position.y = 0.8
	add_child(shape)
	sprite = SpriteRig.new()
	add_child(sprite)
	sprite.setup(PixelArt.sheet(sheet_id), PixelArt.PIXEL_SIZE, 0.45)
	sprite.play([0, 0, 1, 1, 0, 0, 3, 3], 2.0)
	sprite.set_rim(Color(0.55, 0.65, 0.95), 0.6)


func face(_toward: Vector3) -> void:
	# Townsfolk sheets only have a front view; a small flip toward the
	# speaker keeps the conversation readable.
	sprite.set_flip(_toward.x < position.x)
