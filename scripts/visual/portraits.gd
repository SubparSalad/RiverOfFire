extends RefCounted
## Painted bust portraits for dialogue, menus and the battle HUD [G].
##
## Each portrait is painted at 128x160 from the same colours as the
## character's sprite (PixelArt.CHARACTERS / NPCS), with soft light from the
## upper left, then snapped to the master palette like every sprite sheet.
## A real painted portrait can replace one by returning its texture from
## portrait() under the same id.

const PixelArt := preload("res://scripts/visual/pixel_art.gd")

const W := 128
const H := 160
## Where the face sits in the portrait, for HUD crops.
const FACE_RECT := Rect2(30, 34, 68, 68)

## Who speaks with which face. Speakers not listed get no portrait.
const SPEAKERS := {
	"Rhys": "rhys", "Rhys Kade": "rhys",
	"Ilka": "ilka", "Ilka Venn": "ilka",
	"Tamsin": "tamsin", "Tamsin Reed": "tamsin",
	"Pell": "pell", "Pell Ashgrove": "pell",
	"Elder Miriam": "npc_elder", "Hosea": "npc_innkeeper", "Lydia": "npc_merchant",
	"Bram": "npc_child", "Joss": "npc_deserter", "Hannah": "npc_hannah", "Ezra": "npc_kneeler",
	"Widow Ada": "npc_ada", "Taddeus Gall": "gall",
	# The wider cast (PixelArt.CAST) [G].
	"Amos": "amos", "Amos Orrick": "amos", "Ys": "ys", "Calder": "calder", "Calder Rook": "calder",
	"Juno": "juno", "Juno Okafor": "juno", "Sable": "sable", "Sable Whit": "sable",
	"Veyla": "veyla", "Veyla Mourne": "veyla", "Hesper": "hesper", "Hesper Lyle": "hesper",
	"Grael": "grael", "Doran": "doran", "Doran Vask": "doran", "Tobin": "tobin",
	"Ilsabet": "ilsabet", "Ilsabet Kade": "ilsabet", "Morrow": "morrow", "Aurelian Morrow": "morrow",
	"Halvard": "halvard", "Oren Halvard": "halvard", "Corve": "corve", "Aelis Corve": "corve",
	"Vend": "vend", "Cassius Vend": "vend", "Valloux": "valloux", "Seren Valloux": "valloux",
	"Holt": "holt", "Damaris Holt": "holt", "Corr": "corr", "Ignatius Corr": "corr",
	"Rusk": "rusk", "Lucan Rusk": "rusk", "Marr": "marr", "Ysolde Marr": "marr",
	"Crane": "crane", "Halloran Crane": "crane", "Gall": "gall",
	# The Prelude, the openings and Act I (PixelArt.ACT1_FOLK) [G].
	"Dace": "dace", "Sallow": "sallow", "Captain Sallow": "sallow", "Ferro": "ferro", "Lt. Ferro": "ferro",
	"Teo": "teo", "Suri": "suri", "First Witness": "witness_1", "Second Witness": "witness_2",
	"Farmer Joel": "joel", "Hanna": "hanna", "Widow Hanna": "hanna", "Maren": "maren", "Ari": "ari",
	"Nahum": "nahum", "Old Zebedee": "zebedee", "Zebedee": "zebedee",
	"Marine Sergeant": "sergeant", "Rig Overseer": "overseer",
}

