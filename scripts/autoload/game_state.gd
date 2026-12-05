extends Node
## Persistent game state and the shared UI that lives above every scene:
## the party, the Prayer meter, Resolve, the Swallowed rescue count, field
## progress, scene transitions, fades and the dialogue box.

signal dialogue_finished

const FIELD_SCENE := "res://scenes/field.tscn"
const BATTLE_SCENE := "res://scenes/battle.tscn"
const TITLE_SCENE := "res://scenes/main.tscn"

## Field encounters: which enemies each field group fights as.
const ENCOUNTERS := {
	"drones_a": ["drone", "drone"],
	"spirits_a": ["spirit", "spirit", "spirit"],
	"mixed_a": ["drone", "spirit", "drone"],
	"boss_gall": ["gall"],
}

const RESOLVE_DOOR_CHECK := 50
const WAYSTONE_POS := Vector3(-4.5, 0, 33.0)
const START_POS := Vector3(0, 0, 40.0)

var party := {}
var party_order: Array[String] = ["rhys", "ilka"]
var prayer := 20.0
var resolve := 60
var swallowed_rescued := 0
var defeated := {}
var door_open := false
var boss_defeated := false
var leader_pos := START_POS
var current_encounter := ""
var leader_id := "rhys"
## Story flags (intro seen, epilogue played, ...).
var flags := {}
var _snapshot := {}

## True after the last input came from a gamepad; button hints follow it.
var using_pad := false

const BUTTONS := {
	"interact": ["E", "(A)"], "attack": ["J", "(A)"], "backstep": ["K", "(B)"],
	"prayer_ring": ["Space", "(X)"], "art_1": ["U", "(LB)"], "art_2": ["I", "(RB)"],
	"switch": ["Q / E", "RT + LB/RB"], "target": ["F / R", "R-stick / R3"],
	"move": ["WASD", "Stick"], "confirm": ["J / Enter", "(A)"], "cancel": ["K / Esc", "(B)"],
}

## Tests set this so dialogue advances by itself.
var auto_advance := false
var dialogue_active := false

var _ui: CanvasLayer
var _fade: ColorRect
var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_hint: Label
var _dlg_waiting := false
var _dlg_closed_ms := 0
var _transitioning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	using_pad = Input.get_connected_joypads().size() > 0
	_build_ui()
	new_game()


## Gift data (combat spec, "Gift list"): cost in Petitions (100 Prayer each),
## channel and cooldown in seconds. Steadfast gifts are not interrupted by hits.
const GIFTS := {
	"healing": {"name": "Healing", "cost": 1, "channel": 0.8, "cooldown": 8.0, "steadfast": false,
		"desc": "Heal one ally"},
	"laying_on_hands": {"name": "Laying on of Hands", "cost": 2, "channel": 1.2, "cooldown": 20.0, "steadfast": false,
		"desc": "Heal allies within 8 m"},
	"discernment": {"name": "Discernment", "cost": 1, "channel": 1.0, "cooldown": 15.0, "steadfast": false,
		"desc": "Expose a king's seraph disguise"},
	"wisdom": {"name": "Wisdom", "cost": 1, "channel": 0.6, "cooldown": 20.0, "steadfast": true,
		"desc": "Stand Firm window +6 frames for 15 s"},
}

## Arts on LB / RB. Each slot has a close and a far Art (6 m threshold).
## Rhys's are Concord techniques that run on his battery; Ilka's use Vigor.
const ARTS := {
	"rhys": [
		{"close": {"name": "Arc Lunge", "kind": "dash", "cost": 12, "power": 2.0, "ward": 50.0},
		 "far": {"name": "Arc Lunge", "kind": "dash", "cost": 12, "power": 2.0, "ward": 50.0}},
		{"close": {"name": "Breaker", "kind": "heavy", "cost": 18, "power": 2.6, "ward": 140.0},
		 "far": {"name": "Phase Wave", "kind": "projectile", "cost": 14, "power": 1.6, "ward": 40.0}},
	],
	"ilka": [
		{"close": {"name": "Shepherd's Sweep", "kind": "spin", "cost": 12, "power": 1.6, "ward": 40.0},
		 "far": {"name": "Slingstorm", "kind": "fan", "cost": 14, "power": 1.0, "ward": 20.0}},
		{"close": {"name": "Crook Crush", "kind": "heavy", "cost": 16, "power": 2.0, "ward": 100.0},
		 "far": {"name": "Millstone", "kind": "projectile", "cost": 16, "power": 2.2, "ward": 90.0}},
	],
}


