extends RefCounted
## Emote balloons [G]: the small speech balloons that pop over a speaker's
## head or the corner of their dialogue portrait, as in classic PS1-era
## JRPG cutscenes. The game script marks them as [!] [?] [...] [sweat]
## [heart] [note] [anger] (script/README.md).
##
## Each balloon is painted at 20x20 from a glyph table, outlined in Ash 1
## and snapped to the master palette like every sprite (rule 3).

const PixelArt := preload("res://scripts/visual/pixel_art.gd")

const SIZE := 20
## The emote names, as the script writes them without brackets.
const NAMES := ["!", "?", "...", "sweat", "heart", "note", "anger"]

## 12x10 glyphs drawn inside the balloon: "#" is the glyph colour.
const GLYPHS := {
	"!": [
		".....##.....",
		".....##.....",
		".....##.....",
		".....##.....",
		".....##.....",
		".....##.....",
		"............",
		".....##.....",
		".....##.....",
		"............",
	],
	"?": [
		"....####....",
		"...##..##...",
		".......##...",
		"......##....",
		".....##.....",
		".....##.....",
		"............",
		".....##.....",
		".....##.....",
		"............",
	],
	"...": [
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		".##..##..##.",
		".##..##..##.",
		"............",
	],
	"sweat": [
		"......#.....",
		".....##.....",
		".....###....",
		"....####....",
		"...######...",
		"...######...",
		"...######...",
		"....####....",
		"............",
		"............",
	],
	"heart": [
		"............",
		"..###..###..",
		".#########..",
		".#########..",
		".#########..",
		"..#######...",
		"...#####....",
		"....###.....",
		".....#......",
		"............",
	],
	"note": [
		"....######..",
		"....######..",
		"....#....#..",
		"....#....#..",
		"....#....#..",
		"....#....#..",
		"..###..###..",
		".####.####..",
		"..##...##...",
		"............",
	],
	"anger": [
		"..##....##..",
		"...#....#...",
		"#..#....#..#",
		"###......###",
		"............",
		"............",
		"###......###",
		"#..#....#..#",
		"...#....#...",
		"..##....##..",
	],
}

## Glyph colours: alarm and anger in ember, warmth in rose, the rest in ink.
const GLYPH_COLOURS := {
	"!": Color("#B8452A"), "?": Color("#2C2422"), "...": Color("#2C2422"),
	"sweat": Color("#4F7FA8"), "heart": Color("#B8452A"), "note": Color("#2C2422"),
	"anger": Color("#B8452A"),
}

static var _cache := {}


## Accepts "!" or "[!]", any case. Returns "" for anything that is not an emote.
static func normalize(emote: String) -> String:
	var e := emote.strip_edges().trim_prefix("[").trim_suffix("]").to_lower()
	return e if NAMES.has(e) else ""


static func is_emote(emote: String) -> bool:
	return normalize(emote) != ""


## The balloon texture for an emote, or null.
static func texture(emote: String) -> Texture2D:
	var e := normalize(emote)
	if e == "":
		return null
	if _cache.has(e):
		return _cache[e]
	var tex := ImageTexture.create_from_image(image(e))
	_cache[e] = tex
	return tex


## The painted, palette-snapped balloon image (20x20).
static func image(emote: String) -> Image:
	var e := normalize(emote)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var paper := Color("#E8DCC0")
	var shade := Color("#B9A98A")
	# The round balloon (rows 0..15) and its tail (rows 15..19, bottom left).
	for y in 16:
		for x in SIZE:
			var dx := (x + 0.5 - 10.0) / 9.5
			var dy := (y + 0.5 - 8.0) / 7.8
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, shade if dy > 0.55 else paper)
	for i in 4:
		for w in 3 - i:
			img.set_pixel(5 - i + w, 15 + i, paper)
	if e != "":
		var rows: Array = GLYPHS[e]
		var col: Color = GLYPH_COLOURS[e]
		for gy in rows.size():
			var row: String = rows[gy]
			for gx in row.length():
				if row[gx] == "#":
					img.set_pixel(4 + gx, 3 + gy, col)
	_outline(img)
	PixelArt.quantize(img)
	return img


## A one-pixel Ash 1 line around every opaque shape.
static func _outline(img: Image) -> void:
	var ink := Color("#0E0D0F")
	var src := img.duplicate() as Image
	for y in SIZE:
		for x in SIZE:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var px := x + o.x
				var py := y + o.y
				if px >= 0 and py >= 0 and px < SIZE and py < SIZE and src.get_pixel(px, py).a > 0.5:
					img.set_pixel(x, y, ink)
					break
