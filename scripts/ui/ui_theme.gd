extends RefCounted
## The UI look (docs/design/style-guide.md, "UI style"): an illuminated manuscript
## on dark iron. Panels are a dark Ash 1 fill at 90 percent opacity with a
## thin hand-inked Bronze 3 border and small olive-branch corner ornaments,
## set in black wrought-iron frames with rivets. Parchment (Bone 4 and 5) is
## kept for reading surfaces only ("parchment" frame, dark INK text). Gold
## leaf (Holy 4) appears only on what is selected: the focus and pressed
## styles. Idle and hovered controls are iron and bronze, never gold.
## Every texture is painted here at startup from the master palette (style
## guide table), blending only between palette colours, so the style works
## before final art exists; swap the textures and the rest of the UI follows.
## All shapes are original: no other game's frames, fonts or icons.

# Style guide, Typography: a readable serif for body text and an Uncial face
# for titles and realm names, both under the SIL Open Font License
# (assets/fonts/LICENSE.txt). Blackletter is never used for body text.
const FONT_BODY := "res://assets/fonts/EBGaramond-VariableFont_wght.ttf"
const FONT_BODY_ITALIC := "res://assets/fonts/EBGaramond-Italic-VariableFont_wght.ttf"
const FONT_DISPLAY := "res://assets/fonts/UncialAntiqua-Regular.ttf"
## Weights on EB Garamond's wght axis (400 to 800).
const WEIGHT_REGULAR := 400
const WEIGHT_BOLD := 600
## EB Garamond sets about 6 percent smaller than a common text serif (width
## and x-height), so body sizes are drawn 6 percent larger: layouts keep their
## widths and text stays legible at 800p. Display sizes are used as given.
const TEXT_SCALE := 1.06

# Master palette steps the UI draws from (docs/design/style-guide.md, palette table).
const ASH_1 := Color("#0E0D0F")
const ASH_2 := Color("#1F1C1F")
const ASH_3 := Color("#37322F")
const ASH_4 := Color("#5A524A")
const ASH_5 := Color("#8A7F72")
const BONE_1 := Color("#3B2E25")
const BONE_2 := Color("#6B5543")
const BONE_3 := Color("#9C8468")
const BONE_4 := Color("#C7B08E")
const BONE_5 := Color("#E8DCC0")
const BLOOD_2 := Color("#3E0E10")
const BLOOD_5 := Color("#C4492F")
const EMBER_4 := Color("#EE8A25")
const EMBER_5 := Color("#FFD27A")
const BRONZE_2 := Color("#4A361A")
const BRONZE_3 := Color("#7D5E2D")
const BRONZE_4 := Color("#B08A45")
const BRONZE_5 := Color("#DDBE7A")
const CONCORD_4 := Color("#3FA3B5")
const CONCORD_5 := Color("#B8F1F5")
const HOLY_1 := Color("#2A2410")
const HOLY_3 := Color("#A8954F")
const HOLY_4 := Color("#E6D9A0")
const HOLY_5 := Color("#FFFBEA")

## Text colours. All are palette steps; each reads at WCAG contrast 4.5 or
## better on the panel centre (Ash 1 at 90 percent), checked in tests/smoke.gd.
const PARCHMENT := BONE_5 ## body text on dark panels (14.2:1 on Ash 1)
const GOLD := BRONZE_5 ## headings and names: bronze-gilt ink, not gold leaf
const EMBER := EMBER_4
const BLOOD := BLOOD_5
const DIM := BONE_3 ## hints and secondary text, faded ink (5.5:1 on Ash 1)
const SKY := CONCORD_5 ## cold status text; the Sky ramp stays above the Gates
const INK := ASH_1 ## text on parchment reading surfaces (9.3:1 on Bone 4)
const GOLD_LEAF := HOLY_4 ## selection only
## The panel's fill and its opacity (style guide: Ash 1 at 90 percent).
const PANEL_FILL := ASH_1
const PANEL_ALPHA := 0.9

## Speaker name colours in dialogue.
const SPEAKERS := {
	"Rhys": CONCORD_4,
	"Ilka": EMBER_4,
	"The Porter": EMBER_5,
	"Taddeus Gall": BRONZE_4,
}

