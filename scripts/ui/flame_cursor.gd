extends CanvasLayer
## The small flame cursor beside the selected button (style guide, UI style,
## "Selection": a Holy 4 gold-leaf highlight and a small flame cursor) [G].
##
## One flame for the whole game. It follows whichever Button has keyboard or
## pad focus, on any menu layer, and hides when nothing is selected. Painted
## from the master palette (Blood, Ember, Sulfur, Holy) like every sprite,
## with two frames that flicker.

const PixelArt := preload("res://scripts/visual/pixel_art.gd")

const W := 9
const H := 13
const SCALE := 2.0
const GAP := 6.0
const FLICKER := 0.18

var flame: TextureRect
var frames: Array[ImageTexture] = []
var _target: Control
var _time := 0.0
var _frame := 0


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("flame_cursor")
	for i in 2:
		frames.append(ImageTexture.create_from_image(paint(i)))
	flame = TextureRect.new()
	flame.texture = frames[0]
	flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flame.stretch_mode = TextureRect.STRETCH_SCALE
	flame.size = Vector2(W, H) * SCALE
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flame.visible = false
	add_child(flame)
	get_viewport().gui_focus_changed.connect(_on_focus)


func _on_focus(c: Control) -> void:
	_target = null
	if c is Button:
		_target = c
	_follow()


func _process(delta: float) -> void:
	_time += delta
	if _time >= FLICKER:
		_time = 0.0
		_frame = 1 - _frame
		flame.texture = frames[_frame]
	_follow()


## Sit just left of the focused button, centred on its height. Scroll lists
## move buttons, so this runs every frame.
func _follow() -> void:
	if _target == null or not is_instance_valid(_target) or not _target.is_visible_in_tree() \
			or not _target.has_focus():
		flame.visible = false
		return
	var r := _target.get_global_rect()
	flame.position = Vector2(r.position.x - flame.size.x - GAP, r.position.y + (r.size.y - flame.size.y) * 0.5).round()
	flame.visible = true


## A teardrop flame, W x H, tip up. Frame 1 leans the tip one pixel over.
static func paint(frame: int) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := (W - 1) * 0.5
	var base_y := H - 4.0
	var radius := W * 0.5 - 0.5
	for y in H:
		for x in W:
			var d: float
			if y >= base_y:
				d = Vector2(x - cx, (y - base_y) * 1.3).length() / radius
			else:
				# Narrow from the round base to the tip; the tip leans on frame 1.
				var t := (base_y - y) / base_y
				var lean := (1.0 if frame == 1 else 0.0) * t * 1.5
				var half := radius * (1.0 - t * t) + 0.35
				d = absf(x - cx - lean) / half
			if d > 1.0:
				continue
			var col: Color
			if d > 0.78:
				col = PixelArt.ramp_color("blood", 3)
			elif d > 0.5:
				col = PixelArt.ramp_color("ember", 3)
			elif d > 0.25 or y < base_y - 4:
				col = PixelArt.ramp_color("sulfur", 4)
			else:
				col = PixelArt.ramp_color("holy", 4)
			img.set_pixel(x, y, col)
	return img
