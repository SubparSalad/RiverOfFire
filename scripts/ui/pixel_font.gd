extends RefCounted
## The chunky pixel font for damage numbers and the HUD's numbers (style guide,
## UI style: "Damage numbers: chunky pixel font"; Typography: "Numbers and HUD:
## a pixel font with clear digits") [G].
##
## The design is the game's own: capitals and digits are 7 pixels tall with
## 2-pixel stems (digits all 6 wide, so numbers do not jitter as they change),
## lower case has a 5-pixel x-height and 2-pixel descenders. Nothing is loaded
## from disk (art is procedural): the glyph table below is drawn into two
## atlases at first use and registered as a bitmap FontFile, cached in a
## static var. The fill atlas is white and takes the label's colour; the
## outline atlas is a one-pixel ring with a pixel of drop shadow below, drawn
## by Godot's outline pass in the outline colour (Ash 1), so both colours stay
## exact palette steps on dark stone and bright sky alike.
##
## The font has a fixed size of SIZE and scales by whole numbers only: a
## font_size of SIZE * n draws every font pixel as an n x n block. HUD lines
## use HUD_SCALE (30 px in the 1080p layout, 20 px on the Deck, the same as
## body text's 24 px floor), damage numbers POPUP_SCALE and the Ward pips over
## enemies PIP_SCALE. Names and body text stay in EB Garamond.

const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

## Font pixels above the baseline (capitals and digits) and below it.
const CAP := 7
const DESCENDER := 2
## Atlas padding around each glyph: one pixel of outline on every side, plus
## one more pixel of drop shadow below.
const PAD_LEFT := 1
const PAD_RIGHT := 1
const PAD_TOP := 1
const PAD_BOTTOM := 2
## Line metrics in font pixels: ascent includes the outline's top row.
const ASCENT := CAP + PAD_TOP
const DESCENT := DESCENDER
## The font's fixed size (one line, ascent plus descent). font_size SIZE * n
## draws at n x.
const SIZE := ASCENT + DESCENT
## One column of space between glyphs (the outline fills it).
const SPACING := 1
const HUD_SCALE := 3
const POPUP_SCALE := 5
const PIP_SCALE := 4
## Metres per screen pixel for the 3D labels (as the old popups used).
const PIXEL_SIZE_3D := 0.008
## Atlas rows wrap at this width.
const ATLAS_W := 256

## Popup colours (style guide, UI style, "Damage numbers"): Bone 5 for normal
## hits, Ember 5 for criticals, Holy 5 for healing, Ash 4 for misses. Party
## members taking damage show Blood 5. The outline is Ash 1.
const HIT := Color("#E8DCC0")
const CRIT := Color("#FFD27A")
const HEAL := Color("#FFFBEA")
const MISS := Color("#5A524A")
const HURT := Color("#C4492F")
const OUTLINE := Color("#0E0D0F")