static var _fonts := {}
static var _styles := {}
static var _images := {}
static var _theme: Theme


## "regular", "bold" and "italic" are EB Garamond; "display" is Uncial
## Antiqua, for titles and realm names only.
static func font(kind: String = "bold") -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var path: String = {"italic": FONT_BODY_ITALIC, "display": FONT_DISPLAY}.get(kind, FONT_BODY)
	var f: Font = load(path) if ResourceLoader.exists(path) else null
	if f == null:
		f = ThemeDB.fallback_font
	elif kind != "display":
		var v := FontVariation.new()
		v.base_font = f
		v.variation_opentype = {"wght": WEIGHT_BOLD if kind == "bold" else WEIGHT_REGULAR}
		f = v
	_fonts[kind] = f
	return f


## A body font size from the 1080p layout, scaled for EB Garamond.
static func px(size: int) -> int:
	return roundi(size * TEXT_SCALE)


## Make the game's theme the engine default, so Controls on any CanvasLayer
## get the iron frames, gold-leaf focus and EB Garamond without a theme of
## their own.
static func install_default() -> void:
	var d := ThemeDB.get_default_theme()
	d.merge_with(theme())
	d.default_font = font("regular")
	d.default_font_size = px(30)
	ThemeDB.fallback_font = font("regular")
	ThemeDB.fallback_font_size = px(30)


## A whole Theme for menus: buttons, panels, labels, text fields, bars.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("regular")
	t.default_font_size = px(30)
	t.set_stylebox("panel", "PanelContainer", frame("panel"))
	t.set_stylebox("panel", "Panel", frame("panel"))
	t.set_stylebox("normal", "Button", frame("button"))
	t.set_stylebox("disabled", "Button", frame("button_disabled"))
	t.set_stylebox("hover", "Button", frame("button_hot"))
	t.set_stylebox("pressed", "Button", frame("button_pressed"))
	t.set_stylebox("hover_pressed", "Button", frame("button_pressed"))
	t.set_stylebox("focus", "Button", frame("button_focus"))
	t.set_font("font", "Button", font("bold"))
	t.set_font_size("font_size", "Button", px(30))
	t.set_color("font_color", "Button", PARCHMENT)
	t.set_color("font_hover_color", "Button", BONE_5)
	t.set_color("font_focus_color", "Button", HOLY_5)
	t.set_color("font_hover_pressed_color", "Button", HOLY_5)
	t.set_color("font_pressed_color", "Button", EMBER_5)
	t.set_color("font_disabled_color", "Button", ASH_5)
	t.set_color("font_outline_color", "Button", ASH_1)
	t.set_constant("outline_size", "Button", 4)
	t.set_stylebox("normal", "LineEdit", frame("slot"))
	t.set_stylebox("focus", "LineEdit", frame("button_focus"))
	t.set_stylebox("read_only", "LineEdit", frame("slot"))
	t.set_color("font_color", "LineEdit", PARCHMENT)
	t.set_color("caret_color", "LineEdit", GOLD_LEAF)
	t.set_color("font_placeholder_color", "LineEdit", DIM)
	t.set_stylebox("background", "ProgressBar", _bar_background())
	t.set_color("font_color", "Label", PARCHMENT)
	t.set_color("font_outline_color", "Label", ASH_1)
	t.set_constant("outline_size", "Label", 4)
	_theme = t
	return t


## Frame styles:
##   "panel" (also "dialogue"): Ash 1 at 90 percent, hand-inked Bronze 3
##       border, olive-branch corners, riveted wrought-iron frame.
##   "plate": a riveted iron name plate.
##   "slot": a recessed iron well (text fields, item slots).
##   "parchment": a Bone 4/5 reading surface in an iron frame (INK text).
##   "button", "button_disabled", "button_hot" (hover): iron, no gold.
##   "button_focus", "button_pressed": gold leaf, for the selection only.
static func frame(kind: String) -> StyleBox:
	if _styles.has(kind):
		return _styles[kind]
	var img: Image = frame_image(kind)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	match kind:
		"button", "button_disabled", "button_hot", "button_focus", "button_pressed":
			sb.set_texture_margin_all(10)
			sb.content_margin_left = 22
			sb.content_margin_right = 22
			sb.content_margin_top = 10
			sb.content_margin_bottom = 10
		"plate":
			sb.set_texture_margin_all(12)
			sb.content_margin_left = 22
			sb.content_margin_right = 22
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
		"slot":
			sb.set_texture_margin_all(8)
			sb.set_content_margin_all(10)
		"parchment":
			sb.set_texture_margin_all(16)
			sb.set_content_margin_all(26)
		_:
			sb.set_texture_margin_all(22)
			sb.set_content_margin_all(26)
	sb.draw_center = true
	_styles[kind] = sb
	return sb


