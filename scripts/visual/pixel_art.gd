extends RefCounted
## Procedural pixel art for every sprite in the slice.
##
## Characters are built like a paper doll: each body part (head, torso,
## upper arm, forearm, thigh, shin, coat, hair, weapon) is a polygon placed by
## joint angles, so walk cycles and action poses come from a small skeleton.
## Every part is painted with three nested tones (shadow rim, base, highlight
## toward the upper left) and writes a "pillow" height, which becomes a
## per-part normal map: torches light an arm separately from the coat behind
## it. A selective dark outline and the 50-colour master palette finish it.
##
## Glowing parts (Rhys's arc blade, a drone's eye, a spirit's eyes, the
## Porter's lenses) also go into an emission texture.
##
## When final (AI-assisted or hand-made) sheets arrive, give SpriteRig a
## dictionary with the same keys ("albedo", "normal", "emission", "hframes",
## "vframes", "cell", "pixel_size") built from imported textures.
##
## Character sheet layout (4 x 4 cells of 96 x 96):
##   row 0: walk facing camera   (frames 0-3)
##   row 1: walk facing away     (frames 4-7)
##   row 2: walk sideways, right (frames 8-11; left is the same row flipped)
##   row 3: windup 12, strike 13, hurt 14, cast 15

const CELL_W := 96
const CELL_H := 96
## Metres per sprite pixel for party members: a 78 px character is ~1.9 m.
const PIXEL_SIZE := 0.024

## Master palette (docs/design/style-guide.md, "Global palette"): ten ramps of five
## steps, dark to light, 50 colours. Every sprite is snapped to it after
## drawing. Life and Sky belong to the living world (the Prelude); they never
## appear below the Gates of Hades except across the Great Chasm. Pure
## #FFFFFF is reserved (true angels' eyes, the Rider's light) and is not here.
const RAMP_NAMES := ["life", "sky", "ash", "bone", "blood", "ember", "bronze", "sulfur", "concord", "holy"]
const RAMP_STEPS := 5
const PALETTE_HEX := [
	"0F1A0E", "233B1C", "3E6B2C", "6E9E3E", "B5D36B", # Life
	"1B2A44", "2F4C78", "4F7BB0", "86B2DB", "CFE6F5", # Sky
	"0E0D0F", "1F1C1F", "37322F", "5A524A", "8A7F72", # Ash
	"3B2E25", "6B5543", "9C8468", "C7B08E", "E8DCC0", # Bone
	"1E0708", "3E0E10", "6B1A17", "9A2A20", "C4492F", # Blood
	"3A1404", "7A2C06", "C2560D", "EE8A25", "FFD27A", # Ember
	"20170C", "4A361A", "7D5E2D", "B08A45", "DDBE7A", # Bronze
	"1D1C06", "45420E", "7C7419", "B9AE2D", "EAE278", # Sulfur
	"08141C", "12303F", "1F5D70", "3FA3B5", "B8F1F5", # Concord
	"2A2410", "5E5226", "A8954F", "E6D9A0", "FFFBEA", # Holy
]
static var _palette: PackedColorArray

const FRONT_WALK := [0, 1, 2, 3]
const BACK_WALK := [4, 5, 6, 7]
const SIDE_WALK := [8, 9, 10, 11]
const F_WINDUP := 12
const F_STRIKE := 13
const F_HURT := 14
const F_CAST := 15

const CHARACTERS := {
	"rhys": {
		"skin": Color8(232, 190, 154), "hair": Color8(44, 34, 40), "hair_long": false,
		"coat": Color8(52, 66, 112), "coat_len": 21, "under": Color8(214, 208, 196),
		"trim": Color8(214, 176, 82), "legs": Color8(46, 42, 48), "boots": Color8(28, 24, 28),
		"mantle": Color(), "belt": Color8(70, 52, 34), "weapon": "blade",
		"blade": Color8(150, 246, 255), "eyes": Color8(40, 52, 80),
	},
	"ilka": {
		"skin": Color8(222, 172, 132), "hair": Color8(160, 78, 40), "hair_long": true,
		"coat": Color8(150, 124, 88), "coat_len": 15, "under": Color8(150, 124, 88),
		"trim": Color8(226, 210, 168), "legs": Color8(84, 58, 40), "boots": Color8(92, 60, 36),
		"mantle": Color8(150, 40, 34), "belt": Color8(96, 60, 32), "weapon": "crook",
		"staff": Color8(120, 82, 46), "eyes": Color8(60, 90, 60),
	},
	# Tamsin Reed [G], huntress of the Ash Wastes: longbow, dun leathers,
	# a green hood. Arc on "seventy-seven times" (Matt 18:21-22) [S].
	"tamsin": {
		"skin": Color8(200, 150, 110), "hair": Color8(40, 30, 26), "hair_long": true,
		"coat": Color8(96, 84, 60), "coat_len": 12, "under": Color8(124, 104, 72),
		"trim": Color8(170, 140, 90), "legs": Color8(70, 58, 44), "boots": Color8(60, 42, 30),
		"mantle": Color8(64, 92, 52), "belt": Color8(90, 60, 34), "weapon": "bow",
		"staff": Color8(130, 90, 50), "eyes": Color8(70, 60, 40),
	},
	# Pell Ashgrove [G], twelve, a salvage scavenger: patched jacket, goggles
	# pushed up, a satchel of bombs made from Concord wreckage.
	"pell": {
		"skin": Color8(226, 180, 146), "hair": Color8(200, 120, 60), "hair_long": false,
		"coat": Color8(150, 96, 52), "coat_len": 10, "under": Color8(190, 176, 150),
		"trim": Color8(160, 200, 210), "legs": Color8(70, 74, 90), "boots": Color8(56, 44, 36),
		"mantle": Color(), "belt": Color8(96, 70, 40), "weapon": "bomb",
		"eyes": Color8(70, 100, 120),
	},
}

## Humanoid enemies, painted with the party's rig.
const FOES := {
	# Concord warder [G]: prison guard in grey plate with a shock baton.
	"warder": {
		"skin": Color8(190, 150, 120), "hair": Color8(50, 50, 56), "hair_long": false,
		"coat": Color8(86, 90, 100), "coat_len": 14, "under": Color8(120, 124, 132),
		"trim": Color8(200, 60, 40), "legs": Color8(56, 58, 66), "boots": Color8(30, 30, 34),
		"mantle": Color(), "belt": Color8(40, 40, 46), "weapon": "blade",
		"blade": Color8(255, 120, 70), "eyes": Color8(30, 30, 30),
	},
	# Inquisitor of the Marked [G]: black robe, red sash, a sorcerer's rod.
	# Sorcery belongs to the enemy (Deut 18:10-12) [S].
	"inquisitor": {
		"skin": Color8(200, 170, 150), "hair": Color8(30, 26, 30), "hair_long": false,
		"coat": Color8(36, 30, 40), "coat_len": 34, "under": Color8(36, 30, 40),
		"trim": Color8(170, 40, 40), "legs": Color8(30, 26, 32), "boots": Color8(20, 18, 20),
		"mantle": Color8(120, 30, 34), "belt": Color8(170, 40, 40), "weapon": "crook",
		"staff": Color8(60, 56, 64), "eyes": Color8(200, 60, 60),
	},
}

static var _cache := {}