## The glyph table: '#' is ink, '.' is empty. 7 rows sit on the baseline;
## a glyph with 9 rows has a 2-row descender.
const GLYPHS := {
	"0": [".####.", "##..##", "##..##", "##..##", "##..##", "##..##", ".####."],
	"1": ["..##..", ".###..", "..##..", "..##..", "..##..", "..##..", ".####."],
	"2": [".####.", "##..##", "....##", "...##.", "..##..", ".##...", "######"],
	"3": [".####.", "##..##", "....##", "..###.", "....##", "##..##", ".####."],
	"4": ["...##.", "..###.", ".####.", "##.##.", "######", "...##.", "...##."],
	"5": ["######", "##....", "#####.", "....##", "....##", "##..##", ".####."],
	"6": ["..###.", ".##...", "##....", "#####.", "##..##", "##..##", ".####."],
	"7": ["######", "....##", "...##.", "..##..", ".##...", ".##...", ".##..."],
	"8": [".####.", "##..##", "##..##", ".####.", "##..##", "##..##", ".####."],
	"9": [".####.", "##..##", "##..##", ".#####", "....##", "...##.", ".###.."],
	"A": ["..##..", ".####.", "##..##", "##..##", "######", "##..##", "##..##"],
	"B": ["#####.", "##..##", "##..##", "#####.", "##..##", "##..##", "#####."],
	"C": [".####.", "##..##", "##....", "##....", "##....", "##..##", ".####."],
	"D": ["####..", "##.##.", "##..##", "##..##", "##..##", "##.##.", "####.."],
	"E": ["######", "##....", "##....", "#####.", "##....", "##....", "######"],
	"F": ["######", "##....", "##....", "#####.", "##....", "##....", "##...."],
	"G": [".####.", "##..##", "##....", "##.###", "##..##", "##..##", ".#####"],
	"H": ["##..##", "##..##", "##..##", "######", "##..##", "##..##", "##..##"],
	"I": ["####", ".##.", ".##.", ".##.", ".##.", ".##.", "####"],
	"J": ["..####", "....##", "....##", "....##", "##..##", "##..##", ".####."],
	"K": ["##..##", "##.##.", "####..", "###...", "####..", "##.##.", "##..##"],
	"L": ["##....", "##....", "##....", "##....", "##....", "##....", "######"],
	"M": ["##...##", "###.###", "#######", "##.#.##", "##...##", "##...##", "##...##"],
	"N": ["##..##", "###.##", "######", "##.###", "##..##", "##..##", "##..##"],
	"O": [".#####.", "##...##", "##...##", "##...##", "##...##", "##...##", ".#####."],
	"P": ["#####.", "##..##", "##..##", "#####.", "##....", "##....", "##...."],
	"Q": [".#####.", "##...##", "##...##", "##...##", "##.#.##", "##..##.", ".###.##"],
	"R": ["#####.", "##..##", "##..##", "#####.", "####..", "##.##.", "##..##"],
	"S": [".####.", "##..##", "##....", ".####.", "....##", "##..##", ".####."],
	"T": ["######", "..##..", "..##..", "..##..", "..##..", "..##..", "..##.."],
	"U": ["##..##", "##..##", "##..##", "##..##", "##..##", "##..##", ".####."],
	"V": ["##..##", "##..##", "##..##", "##..##", "##..##", ".####.", "..##.."],
	"W": ["##...##", "##...##", "##...##", "##.#.##", "#######", "###.###", "##...##"],
	"X": ["##..##", "##..##", ".####.", "..##..", ".####.", "##..##", "##..##"],
	"Y": ["##..##", "##..##", "##..##", ".####.", "..##..", "..##..", "..##.."],
	"Z": ["######", "....##", "...##.", "..##..", ".##...", "##....", "######"],
	"a": ["......", "......", ".####.", "....##", ".#####", "##..##", ".#####"],
	"b": ["##....", "##....", "#####.", "##..##", "##..##", "##..##", "#####."],
	"c": [".....", ".....", ".####", "##...", "##...", "##...", ".####"],
	"d": ["....##", "....##", ".#####", "##..##", "##..##", "##..##", ".#####"],
	"e": ["......", "......", ".####.", "##..##", "######", "##....", ".####."],
	"f": ["..###", ".##..", "####.", ".##..", ".##..", ".##..", ".##.."],
	"g": ["......", "......", ".#####", "##..##", "##..##", "##..##", ".#####", "....##", ".####."],
	"h": ["##....", "##....", "#####.", "##..##", "##..##", "##..##", "##..##"],
	"i": ["##", "..", "##", "##", "##", "##", "##"],
	"j": ["..##", "....", "..##", "..##", "..##", "..##", "..##", "..##", "###."],
	"k": ["##....", "##....", "##..##", "##.##.", "####..", "##.##.", "##..##"],
	"l": ["##.", "##.", "##.", "##.", "##.", "##.", ".##"],
	"m": [".......", ".......", "###.##.", "#######", "##.#.##", "##.#.##", "##.#.##"],
	"n": ["......", "......", "#####.", "##..##", "##..##", "##..##", "##..##"],
	"o": ["......", "......", ".####.", "##..##", "##..##", "##..##", ".####."],
	"p": ["......", "......", "#####.", "##..##", "##..##", "##..##", "#####.", "##....", "##...."],
	"q": ["......", "......", ".#####", "##..##", "##..##", "##..##", ".#####", "....##", "....##"],
	"r": [".....", ".....", "##.##", "####.", "##...", "##...", "##..."],
	"s": ["......", "......", ".#####", "##....", ".####.", "....##", "#####."],
	"t": [".##..", ".##..", "#####", ".##..", ".##..", ".##..", "..###"],
	"u": ["......", "......", "##..##", "##..##", "##..##", "##..##", ".#####"],
	"v": ["......", "......", "##..##", "##..##", "##..##", ".####.", "..##.."],
	"w": [".......", ".......", "##...##", "##.#.##", "##.#.##", "#######", ".##.##."],
	"x": ["......", "......", "##..##", ".####.", "..##..", ".####.", "##..##"],
	"y": ["......", "......", "##..##", "##..##", "##..##", "##..##", ".#####", "....##", ".####."],
	"z": ["......", "......", "######", "...##.", "..##..", ".##...", "######"],
	" ": ["...", "...", "...", "...", "...", "...", "..."],
	"+": ["......", "..##..", "..##..", "######", "######", "..##..", "..##.."],
	"-": ["....", "....", "....", "####", "####", "....", "...."],
	"/": ["....##", "...##.", "...##.", "..##..", ".##...", ".##...", "##...."],
	"%": ["##...#", "##..##", "...##.", "..##..", ".##...", "##..##", "#...##"],
	"!": ["##", "##", "##", "##", "##", "..", "##"],
	"?": [".####.", "##..##", "....##", "...##.", "..##..", "......", "..##.."],
	".": ["..", "..", "..", "..", "..", "##", "##"],
	",": ["..", "..", "..", "..", "..", "##", "##", ".#", "#."],
	":": ["..", "##", "##", "..", "##", "##", ".."],
	"'": ["##", "##", "#.", "..", "..", "..", ".."],
	"(": ["..##", ".##.", "##..", "##..", "##..", ".##.", "..##"],
	")": ["##..", ".##.", "..##", "..##", "..##", ".##.", "##.."],
	"◆": ["...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..."],
	"◇": ["...#...", "..#.#..", ".#...#.", "#.....#", ".#...#.", "..#.#..", "...#..."],
}