func new_game() -> void:
	party = {
		"rhys": _member("Rhys Kade", "Concord Ensign", 320, 24, 12, 14, 6.0, 80, ["wisdom"], "battery", "attack_nearest"),
		"ilka": _member("Ilka Venn", "Shepherd of Harrowmere", 260, 17, 9, 32, 5.6, 100,
			["healing", "laying_on_hands", "discernment"], "vigor", "stay_back_support"),
	}
	prayer = 60.0
	resolve = 60
	swallowed_rescued = 0
	defeated = {}
	door_open = false
	boss_defeated = false
	leader_pos = START_POS
	current_encounter = ""
	leader_id = "rhys"
	flags = {}
	_snapshot = {}


func _member(display: String, title: String, hp: int, atk: int, def: int, fth: int, speed: float,
		art_pool: int, gifts: Array, art_resource: String, tactic: String) -> Dictionary:
	return {
		"name": display, "title": title, "max_hp": hp, "hp": hp, "atk": atk,
		"def": def, "faith": fth, "speed": speed, "level": 12, "exp": 0, "gifts": gifts,
		"max_vigor": art_pool, "vigor": art_pool, "art_resource": art_resource,
		"tactic": tactic, "ward_pips": 3,
	}


func add_prayer(amount: float) -> void:
	prayer = clampf(prayer + amount, 0.0, 300.0)


func change_resolve(amount: int) -> void:
	resolve = clampi(resolve + amount, 0, 100)


func restore_party() -> void:
	for id: String in party:
		party[id]["hp"] = party[id]["max_hp"]
		party[id]["vigor"] = party[id]["max_vigor"]


## Awards experience; returns the names of members who levelled up.
func award_exp(amount: int) -> Array[String]:
	var ups: Array[String] = []
	for id: String in party:
		var m: Dictionary = party[id]
		m["exp"] += amount
		var need: int = m["level"] * 40
		while m["exp"] >= need:
			m["exp"] -= need
			m["level"] += 1
			m["max_hp"] = int(m["max_hp"] * 1.06)
			m["hp"] = mini(m["hp"] + int(m["max_hp"] * 0.06), m["max_hp"])
			m["atk"] += 2
			m["def"] += 1
			need = m["level"] * 40
			if not ups.has(m["name"]):
				ups.append(m["name"])
	return ups


# --- scene flow -----------------------------------------------------------------

func start_game() -> void:
	new_game()
	await change_scene(FIELD_SCENE)


func start_battle(encounter: String, from_pos: Vector3) -> void:
	if _transitioning:
		return
	current_encounter = encounter
	leader_pos = from_pos
	_snapshot = {"party": party.duplicate(true), "prayer": prayer, "leader_id": leader_id}
	await change_scene(BATTLE_SCENE, Color(1, 1, 1))


## Retry (combat spec): restart the same battle from the state it began in.
func retry_battle() -> void:
	if not _snapshot.is_empty():
		party = _snapshot["party"].duplicate(true)
		prayer = _snapshot["prayer"]
		leader_id = _snapshot["leader_id"]
	await change_scene(BATTLE_SCENE)


## Called by the battle when it ends. result is "victory" or "defeat".
func finish_battle(result: String) -> void:
	if result == "victory":
		defeated[current_encounter] = true
		if current_encounter == "boss_gall":
			boss_defeated = true
			await change_scene(FIELD_SCENE)
			return
	else:
		# The party wakes at the waystone. Losing costs Resolve.
		change_resolve(-10)
		restore_party()
		leader_pos = WAYSTONE_POS + Vector3(0, 0, 2.0)
	await change_scene(FIELD_SCENE)