## Extra features per face: age (child / adult / old), hood, goggles,
## stubble, scar, collar (high Concord collar), shawl.
const LOOKS := {
	"rhys": {"age": "adult", "collar": true},
	"ilka": {"age": "young", "shawl": true},
	"tamsin": {"age": "adult", "hood": true, "scar": true},
	"pell": {"age": "child", "goggles": true},
	"npc_elder": {"age": "old", "shawl": true},
	"npc_innkeeper": {"age": "adult", "stubble": true, "broad": true},
	"npc_merchant": {"age": "adult", "shawl": true},
	"npc_child": {"age": "child"},
	"npc_deserter": {"age": "adult", "stubble": true, "collar": true},
	"npc_hannah": {"age": "adult", "shawl": true},
	"npc_kneeler": {"age": "adult"},
	"npc_ada": {"age": "old", "shawl": true},
	"gall": {"age": "old", "stubble": true, "scar": true, "collar": true, "broad": true},
	# The wider cast. More features: beard, crown (the kings' circlet), horns
	# (a lamb's, Rev 13:11 [S]), visor (Ys's plated head), glyph (the Mark).
	"amos": {"age": "old", "beard": true, "broad": true},
	"ys": {"age": "adult", "visor": true, "broad": true},
	"calder": {"age": "adult", "beard": true, "shawl": true},
	"juno": {"age": "adult", "collar": true, "broad": true},
	"sable": {"age": "young", "stubble": true, "collar": true},
	"veyla": {"age": "young", "hood": true},
	"hesper": {"age": "old", "collar": true, "goggles": true},
	"grael": {"age": "adult", "beard": true, "scar": true, "broad": true},
	"doran": {"age": "adult", "collar": true, "scar": true},
	"tobin": {"age": "child"},
	"ilsabet": {"age": "adult", "horns": true, "collar": true},
	"morrow": {"age": "adult", "crown": true, "collar": true},
	"halvard": {"age": "old", "beard": true, "crown": true, "collar": true, "broad": true},
	"corve": {"age": "adult", "crown": true, "glyph": true, "collar": true},
	"vend": {"age": "adult", "crown": true, "glyph": true, "collar": true},
	"valloux": {"age": "adult", "crown": true, "hood": true},
	"holt": {"age": "old", "beard": true, "crown": true, "shawl": true, "broad": true},
	"corr": {"age": "adult", "beard": true, "crown": true, "goggles": true, "broad": true},
	"rusk": {"age": "adult", "crown": true, "glyph": true, "scar": true, "collar": true, "broad": true},
	"marr": {"age": "adult", "crown": true, "shawl": true},
	"crane": {"age": "old", "crown": true, "glyph": true, "collar": true},
	"dace": {"age": "young", "collar": true},
	"sallow": {"age": "old", "collar": true, "shawl": true},
	"ferro": {"age": "adult", "collar": true},
	"teo": {"age": "adult", "goggles": true, "stubble": true},
	"suri": {"age": "young", "collar": true},
	"witness_1": {"age": "old", "beard": true},
	"witness_2": {"age": "adult", "beard": true, "hood": true},
	"joel": {"age": "adult", "stubble": true, "broad": true},
	"hanna": {"age": "old", "shawl": true},
	"maren": {"age": "child"},
	"ari": {"age": "child"},
	"nahum": {"age": "old", "beard": true},
	"zebedee": {"age": "old", "beard": true, "shawl": true, "broad": true},
	"sergeant": {"age": "adult", "collar": true, "stubble": true, "broad": true},
	"overseer": {"age": "adult", "collar": true, "glyph": true, "goggles": true, "broad": true},
}

## Colours for faces that have no sprite of their own.
const EXTRA := {
	"npc_ada": {"skin": Color8(206, 164, 132), "hair": Color8(170, 164, 156), "hair_long": true,
		"coat": Color8(84, 76, 70), "under": Color8(150, 140, 120), "trim": Color8(170, 150, 120),
		"mantle": Color8(110, 100, 90), "eyes": Color8(60, 60, 50)},
	"gall": {"skin": Color8(196, 156, 128), "hair": Color8(150, 150, 150), "hair_long": false,
		"coat": Color8(40, 40, 48), "under": Color8(90, 90, 96), "trim": Color8(214, 176, 82),
		"mantle": Color(), "eyes": Color8(90, 100, 110)},
}

## Party members, whose portraits wear the act's palette swap like their
## sprites (style guide, "Characters wear the journey").
const PARTY := ["rhys", "ilka", "tamsin", "pell"]

static var _cache := {}


## The portrait for a speaker's display name, or null.
static func for_speaker(speaker: String) -> Texture2D:
	if not SPEAKERS.has(speaker):
		return null
	return portrait(SPEAKERS[speaker])


static func has_portrait(id: String) -> bool:
	return LOOKS.has(id)