## The painted image behind frame(kind) (kept so tests and tools can read
## its pixels without a GPU round trip).
static func frame_image(kind: String) -> Image:
	if _images.has(kind):
		return _images[kind]
	var img: Image
	match kind:
		"button":
			img = _paint_frame(48, 3, ASH_2, ASH_3, 1.0, BRONZE_2, false, true, false, false)
		"button_disabled":
			img = _paint_frame(48, 3, ASH_1, ASH_2, 1.0, ASH_3, false, true, false, false)
		"button_hot":
			img = _paint_frame(48, 3, ASH_2, ASH_3, 1.0, BRONZE_3, false, true, false, false)
		"button_focus":
			img = _paint_frame(48, 3, ASH_2.lerp(HOLY_1, 0.5), HOLY_1, 1.0, HOLY_4, true, true, false, false)
		"button_pressed":
			img = _paint_frame(48, 3, ASH_1, HOLY_1, 1.0, HOLY_3, true, true, false, false)
		"plate":
			img = _paint_frame(48, 4, ASH_2, ASH_3, 1.0, BRONZE_3, false, true, false, false)
		"slot":
			img = _paint_frame(32, 2, ASH_1, ASH_2, 1.0, BRONZE_2, false, false, false, true)
		"parchment":
			img = _paint_frame(64, 4, BONE_4, BONE_5, 1.0, BONE_2, false, true, false, false)
		_:
			img = _paint_frame(96, 6, PANEL_FILL, ASH_2, PANEL_ALPHA, BRONZE_3, false, true, true, false)
	_images[kind] = img
	return img


## Paints a nine-patch frame from the outside in: a black iron edge, a
## hammered wrought-iron band lit from the top left with rust flecks, a dark
## gap, a thin inked line (or a two-pixel gold-leaf line when `leaf`), then
## the fill, which drifts slightly from `fill` toward `fill2`. Rivets sit on
## the iron at the corners; `ornament` adds olive sprigs inside the line.
static func _paint_frame(size: int, band: int, fill: Color, fill2: Color, alpha: float, line: Color, leaf: bool, rivets: bool, ornament: bool, sunken: bool) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = size * 13 + band
	noise.frequency = 0.17
	noise.fractal_octaves = 2
	var line_w := 2 if leaf else 1
	var inner := band + 2 + line_w
	for y in size:
		for x in size:
			var e := mini(mini(x, y), mini(size - 1 - x, size - 1 - y))
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			# Top and left faces catch the light; bottom and right are shaded.
			var lit: bool = (y == e and x < size - 1 - e) or (x == e and y < size - 1 - e)
			var c: Color
			if e == 0:
				c = ASH_1
			elif e <= band:
				c = ASH_2.lerp(ASH_3, clampf(n * 1.3 - 0.15, 0.0, 1.0))
				if e == 1:
					c = ASH_4 if lit else ASH_1
				elif e == band and not lit:
					c = ASH_1.lerp(ASH_2, 0.5)
				if n > 0.78 and e > 1 and e < band:
					c = c.lerp(BRONZE_2, 0.6) # rust
			elif e == band + 1:
				c = ASH_1
			elif e < inner:
				if leaf:
					c = line
					if e == band + 2 and lit:
						c = line.lerp(HOLY_5, 0.6 if n > 0.6 else 0.3)
					elif not lit and e == inner - 1:
						c = line.lerp(HOLY_3, 0.5)
				else:
					# Hand-inked: the stroke thins and thickens with the noise.
					c = line.lerp(BRONZE_2 if line != BONE_2 else BONE_1, clampf(0.5 - n, 0.0, 0.3))
			else:
				c = fill.lerp(fill2, clampf(n - 0.45, 0.0, 1.0) * 0.4)
				if sunken and (x - inner < 2 or y - inner < 2):
					c = ASH_1
				if fill == BONE_4 and e < inner + 3:
					c = c.lerp(BONE_3, 0.5) # parchment darkens toward its edges
				c.a = alpha
			if e <= inner - 1:
				c.a = 1.0
			img.set_pixel(x, y, c)
	if rivets and band >= 3:
		var r := 1 + band / 2
		for p: Vector2i in [Vector2i(r, r), Vector2i(size - 1 - r, r), Vector2i(r, size - 1 - r), Vector2i(size - 1 - r, size - 1 - r)]:
			_rivet(img, p)
	if ornament:
		_olive_corners(img, band + 3)
	return img