## Returns a sprite sheet dictionary for a named sprite, building it once.
static func sheet(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var result: Dictionary
	match id:
		"rhys", "ilka", "tamsin":
			result = _character_sheet(CHARACTERS[id])
		"pell":
			result = _character_sheet(CHARACTERS[id], 0.82)
		"warder", "inquisitor":
			result = _character_sheet(FOES[id])
		"jackal":
			result = _jackal_sheet()
		"ewe":
			result = _ewe_sheet()
		"locust":
			result = _locust_sheet()
		"gall":
			result = _gall_sheet()
		"drone":
			result = _drone_sheet()
		"spirit":
			result = _spirit_sheet()
		"veil":
			result = _veil_sheet()
		_:
			if CAST.has(id):
				result = _character_sheet(CAST[id], float(CAST[id].get("scale", 1.0)))
				_exile_living(result, bool(CAST[id].get("surface", false)))
			elif id.begins_with("npc_"):
				result = _npc_sheet(id)
			else:
				push_error("PixelArt: unknown sprite id '%s'" % id)
				result = _character_sheet(CHARACTERS["rhys"])
	_cache[id] = result
	return result


static func palette() -> PackedColorArray:
	if _palette.is_empty():
		for h: String in PALETTE_HEX:
			_palette.append(Color.html(h))
	return _palette


## Snaps every opaque pixel to the nearest master-palette colour
## (perceptual weighting), keeping its alpha.
static func quantize(img: Image) -> void:
	var pal := palette()
	var cache := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.01:
				continue
			var key := c.to_rgba32() | 0xFF
			if not cache.has(key):
				var best := pal[0]
				var best_d := INF
				for p: Color in pal:
					var dr := (c.r - p.r) * 0.30
					var dg := (c.g - p.g) * 0.59
					var db := (c.b - p.b) * 0.11
					var d := dr * dr + dg * dg + db * db
					if d < best_d:
						best_d = d
						best = p
				cache[key] = best
			var q: Color = cache[key]
			img.set_pixel(x, y, Color(q.r, q.g, q.b, c.a))


## Colour of one palette step: ramp is a name from RAMP_NAMES, step 0 (dark)
## to 4 (light).
static func ramp_color(ramp_name: String, step: int) -> Color:
	var r: int = RAMP_NAMES.find(ramp_name)
	assert(r >= 0, "PixelArt: unknown ramp '%s'" % ramp_name)
	return palette()[r * RAMP_STEPS + clampi(step, 0, RAMP_STEPS - 1)]


## The five colours of one ramp, dark to light.
static func ramp(ramp_name: String) -> PackedColorArray:
	var out := PackedColorArray()
	for i in RAMP_STEPS:
		out.append(ramp_color(ramp_name, i))
	return out


# --- palette swap per act ----------------------------------------------------------

## "Characters wear the journey" (style guide, "The descent"): party sprites
## get a palette swap per act, same frames, new colours: clean in the
## Opening, dust and soot by Act II, torn and scorched by Act III. [G]
##
## Each act maps a source ramp to [target ramp, step shift, highest step];
## step s becomes clampi(s + shift, 0, highest). Ramps an act leaves out keep
## their colours. Every target is a palette colour, so swapped sheets stay on
## the master palette. Act 0 (Prelude and Opening) and any act without an
## entry is the base sheet. The choices below are the game's own [G]:
##   Act I   smoke dims the sun (Rev 9:2) [S]: the brightest greens, blues
##           and golds lose their top step; the green is still there.
##   Act II  dust and soot: green cloth goes Sulfur-olive, blues and linen
##           grey down a step, nothing keeps its brightest step.
##   Act III below the Gates no Life or Sky survives: green and blue cloth
##           turns to Ash, skin and linen are sooted a step darker, gold trim
##           tarnishes to Bronze, everything else a step darker. Ember (fire
##           glints) and Concord (Rhys's arc blade) keep their colours.
##   Act IV  the Gathering: still torn and scorched (no Life or Sky, Ash and
##           Bronze), but Holy and Bone come back to full light for the
##           heavens opening.
const ACT_SWAPS := {
	1: {
		"life": ["life", 0, 3], "sky": ["sky", 0, 3], "holy": ["holy", 0, 3],
	},
	2: {
		"life": ["sulfur", 0, 3], "sky": ["sky", -1, 3], "bone": ["bone", 0, 3],
		"holy": ["holy", 0, 3], "blood": ["blood", 0, 3], "bronze": ["bronze", 0, 3],
	},
	3: {
		"life": ["ash", -1, 4], "sky": ["ash", 0, 4], "ash": ["ash", -1, 4],
		"bone": ["bone", -1, 3], "blood": ["blood", -1, 4], "bronze": ["bronze", -1, 4],
		"sulfur": ["sulfur", -1, 4], "holy": ["bronze", 0, 4],
	},
	4: {
		"life": ["ash", -1, 4], "sky": ["ash", 0, 4], "ash": ["ash", -1, 4],
		"blood": ["blood", -1, 4], "bronze": ["bronze", -1, 4], "sulfur": ["sulfur", -1, 4],
	},
}
static var _act_cache := {}


## Palette colour (rgba32 with full alpha) -> palette colour for one act.
static func act_color_map(act: int) -> Dictionary:
	var out := {}
	var swaps: Dictionary = ACT_SWAPS.get(act, {})
	for src: String in swaps:
		var r: int = RAMP_NAMES.find(src)
		var rule: Array = swaps[src]
		var target: String = rule[0]
		var shift: int = rule[1]
		var top: int = rule[2]
		for s in RAMP_STEPS:
			var from: Color = palette()[r * RAMP_STEPS + s]
			out[from.to_rgba32() | 0xFF] = ramp_color(target, clampi(s + shift, 0, top))
	return out


## A member's sheet recoloured for an act (1 to 4; anything else is the base
## sheet). Same keys and frames as sheet(id); only "albedo" and "image"
## change. Built once per (id, act).
static func sheet_for_act(id: String, act: int) -> Dictionary:
	var base := sheet(id)
	if not ACT_SWAPS.has(act):
		return base
	var key: String = "%s@%d" % [id, act]
	if _act_cache.has(key):
		return _act_cache[key]
	var cmap := act_color_map(act)
	var src: Image = base["image"]
	var img: Image = src.duplicate()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.01:
				continue
			var k := c.to_rgba32() | 0xFF
			if cmap.has(k):
				var q: Color = cmap[k]
				img.set_pixel(x, y, Color(q.r, q.g, q.b, c.a))
	var result: Dictionary = base.duplicate()
	result["albedo"] = ImageTexture.create_from_image(img)
	result["image"] = img
	_act_cache[key] = result
	return result


# --- painter ------------------------------------------------------------------------

## A sheet-sized canvas with colour, per-part height, part ids and emission.
class Painter:
	var w: int
	var h: int
	var col: PackedColorArray
	var hgt: PackedFloat32Array
	var part: PackedInt32Array
	var emit: PackedColorArray
	var _part := 0
	const LIGHT := Vector2(-0.55, -0.85)

	func _init(width: int, height: int) -> void:
		w = width
		h = height
		col.resize(w * h)
		col.fill(Color(0, 0, 0, 0))
		hgt.resize(w * h)
		hgt.fill(0.0)
		part.resize(w * h)
		part.fill(0)
		emit.resize(w * h)
		emit.fill(Color(0, 0, 0, 0))

	## Fills a polygon as one part: shadow rim, base, highlight, pillow height.
	## shade 0 paints it flat. glow > 0 also writes emission.
	func fill(pts: PackedVector2Array, c: Color, z: float = 0.0, shade: float = 1.0, glow: float = 0.0) -> void:
		_part += 1
		_scan(pts, c.darkened(0.24 * shade) if shade > 0.0 else c, z, glow, false)
		if shade <= 0.0 or pts.size() < 3:
			return
		var cen := Vector2.ZERO
		for p in pts:
			cen += p
		cen /= pts.size()
		_scan(_shrink(pts, cen, 0.8, LIGHT * 0.7), c, z + 0.35, glow, true)
		_scan(_shrink(pts, cen, 0.45, LIGHT * 1.5), c.lightened(0.13 * shade), z + 0.6, glow, true)

	func _shrink(pts: PackedVector2Array, cen: Vector2, k: float, off: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in pts:
			out.append(cen + (p - cen) * k + off)
		return out

	func _scan(pts: PackedVector2Array, c: Color, z: float, glow: float, clip: bool) -> void:
		var n := pts.size()
		if n < 3:
			return
		var y0 := INF
		var y1 := -INF
		for p in pts:
			y0 = minf(y0, p.y)
			y1 = maxf(y1, p.y)
		for y in range(maxi(0, int(floor(y0))), mini(h, int(ceil(y1)) + 1)):
			var yc := y + 0.5
			var xs: Array[float] = []
			for i in n:
				var a := pts[i]
				var b := pts[(i + 1) % n]
				if (a.y <= yc and b.y > yc) or (b.y <= yc and a.y > yc):
					xs.append(a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x))
			xs.sort()
			var k := 0
			while k + 1 < xs.size():
				var xa := maxi(0, int(ceil(xs[k] - 0.5)))
				var xb := mini(w - 1, int(floor(xs[k + 1] - 0.5)))
				for x in range(xa, xb + 1):
					var i := y * w + x
					if clip and part[i] != _part:
						continue
					col[i] = c
					hgt[i] = z
					part[i] = _part
					emit[i] = Color(c.r * glow, c.g * glow, c.b * glow, 1.0) if glow > 0.0 else Color(0, 0, 0, 0)
				k += 2

	func dot(x: float, y: float, c: Color, glow: float = 0.0) -> void:
		var xi := int(floor(x))
		var yi := int(floor(y))
		if xi < 0 or yi < 0 or xi >= w or yi >= h:
			return
		var i := yi * w + xi
		col[i] = c
		hgt[i] += 0.1
		if glow > 0.0:
			emit[i] = Color(c.r * glow, c.g * glow, c.b * glow, 1.0)

	func line(a: Vector2, b: Vector2, c: Color, glow: float = 0.0) -> void:
		var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
		for s in steps + 1:
			var p := a.lerp(b, float(s) / float(maxi(steps, 1)))
			dot(p.x, p.y, c, glow)

	func ellipse(cx: float, cy: float, rx: float, ry: float, c: Color, z: float = 0.0, shade: float = 1.0, glow: float = 0.0) -> void:
		fill(ellipse_pts(cx, cy, rx, ry), c, z, shade, glow)

	static func ellipse_pts(cx: float, cy: float, rx: float, ry: float, n: int = 16) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in n:
			var a := TAU * i / n
			out.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
		return out

	## A tapered limb from a to b (widths wa, wb) with round ends.
	func limb(a: Vector2, b: Vector2, wa: float, wb: float, c: Color, z: float = 0.0, shade: float = 1.0) -> void:
		fill(capsule(a, b, wa, wb), c, z, shade)

	static func capsule(a: Vector2, b: Vector2, wa: float, wb: float) -> PackedVector2Array:
		var d := b - a
		if d.length() < 0.01:
			d = Vector2(0, 1)
		var dir := d.normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var out := PackedVector2Array()
		var steps := 4
		# Round cap at b from +nrm over the tip to -nrm, then at a back again.
		for i in steps + 1:
			var ang := PI * i / steps
			out.append(b + (nrm * cos(ang) + dir * sin(ang)) * wb * 0.5)
		for i in steps + 1:
			var ang := PI * i / steps
			out.append(a + (-nrm * cos(ang) - dir * sin(ang)) * wa * 0.5)
		return out

	func images() -> Array:
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var em := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var i := y * w + x
				img.set_pixel(x, y, col[i])
				var e := emit[i]
				em.set_pixel(x, y, Color(e.r, e.g, e.b, 1.0) if e.a > 0.0 else Color(0, 0, 0, 1))
		return [img, em]


## Darkens a pixel where a later (nearer) part overlaps it from above or the
## left, and rings the silhouette with a dark outline tinted by its neighbour.
static func _outline_and_separate(p: Painter, img: Image) -> void:
	var w := p.w
	var h := p.h
	var src: Image = img.duplicate()
	for y in h:
		for x in w:
			var i := y * w + x
			var c := src.get_pixel(x, y)
			if c.a > 0.5:
				var mine := p.part[i]
				var over := false
				if y > 0 and p.part[i - w] > mine and src.get_pixel(x, y - 1).a > 0.5:
					over = true
				if x > 0 and p.part[i - 1] > mine and src.get_pixel(x - 1, y).a > 0.5 and p.hgt[i - 1] - p.hgt[i] > 0.4:
					over = true
				if over:
					img.set_pixel(x, y, c.darkened(0.28))
				continue
			var best := Color(0, 0, 0, 0)
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
					var n := src.get_pixel(q.x, q.y)
					if n.a > 0.5:
						best = n
						break
			if best.a > 0.0:
				var o := best.darkened(0.78)
				img.set_pixel(x, y, Color(o.r * 0.9 + 0.02, o.g * 0.85, o.b * 0.9 + 0.02, 1.0))
				p.hgt[i] = -0.2


static func _finish(p: Painter, cols: int, rows: int, cell: Vector2i, pixel_size: float, outline := true, palette_lock := true) -> Dictionary:
	var imgs := p.images()
	var img: Image = imgs[0]
	var em: Image = imgs[1]
	if outline:
		_outline_and_separate(p, img)
	if palette_lock:
		quantize(img)
	return {
		"albedo": ImageTexture.create_from_image(img),
		"normal": ImageTexture.create_from_image(normal_map(img, p.hgt)),
		"emission": ImageTexture.create_from_image(em),
		"hframes": cols,
		"vframes": rows,
		"cell": cell,
		"pixel_size": pixel_size,
		"image": img,
	}


## Builds a tangent-space normal map (OpenGL convention, green up) from the
## sprite's silhouette and the painter's per-part heights. The silhouette
## dome makes edges face outward (rim light); part heights give each limb and
## fold its own shading.
static func normal_map(img: Image, part_height: PackedFloat32Array = PackedFloat32Array(), strength := 2.0) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	for y in h:
		for x in w:
			dist[y * w + x] = 99.0 if img.get_pixel(x, y).a > 0.5 else 0.0
	const DEPTH := 4
	for _i in DEPTH:
		var next := dist.duplicate()
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var i := y * w + x
				if dist[i] <= 0.0:
					continue
				var m := minf(minf(dist[i - 1], dist[i + 1]), minf(dist[i - w], dist[i + w]))
				next[i] = minf(dist[i], m + 1.0)
		dist = next
	var has_parts := part_height.size() == w * h
	var height := PackedFloat32Array()
	height.resize(w * h)
	for y in h:
		for x in w:
			var i := y * w + x
			var d := minf(dist[i], float(DEPTH)) / float(DEPTH)
			var ph := part_height[i] * 0.55 if has_parts else 0.0
			height[i] = sin(d * PI * 0.5) + ph
	# Soften part steps a little so folds read as curves, not cliffs.
	var soft := height.duplicate()
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			soft[i] = (height[i] * 4.0 + height[i - 1] + height[i + 1] + height[i - w] + height[i + w]) / 8.0
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var flat := Color(0.5, 0.5, 1.0, 1.0)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a <= 0.5:
				out.set_pixel(x, y, flat)
				continue
			var hl := soft[y * w + maxi(x - 1, 0)]
			var hr := soft[y * w + mini(x + 1, w - 1)]
			var hu := soft[maxi(y - 1, 0) * w + x]
			var hd := soft[mini(y + 1, h - 1) * w + x]
			var n := Vector3(-(hr - hl) * strength, (hd - hu) * strength, 1.0).normalized()
			out.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	return out


static func _arm_pt(o: Vector2, ang: float, length: float) -> Vector2:
	return o + Vector2(sin(ang), cos(ang)) * length


# --- characters ---------------------------------------------------------------------

static func _character_sheet(s: Dictionary, scale_k: float = 1.0) -> Dictionary:
	var p := Painter.new(CELL_W * 4, CELL_H * 4)
	for f in 4:
		_humanoid(p, f * CELL_W, 0, s, "front", f, "walk")
		_humanoid(p, f * CELL_W, CELL_H, s, "back", f, "walk")
		_humanoid(p, f * CELL_W, CELL_H * 2, s, "side", f, "walk")
	_humanoid(p, 0, CELL_H * 3, s, "side", 0, "windup")
	_humanoid(p, CELL_W, CELL_H * 3, s, "side", 0, "strike")
	_humanoid(p, CELL_W * 2, CELL_H * 3, s, "side", 0, "hurt")
	_humanoid(p, CELL_W * 3, CELL_H * 3, s, "front", 0, "cast")
	return _finish(p, 4, 4, Vector2i(CELL_W, CELL_H), PIXEL_SIZE * scale_k)


## One frame of a party member. (ox, oy) is the cell's top-left; the feet
## stand at the bottom centre. facing: front / back / side (facing right).
static func _humanoid(p: Painter, ox: int, oy: int, s: Dictionary, facing: String, step: int, pose: String) -> void:
	var fx := ox + CELL_W * 0.5
	var fy := oy + CELL_H - 5.0
	var bob := -1.0 if step % 2 == 1 else 0.0
	var swing: float = [0.42, 0.0, -0.42, 0.0][step]
	var lean := 0.0
	var crouch := 0.0
	match pose:
		"windup":
			lean = -2.0
			swing = 0.25
		"strike":
			lean = 4.0
			swing = 0.6
			crouch = 2.0
		"hurt":
			lean = -4.0
			swing = -0.2
		"cast":
			crouch = 14.0
	var side := facing == "side"
	var back := facing == "back"
	var skin: Color = s["skin"]
	var coat: Color = s["coat"]
	var legs_c: Color = s["legs"]
	var boots: Color = s["boots"]
	var hair: Color = s["hair"]
	var mantle: Color = s["mantle"]
	var has_mantle := mantle.a > 0.0
	var top := fy - 78.0 + bob + crouch
	var hip := Vector2(fx + lean * 0.3, fy - 33.0 + bob + crouch)
	var shoulder_y := fy - 53.0 + bob + crouch
	var neck := Vector2(fx + lean, fy - 56.0 + bob + crouch)
	var head_c := Vector2(fx + lean * 1.2, top + 11.0)

	# --- legs -----------------------------------------------------------------
	var feet: Array = []
	if pose == "cast":
		# Kneeling: one knee down, the other foot planted.
		for k: int in [-1, 1]:
			var hp := hip + Vector2(k * 5.0, 0)
			var knee := Vector2(hp.x + k * 3.0, fy - 6.0)
			var foot := Vector2(hp.x + k * 6.0, fy - 2.0)
			p.limb(hp, knee, 8.5, 7.0, legs_c.darkened(0.1 if k < 0 else 0.0), 0.0)
			p.limb(knee, foot, 7.0, 6.0, boots, 0.1)
	elif side:
		for k: int in [-1, 1]:
			# k = -1 far leg (behind, darker), +1 near leg.
			var a1: float = swing * k
			var bend := -0.55 if a1 < -0.1 else (-0.25 if step % 2 == 1 and k == 1 else -0.1)
			var hp := hip + Vector2(0, 0)
			var knee := _arm_pt(hp, a1, 16.0)
			var ankle := _arm_pt(knee, a1 + bend, 14.0)
			var shade := 0.18 if k < 0 else 0.0
			p.limb(hp, knee, 9.0, 7.5, legs_c.darkened(shade), 0.1 * k)
			p.limb(knee, ankle, 7.0, 6.5, legs_c.darkened(shade + 0.05), 0.1 * k)
			var boot := PackedVector2Array([ankle + Vector2(-3.5, -5), ankle + Vector2(3.0, -5), ankle + Vector2(7.5, 1.5), ankle + Vector2(7.0, 3.5), ankle + Vector2(-4.0, 3.5)])
			p.fill(boot, boots.darkened(shade), 0.15 * k)
			feet.append(ankle)
	else:
		for k: int in [-1, 1]:
			var lift := 0.0
			if step == 1 or step == 3:
				lift = 0.0
			elif (step == 0 and k == -1) or (step == 2 and k == 1):
				lift = 2.0
			var hp := hip + Vector2(k * 5.0, 0)
			var ankle := Vector2(hp.x + k * 0.8, fy - 4.0 - lift)
			var knee := hp.lerp(ankle, 0.52) + Vector2(k * 0.6, 0)
			p.limb(hp, knee, 9.0, 7.5, legs_c, 0.0)
			p.limb(knee, ankle, 7.5, 6.5, legs_c.darkened(0.05), 0.0)
			p.fill(Painter.ellipse_pts(ankle.x + k * 0.8, ankle.y + 1.5, 4.5, 3.2, 10), boots, 0.1)
			p.fill(PackedVector2Array([ankle + Vector2(-4, -5), ankle + Vector2(4, -5), ankle + Vector2(4.5, 1), ankle + Vector2(-4.5, 1)]), boots, 0.1)

	# --- far arm (side view, behind the body) -----------------------------------
	var arm_a := -swing * 0.8
	var weapon_hand := Vector2.ZERO
	var off_hand := Vector2.ZERO
	if side:
		var s_far := Vector2(neck.x - 2.0, shoulder_y + 1.0)
		var a_far := arm_a * -1.0
		if pose == "windup":
			a_far = 0.6
		elif pose == "strike":
			a_far = -0.5
		elif pose == "hurt":
			a_far = -1.2
		var e_far := _arm_pt(s_far, a_far, 12.0)
		var w_far := _arm_pt(e_far, a_far + 0.35, 11.0)
		p.limb(s_far, e_far, 6.5, 5.5, coat.darkened(0.3), -0.2)
		p.limb(e_far, w_far, 5.5, 5.0, coat.darkened(0.32), -0.2)
		p.ellipse(w_far.x, w_far.y + 1.0, 2.6, 2.8, skin.darkened(0.25), -0.1)
		off_hand = w_far

	# --- mantle behind (Ilka's hood and cape) ---------------------------------------
	if has_mantle and (back or side):
		var cape_len := 24.0 + (2.0 if step % 2 == 1 else 0.0)
		var cape := PackedVector2Array([
			Vector2(neck.x - 10.0 - (4.0 if side else 0.0), shoulder_y - 1.0),
			Vector2(neck.x + (4.0 if side else 10.0), shoulder_y - 1.0),
			Vector2(neck.x + (2.0 if side else 13.0), shoulder_y + cape_len),
			Vector2(neck.x - 4.0, shoulder_y + cape_len + 3.0),
			Vector2(neck.x - (16.0 if side else 13.0) - swing * 6.0, shoulder_y + cape_len),
		])
		p.fill(cape, mantle.darkened(0.15), -0.3)

	# --- torso and coat -------------------------------------------------------------
	var bulk: float = s.get("bulk", 1.0)
	var sw := (6.0 if side else 11.5) * bulk
	var ww := (5.5 if side else 8.0) * (1.0 + (bulk - 1.0) * 0.6)
	var coat_len: float = s["coat_len"]
	var torso := PackedVector2Array([
		Vector2(neck.x - sw, shoulder_y), Vector2(neck.x + sw, shoulder_y),
		Vector2(hip.x + ww + (1.0 if side else 0.0), hip.y - 3.0), Vector2(hip.x - ww, hip.y - 3.0),
	])
	p.fill(torso, s["under"], 0.0)
	# The coat (or tunic) skirt flares from the waist and swings with the step.
	var flare := 3.0 + absf(swing) * 4.0
	var hem_y := hip.y + coat_len - 4.0
	var skirt := PackedVector2Array()
	if side:
		skirt = PackedVector2Array([
			Vector2(hip.x - ww - 1.0, hip.y - 5.0), Vector2(hip.x + ww + 2.0, hip.y - 5.0),
			Vector2(hip.x + ww + flare + swing * 3.0, hem_y), Vector2(hip.x - ww - flare - 2.0 + swing * 3.0, hem_y + 1.0),
		])
	else:
		skirt = PackedVector2Array([
			Vector2(hip.x - ww - 1.0, hip.y - 5.0), Vector2(hip.x + ww + 1.0, hip.y - 5.0),
			Vector2(hip.x + ww + flare, hem_y), Vector2(hip.x - ww - flare, hem_y),
		])
	p.fill(skirt, coat, 0.05)
	# Coat body over the undershirt: open down the front for Rhys.
	if s["weapon"] == "blade":
		if facing == "front":
			for k: int in [-1, 1]:
				var panel := PackedVector2Array([
					Vector2(neck.x + k * 2.5, shoulder_y - 1.0), Vector2(neck.x + k * sw, shoulder_y),
					Vector2(hip.x + k * ww, hip.y - 3.0), Vector2(hip.x + k * 2.5, hip.y - 3.0),
				])
				p.fill(panel, coat, 0.1)
			p.line(Vector2(neck.x - 2.5, shoulder_y), Vector2(hip.x - 2.5, hip.y - 4.0), s["trim"])
			p.line(Vector2(neck.x + 2.5, shoulder_y), Vector2(hip.x + 2.5, hip.y - 4.0), s["trim"])
		else:
			p.fill(torso, coat, 0.1)
		# Epaulettes and a high collar.
		if not side:
			for k: int in [-1, 1]:
				p.fill(Painter.ellipse_pts(neck.x + k * (sw - 1.0), shoulder_y + 1.0, 4.5, 2.5, 10), s["trim"], 0.3)
		var collar := PackedVector2Array([Vector2(neck.x - 5, shoulder_y - 4), Vector2(neck.x + 5, shoulder_y - 4), Vector2(neck.x + 6, shoulder_y + 1), Vector2(neck.x - 6, shoulder_y + 1)])
		p.fill(collar, coat.darkened(0.1), 0.25)
	else:
		p.fill(torso, coat, 0.1)
	# Belt.
	var belt_y := hip.y - 5.0
	p.fill(PackedVector2Array([Vector2(hip.x - ww - 1, belt_y - 1.5), Vector2(hip.x + ww + 1, belt_y - 1.5), Vector2(hip.x + ww + 1, belt_y + 1.5), Vector2(hip.x - ww - 1, belt_y + 1.5)]), s["belt"], 0.3, 0.5)
	if not back:
		p.dot(hip.x + (3.0 if side else 0.0), belt_y, s["trim"])
		p.dot(hip.x + (3.0 if side else 0.0) + 1.0, belt_y, s["trim"])
	if has_mantle and not back:
		# Mantle over the shoulders, its hood bunched behind the neck.
		var m_front := PackedVector2Array([
			Vector2(neck.x - sw - 2.0, shoulder_y + 2.0), Vector2(neck.x - 4.0, shoulder_y - 3.0),
			Vector2(neck.x + 4.0, shoulder_y - 3.0), Vector2(neck.x + sw + 2.0, shoulder_y + 2.0),
			Vector2(neck.x + sw - 1.0, shoulder_y + 8.0), Vector2(neck.x, shoulder_y + 11.0),
			Vector2(neck.x - sw + 1.0, shoulder_y + 8.0),
		])
		if side:
			m_front = PackedVector2Array([
				Vector2(neck.x - 8.0, shoulder_y - 3.0), Vector2(neck.x + 5.0, shoulder_y - 3.0),
				Vector2(neck.x + 7.0, shoulder_y + 7.0), Vector2(neck.x - 2.0, shoulder_y + 10.0),
				Vector2(neck.x - 9.0, shoulder_y + 5.0),
			])
		p.fill(m_front, mantle, 0.35)

	# --- head -------------------------------------------------------------------------
	p.limb(Vector2(neck.x, shoulder_y - 1.0), Vector2(neck.x, shoulder_y - 5.0), 6.0, 6.0, skin.darkened(0.15), 0.2)
	var hx := head_c.x
	var hy := head_c.y + (3.0 if pose == "cast" else 0.0)
	var long_hair: bool = s["hair_long"]
	if long_hair and not back:
		# Hair falling behind the shoulders.
		p.fill(PackedVector2Array([Vector2(hx - 10.5, hy - 4), Vector2(hx + 10.5, hy - 4), Vector2(hx + (5.0 if side else 11.0), hy + 15), Vector2(hx - (12.0 if side else 11.0), hy + 15)]), hair.darkened(0.2), 0.1)
	p.ellipse(hx, hy, 9.5, 10.5, skin, 0.5)
	if back:
		p.ellipse(hx, hy - 0.5, 10.0, 10.8, hair, 0.7)
		if long_hair:
			# A thick braid down the back.
			for b in 5:
				p.ellipse(hx + (1.0 if b % 2 == 0 else -1.0), hy + 9.0 + b * 4.0, 3.0, 2.6, hair.darkened(0.05 * b), 0.8)
	elif side:
		# Profile: hair cap over the back of the head, an eye, nose and ear.
		var cap := PackedVector2Array([
			Vector2(hx - 10.5, hy + 3.0), Vector2(hx - 10.0, hy - 6.0), Vector2(hx - 5.0, hy - 11.0),
			Vector2(hx + 4.0, hy - 11.5), Vector2(hx + 9.5, hy - 6.0), Vector2(hx + 9.5, hy - 3.0),
			Vector2(hx + 3.0, hy - 4.0), Vector2(hx - 1.0, hy - 1.0), Vector2(hx - 3.0, hy + 4.0),
		])
		p.fill(cap, hair, 0.7)
		p.dot(hx - 3.0, hy + 1.0, skin.darkened(0.3))
		p.dot(hx + 5.0, hy + 0.0, s["eyes"])
		p.dot(hx + 5.0, hy - 1.0, s["eyes"].darkened(0.4))
		p.dot(hx + 9.0, hy + 2.0, skin.darkened(0.12))
		p.dot(hx + 6.0, hy + 5.0, skin.darkened(0.35))
		if long_hair:
			for b in 5:
				p.ellipse(hx - 9.0 - b * 0.6, hy + 6.0 + b * 4.0, 3.0, 2.6, hair.darkened(0.05 * b), 0.8)
	else:
		# Front: eyes, brows, mouth, a fringe.
		for k: int in [-1, 1]:
			var ex := hx + k * 3.8
			p.dot(ex + k, hy + 1.0, Color8(250, 246, 236))
			p.dot(ex, hy + 1.0, s["eyes"])
			p.dot(ex, hy + 2.0, s["eyes"].darkened(0.3))
			p.line(Vector2(ex - 1.5, hy - 1.5), Vector2(ex + 1.5, hy - 1.5), hair.darkened(0.2))
		p.dot(hx, hy + 4.0, skin.darkened(0.2))
		p.line(Vector2(hx - 1.5, hy + 6.5), Vector2(hx + 1.5, hy + 6.5), skin.darkened(0.38))
		var fringe := PackedVector2Array([
			Vector2(hx - 10.5, hy + 2.0), Vector2(hx - 10.0, hy - 6.0), Vector2(hx - 4.0, hy - 11.5),
			Vector2(hx + 5.0, hy - 11.5), Vector2(hx + 10.0, hy - 6.0), Vector2(hx + 10.5, hy + 2.0),
			Vector2(hx + 7.5, hy - 3.0), Vector2(hx + 3.0, hy - 2.0), Vector2(hx - 1.0, hy - 4.0),
			Vector2(hx - 5.0, hy - 2.0), Vector2(hx - 8.0, hy - 3.0),
		])
		p.fill(fringe, hair, 0.7)
		if long_hair:
			# The braid over her left shoulder.
			for b in 5:
				p.ellipse(hx + 9.0 + b * 0.4, hy + 7.0 + b * 4.0, 3.0, 2.6, hair.darkened(0.05 * b), 0.9)

	_head_extras(p, s, hx, hy, facing)

	# --- near arm and weapon ------------------------------------------------------------
	if side:
		var sh := Vector2(neck.x + 1.0, shoulder_y + 1.0)
		var a1 := arm_a
		var a2 := -0.3
		match pose:
			"windup":
				a1 = PI - 0.5
				a2 = -0.8
			"strike":
				a1 = PI * 0.5 - 0.05
				a2 = 0.05
			"hurt":
				a1 = -0.9
				a2 = -0.4
		var el := _arm_pt(sh, a1, 12.0)
		var wr := _arm_pt(el, a1 + a2, 11.0)
		p.limb(sh, el, 7.0, 6.0, coat.darkened(0.05) if not has_mantle else s["coat"], 0.4)
		p.limb(el, wr, 6.0, 5.0, coat if not has_mantle else s["coat"], 0.45)
		p.ellipse(wr.x, wr.y + 1.0, 2.8, 3.0, skin, 0.5)
		weapon_hand = wr
	elif pose == "cast":
		# Hands clasped in prayer in front of the chest.
		for k: int in [-1, 1]:
			var sh := Vector2(neck.x + k * sw, shoulder_y + 2.0)
			var el := Vector2(neck.x + k * (sw + 1.0), shoulder_y + 12.0)
			var wr := Vector2(neck.x + k * 1.5, shoulder_y + 8.0)
			p.limb(sh, el, 6.5, 5.5, coat, 0.4)
			p.limb(el, wr, 5.5, 5.0, coat, 0.45)
		p.ellipse(neck.x, shoulder_y + 6.0, 3.0, 4.0, skin, 0.6)
	else:
		for k: int in [-1, 1]:
			var sh := Vector2(neck.x + k * (sw - 0.5), shoulder_y + 2.0)
			var sway := (swing if k > 0 else -swing) * (1.0 if not back else -1.0)
			var el := sh + Vector2(k * 2.0, 12.0)
			var wr := el + Vector2(k * 1.0 + sway * 2.0, 11.0 - absf(sway) * 2.0)
			p.limb(sh, el, 6.5, 5.5, coat.darkened(0.04), 0.4)
			p.limb(el, wr, 5.5, 5.0, coat, 0.45)
			p.ellipse(wr.x, wr.y + 1.0, 2.8, 3.0, skin if not back else skin.darkened(0.15), 0.5)
			if k == 1:
				weapon_hand = wr
			else:
				off_hand = wr

	# --- weapon ---------------------------------------------------------------------------
	if pose == "cast" or s["weapon"] == "none":
		return
	var behind := back
	if s["weapon"] == "blade":
		var dir := Vector2(0.25, -1.0).normalized()
		if side and pose == "strike":
			dir = Vector2(1.0, -0.05).normalized()
		elif side and pose == "windup":
			dir = Vector2(-0.6, -0.8).normalized()
		elif side:
			dir = Vector2(0.55, -0.45).normalized()
		elif not behind:
			dir = Vector2(0.15, 1.0).normalized()
		var hilt := weapon_hand
		p.line(hilt - dir * 3.0, hilt + dir * 1.0, Color8(60, 56, 60))
		p.line(hilt + dir * 1.0 + Vector2(-dir.y, dir.x) * 2.0, hilt + dir * 1.0 - Vector2(-dir.y, dir.x) * 2.0, s["trim"])
		var blade_c: Color = s["blade"]
		var tip := hilt + dir * 24.0
		p.fill(Painter.capsule(hilt + dir * 2.0, tip, 3.0, 1.6), blade_c, 0.8, 0.4, 1.6)
		p.line(hilt + dir * 3.0, tip - dir * 1.0, Color8(240, 255, 255), 2.0)
	elif s["weapon"] == "bow":
		# A longbow: a curved stave and its string, held out in front when
		# drawing, at the side when walking.
		var wood: Color = s["staff"]
		var up := Vector2(0, -1)
		var fwd := Vector2(1, 0)
		var half := 20.0
		var drawn := side and (pose == "windup" or pose == "strike")
		if not side:
			fwd = Vector2(0.4, 0.2)
		var grip := weapon_hand
		var top_pt := grip + up * half - fwd * 3.0
		var bot_pt := grip - up * half - fwd * 3.0
		var mid := grip + fwd * 4.0
		var pts: Array[Vector2] = []
		for i in 9:
			var t := float(i) / 8.0
			var a := top_pt.lerp(bot_pt, t)
			pts.append(a + fwd * 7.0 * sin(t * PI))
		for i in 8:
			p.fill(Painter.capsule(pts[i], pts[i + 1], 2.4, 2.4), wood, 0.2 if behind else 0.9)
		var nock := grip - fwd * (9.0 if drawn else 1.0)
		p.line(top_pt, nock, Color8(220, 214, 190))
		p.line(nock, bot_pt, Color8(220, 214, 190))
		if drawn:
			p.line(nock, mid + fwd * 10.0, Color8(160, 120, 70))
			p.dot(mid.x + 10.0, mid.y, Color8(200, 200, 200))
		# Quiver on the back.
		p.fill(Painter.capsule(neck + Vector2(-8.0, 2.0), neck + Vector2(-4.0, 22.0), 3.5, 3.0), Color8(90, 60, 34), -0.25)
		for k in 3:
			p.line(neck + Vector2(-9.0 + k * 2.0, 0.0), neck + Vector2(-10.0 + k * 2.0, -5.0), Color8(200, 60, 40))
	elif s["weapon"] == "bomb":
		# A satchel at the hip and a round bomb with a lit fuse in the hand.
		p.fill(PackedVector2Array([hip + Vector2(-9, -2), hip + Vector2(-1, -2), hip + Vector2(-1, 8), hip + Vector2(-9, 8)]), Color8(110, 84, 50), 0.6)
		var bc := weapon_hand + Vector2(1.0, -3.0)
		p.ellipse(bc.x, bc.y, 4.5, 4.5, Color8(50, 54, 60), 0.95)
		p.dot(bc.x - 1.5, bc.y - 1.5, Color8(150, 160, 170))
		p.line(bc + Vector2(2, -4), bc + Vector2(4, -7), Color8(140, 110, 70))
		p.dot(bc.x + 4.0, bc.y - 8.0, Color8(255, 200, 80), 2.5)
	elif s["weapon"] in CAST_WEAPONS:
		_cast_weapon(p, s, facing, pose, weapon_hand, off_hand, hip, neck, shoulder_y)
	else:
		# The shepherd's crook: a tall staff with a hook at the top.
		var staff_c: Color = s["staff"]
		var base := weapon_hand + Vector2(0, 14.0)
		var tipv := weapon_hand + Vector2(0, -34.0)
		if side and pose == "strike":
			base = weapon_hand + Vector2(-14.0, 4.0)
			tipv = weapon_hand + Vector2(28.0, -6.0)
		elif side and pose == "windup":
			base = weapon_hand + Vector2(8.0, 10.0)
			tipv = weapon_hand + Vector2(-18.0, -28.0)
		elif side:
			base = weapon_hand + Vector2(-2.0, 14.0)
			tipv = weapon_hand + Vector2(6.0, -34.0)
		p.fill(Painter.capsule(base, tipv, 2.6, 2.4), staff_c, 0.2 if behind else 0.9)
		var d := (tipv - base).normalized()
		var perp := Vector2(-d.y, d.x)
		var c1 := tipv + d * 3.0 + perp * 3.0
		var c2 := tipv + perp * 7.0
		var c3 := tipv - d * 3.0 + perp * 6.5
		p.fill(Painter.capsule(tipv, c1, 2.4, 2.4), staff_c, 0.9)
		p.fill(Painter.capsule(c1, c2, 2.4, 2.4), staff_c, 0.9)
		p.fill(Painter.capsule(c2, c3, 2.4, 2.2), staff_c, 0.9)


# --- the wider cast ----------------------------------------------------------------------
# Companions, villains in their human forms, and Tobin (story bible, "The
# recruitable cast", "The Ten Horns", "Above the council"). Every one is the
# game's own design [G]; the scripture each arc is shaped on is tagged in the
# story bible. Same paper-doll rig as the party, so any of them can walk a
# town or stand in a battle. Extra keys over CHARACTERS:
##   bulk     shoulder width (armour, a heavy frame)
##   head     "visor" (Ys's maintenance frame), "hood" (mantle over the hair)
##   beard, crown, horns, glyph (the Mark, Concord cyan on the brow)
##   shield   colour of a tower shield on the off hand
##   scale    sprite scale (children)
##   surface  never goes below the Gates, so the Sky ramp may stay (navy)

## Weapons painted by _cast_weapon().
const CAST_WEAPONS := ["mace", "drone", "harp", "railgun", "knives", "sickles", "orb", "chains", "spear", "sceptre", "lantern"]

## Companions first, then Tobin, then the council and those above it.
const CAST := {
	# Amos Orrick [G]: elder and old militia captain, mace and tower shield.
	"amos": {"skin": Color8(200, 150, 116), "hair": Color8(138, 127, 114), "hair_long": false, "beard": true,
		"coat": Color8(90, 74, 52), "coat_len": 16, "under": Color8(125, 94, 45), "trim": Color8(176, 138, 69),
		"legs": Color8(59, 46, 37), "boots": Color8(31, 28, 31), "mantle": Color(), "belt": Color8(74, 54, 26),
		"weapon": "mace", "shield": Color8(125, 94, 45), "eyes": Color8(59, 46, 37), "bulk": 1.25},
	# Ys [G]: the Daystar's ship mind in a salvaged maintenance frame, with a drone.
	"ys": {"skin": Color8(138, 127, 114), "hair": Color8(90, 82, 74), "hair_long": false, "head": "visor",
		"coat": Color8(90, 82, 74), "coat_len": 4, "under": Color8(55, 50, 47), "trim": Color8(63, 163, 181),
		"legs": Color8(55, 50, 47), "boots": Color8(31, 28, 31), "mantle": Color(), "belt": Color8(31, 93, 112),
		"weapon": "drone", "eyes": Color8(184, 241, 245), "bulk": 1.1},
	# Calder Rook [G]: the Harrowmere psalmist, harp and sling (1 Sam 16:23 [S]).
	"calder": {"skin": Color8(214, 170, 136), "hair": Color8(59, 46, 37), "hair_long": false, "beard": true,
		"coat": Color8(107, 85, 67), "coat_len": 24, "under": Color8(199, 176, 142), "trim": Color8(199, 176, 142),
		"legs": Color8(59, 46, 37), "boots": Color8(59, 46, 37), "mantle": Color8(124, 116, 25), "belt": Color8(74, 54, 26),
		"weapon": "harp", "staff": Color8(176, 138, 69), "eyes": Color8(31, 93, 112)},
	# Juno Okafor [G]: Concord marine captain, railgun and power armour.
	"juno": {"skin": Color8(110, 72, 48), "hair": Color8(31, 28, 31), "hair_long": false,
		"coat": Color8(199, 176, 142), "coat_len": 8, "under": Color8(31, 93, 112), "trim": Color8(63, 163, 181),
		"legs": Color8(90, 82, 74), "boots": Color8(31, 28, 31), "mantle": Color(), "belt": Color8(55, 50, 47),
		"weapon": "railgun", "eyes": Color8(59, 46, 37), "bulk": 1.3},
	# Sable Whit [G]: the Mark-forger, twin knives, a coat too fine for the road.
	"sable": {"skin": Color8(226, 184, 150), "hair": Color8(176, 138, 69), "hair_long": false,
		"coat": Color8(62, 14, 16), "coat_len": 26, "under": Color8(232, 220, 192), "trim": Color8(221, 190, 122),
		"legs": Color8(31, 28, 31), "boots": Color8(59, 46, 37), "mantle": Color(), "belt": Color8(125, 94, 45),
		"weapon": "knives", "eyes": Color8(125, 94, 45)},
	# Veyla Mourne [G]: the freed oracle (Acts 16:16-18 [S]), twin sickles, hood up.
	"veyla": {"skin": Color8(232, 196, 166), "hair": Color8(15, 13, 15), "hair_long": true, "head": "hood",
		"coat": Color8(90, 82, 74), "coat_len": 30, "under": Color8(55, 50, 47), "trim": Color8(156, 132, 104),
		"legs": Color8(55, 50, 47), "boots": Color8(31, 28, 31), "mantle": Color8(107, 26, 23), "belt": Color8(59, 46, 37),
		"weapon": "sickles", "eyes": Color8(156, 132, 104)},
	# Hesper Lyle [G]: Rhys's old tutor, an engineer of the Image; gravity fields.
	"hesper": {"skin": Color8(214, 170, 136), "hair": Color8(138, 127, 114), "hair_long": false,
		"coat": Color8(232, 220, 192), "coat_len": 30, "under": Color8(31, 93, 112), "trim": Color8(63, 163, 181),
		"legs": Color8(55, 50, 47), "boots": Color8(31, 28, 31), "mantle": Color(), "belt": Color8(55, 50, 47),
		"weapon": "orb", "eyes": Color8(31, 93, 112)},
	# Grael [G]: the man of the tombs (Mark 5:1-20 [S]), clothed now, broken chains.
	"grael": {"skin": Color8(199, 160, 120), "hair": Color8(55, 50, 47), "hair_long": true, "beard": true,
		"coat": Color8(138, 127, 114), "coat_len": 10, "under": Color8(138, 127, 114), "trim": Color8(90, 82, 74),
		"legs": Color8(90, 82, 74), "boots": Color8(59, 46, 37), "mantle": Color(), "belt": Color8(59, 46, 37),
		"weapon": "chains", "eyes": Color8(59, 46, 37), "bulk": 1.15},
	# Doran Vask [G]: the inquisitor, shaped on Saul (Acts 9:1-19 [S]), a lance.
	"doran": {"skin": Color8(200, 170, 150), "hair": Color8(31, 28, 31), "hair_long": false,
		"coat": Color8(31, 28, 31), "coat_len": 30, "under": Color8(55, 50, 47), "trim": Color8(154, 42, 32),
		"legs": Color8(31, 28, 31), "boots": Color8(14, 13, 15), "mantle": Color8(62, 14, 16), "belt": Color8(154, 42, 32),
		"weapon": "spear", "staff": Color8(90, 82, 74), "eyes": Color8(59, 46, 37)},
	# Tobin Venn [G]: Ilka's younger brother, swallowed with Harrowmere.
	"tobin": {"skin": Color8(222, 172, 132), "hair": Color8(160, 78, 40), "hair_long": false, "scale": 0.75,
		"coat": Color8(156, 132, 104), "coat_len": 12, "under": Color8(199, 176, 142), "trim": Color8(199, 176, 142),
		"legs": Color8(107, 85, 67), "boots": Color8(74, 54, 26), "mantle": Color(), "belt": Color8(74, 54, 26),
		"weapon": "none", "eyes": Color8(125, 94, 45)},

	# Ilsabet Kade [G], the False Prophet (Rev 13:11 [S]): two horns like a lamb.
	"ilsabet": {"skin": Color8(232, 196, 166), "hair": Color8(232, 220, 192), "hair_long": true, "horns": true,
		"coat": Color8(232, 220, 192), "coat_len": 36, "under": Color8(232, 220, 192), "trim": Color8(221, 190, 122),
		"legs": Color8(199, 176, 142), "boots": Color8(176, 138, 69), "mantle": Color8(221, 190, 122), "belt": Color8(221, 190, 122),
		"weapon": "sceptre", "staff": Color8(221, 190, 122), "eyes": Color8(63, 163, 181)},
	# Aurelian Morrow [G], the Prince (Rev 13:3 [S]): crowned, crimson and gold.
	"morrow": {"skin": Color8(226, 184, 150), "hair": Color8(15, 13, 15), "hair_long": false, "crown": true,
		"coat": Color8(32, 23, 12), "coat_len": 34, "under": Color8(74, 54, 26), "trim": Color8(221, 190, 122),
		"legs": Color8(14, 13, 15), "boots": Color8(14, 13, 15), "mantle": Color8(107, 26, 23), "belt": Color8(221, 190, 122),
		"weapon": "none", "eyes": Color8(15, 13, 15)},
	# Admiral Oren Halvard [G], the Sword of Dawn: the flaming sword is the
	# stolen image of Eden's cherubim (Gen 3:24 [S]).
	"halvard": {"skin": Color8(200, 150, 116), "hair": Color8(199, 176, 142), "hair_long": false, "beard": true, "crown": true,
		"coat": Color8(27, 42, 68), "coat_len": 24, "under": Color8(232, 220, 192), "trim": Color8(221, 190, 122),
		"legs": Color8(27, 42, 68), "boots": Color8(14, 13, 15), "mantle": Color(), "belt": Color8(74, 54, 26),
		"weapon": "blade", "blade": Color8(238, 138, 37), "eyes": Color8(47, 76, 120), "bulk": 1.15, "surface": true},
	# Aelis Corve [G], the Healer of Nations: Concord medical white, Marked.
	"corve": {"skin": Color8(214, 170, 136), "hair": Color8(107, 85, 67), "hair_long": false, "crown": true, "glyph": true,
		"coat": Color8(232, 220, 192), "coat_len": 32, "under": Color8(184, 241, 245), "trim": Color8(63, 163, 181),
		"legs": Color8(138, 127, 114), "boots": Color8(55, 50, 47), "mantle": Color(), "belt": Color8(63, 163, 181),
		"weapon": "none", "eyes": Color8(31, 93, 112)},
	# Cassius Vend [G], the Radiant Steward, architect of the Mark.
	"vend": {"skin": Color8(226, 184, 150), "hair": Color8(59, 46, 37), "hair_long": false, "crown": true, "glyph": true,
		"coat": Color8(74, 54, 26), "coat_len": 28, "under": Color8(221, 190, 122), "trim": Color8(221, 190, 122),
		"legs": Color8(32, 23, 12), "boots": Color8(14, 13, 15), "mantle": Color(), "belt": Color8(221, 190, 122),
		"weapon": "sceptre", "staff": Color8(221, 190, 122), "eyes": Color8(59, 46, 37)},
	# Seren Valloux [G], the Quiet Saint of Sheol: a pale veil, nothing in her hands.
	"valloux": {"skin": Color8(232, 196, 166), "hair": Color8(232, 220, 192), "hair_long": true, "head": "hood", "crown": true,
		"coat": Color8(199, 176, 142), "coat_len": 36, "under": Color8(199, 176, 142), "trim": Color8(232, 220, 192),
		"legs": Color8(156, 132, 104), "boots": Color8(107, 85, 67), "mantle": Color8(232, 220, 192), "belt": Color8(156, 132, 104),
		"weapon": "none", "eyes": Color8(138, 127, 114)},
	# Damaris Holt [G], the Purple King: "purple and fine linen" (Luke 16:19 [S]),
	# the deepest red the palette holds standing in for purple.
	"holt": {"skin": Color8(214, 170, 136), "hair": Color8(138, 127, 114), "hair_long": false, "crown": true, "beard": true,
		"coat": Color8(107, 26, 23), "coat_len": 32, "under": Color8(232, 220, 192), "trim": Color8(221, 190, 122),
		"legs": Color8(62, 14, 16), "boots": Color8(32, 23, 12), "mantle": Color8(62, 14, 16), "belt": Color8(221, 190, 122),
		"weapon": "sceptre", "staff": Color8(221, 190, 122), "eyes": Color8(59, 46, 37), "bulk": 1.3},
	# Ignatius Corr [G], the Furnace-Father: soot, a leather apron, ember trim.
	"corr": {"skin": Color8(156, 106, 80), "hair": Color8(31, 28, 31), "hair_long": false, "crown": true, "beard": true,
		"coat": Color8(58, 20, 4), "coat_len": 20, "under": Color8(107, 85, 67), "trim": Color8(194, 86, 13),
		"legs": Color8(31, 28, 31), "boots": Color8(14, 13, 15), "mantle": Color(), "belt": Color8(59, 46, 37),
		"weapon": "lantern", "eyes": Color8(238, 138, 37), "bulk": 1.25},
	# Lucan Rusk [G], the Swarm-Herald: bio-legion armour, no seal (Rev 9:4 [S]).
	"rusk": {"skin": Color8(199, 160, 120), "hair": Color8(31, 28, 31), "hair_long": false, "crown": true, "glyph": true,
		"coat": Color8(69, 66, 14), "coat_len": 12, "under": Color8(29, 28, 6), "trim": Color8(185, 174, 45),
		"legs": Color8(29, 28, 6), "boots": Color8(14, 13, 15), "mantle": Color(), "belt": Color8(124, 116, 25),
		"weapon": "spear", "staff": Color8(124, 116, 25), "eyes": Color8(185, 174, 45), "bulk": 1.2},
	# Ysolde Marr [G], the Unbinder: a field coat and a lamp held to the dark.
	"marr": {"skin": Color8(222, 172, 132), "hair": Color8(194, 86, 13), "hair_long": true, "crown": true,
		"coat": Color8(90, 82, 74), "coat_len": 22, "under": Color8(156, 132, 104), "trim": Color8(176, 138, 69),
		"legs": Color8(59, 46, 37), "boots": Color8(32, 23, 12), "mantle": Color8(59, 46, 37), "belt": Color8(74, 54, 26),
		"weapon": "lantern", "eyes": Color8(125, 94, 45)},
	# Halloran Crane [G], the Last Loyal: the Prince's chancellor in black.
	"crane": {"skin": Color8(200, 170, 150), "hair": Color8(138, 127, 114), "hair_long": false, "crown": true, "glyph": true,
		"coat": Color8(14, 13, 15), "coat_len": 36, "under": Color8(55, 50, 47), "trim": Color8(63, 163, 181),
		"legs": Color8(14, 13, 15), "boots": Color8(14, 13, 15), "mantle": Color8(31, 28, 31), "belt": Color8(63, 163, 181),
		"weapon": "sceptre", "staff": Color8(55, 50, 47), "eyes": Color8(138, 127, 114)},

	# --- people of the Prelude, the openings and Act I (script chapters 00 to 10) ---
	# Ensign Dace [G]: Rhys's friend on the Daystar, the same uniform and blade.
	"dace": {"skin": Color8(140, 96, 66), "hair": Color8(31, 28, 31), "hair_long": false, "surface": true,
		"coat": Color8(52, 66, 112), "coat_len": 21, "under": Color8(214, 208, 196), "trim": Color8(214, 176, 82),
		"legs": Color8(46, 42, 48), "boots": Color8(28, 24, 28), "mantle": Color(), "belt": Color8(70, 52, 34),
		"weapon": "blade", "blade": Color8(150, 246, 255), "eyes": Color8(59, 46, 37)},
	# Captain Imre Sallow [G]: sixties, calm, a greatcoat and a white cloak.
	"sallow": {"skin": Color8(214, 170, 136), "hair": Color8(232, 220, 192), "hair_long": false, "surface": true,
		"coat": Color8(27, 42, 68), "coat_len": 32, "under": Color8(27, 42, 68), "trim": Color8(221, 190, 122),
		"legs": Color8(27, 42, 68), "boots": Color8(14, 13, 15), "mantle": Color8(232, 220, 192), "belt": Color8(221, 190, 122),
		"weapon": "none", "eyes": Color8(47, 76, 120)},
	# Lieutenant Nadia Ferro [G]: thirties, sharp, the tactical officer.
	"ferro": {"skin": Color8(200, 150, 110), "hair": Color8(59, 46, 37), "hair_long": true, "surface": true,
		"coat": Color8(52, 66, 112), "coat_len": 14, "under": Color8(52, 66, 112), "trim": Color8(214, 176, 82),
		"legs": Color8(46, 42, 48), "boots": Color8(28, 24, 28), "mantle": Color(), "belt": Color8(70, 52, 34),
		"weapon": "none", "eyes": Color8(59, 46, 37)},
	# Teo Marsh [G]: the survey team's engineer in the Prelude.
	"teo": {"skin": Color8(226, 184, 150), "hair": Color8(107, 85, 67), "hair_long": false, "surface": true,
		"coat": Color8(156, 132, 104), "coat_len": 8, "under": Color8(199, 176, 142), "trim": Color8(63, 163, 181),
		"legs": Color8(90, 82, 74), "boots": Color8(55, 50, 47), "mantle": Color(), "belt": Color8(74, 54, 26),
		"weapon": "none", "eyes": Color8(59, 46, 37)},
	# Suri Adeyemi [G]: the survey team's medic in the Prelude.
	"suri": {"skin": Color8(110, 72, 48), "hair": Color8(15, 13, 15), "hair_long": true, "surface": true,
		"coat": Color8(232, 220, 192), "coat_len": 22, "under": Color8(184, 241, 245), "trim": Color8(63, 163, 181),
		"legs": Color8(138, 127, 114), "boots": Color8(55, 50, 47), "mantle": Color(), "belt": Color8(63, 163, 181),
		"weapon": "none", "eyes": Color8(59, 46, 37)},
	# The Two Witnesses, clothed in sackcloth (Rev 11:3 [S]); their looks are [G].
	"witness_1": {"skin": Color8(200, 150, 116), "hair": Color8(138, 127, 114), "hair_long": true, "beard": true,
		"coat": Color8(90, 82, 74), "coat_len": 36, "under": Color8(90, 82, 74), "trim": Color8(55, 50, 47),
		"legs": Color8(55, 50, 47), "boots": Color8(107, 85, 67), "mantle": Color(), "belt": Color8(156, 132, 104),
		"weapon": "crook", "staff": Color8(107, 85, 67), "eyes": Color8(59, 46, 37)},
	"witness_2": {"skin": Color8(140, 96, 66), "hair": Color8(31, 28, 31), "hair_long": false, "beard": true, "head": "hood",
		"coat": Color8(55, 50, 47), "coat_len": 36, "under": Color8(55, 50, 47), "trim": Color8(90, 82, 74),
		"legs": Color8(31, 28, 31), "boots": Color8(107, 85, 67), "mantle": Color8(90, 82, 74), "belt": Color8(156, 132, 104),
		"weapon": "none", "eyes": Color8(31, 28, 31)},
	# Farmer Joel of Harrowmere [G].
	"joel": {"skin": Color8(200, 150, 110), "hair": Color8(107, 85, 67), "hair_long": false,
		"coat": Color8(125, 94, 45), "coat_len": 14, "under": Color8(199, 176, 142), "trim": Color8(199, 176, 142),
		"legs": Color8(74, 54, 26), "boots": Color8(59, 46, 37), "mantle": Color(), "belt": Color8(59, 46, 37),
		"weapon": "none", "eyes": Color8(59, 46, 37), "bulk": 1.1},
	# Widow Hanna of Ashgate [G], who sweeps for her lost coin (Luke 15:8-9 [S]).
	"hanna": {"skin": Color8(206, 164, 132), "hair": Color8(199, 176, 142), "hair_long": true,
		"coat": Color8(55, 50, 47), "coat_len": 36, "under": Color8(55, 50, 47), "trim": Color8(138, 127, 114),
		"legs": Color8(31, 28, 31), "boots": Color8(59, 46, 37), "mantle": Color8(90, 82, 74), "belt": Color8(59, 46, 37),
		"weapon": "none", "eyes": Color8(59, 46, 37)},
	# Maren [G]: six, the girl Calder saved.
	"maren": {"skin": Color8(226, 184, 150), "hair": Color8(59, 46, 37), "hair_long": true, "scale": 0.68,
		"coat": Color8(156, 132, 104), "coat_len": 22, "under": Color8(156, 132, 104), "trim": Color8(232, 220, 192),
		"legs": Color8(107, 85, 67), "boots": Color8(74, 54, 26), "mantle": Color(), "belt": Color8(154, 42, 32),
		"weapon": "none", "eyes": Color8(59, 46, 37)},
	# Ari [G]: the boy at Kinneret Landing (John 6:9 [S], the lad with the loaves).
	"ari": {"skin": Color8(200, 150, 110), "hair": Color8(15, 13, 15), "hair_long": false, "scale": 0.78,
		"coat": Color8(107, 85, 67), "coat_len": 12, "under": Color8(199, 176, 142), "trim": Color8(199, 176, 142),
		"legs": Color8(59, 46, 37), "boots": Color8(74, 54, 26), "mantle": Color(), "belt": Color8(59, 46, 37),
		"weapon": "none", "eyes": Color8(31, 28, 31)},
	# Nahum [G]: the grey-bearded fisherman of the drowned chapel.
	"nahum": {"skin": Color8(200, 150, 116), "hair": Color8(138, 127, 114), "hair_long": false, "beard": true,
		"coat": Color8(107, 85, 67), "coat_len": 12, "under": Color8(199, 176, 142), "trim": Color8(156, 132, 104),
		"legs": Color8(90, 82, 74), "boots": Color8(199, 160, 120), "mantle": Color(), "belt": Color8(59, 46, 37),
		"weapon": "none", "eyes": Color8(138, 127, 114)},
	# Old Zebedee [G] of Kinneret Landing (the name from Mark 1:19-20 [S]).
	"zebedee": {"skin": Color8(190, 140, 104), "hair": Color8(232, 220, 192), "hair_long": false, "beard": true,
		"coat": Color8(125, 94, 45), "coat_len": 18, "under": Color8(156, 132, 104), "trim": Color8(199, 176, 142),
		"legs": Color8(74, 54, 26), "boots": Color8(59, 46, 37), "mantle": Color8(74, 54, 26), "belt": Color8(59, 46, 37),
		"weapon": "none", "eyes": Color8(59, 46, 37), "bulk": 1.15},
	# The Marine Sergeant at the rig [G]: Concord armour and a rifle.
	"sergeant": {"skin": Color8(214, 170, 136), "hair": Color8(107, 85, 67), "hair_long": false,
		"coat": Color8(138, 127, 114), "coat_len": 8, "under": Color8(55, 50, 47), "trim": Color8(63, 163, 181),
		"legs": Color8(90, 82, 74), "boots": Color8(31, 28, 31), "mantle": Color(), "belt": Color8(31, 93, 112),
		"weapon": "railgun", "eyes": Color8(59, 46, 37), "bulk": 1.25},
	# The Rig Overseer [G]: a Concord engineer in a pressure rig, Marked.
	"overseer": {"skin": Color8(226, 184, 150), "hair": Color8(59, 46, 37), "hair_long": false, "glyph": true,
		"coat": Color8(199, 176, 142), "coat_len": 10, "under": Color8(31, 93, 112), "trim": Color8(63, 163, 181),
		"legs": Color8(138, 127, 114), "boots": Color8(55, 50, 47), "mantle": Color(), "belt": Color8(63, 163, 181),
		"weapon": "orb", "eyes": Color8(63, 163, 181), "bulk": 1.35},
}

## Companions in story-bible order; the rest of CAST is Tobin and the villains.
const COMPANIONS := ["amos", "ys", "calder", "juno", "sable", "veyla", "hesper", "grael", "doran"]
## The council in its human faces (Gall has his own rig) and those above it.
const VILLAINS := ["ilsabet", "morrow", "halvard", "corve", "vend", "valloux", "holt", "corr", "rusk", "marr", "crane"]
## Named people of the Prelude, the two openings and Act I.
const ACT1_FOLK := ["dace", "sallow", "ferro", "teo", "suri", "witness_1", "witness_2", "joel", "hanna", "maren", "ari",
	"nahum", "zebedee", "sergeant", "overseer"]


## Rule 3 for the cast: shading a Concord teal or a navy can snap to a Life or
## Sky colour. Moves every such pixel to the nearest colour outside those two
## ramps. keep_sky leaves Sky alone (the "surface" cast: Halvard, the Daystar's
## crew, the Prelude's survey team, who never go below the Gates).
static func _exile_living(sheet_dict: Dictionary, keep_sky: bool) -> void:
	var img: Image = sheet_dict["image"]
	exile_living_image(img, keep_sky)
	sheet_dict["albedo"] = ImageTexture.create_from_image(img)


## The same pass on any palette-snapped image (portraits use it too).
static func exile_living_image(img: Image, keep_sky: bool) -> void:
	var pal := palette()
	var banned := RAMP_STEPS if keep_sky else RAMP_STEPS * 2
	var remap := {}
	for i in banned:
		var from := pal[i]
		var best := pal[RAMP_STEPS * 2]
		var best_d := INF
		for j in range(RAMP_STEPS * 2, pal.size()):
			var q := pal[j]
			var d := (q.r - from.r) * (q.r - from.r) + (q.g - from.g) * (q.g - from.g) + (q.b - from.b) * (q.b - from.b)
			if d < best_d:
				best_d = d
				best = q
		remap[from.to_rgba32() | 0xFF] = best
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.01:
				continue
			var k := c.to_rgba32() | 0xFF
			if remap.has(k):
				var q: Color = remap[k]
				img.set_pixel(x, y, Color(q.r, q.g, q.b, c.a))


## Hats, horns, beards and visors over a painted head. (hx, hy) is the head's
## centre; the head is about 19 x 21 px.
static func _head_extras(p: Painter, s: Dictionary, hx: float, hy: float, facing: String) -> void:
	var side := facing == "side"
	var back := facing == "back"
	var hair: Color = s["hair"]
	var trim: Color = s.get("trim", Color8(221, 190, 122))
	if s.get("beard", false) and not back:
		var bx := hx + (3.0 if side else 0.0)
		p.fill(PackedVector2Array([Vector2(bx - 8.0, hy + 3.0), Vector2(bx + 8.0, hy + 3.0), Vector2(bx + 5.0, hy + 11.0),
			Vector2(bx, hy + 13.0), Vector2(bx - 5.0, hy + 11.0)]), hair.darkened(0.08), 0.75)
		if not side:
			p.line(Vector2(hx - 1.5, hy + 6.5), Vector2(hx + 1.5, hy + 6.5), skin_mouth(s))
	if s.get("head", "") == "visor":
		# Ys: an angular plated head, a dark visor band and one cyan sensor slit.
		var plate: Color = s["skin"]
		p.fill(PackedVector2Array([Vector2(hx - 9.0, hy - 10.0), Vector2(hx + 9.0, hy - 10.0), Vector2(hx + 10.5, hy + 4.0),
			Vector2(hx + 5.0, hy + 10.0), Vector2(hx - 5.0, hy + 10.0), Vector2(hx - 10.5, hy + 4.0)]), plate, 0.6)
		if not back:
			var x0 := hx - (2.0 if side else 8.0)
			var x1 := hx + (10.0 if side else 8.0)
			p.fill(PackedVector2Array([Vector2(x0, hy - 2.0), Vector2(x1, hy - 2.0), Vector2(x1, hy + 3.0), Vector2(x0, hy + 3.0)]), Color8(14, 13, 15), 0.7, 0.0)
			p.line(Vector2(x0 + 2.0, hy), Vector2(x1 - 2.0, hy), s["eyes"], 1.6)
		# An antenna mast.
		p.line(Vector2(hx - 6.0, hy - 10.0), Vector2(hx - 8.0, hy - 16.0), s["trim"])
		p.dot(hx - 8.0, hy - 17.0, s["eyes"], 1.4)
	if s.get("head", "") == "hood":
		var m: Color = s["mantle"]
		var hood := PackedVector2Array([Vector2(hx - 12.0, hy + 8.0), Vector2(hx - 12.5, hy - 5.0), Vector2(hx - 6.0, hy - 13.5),
			Vector2(hx + 6.0, hy - 13.5), Vector2(hx + 12.5, hy - 5.0), Vector2(hx + 12.0, hy + 8.0),
			Vector2(hx + 8.5, hy + 6.0), Vector2(hx + 8.5, hy - 5.0), Vector2(hx, hy - 9.0), Vector2(hx - 8.5, hy - 5.0), Vector2(hx - 8.5, hy + 6.0)])
		if side:
			hood = PackedVector2Array([Vector2(hx - 12.5, hy + 9.0), Vector2(hx - 12.0, hy - 6.0), Vector2(hx - 4.0, hy - 13.5),
				Vector2(hx + 6.0, hy - 12.5), Vector2(hx + 9.0, hy - 7.0), Vector2(hx + 2.0, hy - 6.0), Vector2(hx - 3.0, hy + 2.0), Vector2(hx - 4.0, hy + 9.0)])
		elif back:
			hood = Painter.ellipse_pts(hx, hy - 0.5, 12.5, 13.0, 14)
		p.fill(hood, m, 0.8)
	if s.get("crown", false):
		# The kings' circlet: a thin gold band with three low points.
		var cy := hy - 9.0
		var w := 9.5
		p.fill(PackedVector2Array([Vector2(hx - w, cy), Vector2(hx + w, cy), Vector2(hx + w, cy + 2.5), Vector2(hx - w, cy + 2.5)]), trim, 0.9, 0.6)
		for k: int in [-1, 0, 1]:
			var px := hx + k * 6.0
			p.fill(PackedVector2Array([Vector2(px - 2.0, cy + 0.5), Vector2(px, cy - 4.0 - (1.0 if k == 0 else 0.0)), Vector2(px + 2.0, cy + 0.5)]), trim, 0.95, 0.4)
	if s.get("horns", false):
		# Two small curled horns, like a lamb's (Rev 13:11 [S]), in gold.
		for k: int in [-1, 1]:
			if side and k < 0:
				continue
			var base := Vector2(hx + k * 6.0 - (3.0 if side else 0.0), hy - 9.5)
			p.fill(Painter.capsule(base, base + Vector2(k * 4.0, -4.0), 3.2, 2.4), trim, 0.95)
			p.fill(Painter.capsule(base + Vector2(k * 4.0, -4.0), base + Vector2(k * 6.5, -1.0), 2.4, 1.8), trim.darkened(0.1), 0.95)
	if s.get("glyph", false) and not back and s.get("head", "") != "visor":
		# The Mark: a small Concord-cyan glyph on the brow that glows faintly.
		var gx := hx + (5.0 if side else 0.0)
		p.dot(gx, hy - 4.0, Color8(184, 241, 245), 1.2)
		p.dot(gx, hy - 5.0, Color8(63, 163, 181), 0.8)


static func skin_mouth(s: Dictionary) -> Color:
	return (s["skin"] as Color).darkened(0.4)


## The cast's weapons. weapon_hand is the near (right) hand, off_hand the far one.
static func _cast_weapon(p: Painter, s: Dictionary, facing: String, pose: String, hand: Vector2, off: Vector2, hip: Vector2, neck: Vector2, shoulder_y: float) -> void:
	var side := facing == "side"
	var back := facing == "back"
	var z := 0.2 if back else 0.95
	var iron := Color8(90, 82, 74)
	var dark := Color8(31, 28, 31)
	var trim: Color = s.get("trim", Color8(176, 138, 69))
	var striking := side and pose == "strike"
	var winding := side and pose == "windup"
	match s["weapon"]:
		"mace":
			# A flanged mace in the hand and a tower shield on the other arm.
			var dir := Vector2(0.2, -1.0).normalized()
			if striking:
				dir = Vector2(1.0, 0.25).normalized()
			elif winding:
				dir = Vector2(-0.5, -0.85).normalized()
			elif not side and not back:
				dir = Vector2(0.1, 1.0).normalized()
			var head := hand + dir * 14.0
			p.fill(Painter.capsule(hand - dir * 2.0, head, 2.4, 2.4), Color8(74, 54, 26), z)
			p.ellipse(head.x, head.y, 4.5, 4.5, iron, z + 0.05)
			for a in 4:
				var v := Vector2.from_angle(a * PI * 0.5 + 0.4) * 5.0
				p.dot(head.x + v.x, head.y + v.y, iron.lightened(0.2))
			var sh: Color = s.get("shield", Color8(125, 94, 45))
			var c := off if off != Vector2.ZERO else hip + Vector2(-12.0, -8.0)
			var sw := 6.0 if side else 9.0
			if side:
				c = Vector2(neck.x + 9.0, shoulder_y + 14.0)
			var rect := PackedVector2Array([Vector2(c.x - sw, c.y - 16.0), Vector2(c.x + sw, c.y - 16.0),
				Vector2(c.x + sw, c.y + 12.0), Vector2(c.x, c.y + 17.0), Vector2(c.x - sw, c.y + 12.0)])
			p.fill(rect, sh, -0.2 if back else 1.1)
			if not back:
				p.line(Vector2(c.x, c.y - 14.0), Vector2(c.x, c.y + 14.0), trim)
				p.line(Vector2(c.x - sw + 2.0, c.y - 4.0), Vector2(c.x + sw - 2.0, c.y - 4.0), trim)
		"drone":
			# Ys's cutting drone hovers over the near shoulder, its lens lit.
			var d := neck + Vector2(14.0, -16.0)
			if striking:
				d = hand + Vector2(16.0, -6.0)
			p.fill(PackedVector2Array([d + Vector2(-6, -2), d + Vector2(0, -5), d + Vector2(6, -2), d + Vector2(4, 3), d + Vector2(-4, 3)]), iron, 1.2)
			p.ellipse(d.x, d.y, 1.8, 1.8, s["eyes"], 1.3, 0.0, 1.5)
			p.line(d + Vector2(-8, -4), d + Vector2(-3, -4), dark)
			p.line(d + Vector2(3, -4), d + Vector2(8, -4), dark)
			if striking:
				p.line(d + Vector2(2, 0), d + Vector2(24, 2), s["eyes"], 2.0)
		"harp":
			# A small lyre-harp held against the chest.
			var c := hand + Vector2(-3.0, -8.0)
			if side:
				c = neck + Vector2(7.0, 12.0)
			var wood: Color = s.get("staff", Color8(176, 138, 69))
			p.fill(Painter.capsule(c + Vector2(-5, 8), c + Vector2(-6, -8), 2.6, 2.2), wood, z)
			p.fill(Painter.capsule(c + Vector2(-6, -8), c + Vector2(5, -5), 2.4, 2.0), wood, z)
			p.fill(Painter.capsule(c + Vector2(5, -5), c + Vector2(4, 8), 2.2, 2.6), wood, z)
			p.fill(Painter.capsule(c + Vector2(-5, 8), c + Vector2(4, 8), 2.4, 2.4), wood.darkened(0.15), z)
			for k in 3:
				p.line(c + Vector2(-3 + k * 3, -6 + k), c + Vector2(-3 + k * 3, 7), Color8(232, 220, 192))
		"railgun":
			# A long two-handed rail with a cyan coil.
			var dir := Vector2(1.0, 0.0) if side else Vector2(0.35, -0.9).normalized()
			if winding:
				dir = Vector2(0.9, -0.4).normalized()
			if not side and not back:
				dir = Vector2(-0.6, -0.8).normalized()
			var a := hand - dir * 8.0
			var b := hand + dir * 26.0
			p.fill(Painter.capsule(a, b, 6.0, 4.0), Color8(199, 176, 142).darkened(0.25), z)
			p.fill(Painter.capsule(a + dir * 6.0, b - dir * 4.0, 2.0, 1.6), dark, z + 0.05)
			var coil := hand + dir * 10.0
			p.ellipse(coil.x, coil.y, 3.0, 3.0, trim, z + 0.1, 0.5, 1.2)
			if striking:
				p.line(b, b + dir * 30.0, Color8(184, 241, 245), 2.0)
		"knives", "sickles":
			# Two short blades, one in each hand; sickles curve.
			var steel := Color8(199, 176, 142).lightened(0.2)
			for i in 2:
				var h := hand if i == 0 else off
				if h == Vector2.ZERO:
					continue
				var dir := Vector2(0.3, 1.0).normalized()
				if side:
					dir = Vector2(1.0, -0.2).normalized() if (striking and i == 0) else Vector2(0.6, -0.6).normalized()
				var tip := h + dir * (9.0 if s["weapon"] == "knives" else 8.0)
				p.line(h, h + dir * 2.0, Color8(59, 46, 37))
				if s["weapon"] == "knives":
					p.fill(Painter.capsule(h + dir * 2.0, tip, 2.4, 1.0), steel, z if i == 0 else z - 0.4)
				else:
					var perp := Vector2(-dir.y, dir.x)
					p.fill(Painter.capsule(h + dir * 2.0, tip, 2.2, 2.0), steel, z if i == 0 else z - 0.4)
					p.fill(Painter.capsule(tip, tip + perp * 5.0 - dir * 2.0, 2.0, 1.2), steel, z if i == 0 else z - 0.4)
		"orb":
			# Hesper's gravity lens: a dark sphere ringed in cyan, held up.
			var c := hand + Vector2(2.0, -6.0)
			if pose == "strike" or pose == "windup":
				c = hand + Vector2(8.0, -4.0)
			p.ellipse(c.x, c.y, 4.5, 4.5, Color8(18, 48, 63), z + 0.1, 0.6)
			p.fill(PackedVector2Array([c + Vector2(-8, -1), c + Vector2(8, -3), c + Vector2(8, -1), c + Vector2(-8, 1)]), trim, z + 0.2, 0.3, 1.2)
		"chains":
			# Broken chains trailing from both wrists to the ground.
			for h: Vector2 in [hand, off]:
				if h == Vector2.ZERO:
					continue
				var end := Vector2(h.x + (6.0 if h == hand else -6.0), hip.y + 30.0)
				for i in 6:
					var q := h.lerp(end, (i + 0.5) / 6.0) + Vector2(0, sin(i * 1.3) * 1.5)
					if i % 2 == 0:
						p.ellipse(q.x, q.y, 1.8, 2.6, iron, z)
					else:
						p.ellipse(q.x, q.y, 2.6, 1.6, iron.darkened(0.15), z)
				p.fill(Painter.capsule(h + Vector2(-3, -1), h + Vector2(3, -1), 3.0, 3.0), iron.darkened(0.2), z + 0.1)
		"spear":
			# A long lance, point up when walking and level when it strikes.
			var dir := Vector2(0.08, -1.0).normalized()
			if striking:
				dir = Vector2(1.0, 0.02).normalized()
			elif winding:
				dir = Vector2(0.75, -0.65).normalized()
			var shaft: Color = s.get("staff", Color8(90, 82, 74))
			var a := hand - dir * 16.0
			var b := hand + dir * 28.0
			p.fill(Painter.capsule(a, b, 2.4, 2.2), shaft, z)
			var perp := Vector2(-dir.y, dir.x)
			p.fill(PackedVector2Array([b - perp * 2.6, b + dir * 9.0, b + perp * 2.6]), Color8(199, 176, 142).lightened(0.15), z + 0.05)
			p.line(b - perp * 3.0 - dir, b + perp * 3.0 - dir, trim)
		"sceptre":
			# A short rod of office topped with a gold boss.
			var rod: Color = s.get("staff", trim)
			var dir := Vector2(0.15, -1.0).normalized()
			if striking:
				dir = Vector2(1.0, -0.3).normalized()
			var top := hand + dir * 18.0
			p.fill(Painter.capsule(hand + Vector2(0, 6), top, 2.2, 2.0), rod, z)
			p.ellipse(top.x, top.y, 3.6, 3.6, trim, z + 0.05, 0.8, 0.5)
		"lantern":
			# A caged lamp on a short chain with an ember flame.
			var c := hand + Vector2(0.0, 8.0)
			p.line(hand, c - Vector2(0, 4), dark)
			p.fill(PackedVector2Array([c + Vector2(-4, -4), c + Vector2(4, -4), c + Vector2(4, 4), c + Vector2(-4, 4)]), Color8(74, 54, 26), z)
			p.ellipse(c.x, c.y, 2.2, 2.6, Color8(255, 210, 122), z + 0.1, 0.4, 2.0)
			p.line(c + Vector2(-4, 0), c + Vector2(4, 0), dark)


# --- town folk ----------------------------------------------------------------------------

const NPCS := {
	"npc_elder": {"skin": Color8(210, 170, 140), "hair": Color8(205, 200, 190), "hair_long": true,
		"coat": Color8(60, 56, 70), "coat_len": 34, "under": Color8(60, 56, 70), "trim": Color8(200, 190, 160),
		"legs": Color8(50, 46, 56), "boots": Color8(40, 30, 26), "mantle": Color8(200, 196, 182),
		"belt": Color8(90, 70, 40), "weapon": "crook", "staff": Color8(96, 70, 44), "eyes": Color8(50, 50, 60)},
	"npc_innkeeper": {"skin": Color8(220, 170, 130), "hair": Color8(70, 44, 30), "hair_long": false,
		"coat": Color8(110, 92, 70), "coat_len": 18, "under": Color8(200, 190, 168), "trim": Color8(210, 200, 180),
		"legs": Color8(60, 48, 40), "boots": Color8(50, 34, 24), "mantle": Color(),
		"belt": Color8(70, 46, 30), "weapon": "none", "eyes": Color8(50, 40, 30)},
	"npc_merchant": {"skin": Color8(196, 150, 112), "hair": Color8(30, 24, 28), "hair_long": true,
		"coat": Color8(100, 40, 90), "coat_len": 34, "under": Color8(100, 40, 90), "trim": Color8(214, 176, 82),
		"legs": Color8(70, 30, 64), "boots": Color8(50, 30, 30), "mantle": Color8(120, 50, 110),
		"belt": Color8(180, 140, 60), "weapon": "none", "eyes": Color8(40, 30, 30)},
	"npc_child": {"skin": Color8(230, 186, 150), "hair": Color8(190, 140, 70), "hair_long": false,
		"coat": Color8(120, 100, 70), "coat_len": 14, "under": Color8(120, 100, 70), "trim": Color8(180, 160, 120),
		"legs": Color8(90, 70, 50), "boots": Color8(70, 50, 34), "mantle": Color(),
		"belt": Color8(70, 50, 30), "weapon": "none", "eyes": Color8(60, 80, 100)},
	"npc_deserter": {"skin": Color8(200, 160, 128), "hair": Color8(60, 60, 64), "hair_long": false,
		"coat": Color8(70, 74, 66), "coat_len": 12, "under": Color8(120, 110, 90), "trim": Color8(180, 140, 50),
		"legs": Color8(50, 52, 48), "boots": Color8(30, 28, 28), "mantle": Color(),
		"belt": Color8(40, 36, 30), "weapon": "none", "eyes": Color8(40, 40, 40)},
	"npc_hannah": {"skin": Color8(214, 168, 130), "hair": Color8(120, 70, 40), "hair_long": true,
		"coat": Color8(110, 96, 74), "coat_len": 34, "under": Color8(110, 96, 74), "trim": Color8(200, 180, 140),
		"legs": Color8(80, 66, 50), "boots": Color8(60, 40, 28), "mantle": Color8(170, 40, 34),
		"belt": Color8(80, 56, 30), "weapon": "none", "eyes": Color8(60, 70, 50)},
	"npc_kneeler": {"skin": Color8(210, 166, 130), "hair": Color8(100, 70, 40), "hair_long": false,
		"coat": Color8(170, 160, 130), "coat_len": 30, "under": Color8(170, 160, 130), "trim": Color8(230, 220, 190),
		"legs": Color8(110, 100, 80), "boots": Color8(70, 50, 34), "mantle": Color(),
		"belt": Color8(90, 70, 40), "weapon": "none", "eyes": Color8(40, 40, 40)},
}


## Townsfolk: four front-facing idle frames (a slow breath and a step).
static func _npc_sheet(id: String) -> Dictionary:
	var s: Dictionary = NPCS.get(id, NPCS["npc_innkeeper"])
	var p := Painter.new(CELL_W * 4, CELL_H)
	for f in 4:
		var pose := "cast" if id == "npc_kneeler" else "idle"
		_humanoid(p, f * CELL_W, 0, s, "front", 1 if f % 2 == 1 else 0, pose)
	if id == "npc_child":
		pass
	return _finish(p, 4, 1, Vector2i(CELL_W, CELL_H), PIXEL_SIZE * (0.8 if id == "npc_child" else 1.0))


# --- the Porter ------------------------------------------------------------------------------

const GALL_W := 128
const GALL_H := 160

## Taddeus Gall in his crane harness. Frames: 0-1 idle, 2 windup, 3 strike,
## 4 hurt, 5 hauling on the rig (channel), 6-7 spare.
static func _gall_sheet() -> Dictionary:
	var p := Painter.new(GALL_W * 4, GALL_H * 2)
	var poses := ["idle", "idle2", "windup", "strike", "hurt", "haul", "idle", "idle2"]
	for i in 8:
		_gall(p, (i % 4) * GALL_W, (i / 4) * GALL_H, poses[i])
	return _finish(p, 4, 2, Vector2i(GALL_W, GALL_H), 0.03)


static func _gall(p: Painter, ox: int, oy: int, pose: String) -> void:
	var fx := ox + GALL_W * 0.5
	var fy := oy + GALL_H - 6.0
	var bob := -2.0 if pose == "idle2" else 0.0
	var lean := {"windup": -5.0, "strike": 7.0, "hurt": -8.0}.get(pose, 0.0) as float
	var coat := Color8(58, 54, 56)
	var leather := Color8(84, 56, 34)
	var brass := Color8(176, 140, 70)
	var iron := Color8(70, 70, 74)
	var skin := Color8(190, 150, 120)
	var hip := Vector2(fx + lean * 0.2, fy - 52.0 + bob)
	var sh_y := fy - 96.0 + bob
	var neck := Vector2(fx + lean, fy - 102.0 + bob)
	# The crane rig on his back: two pistons and a jib over the right shoulder.
	for k: int in [-1, 1]:
		p.fill(Painter.capsule(Vector2(fx + k * 18.0 + lean * 0.5, fy - 40.0 + bob), Vector2(fx + k * 16.0 + lean, sh_y - 28.0), 6.0, 5.0), iron, -0.5)
		p.fill(Painter.capsule(Vector2(fx + k * 18.0 + lean * 0.5, fy - 70.0 + bob), Vector2(fx + k * 16.0 + lean, sh_y - 18.0), 4.0, 4.0), brass, -0.4)
	var jib_end := Vector2(fx + 44.0 + lean * 1.5, sh_y - 38.0)
	if pose == "haul":
		jib_end = Vector2(fx + 30.0, sh_y - 52.0)
	p.fill(Painter.capsule(Vector2(fx + 10.0 + lean, sh_y - 26.0), jib_end, 7.0, 5.0), brass.darkened(0.1), -0.3)
	p.line(jib_end, jib_end + Vector2(0, 30), iron.darkened(0.3))
	# Legs: heavy boots, plated shins.
	for k: int in [-1, 1]:
		var hp := hip + Vector2(k * 10.0, 0)
		var step := 0.0
		if pose == "strike":
			step = 8.0 * k
		var knee := Vector2(hp.x + k * 3.0 + step * 0.5, fy - 26.0)
		var ankle := Vector2(hp.x + k * 2.0 + step, fy - 6.0)
		p.limb(hp, knee, 18.0, 15.0, coat.darkened(0.15), 0.0)
		p.limb(knee, ankle, 15.0, 13.0, iron, 0.1)
		p.fill(Painter.ellipse_pts(ankle.x + k * 2.0, ankle.y + 1.0, 10.0, 6.0, 12), Color8(36, 32, 34), 0.2)
	# Greatcoat.
	# A-line greatcoat: broad shoulders, a cinched waist, a heavy skirt that
	# flares to a ragged hem, split at the front over the plated legs.
	var sway := lean * 0.6
	var coat_poly := PackedVector2Array([
		Vector2(neck.x - 29.0, sh_y + 2.0), Vector2(neck.x + 29.0, sh_y + 2.0),
		Vector2(hip.x + 21.0, hip.y - 4.0), Vector2(hip.x + 25.0, hip.y + 10.0),
		Vector2(hip.x + 36.0 + sway, fy - 16.0), Vector2(hip.x + 28.0 + sway, fy - 20.0),
		Vector2(hip.x + 22.0 + sway, fy - 14.0), Vector2(hip.x + 14.0 + sway, fy - 19.0),
		Vector2(hip.x + 6.0, hip.y + 14.0), Vector2(hip.x - 6.0, hip.y + 14.0),
		Vector2(hip.x - 14.0 + sway, fy - 19.0), Vector2(hip.x - 22.0 + sway, fy - 14.0),
		Vector2(hip.x - 28.0 + sway, fy - 20.0), Vector2(hip.x - 36.0 + sway, fy - 16.0),
		Vector2(hip.x - 25.0, hip.y + 10.0), Vector2(hip.x - 21.0, hip.y - 4.0),
	])
	p.fill(coat_poly, coat, 0.1)
	# Lapels and a high collar.
	p.fill(PackedVector2Array([Vector2(neck.x - 14, sh_y - 4), Vector2(neck.x - 4, sh_y + 2), Vector2(neck.x - 10, sh_y + 30), Vector2(neck.x - 18, sh_y + 6)]), coat.lightened(0.12), 0.25)
	p.fill(PackedVector2Array([Vector2(neck.x + 14, sh_y - 4), Vector2(neck.x + 4, sh_y + 2), Vector2(neck.x + 10, sh_y + 30), Vector2(neck.x + 18, sh_y + 6)]), coat.lightened(0.12), 0.25)
	# Harness straps and the brass chest plate with the Concord star.
	p.fill(PackedVector2Array([Vector2(neck.x - 22, sh_y + 2), Vector2(neck.x - 16, sh_y + 2), Vector2(hip.x + 18, hip.y - 2), Vector2(hip.x + 12, hip.y - 2)]), leather, 0.3)
	p.fill(PackedVector2Array([Vector2(neck.x + 16, sh_y + 2), Vector2(neck.x + 22, sh_y + 2), Vector2(hip.x - 12, hip.y - 2), Vector2(hip.x - 18, hip.y - 2)]), leather, 0.3)
	p.ellipse(neck.x, sh_y + 22.0, 11.0, 12.0, brass, 0.45)
	for a in 4:
		var ang := TAU * a / 4.0 + PI / 4.0
		p.line(Vector2(neck.x, sh_y + 22.0), Vector2(neck.x + cos(ang) * 7.0, sh_y + 22.0 + sin(ang) * 7.0), Color8(255, 230, 150), 0.6)
	p.fill(PackedVector2Array([Vector2(hip.x - 26, hip.y - 4), Vector2(hip.x + 26, hip.y - 4), Vector2(hip.x + 26, hip.y + 2), Vector2(hip.x - 26, hip.y + 2)]), leather.darkened(0.2), 0.3)
	# Pauldrons.
	for k: int in [-1, 1]:
		p.ellipse(neck.x + k * 27.0, sh_y + 4.0, 13.0, 9.0, iron.lightened(0.1), 0.5)
		p.ellipse(neck.x + k * 27.0, sh_y + 8.0, 12.0, 5.0, brass.darkened(0.2), 0.55)
	# Head: a bald scarred skull with a rebreather mask and glowing lenses.
	var hc := Vector2(neck.x + lean * 0.3, sh_y - 13.0)
	p.ellipse(hc.x, hc.y, 13.0, 14.0, skin.darkened(0.1), 0.6)
	p.fill(PackedVector2Array([Vector2(hc.x - 12, hc.y + 1), Vector2(hc.x + 12, hc.y + 1), Vector2(hc.x + 9, hc.y + 13), Vector2(hc.x - 9, hc.y + 13)]), iron.darkened(0.2), 0.8)
	p.ellipse(hc.x, hc.y + 9.0, 5.0, 4.0, iron, 0.9)
	for k: int in [-1, 1]:
		p.ellipse(hc.x + k * 5.5, hc.y - 2.0, 3.4, 3.0, Color8(255, 180, 70), 0.9, 0.3, 2.2)
	p.line(Vector2(hc.x - 8, hc.y - 10), Vector2(hc.x - 2, hc.y - 6), skin.darkened(0.4))
	# Arms. The right holds the great hook on its chain; the left a lantern fist.
	var arm_sets := {
		"idle": [0.25, -0.2, -0.25, 0.2], "idle2": [0.28, -0.25, -0.28, 0.25],
		"windup": [PI - 0.4, -0.6, -0.6, 0.3], "strike": [PI * 0.5 + 0.1, 0.2, -0.3, -0.4],
		"hurt": [-0.8, -0.5, 0.6, 0.4], "haul": [PI - 0.15, 0.1, -(PI - 0.15), -0.1],
	}
	var a: Array = arm_sets.get(pose, arm_sets["idle"])
	var r_sh := Vector2(neck.x + 30.0, sh_y + 8.0)
	var l_sh := Vector2(neck.x - 30.0, sh_y + 8.0)
	var r_el := _arm_pt(r_sh, a[0], 26.0)
	var r_wr := _arm_pt(r_el, a[0] + a[1], 24.0)
	var l_el := _arm_pt(l_sh, a[2], 26.0)
	var l_wr := _arm_pt(l_el, a[2] + a[3], 24.0)
	p.limb(l_sh, l_el, 16.0, 13.0, coat.lightened(0.05), 0.5)
	p.limb(l_el, l_wr, 13.0, 12.0, iron, 0.55)
	p.ellipse(l_wr.x, l_wr.y + 2.0, 7.0, 7.0, leather, 0.6)
	p.limb(r_sh, r_el, 16.0, 13.0, coat.lightened(0.05), 0.5)
	p.limb(r_el, r_wr, 13.0, 12.0, iron, 0.55)
	p.ellipse(r_wr.x, r_wr.y + 2.0, 7.0, 7.0, leather, 0.6)
	# The hook.
	var hook_dir := (r_wr - r_el).normalized()
	var hook_base := r_wr + hook_dir * 6.0
	var hook_tip := hook_base + hook_dir * 22.0
	p.fill(Painter.capsule(hook_base, hook_tip, 5.0, 4.0), iron.lightened(0.2), 0.8)
	var perp := Vector2(-hook_dir.y, hook_dir.x)
	var curl := [hook_tip, hook_tip + hook_dir * 6.0 + perp * 5.0, hook_tip + perp * 12.0, hook_tip - hook_dir * 6.0 + perp * 12.0]
	for i in curl.size() - 1:
		p.fill(Painter.capsule(curl[i], curl[i + 1], 4.5, 4.0), iron.lightened(0.25), 0.85)
	p.dot(curl[3].x, curl[3].y, Color8(250, 240, 220))


# --- field and battle enemies ------------------------------------------------------------

## Concord rig drone: a riveted sphere with a red eye on two rotor arms.
static func _drone_sheet() -> Dictionary:
	var cw := 64
	var ch := 56
	var p := Painter.new(cw * 2, ch)
	for f in 2:
		var cx := f * cw + cw * 0.5
		var cy := 30.0
		var body := Color8(120, 116, 110)
		var dark := Color8(48, 46, 46)
		for k: int in [-1, 1]:
			p.fill(Painter.capsule(Vector2(cx + k * 6.0, cy - 6.0), Vector2(cx + k * 22.0, cy - 14.0), 4.0, 3.0), dark, -0.2)
			var blade := 14.0 if f == 0 else 5.0
			p.fill(PackedVector2Array([Vector2(cx + k * 22.0 - blade, cy - 17.0), Vector2(cx + k * 22.0 + blade, cy - 17.0), Vector2(cx + k * 22.0 + blade, cy - 15.5), Vector2(cx + k * 22.0 - blade, cy - 15.5)]), Color8(200, 196, 186), 0.0, 0.0)
			p.ellipse(cx + k * 22.0, cy - 15.0, 2.5, 2.0, dark, 0.1)
		p.ellipse(cx, cy, 13.0, 12.0, body, 0.3)
		p.fill(PackedVector2Array([Vector2(cx - 13, cy + 2), Vector2(cx + 13, cy + 2), Vector2(cx + 10, cy + 10), Vector2(cx - 10, cy + 10)]), body.darkened(0.3), 0.4)
		for s in 4:
			var hx := cx - 9.0 + s * 5.0
			p.fill(PackedVector2Array([Vector2(hx, cy + 6), Vector2(hx + 2.5, cy + 6), Vector2(hx + 4.5, cy + 9), Vector2(hx + 2, cy + 9)]), Color8(220, 180, 60), 0.5, 0.0)
		p.ellipse(cx, cy - 2.0, 6.5, 5.5, Color8(24, 20, 22), 0.5)
		p.ellipse(cx, cy - 2.0, 3.5, 3.2, Color8(255, 70, 46), 0.7, 0.4, 2.5)
		p.dot(cx - 1.0, cy - 4.0, Color8(255, 230, 210), 2.5)
		# Underslung emitter.
		p.fill(Painter.capsule(Vector2(cx, cy + 10.0), Vector2(cx, cy + 18.0), 4.0, 3.0), dark, 0.3)
	return _finish(p, 2, 1, Vector2i(cw, ch), 0.03)


## Unclean spirit: a tattered shade of smoke and rags with ember eyes.
static func _spirit_sheet() -> Dictionary:
	var cw := 64
	var ch := 80
	var p := Painter.new(cw * 2, ch)
	for f in 2:
		var cx := f * cw + cw * 0.5
		var smoke := Color8(70, 48, 92)
		var core := Color8(34, 22, 46)
		var sway := 3.0 if f == 0 else -3.0
		# Tattered tail streaming down and away.
		for t in 5:
			var tx := cx - 10.0 + t * 5.0
			var tail := 16.0 + float((t * 7 + f * 3) % 9)
			p.fill(PackedVector2Array([Vector2(tx - 3, 50), Vector2(tx + 3, 50), Vector2(tx + sway * 0.6 + 1, 50 + tail), Vector2(tx + sway * 0.6 - 1, 50 + tail - 2)]), smoke.darkened(0.15 * (t % 2)), -0.2, 0.6)
		var robe := PackedVector2Array([
			Vector2(cx - 8, 18), Vector2(cx + 8, 18), Vector2(cx + 17, 40), Vector2(cx + 14 + sway, 56),
			Vector2(cx - 14 + sway, 56), Vector2(cx - 17, 40),
		])
		p.fill(robe, core, 0.0)
		# Hood.
		p.ellipse(cx, 17.0, 11.0, 12.0, smoke, 0.4)
		p.ellipse(cx, 19.0, 7.5, 8.5, Color8(10, 6, 14), 0.5, 0.0)
		for k: int in [-1, 1]:
			p.ellipse(cx + k * 3.0, 18.0, 1.6, 1.3, Color8(255, 150, 70), 0.8, 0.0, 3.0)
			# Long arms ending in claws.
			var sh := Vector2(cx + k * 10.0, 26.0)
			var hand := Vector2(cx + k * (20.0 + sway * 0.5), 44.0 + (2.0 if f == 1 else 0.0))
			p.fill(Painter.capsule(sh, hand, 5.0, 3.5), smoke.darkened(0.1), 0.3)
			for c in 3:
				p.line(hand, hand + Vector2(k * (2.0 + c), 5.0 + c), Color8(200, 190, 210))
		# A faint inner ember where a heart would be.
		p.ellipse(cx, 34.0, 3.0, 4.0, Color8(160, 60, 110), 0.2, 0.0, 1.2)
	return _finish(p, 2, 1, Vector2i(cw, ch), 0.028)


## Jackal [S: jackals haunt ruined places, Isa 13:22; the beast itself is
## [G]]: a lean dun dog, two frames (stand, lunge), drawn facing right.
static func _jackal_sheet() -> Dictionary:
	var cw := 80
	var ch := 56
	var p := Painter.new(cw * 2, ch)
	for f in 2:
		var ox := f * cw
		var stretch := 6.0 if f == 1 else 0.0
		var fur := Color8(168, 128, 80)
		var dark := Color8(96, 70, 44)
		var by := 30.0
		# Tail.
		p.fill(Painter.capsule(Vector2(ox + 16, by - 2), Vector2(ox + 6, by + 8 - stretch), 4.0, 2.5), dark, -0.2)
		# Far legs.
		for k in 2:
			var lx := ox + 22.0 + k * 26.0 + (stretch if k == 1 else -stretch * 0.5)
			p.limb(Vector2(lx, by + 4), Vector2(lx - 2.0 + stretch * 0.5, ch - 6.0), 4.0, 3.0, dark, -0.1)
		# Body.
		p.fill(Painter.capsule(Vector2(ox + 20, by), Vector2(ox + 50 + stretch, by - 3), 9.0, 10.0), fur, 0.2)
		p.fill(Painter.capsule(Vector2(ox + 24, by + 4), Vector2(ox + 46 + stretch, by + 3), 4.0, 4.0), Color8(214, 190, 150), 0.25)
		# Near legs.
		for k in 2:
			var lx := ox + 25.0 + k * 24.0 + (stretch if k == 1 else -stretch)
			p.limb(Vector2(lx, by + 4), Vector2(lx + 1.0, ch - 5.0), 4.5, 3.5, fur.darkened(0.08), 0.4)
		# Head, snout, ears, eye.
		var hx := ox + 58.0 + stretch
		var hy := by - 9.0 + (2.0 if f == 1 else 0.0)
		p.fill(Painter.capsule(Vector2(ox + 50 + stretch, by - 3), Vector2(hx, hy), 7.0, 6.0), fur, 0.4)
		p.fill(Painter.capsule(Vector2(hx, hy), Vector2(hx + 10.0, hy + 3.0), 6.0, 3.0), fur, 0.5)
		p.fill(PackedVector2Array([Vector2(hx - 4, hy - 4), Vector2(hx - 1, hy - 14), Vector2(hx + 2, hy - 4)]), dark, 0.45)
		p.dot(hx + 2.0, hy - 1.0, Color8(255, 190, 80), 1.5)
		p.dot(hx + 10.0, hy + 2.0, Color8(30, 24, 20))
		if f == 1:
			p.line(Vector2(hx + 4, hy + 5), Vector2(hx + 9, hy + 5), Color8(240, 236, 220))
	return _finish(p, 2, 1, Vector2i(cw, ch), 0.026)


## A ewe (Luke 15:4-6) [S]: a woolly sheep, two grazing frames.
static func _ewe_sheet() -> Dictionary:
	var cw := 64
	var ch := 48
	var p := Painter.new(cw * 2, ch)
	for f in 2:
		var ox := f * cw
		var wool := Color8(232, 226, 210)
		var face := Color8(70, 56, 48)
		for k in 2:
			p.limb(Vector2(ox + 22 + k * 18, 30), Vector2(ox + 22 + k * 18, 44), 3.5, 3.0, face, -0.1)
		for b in 6:
			p.ellipse(ox + 20.0 + b * 4.5, 24.0 + float((b * 5) % 3), 8.0, 8.0, wool.darkened(0.04 * (b % 2)), 0.3)
		for k in 2:
			p.limb(Vector2(ox + 26 + k * 16, 30), Vector2(ox + 27 + k * 16, 45), 3.5, 3.0, face.darkened(0.1), 0.5)
		var hy := 22.0 + (6.0 if f == 1 else 0.0)
		p.ellipse(ox + 48.0, hy, 5.5, 6.5, face, 0.6)
		p.ellipse(ox + 45.0, hy - 5.0, 3.0, 2.0, face.darkened(0.2), 0.55)
		p.dot(ox + 50.0, hy - 1.0, Color8(240, 230, 200))
	return _finish(p, 2, 1, Vector2i(cw, ch), 0.026)


## Locust of the pit [S: Rev 9:3-10, "like horses prepared for battle",
## crowned, with faces like men's and hair like women's]: two wing frames.
static func _locust_sheet() -> Dictionary:
	var cw := 64
	var ch := 48
	var p := Painter.new(cw * 2, ch)
	for f in 2:
		var cx := f * cw + 30.0
		var cy := 26.0
		var shell := Color8(120, 104, 52)
		var dark := Color8(60, 50, 30)
		var wing := Color8(200, 190, 150)
		var wy := -10.0 if f == 0 else 2.0
		p.fill(PackedVector2Array([Vector2(cx - 4, cy - 4), Vector2(cx - 22, cy - 6 + wy), Vector2(cx - 18, cy + 2 + wy * 0.5), Vector2(cx - 2, cy + 2)]), wing, -0.3, 0.6)
		# Abdomen with a scorpion's tail (Rev 9:10).
		p.fill(Painter.capsule(Vector2(cx - 14, cy + 2), Vector2(cx + 2, cy), 4.0, 7.0), shell.darkened(0.1), 0.1)
		p.fill(Painter.capsule(Vector2(cx - 14, cy + 2), Vector2(cx - 22, cy - 6), 2.5, 2.0), dark, 0.15)
		p.line(Vector2(cx - 22, cy - 6), Vector2(cx - 19, cy - 9), Color8(220, 60, 40))
		# Breastplate of iron (Rev 9:9).
		p.ellipse(cx + 6.0, cy - 1.0, 8.0, 7.0, Color8(110, 112, 118), 0.3)
		# Head with a golden crown and long hair (Rev 9:7-8).
		p.fill(Painter.capsule(Vector2(cx + 14, cy - 2), Vector2(cx + 8, cy + 10), 3.5, 2.0), Color8(80, 50, 30), 0.2)
		p.ellipse(cx + 15.0, cy - 4.0, 5.5, 5.5, Color8(190, 150, 110), 0.5)
		p.fill(PackedVector2Array([Vector2(cx + 10, cy - 9), Vector2(cx + 12, cy - 14), Vector2(cx + 15, cy - 10), Vector2(cx + 18, cy - 14), Vector2(cx + 20, cy - 9)]), Color8(230, 190, 60), 0.6, 0.0, 1.0)
		p.dot(cx + 17.0, cy - 4.0, Color8(255, 80, 50), 2.0)
		for k in 3:
			var lx := cx - 2.0 + k * 6.0
			p.line(Vector2(lx, cy + 4), Vector2(lx - 3.0, cy + 12), dark)
		p.fill(PackedVector2Array([Vector2(cx - 2, cy - 4), Vector2(cx - 20, cy - 10 + wy), Vector2(cx - 14, cy + wy * 0.5), Vector2(cx, cy)]), wing.lightened(0.1), 0.7, 0.5)
	return _finish(p, 2, 1, Vector2i(cw, ch), 0.026)


# --- seraph veil: the projected "angel of light" around a disguised king --------

static func _veil_sheet() -> Dictionary:
	var w := 160
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# The only clean, bright white in the game (style guide): soft layered
	# light, six wings (Isaiah 6:2), feathers picked out in pure white.
	var pale := Color(1.0, 1.0, 1.0, 0.85)
	for side: int in [-1, 1]:
		for layer in 3:
			var a := 0.12 + layer * 0.1
			var k := 1.0 - layer * 0.22
			var c := Color(1.0, 0.98, 0.92, a)
			_blend_ellipse(img, 80 + side * 34, 30, 34 * k, 12 * k, c)
			_blend_ellipse(img, 80 + side * 46, 62, 40 * k, 14 * k, c)
			_blend_ellipse(img, 80 + side * 30, 96, 30 * k, 11 * k, c)
		for f in 7:
			var fx := 80 + side * (14 + f * 9)
			_img_line(img, Vector2(80 + side * 8, 62), Vector2(fx, 50 + (f % 2) * 6), pale)
			_img_line(img, Vector2(80 + side * 8, 34), Vector2(80 + side * (12 + f * 8), 24 + (f % 2) * 4), pale)
	for layer in 3:
		_blend_ellipse(img, 80, 64, 18 - layer * 5, 40 - layer * 10, Color(1.0, 1.0, 0.95, 0.12 + layer * 0.1))
	_blend_ellipse(img, 80, 22, 14, 4, pale)
	var flat := Image.create(w, h, false, Image.FORMAT_RGBA8)
	flat.fill(Color(0.5, 0.5, 1.0, 1.0))
	return {
		"albedo": ImageTexture.create_from_image(img),
		"normal": ImageTexture.create_from_image(flat),
		"hframes": 1, "vframes": 1, "cell": Vector2i(w, h), "pixel_size": 0.05, "image": img,
	}


static func _blend_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry), int(cy + ry) + 1):
		for x in range(int(cx - rx), int(cx + rx) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


static func _img_line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for s in steps + 1:
		var q := a.lerp(b, float(s) / float(steps))
		var x := int(q.x)
		var y := int(q.y)
		if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
			img.set_pixel(x, y, img.get_pixel(x, y).blend(c))
