extends CanvasLayer
## Plays one skit (scripts/data/skits.gd): the scene dims, the speakers'
## painted busts stand in a row above the dialogue box, the one talking is
## lit and lifted and the rest wait in shadow, and the lines run through
## GameState.say(), so fast-forward, skip and the log work as in any scene.
## Busts on the right half face left, toward the others.
##
## A cutaway ("Meanwhile...", data/cutaways/) plays the same way, but first
## a card names where it happens, and a painted backdrop in the scene's
## light hides the field: the party is somewhere else.

const Skits := preload("res://scripts/data/skits.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

const BUST := Vector2(288, 360)
const LIT := Color(1, 1, 1, 1)
const SHADOW := Color(0.42, 0.40, 0.46, 1)
const LIFT := 16.0
## Cutaway backdrops, top to bottom, from the master palette (style guide).
## Life and Sky only light the surface; "below" is ember under ash.
const BACKDROPS := {
	"green": [Color("#4F7BB0"), Color("#86B2DB"), Color("#3E6B2C")],
	"dusk": [Color("#1B2A44"), Color("#2F4C78"), Color("#1F1C1F")],
	"below": [Color("#0E0D0F"), Color("#1E0708"), Color("#7A2C06")],
	"concord": [Color("#08141C"), Color("#12303F"), Color("#1F5D70")],
}
const CARD_TIME := 1.6

var skit_id := ""
## True for a cutaway.
var cutaway := false
## The "Meanwhile..." card (cutaways only).
var card: Control
## speaker name -> TextureRect.
var busts := {}
## The speaker lit now (tests).
var speaking := ""
## The emote showing now ("" when none) (tests).
var emote := ""

var _lines: Array = []
var _at := 0
var _emote_label: Label
var _root: Control


## Plays a skit over the current scene and marks it seen. Await it.
static func play(host: Node, id: String) -> void:
	var sk: Dictionary = Skits.entry(id)
	if sk.is_empty():
		return
	var p = load("res://scripts/ui/skit_player.gd").new()
	host.add_child(p)
	p.setup(id)
	await p.run()


func setup(id: String) -> void:
	skit_id = id
	name = "SkitPlayer"
	layer = 45
	cutaway = Skits.is_cutaway(id)
	_lines = Skits.entry(id)["lines"]
	_build()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	if cutaway:
		_root.add_child(_backdrop(String(Skits.entry(skit_id).get("backdrop", "dusk"))))
	else:
		var dim := ColorRect.new()
		dim.color = Color(UiTheme.ASH_1, 0.62)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(dim)
	_root.add_child(UiTheme.vignette())
	# The title on a plate at the top: "Skit" small, its name in the title face.
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiTheme.frame("plate"))
	plate.anchor_left = 0.5
	plate.anchor_right = 0.5
	plate.anchor_top = 0.06
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	plate.add_child(row)
	var tag := UiTheme.label("Meanwhile" if cutaway else "Skit", 26, UiTheme.DIM, "italic")
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tag)
	var title := UiTheme.title_label(String(Skits.entry(skit_id)["title"]), 40)
	title.name = "SkitTitle"
	row.add_child(title)
	# The busts, in order of first line.
	var names: Array[String] = []
	for line: Array in _lines:
		var who := String(line[0])
		if who != "" and not names.has(who) and Portraits.for_speaker(who) != null:
			names.append(who)
	var n := names.size()
	var gap := 40.0
	var total := n * BUST.x + maxf(0, n - 1) * gap
	for i in n:
		var r := TextureRect.new()
		r.texture = Portraits.for_speaker(names[i])
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.flip_h = n > 1 and i >= n / 2.0
		r.anchor_left = 0.5
		r.anchor_right = 0.5
		r.anchor_top = 0.75
		r.anchor_bottom = 0.75
		r.offset_left = -total / 2.0 + i * (BUST.x + gap)
		r.offset_right = r.offset_left + BUST.x
		r.offset_top = -BUST.y - 6.0
		r.offset_bottom = -6.0
		r.modulate = SHADOW
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.name = "Bust_" + names[i].replace(" ", "_")
		_root.add_child(r)
		busts[names[i]] = r
	_emote_label = UiTheme.label("", 44, UiTheme.GOLD, "bold")
	_emote_label.name = "Emote"
	_emote_label.visible = false
	_root.add_child(_emote_label)
	if cutaway:
		_build_card()