static var _font: FontFile
static var _snapped := {}


## The font, built once.
static func font() -> FontFile:
	if _font != null:
		return _font
	var cell_h: int = PAD_TOP + CAP + DESCENDER + PAD_BOTTOM
	var cells := {}
	var x := 0
	var y := 0
	for ch: String in GLYPHS:
		var w: int = glyph_width(ch)
		var cw: int = w + PAD_LEFT + PAD_RIGHT
		if x + cw > ATLAS_W:
			x = 0
			y += cell_h + 1
		cells[ch] = Rect2i(x, y, cw, cell_h)
		x += cw + 1
	var fill := Image.create_empty(ATLAS_W, y + cell_h, false, Image.FORMAT_LA8)
	var ring := Image.create_empty(ATLAS_W, y + cell_h, false, Image.FORMAT_LA8)
	for ch: String in GLYPHS:
		var r: Rect2i = cells[ch]
		_paint(ch, fill, ring, r.position)

	var f := FontFile.new()
	# Every setting first: Godot clears a font's glyph caches when they change.
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.generate_mipmaps = false
	f.multichannel_signed_distance_field = false
	f.fixed_size = SIZE
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.hinting = TextServer.HINTING_NONE
	f.force_autohinter = false
	f.allow_system_fallback = false
	# A character outside the table falls back to EB Garamond, not a box.
	var fallbacks: Array[Font] = [UiTheme.font("bold")]
	f.fallbacks = fallbacks
	# Size (SIZE, 0) holds the glyphs, (SIZE, 1) their outlines: the cache
	# Godot's outline pass reads for a fixed-size font.
	f.set_texture_image(0, Vector2i(SIZE, 0), 0, fill)
	f.set_texture_image(0, Vector2i(SIZE, 1), 0, ring)
	for ch: String in GLYPHS:
		var code: int = ch.unicode_at(0)
		var r: Rect2i = cells[ch]
		f.set_glyph_advance(0, SIZE, code, Vector2(glyph_width(ch) + SPACING, 0))
		for o in 2:
			var key := Vector2i(SIZE, o)
			f.set_glyph_offset(0, key, code, Vector2(-PAD_LEFT, -ASCENT))
			f.set_glyph_size(0, key, code, Vector2(r.size))
			f.set_glyph_uv_rect(0, key, code, Rect2(r))
			f.set_glyph_texture_idx(0, key, code, 0)
	f.set_cache_ascent(0, SIZE, ASCENT)
	f.set_cache_descent(0, SIZE, DESCENT)
	f.set_cache_underline_position(0, SIZE, 1)
	f.set_cache_underline_thickness(0, SIZE, 1)
	_font = f
	return f


