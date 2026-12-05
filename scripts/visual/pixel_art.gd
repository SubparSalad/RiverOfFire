extends RefCounted
## Procedural placeholder pixel art.
##
## Every sprite in the slice is drawn here at runtime, with a matching normal
## map built from the sprite's silhouette, so the lit 2.5D look works before any
## real art exists. When final (AI-assisted or hand-made) sheets arrive, give
## SpriteRig a dictionary with the same keys ("albedo", "normal", "hframes",
## "vframes", "cell") built from imported textures, and nothing else changes.
##
## Character sheet layout (4 x 4 cells):
##   row 0: walk facing camera   (frames 0-3)
##   row 1: walk facing away     (frames 4-7)
##   row 2: walk sideways, right (frames 8-11; left is the same row flipped)
##   row 3: windup 12, strike 13, hurt 14, cast 15

const CELL_W := 64
const CELL_H := 64
## Characters are drawn on a 32 x 48 grid and centred in the 64 x 64 frame
## (style guide: 48 px tall characters on 64 x 64 frames).
const DRAW_OX := 16
const DRAW_OY := 17

## Style guide master palette: eight ramps of five steps, dark to light.
## Every sprite is snapped to it after drawing.
const PALETTE_HEX := [
	"0E0D0F", "1F1C1F", "37322F", "5A524A", "8A7F72",
	"3B2E25", "6B5543", "9C8468", "C7B08E", "E8DCC0",
	"1E0708", "3E0E10", "6B1A17", "9A2A20", "C4492F",
	"3A1404", "7A2C06", "C2560D", "EE8A25", "FFD27A",
	"20170C", "4A361A", "7D5E2D", "B08A45", "DDBE7A",
	"1D1C06", "45420E", "7C7419", "B9AE2D", "EAE278",
	"08141C", "12303F", "1F5D70", "3FA3B5", "B8F1F5",
	"2A2410", "5E5226", "A8954F", "E6D9A0", "FFFBEA",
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
		"skin": Color8(236, 196, 160), "hair": Color8(52, 40, 46),
		"outfit": Color8(46, 72, 128), "outfit_dark": Color8(30, 44, 84),
		"accent": Color8(232, 228, 214), "trim": Color8(214, 170, 72),
		"boots": Color8(36, 30, 36), "weapon": "blade",
		"weapon_color": Color8(130, 240, 255), "long_hair": false, "scarf": false,
	},
	"ilka": {
		"skin": Color8(222, 170, 128), "hair": Color8(150, 74, 40),
		"outfit": Color8(146, 118, 82), "outfit_dark": Color8(98, 76, 52),
		"accent": Color8(196, 52, 48), "trim": Color8(232, 214, 170),
		"boots": Color8(70, 48, 34), "weapon": "staff",
		"weapon_color": Color8(122, 86, 50), "long_hair": true, "scarf": true,
	},
}

const OUTLINE := Color8(18, 10, 14)

static var _cache := {}


