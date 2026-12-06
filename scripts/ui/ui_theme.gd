extends RefCounted
## The gothic UI look: dark stone panels in bronze frames, a serif face, ember
## and parchment colours. Every frame texture is painted here at startup, so
## the style works before final art exists; swap the textures and the rest of
## the UI follows.

const FONT_BOLD := "res://assets/fonts/LiberationSerif-Bold.ttf"
const FONT_REGULAR := "res://assets/fonts/LiberationSerif-Regular.ttf"
const FONT_ITALIC := "res://assets/fonts/LiberationSerif-Italic.ttf"

const PARCHMENT := Color(0.93, 0.87, 0.74)
const GOLD := Color(0.86, 0.68, 0.36)
const EMBER := Color(0.95, 0.5, 0.2)
const BLOOD := Color(0.62, 0.12, 0.08)
const DIM := Color(0.62, 0.57, 0.5)
const SKY := Color(0.55, 0.72, 0.85)

## Speaker name colours in dialogue.
const SPEAKERS := {
	"Rhys": Color(0.55, 0.75, 0.95),
	"Ilka": Color(0.95, 0.62, 0.42),
	"The Porter": Color(1.0, 0.92, 0.7),
	"Taddeus Gall": Color(0.85, 0.55, 0.3),
}

static var _fonts := {}
static var _styles := {}
static var _theme: Theme


static func font(kind: String = "bold") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var path: String = {"bold": FONT_BOLD, "regular": FONT_REGULAR, "italic": FONT_ITALIC}.get(kind, FONT_BOLD)
	var f: Font = load(path) if ResourceLoader.exists(path) else null
	if f == null:
		f = ThemeDB.fallback_font
	_fonts[kind] = f
	return f


## A whole Theme for menus: buttons, panels, labels, bars.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("regular")
	t.default_font_size = 30
	t.set_stylebox("panel", "PanelContainer", frame("panel"))
	t.set_stylebox("panel", "Panel", frame("panel"))
	for st: String in ["normal", "disabled"]:
		t.set_stylebox(st, "Button", frame("button"))
	t.set_stylebox("hover", "Button", frame("button_hot"))
	t.set_stylebox("pressed", "Button", frame("button_hot"))
	t.set_stylebox("focus", "Button", frame("button_focus"))
	t.set_font("font", "Button", font("bold"))
	t.set_font_size("font_size", "Button", 30)
	t.set_color("font_color", "Button", PARCHMENT)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.9, 0.6))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.9, 0.6))
	t.set_color("font_pressed_color", "Button", EMBER)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.42, 0.4))
	t.set_color("font_outline_color", "Button", Color(0, 0, 0))
	t.set_constant("outline_size", "Button", 4)
	t.set_color("font_color", "Label", PARCHMENT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0))
	t.set_constant("outline_size", "Label", 4)
	_theme = t
	return t


## Frame styles: "panel" (stone and bronze), "dialogue", "plate" (name plate),
## "button", "button_hot", "button_focus", "slot".
static func frame(kind: String) -> StyleBox:
	if _styles.has(kind):
		return _styles[kind]
	var sb := StyleBoxTexture.new()
	match kind:
		"button":
			sb.texture = ImageTexture.create_from_image(_paint_frame(64, 2, Color(0.07, 0.055, 0.05), Color(0.42, 0.3, 0.17), false))
			sb.set_texture_margin_all(10)
			sb.content_margin_left = 22
			sb.content_margin_right = 22
			sb.content_margin_top = 8
			sb.content_margin_bottom = 8
		"button_hot", "button_focus":
			sb.texture = ImageTexture.create_from_image(_paint_frame(64, 2, Color(0.2, 0.09, 0.05), Color(0.9, 0.66, 0.3), false))
			sb.set_texture_margin_all(10)
			sb.content_margin_left = 22
			sb.content_margin_right = 22
			sb.content_margin_top = 8
			sb.content_margin_bottom = 8
		"plate":
			sb.texture = ImageTexture.create_from_image(_paint_frame(64, 2, Color(0.16, 0.05, 0.04), Color(0.78, 0.58, 0.3), false))
			sb.set_texture_margin_all(10)
			sb.content_margin_left = 20
			sb.content_margin_right = 20
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
		"slot":
			sb.texture = ImageTexture.create_from_image(_paint_frame(48, 1, Color(0.04, 0.035, 0.035), Color(0.32, 0.24, 0.15), false))
			sb.set_texture_margin_all(8)
			sb.set_content_margin_all(10)
		_:
			sb.texture = ImageTexture.create_from_image(_paint_frame(128, 3, Color(0.055, 0.045, 0.045), Color(0.7, 0.52, 0.28), true))
			sb.set_texture_margin_all(22)
			sb.set_content_margin_all(26)
	sb.draw_center = true
	_styles[kind] = sb
	return sb