## A painted sky for a cutaway: a three-stop gradient and the vignette.
func _backdrop(kind: String) -> Control:
	var stops: Array = BACKDROPS.get(kind, BACKDROPS["dusk"])
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray(stops)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 8
	tex.height = 256
	var r := TextureRect.new()
	r.name = "Backdrop"
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The opening card: "Meanwhile..." and where, over black.
func _build_card() -> void:
	card = Control.new()
	card.name = "MeanwhileCard"
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var black := ColorRect.new()
	black.color = UiTheme.ASH_1
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(black)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(box)
	var m := UiTheme.label("Meanwhile...", 34, UiTheme.DIM, "italic")
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(m)
	var where := UiTheme.title_label(String(Skits.entry(skit_id).get("location", "")), 56)
	where.name = "CardLocation"
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(where)


func run() -> void:
	GameState.hide_portrait = true
	GameState.line_shown.connect(_on_line)
	Sfx.play("tick", 1.4, -6.0)
	if cutaway:
		card.modulate.a = 0.0
		var ci := create_tween()
		ci.tween_property(card, "modulate:a", 1.0, 0.3)
		await get_tree().create_timer(0.05 if GameState.auto_advance else CARD_TIME).timeout
		_root.modulate.a = 1.0
		var co := create_tween()
		co.tween_property(card, "modulate:a", 0.0, 0.4)
	else:
		var t := create_tween()
		t.tween_property(_root, "modulate:a", 1.0, 0.25)
	await GameState.say(_lines)
	GameState.flags[Skits.seen_flag(skit_id)] = true
	if GameState.line_shown.is_connected(_on_line):
		GameState.line_shown.disconnect(_on_line)
	GameState.hide_portrait = false
	if is_inside_tree():
		var out := create_tween()
		out.tween_property(_root, "modulate:a", 0.0, 0.2)
		await out.finished
	queue_free()


func _exit_tree() -> void:
	GameState.hide_portrait = false
	if GameState.line_shown.is_connected(_on_line):
		GameState.line_shown.disconnect(_on_line)


## Lights the speaker and shows the line's emote. A line can show twice (the
## skip prompt brings it back), so the line is found by text from where we are.
func _on_line(speaker: String, text: String) -> void:
	var line: Array = []
	for i in range(_at, _lines.size()):
		if String(_lines[i][1]) == text:
			_at = i
			line = _lines[i]
			break
	speaking = speaker
	for who: String in busts:
		var r: TextureRect = busts[who]
		var on := who == speaker
		var tw := create_tween().set_parallel(true)
		tw.tween_property(r, "modulate", LIT if on else SHADOW, 0.15)
		var base_top := -BUST.y - 6.0 - (LIFT if on else 0.0)
		tw.tween_property(r, "offset_top", base_top, 0.15)
		tw.tween_property(r, "offset_bottom", base_top + BUST.y, 0.15)
	emote = String(line[2]) if line.size() > 2 else ""
	_emote_label.visible = emote != "" and busts.has(speaker)
	if _emote_label.visible:
		var r: TextureRect = busts[speaker]
		_emote_label.text = Skits.EMOTES.get(emote, emote)
		_emote_label.anchor_left = 0.5
		_emote_label.anchor_right = 0.5
		_emote_label.anchor_top = 0.75
		_emote_label.anchor_bottom = 0.75
		_emote_label.offset_left = r.offset_left + BUST.x * 0.72
		_emote_label.offset_right = _emote_label.offset_left + 120
		_emote_label.offset_top = -BUST.y - LIFT - 40.0
		_emote_label.offset_bottom = _emote_label.offset_top + 60
		_emote_label.scale = Vector2(0.6, 0.6)
		create_tween().tween_property(_emote_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