## A domed iron rivet: lit at the top left, shadowed at the bottom right.
static func _rivet(img: Image, p: Vector2i) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := ASH_4
			if dx + dy < 0:
				c = ASH_5
			elif dx + dy > 0:
				c = ASH_1
			img.set_pixel(p.x + dx, p.y + dy, c)


## An olive sprig in each inside corner: a Bronze 3 stem running in from
## the corner with paired Bronze 4 leaves. Mirrored to all four corners.
static func _olive_corners(img: Image, o: int) -> void:
	var px: Array[Vector2i] = []
	var leaves: Array[Vector2i] = []
	for i in 6:
		px.append(Vector2i(o + i, o + i))
	for i: int in [1, 3]:
		leaves.append(Vector2i(o + i + 1, o + i - 1))
		leaves.append(Vector2i(o + i + 2, o + i - 1))
		leaves.append(Vector2i(o + i - 1, o + i + 1))
		leaves.append(Vector2i(o + i - 1, o + i + 2))
	leaves.append(Vector2i(o + 6, o + 6))
	var s := img.get_width() - 1
	for set_i in 2:
		var pts: Array[Vector2i] = px if set_i == 0 else leaves
		var col: Color = BRONZE_3 if set_i == 0 else BRONZE_4
		for q: Vector2i in pts:
			for m: Vector2i in [Vector2i(q.x, q.y), Vector2i(s - q.x, q.y), Vector2i(q.x, s - q.y), Vector2i(s - q.x, s - q.y)]:
				img.set_pixel(m.x, m.y, col)


static func label(text: String, size: int = 30, color: Color = PARCHMENT, kind: String = "regular") -> Label:
	# Steam Deck legibility (style guide): nothing under 16 px at 800p,
	# which is 24 px in the 1080p layout.
	if kind != "display":
		size = px(size)
	size = maxi(size, 24)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", ASH_1)
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
	return l


static func title_label(text: String, size: int = 64, color: Color = GOLD) -> Label:
	var l := label(text, size, color, "display")
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	l.add_theme_color_override("font_shadow_color", Color(BLOOD_2, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


## A bar in a recessed iron slot, filled with a vertical gradient.
static func bar(fill: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.show_percentage = false
	var fg := StyleBoxTexture.new()
	fg.texture = _gradient_texture(fill)
	fg.set_content_margin_all(0)
	b.add_theme_stylebox_override("background", _bar_background())
	b.add_theme_stylebox_override("fill", fg)
	return b


static func _bar_background() -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = ASH_1
	bg.border_color = ASH_3
	bg.set_border_width_all(2)
	bg.border_blend = false
	bg.shadow_color = Color(ASH_1, 0.6)
	bg.shadow_size = 2
	return bg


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
	b.add_theme_font_size_override("font_size", px(size))
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


## A full-screen vignette: darkened corners, a lit circle in the dark.
static func vignette() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(ASH_1, 0.0), Color(ASH_1, 0.05), Color(ASH_1, 0.78)])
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


## WCAG 2 contrast ratio between two opaque colours (1 to 21).
static func contrast(a: Color, b: Color) -> float:
	var la: float = a.srgb_to_linear().get_luminance()
	var lb: float = b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