## A square crop of the face, for small HUD slots. act as in portrait().
static func face(id: String, act: int = -1) -> Texture2D:
	var a := _act_for(id, act)
	var key := "face:%s@%d" % [id, a]
	if _cache.has(key):
		return _cache[key]
	var at := AtlasTexture.new()
	at.atlas = portrait(id, a)
	at.region = FACE_RECT
	_cache[key] = at
	return at


## The bust for an id. Party members wear an act's palette swap: pass act
## (0 base, 1 to 4) or leave it at -1 for the party's current look
## (GameState.party_look()). Everyone else always has their base colours.
static func portrait(id: String, act: int = -1) -> Texture2D:
	var a := _act_for(id, act)
	var key := "%s@%d" % [id, a]
	if _cache.has(key):
		return _cache[key]
	var img := _base_image(id)
	if a != 0:
		img = img.duplicate() as Image
		var cmap := PixelArt.act_color_map(a)
		for y in H:
			for x in W:
				var c := img.get_pixel(x, y)
				if c.a <= 0.01:
					continue
				var k := c.to_rgba32() | 0xFF
				if cmap.has(k):
					var q: Color = cmap[k]
					img.set_pixel(x, y, Color(q.r, q.g, q.b, c.a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Which act's colours a portrait wears: 0 for anyone outside the party.
## Reads GameState through the tree (not by name) so this script stays free
## of a load cycle with game_state.gd, which preloads it.
static func _act_for(id: String, act: int) -> int:
	if not PARTY.has(id):
		return 0
	if act >= 0:
		return act
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 0
	var gs := tree.root.get_node_or_null("GameState")
	if gs and gs.has_method("party_look"):
		return int(gs.call("party_look"))
	return 0


static func _base_image(id: String) -> Image:
	var key := "img:" + id
	if _cache.has(key):
		return _cache[key]
	var c: Dictionary = _colours(id)
	var look: Dictionary = LOOKS.get(id, {"age": "adult"})
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_paint(img, c, look)
	_outline(img)
	PixelArt.quantize(img)
	if PixelArt.CAST.has(id):
		# Rule 3: the cast keeps off the Life and Sky ramps, like their sprites.
		PixelArt.exile_living_image(img, bool(PixelArt.CAST[id].get("surface", false)))
	_cache[key] = img
	return img


static func _colours(id: String) -> Dictionary:
	if PixelArt.CHARACTERS.has(id):
		return PixelArt.CHARACTERS[id]
	if PixelArt.CAST.has(id):
		return PixelArt.CAST[id]
	if PixelArt.NPCS.has(id):
		return PixelArt.NPCS[id]
	return EXTRA.get(id, PixelArt.NPCS["npc_innkeeper"])


# --- painting --------------------------------------------------------------------

static func _paint(img: Image, c: Dictionary, look: Dictionary) -> void:
	var age: String = look.get("age", "adult")
	var child := age == "child"
	var old := age == "old"
	var skin: Color = c["skin"]
	var hair: Color = c["hair"]
	var coat: Color = c["coat"]
	var mantle: Color = c.get("mantle", Color())
	var has_mantle: bool = mantle.a > 0.0 and (mantle.r + mantle.g + mantle.b) > 0.01
	# Head geometry: children have rounder, lower, larger-eyed faces.
	var hx := 64.0
	var hy := 80.0 if child else 76.0
	var hrx := 25.0 if child else 24.0
	var hry := 28.0 if child else 31.0
	var shoulder_w := 62.0 if look.get("broad", false) else (46.0 if child else 56.0)

	# Hood or long hair falls behind the head and shoulders.
	if look.get("hood", false) and has_mantle:
		_shade_ellipse(img, hx, hy - 2, hrx + 13, hry + 16, mantle, 0.35)
	if c.get("hair_long", false):
		var hl_end := 138.0
		for y in range(int(hy - 10), int(hl_end)):
			var t := (y - (hy - 10)) / (hl_end - (hy - 10))
			var half := hrx + 6.0 - t * 6.0
			for x in range(int(hx - half), int(hx + half) + 1):
				_put(img, x, y, _lit(hair, x, y, hx, hy, 0.55) * (0.92 + 0.08 * sin(x * 0.9)))

	# Shoulders and coat.
	for y in range(118, H):
		var t := float(y - 118) / float(H - 118)
		var half := shoulder_w * (0.55 + 0.45 * sqrt(t))
		for x in range(int(hx - half), int(hx + half) + 1):
			_put(img, x, y, _lit(coat, x, y, hx, 150.0, 0.5))
	# The open collar shows the shirt beneath.
	var under: Color = c.get("under", coat)
	for y in range(118, 150):
		var half := (150 - y) * 0.45 if not look.get("collar", false) else (150 - y) * 0.3
		for x in range(int(hx - half), int(hx + half) + 1):
			_put(img, x, y, _lit(under, x, y, hx, 130.0, 0.4))
	var trim: Color = c.get("trim", coat.lightened(0.3))
	if look.get("collar", false):
		# A high Concord collar with trim.
		for k: int in [-1, 1]:
			_line(img, Vector2(hx + k * 10, 114), Vector2(hx + k * 22, 132), coat.darkened(0.2), 4)
			_line(img, Vector2(hx + k * 6, 120), Vector2(hx, 150), trim, 2)
	else:
		for k: int in [-1, 1]:
			_line(img, Vector2(hx + k * 14, 118), Vector2(hx, 150), trim.darkened(0.15), 2)

	# Neck.
	for y in range(int(hy + hry - 8), 128):
		for x in range(int(hx - 10), int(hx + 11)):
			_put(img, x, y, skin.darkened(0.22 + 0.1 * float(y - (hy + hry - 8)) / 20.0))

	# A shawl or mantle across the shoulders.
	if look.get("shawl", false) and has_mantle:
		for y in range(120, 146):
			var t := float(y - 120) / 26.0
			var half := shoulder_w * (0.62 + 0.4 * t)
			for x in range(int(hx - half), int(hx + half) + 1):
				var dx := absf(x - hx)
				if dx > 10.0 + t * 8.0 or y > 138:
					var fold := 0.9 + 0.1 * sin((x + y * 0.5) * 0.45)
					_put(img, x, y, _lit(mantle, x, y, hx, 120.0, 0.45) * fold)

	# The face: an egg, narrower at the chin.
	for y in range(int(hy - hry), int(hy + hry) + 1):
		var v := (y - hy) / hry
		var taper := 1.0 - (0.32 if not child else 0.2) * maxf(v, 0.0) * maxf(v, 0.0) * 1.6
		var half := hrx * sqrt(maxf(0.0, 1.0 - v * v)) * taper
		if v > 0.0:
			half = maxf(half, 0.0)
		for x in range(int(hx - half), int(hx + half) + 1):
			var col := _lit(skin, x, y, hx - 6, hy - 10, 0.35)
			# Soft shadow under the cheekbone on the far side.
			if x > hx + half * 0.5:
				col = col.darkened(0.08)
			_put(img, x, y, col)
	# Ears.
	for k: int in [-1, 1]:
		_shade_ellipse(img, hx + k * (hrx + 1), hy + 4, 4, 7, skin.darkened(0.12), 0.2)

	if look.get("visor", false):
		_paint_visor(img, c, hx, hy, hrx, hry)
		return
	# Eyes, brows, nose, mouth.
	var ey := hy + (4.0 if child else 2.0)
	var ex := 10.0 if child else 10.5
	var eye_r := 3.6 if child else 3.0
	var iris: Color = c.get("eyes", Color8(60, 50, 40))
	for k: int in [-1, 1]:
		var cx := hx + k * ex
		_shade_ellipse(img, cx, ey, eye_r + 2.4, eye_r * 0.95, Color(0.95, 0.93, 0.9), 0.05)
		_shade_ellipse(img, cx + 0.5, ey + 0.3, eye_r, eye_r, iris, 0.25)
		_shade_ellipse(img, cx + 0.5, ey + 0.3, eye_r * 0.45, eye_r * 0.45, Color(0.06, 0.05, 0.06), 0.0)
		_put(img, int(cx - 1), int(ey - 1), Color(1, 1, 1))
		_line(img, Vector2(cx - eye_r - 2.6, ey - eye_r + 0.4), Vector2(cx + eye_r + 2.6, ey - eye_r + 0.4), Color(0.12, 0.08, 0.08), 1)
		var brow := hair.darkened(0.3) if not old else hair.darkened(0.15)
		_line(img, Vector2(cx - 5.5, ey - 7.5 + (1.0 if k == 1 else 0.0)), Vector2(cx + 5, ey - 8), brow, 2)
	_line(img, Vector2(hx + 1, ey + 2), Vector2(hx + 2.5, ey + 12), skin.darkened(0.2), 1)
	_put(img, int(hx), int(ey + 13), skin.darkened(0.28))
	_put(img, int(hx + 3), int(ey + 13), skin.darkened(0.28))
	var my := ey + (18.0 if child else 20.0)
	_line(img, Vector2(hx - 5, my), Vector2(hx + 5, my), skin.darkened(0.42).lerp(Color(0.55, 0.2, 0.2), 0.3), 1)
	_line(img, Vector2(hx - 3, my + 2), Vector2(hx + 3, my + 2), skin.darkened(0.12), 1)
	# Cheeks.
	_shade_ellipse(img, hx - 13, ey + 9, 4, 2.5, skin.lerp(Color(0.85, 0.4, 0.4), 0.25), 0.0, 0.5)
	_shade_ellipse(img, hx + 13, ey + 9, 4, 2.5, skin.lerp(Color(0.85, 0.4, 0.4), 0.25), 0.0, 0.4)
	if old:
		for k: int in [-1, 1]:
			_line(img, Vector2(hx + k * 16, ey + 1), Vector2(hx + k * 19, ey + 3), skin.darkened(0.2), 1)
			_line(img, Vector2(hx + k * 7, my - 4), Vector2(hx + k * 9, my + 2), skin.darkened(0.18), 1)
		_line(img, Vector2(hx - 7, ey - 13), Vector2(hx + 7, ey - 13), skin.darkened(0.12), 1)
	if look.get("stubble", false):
		for y in range(int(my - 4), int(hy + hry - 1)):
			for x in range(int(hx - hrx * 0.8), int(hx + hrx * 0.8)):
				if (x * 7 + y * 13) % 3 == 0 and _alpha(img, x, y) > 0.5:
					_put(img, x, y, _pixel_at(img, x, y).darkened(0.14))
	if look.get("scar", false):
		_line(img, Vector2(hx + 12, ey - 9), Vector2(hx + 16, ey + 7), skin.lerp(Color(0.8, 0.5, 0.5), 0.5), 1)

	# Hair over the top of the head, with a fringe.
	var top := hy - hry - 5
	for y in range(int(top), int(hy - 6)):
		var v := (y - (hy - 8)) / (hry + 3)
		var half := (hrx + 4) * sqrt(maxf(0.0, 1.0 - v * v))
		for x in range(int(hx - half), int(hx + half) + 1):
			# The fringe: hair reaches lower in locks across the brow.
			var lock := 4.0 + 5.0 * absf(sin(x * 0.42)) if y > hy - hry + 6 else 99.0
			var brow_line := hy - hry + 10 + lock
			if y > brow_line and absf(x - hx) < hrx - 3:
				continue
			_put(img, x, y, _lit(hair, x, y, hx - 10, top, 0.5) * (0.92 + 0.1 * sin(x * 1.3 + y * 0.2)))
	# Side locks framing the face.
	for k: int in [-1, 1]:
		for y in range(int(hy - hry + 6), int(hy + (12 if c.get("hair_long", false) else -2))):
			for w in 5:
				var x := int(hx + k * (hrx - 1 + w * 0.8))
				_put(img, x, y, _lit(hair, x, y, hx - 10, top, 0.5))
	# A highlight sheen on the hair.
	for x in range(int(hx - 14), int(hx - 2)):
		_put(img, x, int(top + 7 + (x - hx + 14) * 0.15), hair.lightened(0.28))

	if look.get("hood", false) and has_mantle:
		# The hood's rim over the hair.
		for y in range(int(top - 6), int(hy + 14)):
			var v := (y - hy) / (hry + 14)
			var half := (hrx + 11) * sqrt(maxf(0.0, 1.0 - v * v))
			for x: float in [hx - half, hx - half + 1, hx - half + 2, hx + half - 2, hx + half - 1, hx + half]:
				_put(img, int(x), y, _lit(mantle, int(x), y, hx, top, 0.4).darkened(0.1))
		for x in range(int(hx - hrx - 4), int(hx + hrx + 5)):
			for dy in 5:
				var y := int(top - 4 + dy + absf(x - hx) * 0.18)
				_put(img, x, y, _lit(mantle, x, y, hx, top, 0.4))
	if look.get("goggles", false):
		var gy := top + 10
		_line(img, Vector2(hx - hrx - 2, gy), Vector2(hx + hrx + 2, gy), Color(0.2, 0.16, 0.12), 3)
		for k: int in [-1, 1]:
			_shade_ellipse(img, hx + k * 9, gy, 7, 6, trim.darkened(0.3), 0.1)
			_shade_ellipse(img, hx + k * 9 - 1, gy - 1, 4.5, 4, trim.lightened(0.2), 0.3)
	if look.get("beard", false):
		# A full beard from the cheeks down over the chin, the mouth showing.
		for y in range(int(my - 6), int(hy + hry + 8)):
			var v := (y - (my - 6)) / (hy + hry + 8 - (my - 6))
			var half := hrx * (1.0 - v * 0.55)
			for x in range(int(hx - half), int(hx + half) + 1):
				if absf(y - my) < 1.5 and absf(x - hx) < 5:
					continue
				_put(img, x, y, _lit(hair, x, y, hx - 8, my, 0.45) * (0.9 + 0.1 * sin(x * 1.7 + y * 0.6)))
		_line(img, Vector2(hx - 5, my), Vector2(hx + 5, my), skin.darkened(0.42).lerp(Color(0.55, 0.2, 0.2), 0.3), 1)
	if look.get("glyph", false):
		# The Mark on the brow, Concord cyan (style guide, "Who glows what color").
		var gy2 := hy - hry + 13
		_shade_ellipse(img, hx, gy2, 3, 3, Color8(63, 163, 181), 0.2)
		_put(img, int(hx), int(gy2), Color8(184, 241, 245))
	if look.get("crown", false):
		_paint_circlet(img, c, hx, top + 6, hrx, false)
	if look.get("horns", false):
		_paint_circlet(img, c, hx, top + 6, hrx, true)


## The kings' circlet (low gold points), or with horns a lamb's two curls.
static func _paint_circlet(img: Image, c: Dictionary, hx: float, y: float, hrx: float, horns: bool) -> void:
	var gold: Color = c.get("trim", Color8(221, 190, 122))
	_line(img, Vector2(hx - hrx - 1, y + 3), Vector2(hx + hrx + 1, y + 3), gold.darkened(0.25), 3)
	_line(img, Vector2(hx - hrx, y + 2), Vector2(hx + hrx, y + 2), gold, 1)
	if horns:
		for k: int in [-1, 1]:
			for i in 14:
				var a := float(i) / 13.0 * PI * 1.3
				var r := 9.0 - i * 0.35
				var cx := hx + k * (hrx - 2)
				_shade_ellipse(img, cx + k * sin(a) * r, y - 4 - cos(a) * r * 0.8 + 4, 2.6 - i * 0.08, 2.6 - i * 0.08, gold, 0.3)
		return
	for k: int in [-2, -1, 0, 1, 2]:
		var px := hx + k * 9.0
		var tall := 7.0 if k == 0 else (5.0 if absi(k) == 1 else 3.0)
		for dy in int(tall):
			var half := (tall - dy) * 0.4
			for x in range(int(px - half), int(px + half) + 1):
				_put(img, x, int(y + 1 - dy), gold.lightened(0.1) if x < px else gold)
	_shade_ellipse(img, hx, y - 3, 2, 2, Color8(63, 163, 181), 0.2)


## Ys's head: a plated machine face, a dark visor band with a cyan slit.
static func _paint_visor(img: Image, c: Dictionary, hx: float, hy: float, hrx: float, hry: float) -> void:
	var plate: Color = c["skin"]
	var dark := Color8(31, 28, 31)
	for y in range(int(hy - hry), int(hy + hry) + 1):
		var v := (y - hy) / hry
		var half := hrx * (1.0 if v < 0.3 else 1.0 - (v - 0.3) * 0.9)
		for x in range(int(hx - half), int(hx + half) + 1):
			var col := _lit(plate, x, y, hx - 8, hy - 14, 0.45)
			if absi(x - int(hx)) <= 1 and y < hy - 6:
				col = col.darkened(0.25)
			_put(img, x, y, col)
	for y in range(int(hy - 4), int(hy + 7)):
		for x in range(int(hx - hrx + 2), int(hx + hrx - 1)):
			_put(img, x, y, dark)
	var lens: Color = c.get("eyes", Color8(184, 241, 245))
	_line(img, Vector2(hx - hrx + 6, hy + 1), Vector2(hx + hrx - 6, hy + 1), Color8(63, 163, 181), 3)
	_line(img, Vector2(hx - 6, hy + 1), Vector2(hx + 6, hy + 1), lens, 1)
	for k: int in [-1, 1]:
		for i in 3:
			_line(img, Vector2(hx + k * 6, hy + 11 + i * 4), Vector2(hx + k * 14, hy + 11 + i * 4), plate.darkened(0.35), 1)
	# Rivets and an antenna mast.
	for k: int in [-1, 1]:
		_shade_ellipse(img, hx + k * (hrx - 4), hy - hry + 8, 1.5, 1.5, plate.lightened(0.3), 0.1)
	_line(img, Vector2(hx - 14, hy - hry), Vector2(hx - 18, hy - hry - 12), dark, 2)
	_shade_ellipse(img, hx - 18, hy - hry - 13, 2.5, 2.5, lens, 0.1)


## A colour lit from the upper left of (lx, ly): lighter there, darker away.
static func _lit(col: Color, x: float, y: float, lx: float, ly: float, k: float) -> Color:
	var d := clampf(((x - lx) * 0.8 + (y - ly) * 0.6) / 60.0, -1.0, 1.0)
	return col.lightened(maxf(-d, 0.0) * k * 0.5).darkened(maxf(d, 0.0) * k)


static func _shade_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, k: float, alpha := 1.0) -> void:
	for y in range(int(cy - ry), int(cy + ry) + 1):
		for x in range(int(cx - rx), int(cx + rx) + 1):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy > 1.0:
				continue
			var shaded := col.lightened(maxf(-(dx + dy) * 0.5, 0.0) * k).darkened(maxf((dx + dy) * 0.5, 0.0) * k)
			if alpha < 1.0:
				shaded = _pixel_at(img, x, y).lerp(shaded, alpha) if _alpha(img, x, y) > 0.0 else shaded
			_put(img, x, y, shaded)


static func _line(img: Image, a: Vector2, b: Vector2, col: Color, width: int) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for s in steps + 1:
		var q := a.lerp(b, float(s) / float(steps))
		for w in width:
			_put(img, int(q.x) + w - width / 2, int(q.y), col)


static func _put(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= W or y >= H:
		return
	col.a = 1.0
	img.set_pixel(x, y, col)


static func _pixel_at(img: Image, x: int, y: int) -> Color:
	if x < 0 or y < 0 or x >= W or y >= H:
		return Color(0, 0, 0, 0)
	return img.get_pixel(x, y)


static func _alpha(img: Image, x: int, y: int) -> float:
	return _pixel_at(img, x, y).a


## A one-pixel dark line around the silhouette, like the sprites have.
static func _outline(img: Image) -> void:
	var edge := Color(0.07, 0.05, 0.06)
	var marks: Array[Vector2i] = []
	for y in H:
		for x in W:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and img.get_pixel(q.x, q.y).a > 0.0:
					marks.append(Vector2i(x, y))
					break
	for m: Vector2i in marks:
		img.set_pixel(m.x, m.y, edge)
