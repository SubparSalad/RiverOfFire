extends CanvasLayer
## The ending card viewer (roadmap phase 1: the debug room's ending viewer).
## Shows one named ending from data/endings/ on a parchment reading surface
## (style guide, "UI style": Bone parchment in an iron frame, INK text): its
## name, path and lead, how it is reached, what happens and its scripture
## card (Layer 1), the rescue tier for the current count (Layer 2), a
## companion card for each member of the party (Layer 3) and the last image
## (Layer 4). The camp menu's debug page opens it over the menu with
## open_ending(). Cancel (pad B, K or Esc), Start, or the Close button, which
## holds focus, close it; up and down scroll a long card, so it reads on a pad.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Endings := preload("res://scripts/data/endings.gd")

signal closed

## Rubric red for the name and dark bronze for headings, both from the master
## palette and dark enough to read on Bone 4 parchment, like the INK body.
const RUBRIC := UiTheme.BLOOD_2
const HEADING := UiTheme.BRONZE_2
const SCROLL_STEP := 90

var ending_id := ""
var _root: Control
var _scroll: ScrollContainer
var _close: Button
var _closing := false


func _init() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return visible and not _closing and _root != null


## Builds the card for ending `id` from a GameState.ending_state() snapshot.
func show_ending(id: String, state: Dictionary) -> void:
	ending_id = id
	if _root:
		remove_child(_root)
		_root.queue_free()
	var e: Dictionary = Endings.ENDINGS.get(id, {})
	_root = Control.new()
	_root.name = "EndingCard"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(UiTheme.ASH_1, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	_root.add_child(UiTheme.vignette())

	var card := PanelContainer.new()
	card.name = "Parchment"
	card.add_theme_stylebox_override("panel", UiTheme.frame("parchment"))
	card.anchor_left = 0.08
	card.anchor_right = 0.92
	card.anchor_top = 0.04
	card.anchor_bottom = 0.96
	_root.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	var title := UiTheme.title_label(String(e.get("name", id)), 56, RUBRIC)
	title.name = "EndingName"
	title.add_theme_constant_override("outline_size", 0)
	title.add_theme_color_override("font_shadow_color", Color(UiTheme.BONE_5, 0.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub := _text(_path_line(e, state), 26, HEADING, "italic")
	sub.name = "EndingPath"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)

	_scroll = ScrollContainer.new()
	_scroll.name = "CardScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	var body := VBoxContainer.new()
	body.name = "CardBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	_scroll.add_child(body)

	_section(body, "How it is reached", String(e.get("how", "")))
	_section(body, "What happens", String(e.get("summary", "")))
	var verse := String(e.get("card", ""))
	if verse != "":
		var v := _text(verse, 26, UiTheme.INK, "italic")
		v.name = "EndingVerse"
		body.add_child(v)
	_section(body, "The rescue tier", _tier_line(e, state))

	body.add_child(_text("Companion cards", 26, HEADING, "bold"))
	var cards := VBoxContainer.new()
	cards.name = "Companions"
	cards.add_theme_constant_override("separation", 2)
	body.add_child(cards)
	var names: Dictionary = state.get("names", {})
	if bool(e.get("companion_cards", true)):
		for mid: String in (state.get("party", []) as Array):
			var line := _text("%s:   %s" % [String(names.get(mid, mid)), Endings.companion_card(mid, state)], 24, UiTheme.INK)
			line.name = "Card_" + mid
			cards.add_child(line)
	else:
		cards.add_child(_text("None: this ending has no companion cards.", 24, UiTheme.INK))

	var image := String(e.get("last_image", ""))
	var lead: String = String(state.get("lead", ""))
	if bool(e.get("lead_frame", false)) and Endings.LEAD_FRAMES.has(lead):
		image += "\n" + String(Endings.LEAD_FRAMES[lead])
	_section(body, "The last image", image)
	body.add_child(_text(String(e.get("source", "")), 24, HEADING, "italic"))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 24)
	col.add_child(foot)
	var hint := _text("Up and down scroll the card.", 24, HEADING, "italic")
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(hint)
	_close = UiTheme.button("", 26)
	GameState.live_hint(_close, func() -> String: return "Close   %s" % GameState.btn("cancel"))
	_close.name = "Close"
	_close.pressed.connect(close)
	# The card is the only thing to look at: focus stays on Close.
	var here := NodePath(".")
	_close.focus_neighbor_left = here
	_close.focus_neighbor_right = here
	_close.focus_neighbor_top = here
	_close.focus_neighbor_bottom = here
	_close.focus_next = here
	_close.focus_previous = here
	foot.add_child(_close)
	_close.grab_focus.call_deferred()


func close() -> void:
	if _closing:
		return
	_closing = true
	visible = false
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Sfx.play("tick")
		close()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical += SCROLL_STEP * (-1 if event.is_action_pressed("ui_up") else 1)


## "The Way  ·  best  ·  either lead (this run: Rhys's route)".
func _path_line(e: Dictionary, state: Dictionary) -> String:
	var parts := PackedStringArray([String(e.get("path_name", ""))])
	if String(e.get("note", "")) != "":
		parts.append(String(e["note"]))
	var lead: String = String(state.get("lead", ""))
	var route := "Rhys's route" if lead == "rhys" else "Ilka's route"
	var only: String = String(e.get("lead", ""))
	if only == "":
		parts.append("either lead (this run: %s)" % route)
	else:
		parts.append("%s's route only" % only.capitalize())
	return "   ·   ".join(parts)


## The rescue tier for the run's count, and whether this ending uses it.
func _tier_line(e: Dictionary, state: Dictionary) -> String:
	var rescued: int = int(state.get("rescued", 0))
	var tid := Endings.rescue_tier(rescued, not (state.get("marked", []) as Array).is_empty())
	var t: Dictionary = Endings.TIERS.get(tid, {})
	var line: String = "%s, at %d of %d rescued. %s" % [String(t.get("name", tid)), rescued, Endings.RESCUE_TOTAL, String(t.get("summary", ""))]
	if not bool(e.get("rescue_tier", true)):
		line += " (This ending has no rescue tier.)"
	return line


func _section(parent: Control, heading: String, text: String) -> void:
	parent.add_child(_text(heading, 26, HEADING, "bold"))
	parent.add_child(_text(text, 26, UiTheme.INK))


## A label set in dark ink on the parchment: no light outline, word-wrapped.
func _text(text: String, size: int, color: Color, kind: String = "regular") -> Label:
	var l := UiTheme.label(text, size, color, kind)
	l.add_theme_constant_override("outline_size", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