## Paints a nine-patch frame: grainy stone inside, a bevelled bronze band,
## a thin gold inner line and riveted corners.
static func _paint_frame(size: int, band: int, stone: Color, bronze: Color, ornate: bool) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = size * 7 + band
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	var b := band * 2 + 2
	for y in size:
		for x in size:
			var edge := mini(mini(x, y), mini(size - 1 - x, size - 1 - y))
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var c: Color
			if edge == 0:
				c = Color(0.0, 0.0, 0.0, 1.0)
			elif edge <= b:
				# Bronze band: lit from the top left.
				var lit := 1.0 if (x < size - edge - 1 and y < size - edge - 1 and (x == edge or y == edge)) else 0.0
				var shade := 1.0 - float(edge) / float(b + 1) * 0.35
				c = bronze * (0.55 + 0.45 * shade + 0.25 * n)
				if lit > 0.0:
					c = c.lightened(0.35)
				elif x == size - 1 - edge or y == size - 1 - edge:
					c = c.darkened(0.45)
				c.a = 1.0
			elif edge == b + 1:
				c = Color(0.0, 0.0, 0.0, 1.0)
			elif edge == b + 2 and ornate:
				c = Color(bronze.r, bronze.g, bronze.b, 0.6).darkened(0.2)
			else:
				# Stone: dark, grainy, a little warmer toward the bottom.
				var v := 0.75 + n * 0.5
				var warm := float(y) / size * 0.12
				c = Color(stone.r * v + warm * 0.08, stone.g * v + warm * 0.02, stone.b * v, 0.94)
			img.set_pixel(x, y, c)
	if ornate:
		var r := b + 5
		for corner: Vector2i in [Vector2i(r, r), Vector2i(size - 1 - r, r), Vector2i(r, size - 1 - r), Vector2i(size - 1 - r, size - 1 - r)]:
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var d := absi(dx) + absi(dy)
					if d <= 3:
						var cc := bronze.lightened(0.3) if d <= 1 else bronze.darkened(0.2)
						img.set_pixel(corner.x + dx, corner.y + dy, Color(cc.r, cc.g, cc.b, 1.0))
	return img


static func label(text: String, size: int = 30, color: Color = PARCHMENT, kind: String = "regular") -> Label:
	# Steam Deck legibility (style guide): nothing under 16 px at 800p,
	# which is 24 px in the 1080p layout.
	size = maxi(size, 24)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
	return l


static func title_label(text: String, size: int = 64, color: Color = GOLD) -> Label:
	var l := label(text, size, color, "bold")
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	l.add_theme_color_override("font_shadow_color", Color(0.5, 0.08, 0.0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


## A bar in a dark recessed slot, filled with a vertical gradient.
static func bar(fill: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.03, 0.03)
	bg.border_color = Color(0.36, 0.27, 0.16)
	bg.set_border_width_all(2)
	bg.border_width_top = 2
	bg.shadow_color = Color(0, 0, 0, 0.6)
	bg.shadow_size = 2
	var fg := StyleBoxTexture.new()
	fg.texture = _gradient_texture(fill)
	fg.set_content_margin_all(0)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


static func _gradient_texture(fill: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([fill.lightened(0.35), fill, fill.darkened(0.45)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 32
	return t


static func button(text: String, size: int = 30) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


## A full-screen vignette: darkened corners like the Diablo games' lit circle.
static func vignette() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.05), Color(0, 0, 0, 0.78)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.08, 1.08)
	tex.width = 256
	tex.height = 256
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func speaker_color(name: String) -> Color:
	for k: String in SPEAKERS:
		if name.begins_with(k):
			return SPEAKERS[k]
	return GOLD