## Draws one glyph into the fill atlas and its outline (a one-pixel ring
## around the glyph and its shadow one pixel below) into the outline atlas.
static func _paint(ch: String, fill: Image, ring: Image, at: Vector2i) -> void:
	var rows: Array = GLYPHS[ch]
	var ink := {}
	for gy in rows.size():
		var row: String = rows[gy]
		for gx in row.length():
			if row[gx] == "#":
				ink[Vector2i(gx, gy)] = true
	var o := at + Vector2i(PAD_LEFT, PAD_TOP)
	var white := Color(1, 1, 1, 1)
	for p: Vector2i in ink:
		fill.set_pixelv(o + p, white)
	var edge := {}
	for p: Vector2i in ink:
		for s: Vector2i in [Vector2i.ZERO, Vector2i(0, 1)]:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q: Vector2i = p + s + Vector2i(dx, dy)
					if not ink.has(q):
						edge[q] = true
	for q: Vector2i in edge:
		ring.set_pixelv(o + q, white)


## A glyph's width in font pixels (0 for a character the table lacks).
static func glyph_width(ch: String) -> int:
	if not GLYPHS.has(ch):
		return 0
	var rows: Array = GLYPHS[ch]
	var first: String = rows[0]
	return first.length()


## Every character the font draws itself.
static func charset() -> String:
	var s := ""
	for ch: String in GLYPHS:
		s += ch
	return s


## Whether the font draws every character of text itself (not by fallback).
static func covers(text: String) -> bool:
	for i in text.length():
		if not GLYPHS.has(text[i]):
			return false
	return true


## A line's width in font pixels: the sum of its advances.
static func width(text: String) -> int:
	var w := 0
	for i in text.length():
		var ch := text[i]
		if GLYPHS.has(ch):
			w += glyph_width(ch) + SPACING
	return w


## The nearest master-palette colour to c (perceptual weights, as
## PixelArt.quantize), keeping its alpha. The Life and Sky ramps belong to the
## living world and are never picked for battle text.
static func snap(c: Color) -> Color:
	var key: int = c.to_rgba32() | 0xFF
	if not _snapped.has(key):
		var pal := PixelArt.palette()
		var best: Color = pal[0]
		var best_d := INF
		for i in pal.size():
			var ramp: String = PixelArt.RAMP_NAMES[floori(i / float(PixelArt.RAMP_STEPS))]
			if ramp == "life" or ramp == "sky":
				continue
			var p: Color = pal[i]
			var dr := (c.r - p.r) * 0.30
			var dg := (c.g - p.g) * 0.59
			var db := (c.b - p.b) * 0.11
			var d := dr * dr + dg * dg + db * db
			if d < best_d:
				best_d = d
				best = p
		_snapped[key] = best
	var s: Color = _snapped[key]
	return Color(s, c.a)


## Sets a Label in the pixel font at a whole-number scale, in a palette colour
## with the Ash 1 outline. Nearest filtering keeps every block square.
static func style(l: Label, scale: int = HUD_SCALE, color: Color = UiTheme.PARCHMENT) -> void:
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", SIZE * maxi(1, scale))
	l.add_theme_color_override("font_color", snap(color))
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 1)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func label(text: String = "", scale: int = HUD_SCALE, color: Color = UiTheme.PARCHMENT) -> Label:
	var l := Label.new()
	l.text = text
	style(l, scale, color)
	return l


## A billboarded Label3D in the pixel font (damage numbers, Ward pips).
static func label_3d(text: String = "", scale: int = POPUP_SCALE, color: Color = HIT) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = SIZE * maxi(1, scale)
	l.outline_size = 1
	l.outline_modulate = OUTLINE
	l.modulate = snap(color)
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = PIXEL_SIZE_3D
	return l