func return_to_title() -> void:
	await change_scene(TITLE_SCENE)


func change_scene(path: String, flash: Color = Color(0, 0, 0)) -> void:
	_transitioning = true
	await fade_out(0.35, flash)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_in(0.45)
	_transitioning = false


func fade_out(time: float = 0.35, color: Color = Color(0, 0, 0)) -> void:
	_fade.color = Color(color.r, color.g, color.b, _fade.color.a)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, time)
	await t.finished


func fade_in(time: float = 0.45) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, time)
	await t.finished


# --- dialogue ---------------------------------------------------------------------

## Shows lines one at a time. Each line is [speaker, text]; an empty speaker
## is narration. Await this to continue after the player reads them.
func say(lines: Array) -> void:
	dialogue_active = true
	_dlg_panel.visible = true
	for line: Array in lines:
		_dlg_speaker.text = line[0]
		_dlg_speaker.visible = line[0] != ""
		_dlg_text.text = line[1]
		_dlg_text.visible_ratio = 0.0
		var t := create_tween()
		t.tween_property(_dlg_text, "visible_ratio", 1.0, clampf(_dlg_text.text.length() * 0.018, 0.2, 1.6))
		_dlg_waiting = true
		if auto_advance:
			await get_tree().create_timer(0.05).timeout
			_dlg_waiting = false
		else:
			await dialogue_finished
		t.kill()
	_dlg_panel.visible = false
	dialogue_active = false
	_dlg_closed_ms = Time.get_ticks_msec()


## True when the field may accept an interact press.
func can_interact() -> bool:
	return not dialogue_active and not _transitioning and Time.get_ticks_msec() - _dlg_closed_ms > 300


func is_transitioning() -> bool:
	return _transitioning


## The key or pad button for an action, matching the last device used.
func btn(action: String) -> String:
	var pair: Array = BUTTONS.get(action, ["?", "?"])
	return pair[1] if using_pad else pair[0]


func _input(event: InputEvent) -> void:
	var motion := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (motion != null and absf(motion.axis_value) > 0.5):
		if not using_pad:
			using_pad = true
			_dlg_hint.text = _continue_hint()
	elif event is InputEventKey or event is InputEventMouseButton:
		if using_pad:
			using_pad = false
			_dlg_hint.text = _continue_hint()


func _continue_hint() -> String:
	return "(A) to continue" if using_pad else "E / Enter to continue"


func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_active or not _dlg_waiting:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _dlg_text.visible_ratio < 1.0:
			_dlg_text.visible_ratio = 1.0
		else:
			_dlg_waiting = false
			dialogue_finished.emit()


# --- shared UI helpers ------------------------------------------------------------

static func panel_style(bg: Color = Color(0.05, 0.035, 0.05, 0.86), border: Color = Color(0.78, 0.6, 0.32)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 6
	return sb


static func bar(fill: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.05, 0.06)
	bg.border_color = Color(0.0, 0.0, 0.0)
	bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


static func label(text: String, size: int = 28, color: Color = Color(0.95, 0.9, 0.82)) -> Label:
	# Steam Deck legibility (style guide): nothing under 16 px at 800p,
	# which is 24 px in the 1080p layout.
	size = maxi(size, 24)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
	return l


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 50
	add_child(_ui)

	_dlg_panel = PanelContainer.new()
	_dlg_panel.add_theme_stylebox_override("panel", panel_style())
	_dlg_panel.anchor_left = 0.12
	_dlg_panel.anchor_right = 0.88
	_dlg_panel.anchor_top = 0.74
	_dlg_panel.anchor_bottom = 0.95
	_dlg_panel.visible = false
	_ui.add_child(_dlg_panel)
	var vb := VBoxContainer.new()
	_dlg_panel.add_child(vb)
	_dlg_speaker = label("", 36, Color(0.87, 0.75, 0.48))
	vb.add_child(_dlg_speaker)
	_dlg_text = label("", 36)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_dlg_text)
	_dlg_hint = label(_continue_hint(), 26, Color(0.7, 0.65, 0.6))
	_dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_dlg_hint)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_fade)