## Returns a sprite sheet dictionary for a named sprite, building it once.
static func sheet(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var result: Dictionary
	match id:
		"rhys", "ilka":
			result = _character_sheet(CHARACTERS[id])
		"gall":
			result = _gall_sheet()
		"drone":
			result = _drone_sheet()
		"spirit":
			result = _spirit_sheet()
		"veil":
			result = _veil_sheet()
		_:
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
## (perceptual-ish weighting), keeping its alpha.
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


static func _finish(img: Image, cols: int, rows: int, cell: Vector2i, outline := true, palette_lock := true) -> Dictionary:
	if outline:
		_outline(img, OUTLINE)
	if palette_lock:
		quantize(img)
	return {
		"albedo": ImageTexture.create_from_image(img),
		"normal": ImageTexture.create_from_image(normal_map(img)),
		"hframes": cols,
		"vframes": rows,
		"cell": cell,
		"image": img,
	}


# --- drawing primitives -----------------------------------------------------

static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	for yy in range(maxi(y, 0), mini(y + h, ih)):
		for xx in range(maxi(x, 0), mini(x + w, iw)):
			img.set_pixel(xx, yy, c)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _line(img: Image, a: Vector2i, b: Vector2i, c: Color, thick := 1) -> void:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx + dy
	var p := a
	while true:
		_rect(img, p.x, p.y, thick, thick, c)
		if p == b:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy


static func _ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var nx := (x + 0.5 - cx) / rx
			var ny := (y + 0.5 - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				_px(img, x, y, c)


## Adds a one-pixel dark outline around every opaque shape.
static func _outline(img: Image, c: Color) -> void:
	var src: Image = img.duplicate()
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.5:
				continue
			var touch := false
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixel(q.x, q.y).a > 0.5:
					touch = true
					break
			if touch:
				img.set_pixel(x, y, c)


## Builds a tangent-space normal map (OpenGL convention, green up) from the
## sprite's silhouette: pixels are domed by their distance to the nearest
## transparent pixel, plus a little luminance detail. Edges therefore face
## outward, which is what gives sprites their rim light in the 3D scene.
static func normal_map(img: Image, strength := 2.2) -> Image:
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
		for y in h:
			for x in w:
				var i := y * w + x
				if dist[i] <= 0.0:
					continue
				var m := 0.0
				if x > 0 and y > 0 and x < w - 1 and y < h - 1:
					m = minf(minf(dist[i - 1], dist[i + 1]), minf(dist[i - w], dist[i + w]))
				next[i] = minf(dist[i], m + 1.0)
		dist = next
	var height := PackedFloat32Array()
	height.resize(w * h)
	for y in h:
		for x in w:
			var i := y * w + x
			var d := minf(dist[i], float(DEPTH)) / float(DEPTH)
			var c := img.get_pixel(x, y)
			height[i] = sin(d * PI * 0.5) + (c.get_luminance() - 0.5) * 0.25 * d
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var flat := Color(0.5, 0.5, 1.0, 1.0)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a <= 0.5:
				out.set_pixel(x, y, flat)
				continue
			var hl := height[y * w + maxi(x - 1, 0)]
			var hr := height[y * w + mini(x + 1, w - 1)]
			var hu := height[maxi(y - 1, 0) * w + x]
			var hd := height[mini(y + 1, h - 1) * w + x]
			var n := Vector3(-(hr - hl) * strength, (hd - hu) * strength, 1.0).normalized()
			out.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	return out


# --- characters ---------------------------------------------------------------

static func _character_sheet(s: Dictionary) -> Dictionary:
	var img := Image.create(CELL_W * 4, CELL_H * 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var steps := [0, 1, 0, -1]
	var dx := DRAW_OX
	var dy := DRAW_OY
	for col in 4:
		var step: int = steps[col]
		_humanoid(img, col * CELL_W + dx, dy, s, "front", step, "")
		_humanoid(img, col * CELL_W + dx, CELL_H + dy, s, "back", step, "")
		_humanoid(img, col * CELL_W + dx, CELL_H * 2 + dy, s, "side", step, "")
	_humanoid(img, dx, CELL_H * 3 + dy, s, "side", 0, "windup")
	_humanoid(img, CELL_W + dx, CELL_H * 3 + dy, s, "side", 1, "strike")
	_humanoid(img, CELL_W * 2 + dx, CELL_H * 3 + dy, s, "side", 0, "hurt")
	_humanoid(img, CELL_W * 3 + dx, CELL_H * 3 + dy, s, "front", 0, "cast")
	return _finish(img, 4, 4, Vector2i(CELL_W, CELL_H))


static func _humanoid(img: Image, ox: int, oy: int, s: Dictionary, facing: String, step: int, pose: String) -> void:
	var skin: Color = s["skin"]
	var hair: Color = s["hair"]
	var outfit: Color = s["outfit"]
	var dark: Color = s["outfit_dark"]
	var accent: Color = s["accent"]
	var trim: Color = s["trim"]
	var boots: Color = s["boots"]
	var long_hair: bool = s["long_hair"]
	var eye := Color8(24, 18, 26)
	var lean := -1 if pose == "hurt" else 0
	var by := oy + (1 if step != 0 else 0)
	ox += lean
	var foot_y := oy + 43

	# Weapon behind the body when facing away.
	if facing == "back" and pose == "":
		_weapon(img, ox, by, oy, s, "idle_back")

	# Legs and boots.
	if facing == "side":
		var fwd := step * 2
		_rect(img, ox + 15 - fwd, by + 29, 3, foot_y - by - 29, dark.darkened(0.25))
		_rect(img, ox + 14 + fwd, by + 29, 3, foot_y - by - 29, dark)
		_rect(img, ox + 15 - fwd, foot_y, 4, 3, boots.darkened(0.2))
		_rect(img, ox + 14 + fwd, foot_y, 5, 3, boots)
	else:
		var lift_l := 1 if step == 1 else 0
		var lift_r := 1 if step == -1 else 0
		_rect(img, ox + 12, by + 29, 3, foot_y - by - 29 - lift_l, dark)
		_rect(img, ox + 17, by + 29, 3, foot_y - by - 29 - lift_r, dark.darkened(0.15))
		_rect(img, ox + 12, foot_y - lift_l, 3, 3, boots)
		_rect(img, ox + 17, foot_y - lift_r, 3, 3, boots)

	# Long hair falls behind the torso.
	if long_hair and facing != "back":
		var hx := ox + 11 if facing == "front" else ox + 12
		_rect(img, hx, by + 8, 10 if facing == "front" else 4, 12, hair.darkened(0.15))

	# Torso.
	if facing == "side":
		_rect(img, ox + 13, by + 15, 7, 15, outfit)
		_rect(img, ox + 13, by + 15, 2, 15, dark)
		_rect(img, ox + 13, by + 26, 7, 2, boots)
	else:
		_rect(img, ox + 11, by + 15, 10, 15, outfit)
		_rect(img, ox + 19, by + 15, 2, 15, dark)
		_rect(img, ox + 11, by + 26, 10, 2, boots)
		if facing == "front":
			_rect(img, ox + 15, by + 16, 2, 10, trim)

	# Arms.
	var swing := step
	match pose:
		"cast":
			_rect(img, ox + 9, by + 7, 2, 10, outfit)
			_rect(img, ox + 21, by + 7, 2, 10, outfit)
			_rect(img, ox + 9, by + 5, 2, 2, skin)
			_rect(img, ox + 21, by + 5, 2, 2, skin)
			for p: Vector2i in [Vector2i(7, 2), Vector2i(24, 3), Vector2i(16, 0), Vector2i(5, 6), Vector2i(26, 7)]:
				_px(img, ox + p.x, by + p.y, Color8(255, 236, 160))
		"windup":
			_line(img, Vector2i(ox + 15, by + 17), Vector2i(ox + 11, by + 11), outfit, 2)
			_rect(img, ox + 10, by + 10, 2, 2, skin)
		"strike":
			_line(img, Vector2i(ox + 17, by + 17), Vector2i(ox + 22, by + 20), outfit, 2)
			_rect(img, ox + 22, by + 20, 2, 2, skin)
		_:
			if facing == "side":
				_rect(img, ox + 15 + swing, by + 16, 3, 10, dark)
				_rect(img, ox + 15 + swing, by + 26, 3, 2, skin)
			else:
				_rect(img, ox + 9, by + 16 + swing, 2, 10, dark)
				_rect(img, ox + 21, by + 16 - swing, 2, 10, dark)
				_rect(img, ox + 9, by + 26 + swing, 2, 2, skin)
				_rect(img, ox + 21, by + 26 - swing, 2, 2, skin)

	# Neck accent: collar or scarf.
	if facing == "side":
		_rect(img, ox + 13, by + 14, 7, 2, accent)
		if s["scarf"]:
			_rect(img, ox + 11, by + 15, 2, 5 + absi(step), accent)
	else:
		_rect(img, ox + 11, by + 14, 10, 2, accent)
		if s["scarf"] and facing == "back":
			_rect(img, ox + 17, by + 16, 2, 6, accent)

	# Head.
	match facing:
		"front":
			_rect(img, ox + 12, by + 5, 8, 9, skin)
			_rect(img, ox + 11, by + 3, 10, 4, hair)
			_rect(img, ox + 11, by + 6, 1, 5, hair)
			_rect(img, ox + 20, by + 6, 1, 5, hair)
			if pose == "hurt":
				_rect(img, ox + 14, by + 10, 2, 1, eye)
				_rect(img, ox + 17, by + 10, 2, 1, eye)
			else:
				_rect(img, ox + 14, by + 9, 1, 2, eye)
				_rect(img, ox + 17, by + 9, 1, 2, eye)
		"back":
			_rect(img, ox + 12, by + 5, 8, 9, skin)
			_rect(img, ox + 11, by + 3, 10, 10 + (8 if long_hair else 0), hair)
		_:
			_rect(img, ox + 13, by + 5, 7, 9, skin)
			_rect(img, ox + 12, by + 3, 8, 4, hair)
			_rect(img, ox + 12, by + 6, 3, 6 + (8 if long_hair else 0), hair)
			if pose == "hurt":
				_rect(img, ox + 17, by + 10, 2, 1, eye)
			else:
				_rect(img, ox + 18, by + 9, 1, 2, eye)

	# Weapon in front.
	if facing == "front":
		_weapon(img, ox, by, oy, s, "cast" if pose == "cast" else "idle_front")
	elif facing == "side":
		_weapon(img, ox, by, oy, s, pose if pose != "" and pose != "hurt" else "idle_side")


static func _weapon(img: Image, ox: int, by: int, oy: int, s: Dictionary, mode: String) -> void:
	var wc: Color = s["weapon_color"]
	var hilt := Color8(60, 52, 60)
	if s["weapon"] == "blade":
		match mode:
			"idle_front":
				_rect(img, ox + 23, by + 25, 1, 3, hilt)
				_rect(img, ox + 23, by + 12, 1, 13, wc)
			"idle_back":
				_line(img, Vector2i(ox + 9, by + 28), Vector2i(ox + 22, by + 10), wc)
			"idle_side":
				_rect(img, ox + 17, by + 25, 2, 2, hilt)
				_line(img, Vector2i(ox + 19, by + 25), Vector2i(ox + 27, by + 19), wc)
			"windup":
				_line(img, Vector2i(ox + 11, by + 11), Vector2i(ox + 4, by + 2), wc, 2)
			"strike":
				_rect(img, ox + 23, by + 20, 2, 2, hilt)
				_rect(img, ox + 25, by + 20, 7, 2, wc)
				_rect(img, ox + 25, by + 18, 6, 1, wc.lerp(Color.WHITE, 0.5))
			"cast":
				_rect(img, ox + 23, by + 12, 1, 13, wc)
	else:
		var crook := wc.lightened(0.15)
		match mode:
			"idle_front", "cast":
				_rect(img, ox + 23, by + 3, 1, oy + 45 - by - 3, wc)
				_rect(img, ox + 23, by + 1, 3, 2, crook)
				_rect(img, ox + 25, by + 1, 1, 4, crook)
			"idle_back":
				_rect(img, ox + 8, by + 3, 1, oy + 45 - by - 3, wc)
			"idle_side":
				_rect(img, ox + 19, by + 3, 1, oy + 45 - by - 3, wc)
				_rect(img, ox + 19, by + 1, 3, 2, crook)
				_rect(img, ox + 21, by + 1, 1, 4, crook)
			"windup":
				_line(img, Vector2i(ox + 18, by + 30), Vector2i(ox + 6, by + 2), wc)
			"strike":
				_line(img, Vector2i(ox + 10, by + 22), Vector2i(ox + 31, by + 18), wc)
				_rect(img, ox + 29, by + 15, 2, 3, crook)


# --- Taddeus Gall, the Porter ---------------------------------------------------
# A heavy warden strapped into a crane exoskeleton. 64 x 96 cells, 4 x 2 sheet:
# 0 idle, 1 step, 2 windup, 3 swing, 4 hurt, 5 channel (forcing the gates).

const GALL_W := 64
const GALL_H := 96

static func _gall_sheet() -> Dictionary:
	var img := Image.create(GALL_W * 4, GALL_H * 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var poses := ["idle", "step", "windup", "swing", "hurt", "channel", "idle", "idle"]
	for i in poses.size():
		_gall(img, (i % 4) * GALL_W, (i / 4) * GALL_H, poses[i])
	return _finish(img, 4, 2, Vector2i(GALL_W, GALL_H))


static func _gall(img: Image, ox: int, oy: int, pose: String) -> void:
	var coat := Color8(86, 78, 70)
	var coat_dark := Color8(56, 50, 46)
	var steel := Color8(150, 128, 60)
	var steel_dark := Color8(96, 80, 40)
	var hazard := Color8(30, 26, 24)
	var skin := Color8(204, 150, 120)
	var beard := Color8(160, 150, 140)
	var glow := Color8(255, 120, 60)
	var by := oy + (2 if pose == "step" else 0) + (3 if pose == "hurt" else 0)
	var foot := oy + 92
	# Exoskeleton legs.
	_rect(img, ox + 18, by + 58, 9, foot - by - 58, steel_dark)
	_rect(img, ox + 37, by + 58, 9, foot - by - 58, steel_dark)
	_rect(img, ox + 16, foot - 4, 13, 4, hazard)
	_rect(img, ox + 35, foot - 4, 13, 4, hazard)
	for k in 3:
		_rect(img, ox + 18, by + 62 + k * 8, 9, 2, steel)
		_rect(img, ox + 37, by + 62 + k * 8, 9, 2, steel)
	# Body and coat.
	_rect(img, ox + 16, by + 30, 32, 30, coat)
	_rect(img, ox + 16, by + 30, 6, 30, coat_dark)
	_rect(img, ox + 30, by + 32, 3, 26, coat_dark)
	_rect(img, ox + 16, by + 52, 32, 3, hazard)
	# Shoulder rig with hazard stripes.
	_rect(img, ox + 10, by + 24, 44, 8, steel)
	for k in 6:
		_rect(img, ox + 12 + k * 7, by + 24, 3, 8, hazard)
	_rect(img, ox + 29, by + 12, 6, 12, steel_dark)
	_px(img, ox + 31, by + 13, glow)
	_px(img, ox + 32, by + 13, glow)
	# Head: goggles, beard.
	_rect(img, ox + 25, by + 13, 14, 12, skin)
	_rect(img, ox + 24, by + 11, 16, 3, coat_dark)
	_rect(img, ox + 25, by + 16, 14, 3, hazard)
	_rect(img, ox + 27, by + 16, 3, 2, glow)
	_rect(img, ox + 34, by + 16, 3, 2, glow)
	_rect(img, ox + 25, by + 21, 14, 6, beard)
	# Left arm.
	_rect(img, ox + 8, by + 32, 7, 18, coat_dark)
	_rect(img, ox + 8, by + 50, 7, 5, skin)
	# Crane arm and hook on the right, posed.
	var shoulder := Vector2i(ox + 52, by + 30)
	var tip: Vector2i
	match pose:
		"windup":
			tip = Vector2i(ox + 60, by + 2)
		"swing":
			tip = Vector2i(ox + 63, by + 52)
		"channel":
			tip = Vector2i(ox + 62, by + 18)
			_line(img, Vector2i(ox + 8, by + 34), Vector2i(ox + 1, by + 18), coat_dark, 4)
		_:
			tip = Vector2i(ox + 58, by + 50)
	_line(img, shoulder, tip, steel, 4)
	_line(img, shoulder + Vector2i(1, 1), tip + Vector2i(1, 1), steel_dark, 1)
	_rect(img, tip.x - 3, tip.y, 5, 3, hazard)
	_rect(img, tip.x - 3, tip.y + 3, 2, 5, hazard)
	_rect(img, tip.x - 1, tip.y + 7, 4, 2, hazard)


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
			_ellipse(img, 80 + side * 34, 30, 34 * k, 12 * k, c)
			_ellipse(img, 80 + side * 46, 62, 40 * k, 14 * k, c)
			_ellipse(img, 80 + side * 30, 96, 30 * k, 11 * k, c)
		for f in 7:
			var fx := 80 + side * (14 + f * 9)
			_line(img, Vector2i(80 + side * 8, 62), Vector2i(fx, 50 + (f % 2) * 6), pale)
			_line(img, Vector2i(80 + side * 8, 34), Vector2i(80 + side * (12 + f * 8), 24 + (f % 2) * 4), pale)
	for layer in 3:
		_ellipse(img, 80, 64, 18 - layer * 5, 40 - layer * 10, Color(1.0, 1.0, 0.95, 0.12 + layer * 0.1))
	_ellipse(img, 80, 22, 14, 4, pale)
	return _finish(img, 1, 1, Vector2i(w, h), false, false)


# --- field and battle enemies -------------------------------------------------

static func _drone_sheet() -> Dictionary:
	var c := Vector2i(24, 24)
	var img := Image.create(c.x * 2, c.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in 2:
		var ox := f * c.x
		var body := Color8(110, 108, 104)
		_rect(img, ox + 5, 9, 14, 9, body)
		_rect(img, ox + 5, 15, 14, 3, body.darkened(0.35))
		_rect(img, ox + 7, 11, 10, 3, Color8(30, 26, 28))
		_rect(img, ox + 10, 11, 4, 3, Color8(255, 60, 40))
		_rect(img, ox + 11, 5, 2, 4, body.darkened(0.2))
		var blade_w := 18 if f == 0 else 8
		_rect(img, ox + 12 - blade_w / 2, 4, blade_w, 1, Color8(200, 196, 180))
		_rect(img, ox + 7, 18, 2, 3, body.darkened(0.3))
		_rect(img, ox + 15, 18, 2, 3, body.darkened(0.3))
		_rect(img, ox + 5, 9, 2, 2, Color8(222, 180, 50))
	return _finish(img, 2, 1, c)


static func _spirit_sheet() -> Dictionary:
	var c := Vector2i(24, 32)
	var img := Image.create(c.x * 2, c.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in 2:
		var ox := f * c.x
		var smoke := Color8(70, 44, 92)
		var core := Color8(40, 24, 56)
		_ellipse(img, ox + 12, 11, 7, 8, smoke)
		_ellipse(img, ox + 12, 18, 6, 8, core)
		for t in 4:
			var tx := ox + 7 + t * 3 + (f if t % 2 == 0 else -f)
			_rect(img, tx, 22, 2, 5 + (t + f) % 3, smoke)
		_rect(img, ox + 9, 10, 2, 2, Color8(220, 230, 200))
		_rect(img, ox + 14, 10, 2, 2, Color8(220, 230, 200))
		_rect(img, ox + 10, 15, 5, 1, Color8(20, 10, 24))
	return _finish(img, 2, 1, c)
