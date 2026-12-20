extends CanvasLayer
## Plays one skit (scripts/data/skits.gd): the scene dims, the speakers'
## painted busts stand in a row above the dialogue box, the one talking is
## lit and lifted and the rest wait in shadow, and the lines run through
## GameState.say(), so fast-forward, skip and the log work as in any scene.
## Busts on the right half face left, toward the others.

const Skits := preload("res://scripts/data/skits.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

const BUST := Vector2(288, 360)
const LIT := Color(1, 1, 1, 1)
const SHADOW := Color(0.42, 0.40, 0.46, 1)
const LIFT := 16.0

var skit_id := ""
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
	var sk: Dictionary = Skits.SKITS.get(id, {})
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
	_lines = Skits.SKITS[id]["lines"]
	_build()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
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
	var tag := UiTheme.label("Skit", 26, UiTheme.DIM, "italic")
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tag)
	var title := UiTheme.title_label(String(Skits.SKITS[skit_id]["title"]), 40)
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


func run() -> void:
	GameState.hide_portrait = true
	GameState.line_shown.connect(_on_line)
	var t := create_tween()
	t.tween_property(_root, "modulate:a", 1.0, 0.25)
	Sfx.play("tick", 1.4, -6.0)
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
