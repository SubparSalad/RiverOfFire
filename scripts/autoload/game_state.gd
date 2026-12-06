extends Node
## Persistent game state and the shared UI that lives above every scene:
## the party, inventory and money, the Prayer meter, Resolve, the Swallowed
## rescue count, story flags, save files and settings, scene transitions,
## fades, story cards and the dialogue box.

signal dialogue_finished
signal choice_made(index: int)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

const TITLE_SCENE := "res://scenes/main.tscn"
const TOWN_SCENE := "res://scenes/town.tscn"
const WORLD_SCENE := "res://scenes/world_map.tscn"
const FIELD_SCENE := "res://scenes/field.tscn"
const BATTLE_SCENE := "res://scenes/battle.tscn"

const SAVE_PATH := "user://save_1.json"
const SETTINGS_PATH := "user://settings.cfg"

## Field encounters: which enemies each field group fights as.
const ENCOUNTERS := {
	"drones_a": ["drone", "drone"],
	"spirits_a": ["spirit", "spirit", "spirit"],
	"mixed_a": ["drone", "spirit", "drone"],
	"warders_a": ["spirit", "drone"],
	"boss_gall": ["gall"],
}

const RESOLVE_DOOR_CHECK := 50
const WAYSTONE_POS := Vector3(-4.5, 0, 33.0)
const START_POS := Vector3(0, 0, 40.0)
const TOWN_START := Vector3(0, 0, 14.0)

## Items (Star Ocean style consumables, renamed for the setting).
const ITEMS := {
	"bread": {"name": "Barley Loaf", "desc": "Restores 160 HP to one ally.", "price": 12, "hp": 160},
	"balm": {"name": "Balm of Gilead", "desc": "Restores 450 HP to one ally.", "price": 40, "hp": 450},
	"oil": {"name": "Lamp Oil", "desc": "Restores 40 Vigor or Battery.", "price": 25, "vigor": 40},
	"myrrh": {"name": "Myrrh", "desc": "Raises a fallen ally with half their HP.", "price": 90, "revive": 0.5},
}

## Party tactics: how an AI-driven member fights (Star Ocean's "Strategy").
const TACTICS := {
	"aggressive": {"name": "Attack with all your might", "desc": "Close in on the strongest foe and spend Arts freely."},
	"attack_nearest": {"name": "Attack the nearest enemy", "desc": "Fight whoever is closest. Arts when they will land."},
	"same_target": {"name": "Attack the leader's target", "desc": "Focus every blow on the enemy you are fighting."},
	"protect_leader": {"name": "Protect the leader", "desc": "Stay near you and strike whatever threatens you."},
	"stay_back_support": {"name": "Stay back and support", "desc": "Keep distance, heal early, sling from range."},
	"conserve": {"name": "Save Vigor and Battery", "desc": "Basic attacks only. Arts only to finish a Break."},
	"evade": {"name": "Stay out of harm's way", "desc": "Avoid enemies. Pray gifts and keep everyone alive."},
}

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
## Costs were lowered after the first playtest (arts ran dry too fast).
const ARTS := {
	"rhys": [
		{"close": {"name": "Arc Lunge", "kind": "dash", "cost": 10, "power": 2.0, "ward": 50.0},
		 "far": {"name": "Arc Lunge", "kind": "dash", "cost": 10, "power": 2.0, "ward": 50.0}},
		{"close": {"name": "Breaker", "kind": "heavy", "cost": 14, "power": 2.6, "ward": 140.0},
		 "far": {"name": "Phase Wave", "kind": "projectile", "cost": 11, "power": 1.6, "ward": 40.0}},
	],
	"ilka": [
		{"close": {"name": "Shepherd's Sweep", "kind": "spin", "cost": 10, "power": 1.6, "ward": 40.0},
		 "far": {"name": "Slingstorm", "kind": "fan", "cost": 11, "power": 1.0, "ward": 20.0}},
		{"close": {"name": "Crook Crush", "kind": "heavy", "cost": 13, "power": 2.0, "ward": 100.0},
		 "far": {"name": "Millstone", "kind": "projectile", "cost": 13, "power": 2.2, "ward": 90.0}},
	],
}

## The Armor of God (story bible): six named slots. Shown on the status page.
const ARMOR_SLOTS := ["Belt of Truth", "Breastplate of Righteousness", "Shoes of Readiness",
	"Shield of Faith", "Helmet of Salvation", "Sword of the Spirit"]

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
var denarii := 0
var inventory := {}
## Where the party is: "town", "world" or "gates" (the field scene).
var location := "town"
var town_pos := TOWN_START
var world_pos := Vector3.ZERO
var play_time := 0.0
## Story flags (prologue seen, intro seen, epilogue played, ...).
var flags := {}
var _snapshot := {}

## Settings, stored apart from save files.
var settings := {
	"ai_dialogue": false,
	"api_key": "",
	"sfx_volume": 0.8,
	"preset": "",
	"retro": false,
}

## True after the last input came from a gamepad; button hints follow it.
var using_pad := false

const BUTTONS := {
	"interact": ["E", "(A)"], "attack": ["J", "(A)"], "backstep": ["K", "(B)"],
	"prayer_ring": ["Space", "(X)"], "art_1": ["U", "(LB)"], "art_2": ["I", "(RB)"],
	"switch": ["Q / E", "RT + LB/RB"], "target": ["F / R", "R-stick / R3"],
	"move": ["WASD", "Stick"], "confirm": ["J / Enter", "(A)"], "cancel": ["K / Esc", "(B)"],
	"menu": ["Tab / Esc", "(Start)"],
}

## Tests set this so dialogue advances by itself.
var auto_advance := false
var dialogue_active := false
## True while a menu that owns input is open (camp menu, shop).
var menu_open := false

var _ui: CanvasLayer
var _fade: ColorRect
var _dlg_panel: PanelContainer
var _dlg_plate: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_hint: Label
var _dlg_choices: HBoxContainer
var _dlg_waiting := false
var _dlg_closed_ms := 0
var _transitioning := false
var _card_layer: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	using_pad = Input.get_connected_joypads().size() > 0
	load_settings()
	get_tree().root.theme = UiTheme.theme()
	_build_ui()
	new_game()


func _process(delta: float) -> void:
	if not get_tree().paused:
		play_time += delta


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
	denarii = 120
	inventory = {"bread": 4, "balm": 1, "oil": 2, "myrrh": 1}
	location = "town"
	town_pos = TOWN_START
	world_pos = Vector3.ZERO
	play_time = 0.0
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


# --- items ---------------------------------------------------------------------------

func item_count(id: String) -> int:
	return inventory.get(id, 0)


func add_item(id: String, n: int = 1) -> void:
	inventory[id] = item_count(id) + n
	if inventory[id] <= 0:
		inventory.erase(id)


## Uses an item from the camp menu on a party member. Returns a message, or
## "" if it would have no effect (the item is not spent).
func use_item(id: String, member_id: String) -> String:
	if item_count(id) <= 0 or not ITEMS.has(id) or not party.has(member_id):
		return ""
	var it: Dictionary = ITEMS[id]
	var m: Dictionary = party[member_id]
	var msg := ""
	if it.has("revive"):
		if m["hp"] > 0:
			return ""
		m["hp"] = int(m["max_hp"] * it["revive"])
		msg = "%s rises." % m["name"]
	elif it.has("hp"):
		if m["hp"] <= 0 or m["hp"] >= m["max_hp"]:
			return ""
		var before: int = m["hp"]
		m["hp"] = mini(m["max_hp"], m["hp"] + int(it["hp"]))
		msg = "%s recovers %d HP." % [m["name"], m["hp"] - before]
	elif it.has("vigor"):
		if m["vigor"] >= m["max_vigor"]:
			return ""
		m["vigor"] = mini(m["max_vigor"], m["vigor"] + int(it["vigor"]))
		msg = "%s's %s is renewed." % [m["name"], "battery" if m["art_resource"] == "battery" else "Vigor"]
	add_item(id, -1)
	return msg


# --- scene flow -----------------------------------------------------------------

func start_game() -> void:
	new_game()
	await change_scene(TOWN_SCENE)


func go_to(where: String) -> void:
	location = where
	match where:
		"town":
			await change_scene(TOWN_SCENE)
		"world":
			await change_scene(WORLD_SCENE)
		_:
			await change_scene(FIELD_SCENE)


func scene_for_location() -> String:
	match location:
		"town":
			return TOWN_SCENE
		"world":
			return WORLD_SCENE
	return FIELD_SCENE


func start_battle(encounter: String, from_pos: Vector3) -> void:
	if _transitioning:
		return
	current_encounter = encounter
	if location == "gates":
		leader_pos = from_pos
	elif location == "world":
		world_pos = from_pos
	_snapshot = {"party": party.duplicate(true), "prayer": prayer, "leader_id": leader_id, "inventory": inventory.duplicate()}
	await change_scene(BATTLE_SCENE, Color(1, 1, 1))


## Retry (combat spec): restart the same battle from the state it began in.
func retry_battle() -> void:
	if not _snapshot.is_empty():
		party = _snapshot["party"].duplicate(true)
		prayer = _snapshot["prayer"]
		leader_id = _snapshot["leader_id"]
		inventory = _snapshot["inventory"].duplicate()
	await change_scene(BATTLE_SCENE)


## Called by the battle when it ends. result is "victory" or "defeat".
func finish_battle(result: String) -> void:
	if result == "victory":
		defeated[current_encounter] = true
		if current_encounter == "boss_gall":
			boss_defeated = true
	else:
		# The party wakes at the waystone. Losing costs Resolve.
		change_resolve(-10)
		restore_party()
		if location == "gates":
			leader_pos = WAYSTONE_POS + Vector3(0, 0, 2.0)
	await change_scene(scene_for_location())


func return_to_title() -> void:
	await change_scene(TITLE_SCENE)


func change_scene(path: String, flash: Color = Color(0, 0, 0)) -> void:
	_transitioning = true
	await fade_out(0.35, flash)
	get_tree().paused = false
	menu_open = false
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


# --- saving -----------------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_summary() -> String:
	if not has_save():
		return ""
	var d: Variant = _read_save()
	if not d is Dictionary:
		return ""
	var where: String = {"town": "Bethabara", "world": "The Dry River", "gates": "The Gates of Hades"}.get(d.get("location", ""), "?")
	var t := int(d.get("play_time", 0.0))
	return "%s   ·   %d:%02d   ·   Swallowed rescued %d / 412" % [where, t / 3600, (t / 60) % 60, int(d.get("swallowed_rescued", 0))]


func save_game() -> bool:
	var d := {
		"version": 2,
		"party": party, "party_order": party_order, "prayer": prayer, "resolve": resolve,
		"swallowed_rescued": swallowed_rescued, "defeated": defeated, "door_open": door_open,
		"boss_defeated": boss_defeated, "leader_pos": _v3(leader_pos), "leader_id": leader_id,
		"denarii": denarii, "inventory": inventory, "location": location,
		"town_pos": _v3(town_pos), "world_pos": _v3(world_pos), "play_time": play_time, "flags": flags,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "\t"))
	return true


func load_game() -> bool:
	var d: Variant = _read_save()
	if not d is Dictionary:
		return false
	new_game()
	for id: String in party:
		if d["party"].has(id):
			for k: String in d["party"][id]:
				var v: Variant = d["party"][id][k]
				# JSON numbers come back as floats.
				party[id][k] = int(v) if v is float and party[id].get(k) is int else v
	prayer = float(d.get("prayer", prayer))
	resolve = int(d.get("resolve", resolve))
	swallowed_rescued = int(d.get("swallowed_rescued", 0))
	defeated = d.get("defeated", {})
	door_open = bool(d.get("door_open", false))
	boss_defeated = bool(d.get("boss_defeated", false))
	leader_pos = _to_v3(d.get("leader_pos", []), START_POS)
	leader_id = String(d.get("leader_id", "rhys"))
	denarii = int(d.get("denarii", 0))
	inventory = {}
	for k: String in d.get("inventory", {}):
		inventory[k] = int(d["inventory"][k])
	location = String(d.get("location", "town"))
	town_pos = _to_v3(d.get("town_pos", []), TOWN_START)
	world_pos = _to_v3(d.get("world_pos", []), Vector3.ZERO)
	play_time = float(d.get("play_time", 0.0))
	flags = d.get("flags", {})
	return true


func continue_game() -> void:
	if load_game():
		await change_scene(scene_for_location())


func _read_save() -> Variant:
	if not has_save():
		return null
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	return JSON.parse_string(text)


static func _v3(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _to_v3(a: Variant, fallback: Vector3) -> Vector3:
	if a is Array and a.size() == 3:
		return Vector3(a[0], a[1], a[2])
	return fallback


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k: String in settings:
			settings[k] = cfg.get_value("settings", k, settings[k])
	if settings["api_key"] == "" and OS.has_environment("ANTHROPIC_API_KEY"):
		settings["api_key"] = OS.get_environment("ANTHROPIC_API_KEY")
		settings["_key_from_env"] = true
	if settings["preset"] != "" and not "--preset=" in " ".join(OS.get_cmdline_user_args() + OS.get_cmdline_args()):
		Graphics.preset = settings["preset"]
	if settings["retro"]:
		Graphics.retro_filter = true
	Sfx.volume = settings["sfx_volume"]


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k: String in settings:
		if k.begins_with("_"):
			continue
		if k == "api_key" and settings.get("_key_from_env", false):
			continue
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)


# --- dialogue ---------------------------------------------------------------------

## Shows lines one at a time. Each line is [speaker, text]; an empty speaker
## is narration. Await this to continue after the player reads them.
func say(lines: Array) -> void:
	dialogue_active = true
	_dlg_panel.visible = true
	for line: Array in lines:
		var speaker: String = line[0]
		_dlg_plate.visible = speaker != ""
		_dlg_speaker.text = speaker
		_dlg_speaker.add_theme_color_override("font_color", UiTheme.speaker_color(speaker))
		_dlg_text.text = line[1]
		var narration := speaker == ""
		_dlg_text.add_theme_font_override("font", UiTheme.font("italic" if narration else "regular"))
		_dlg_text.add_theme_color_override("font_color", Color(0.8, 0.76, 0.68) if narration else UiTheme.PARCHMENT)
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


## Asks a question in the dialogue box; returns the chosen option's index.
func choose(question: String, options: Array, speaker: String = "") -> int:
	if auto_advance:
		return 0
	dialogue_active = true
	_dlg_panel.visible = true
	_dlg_plate.visible = speaker != ""
	_dlg_speaker.text = speaker
	_dlg_text.text = question
	_dlg_text.visible_ratio = 1.0
	_dlg_hint.visible = false
	_dlg_choices.visible = true
	for c in _dlg_choices.get_children():
		c.queue_free()
	var first: Button = null
	for i in options.size():
		var b := UiTheme.button(String(options[i]), 30)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(220, 0)
		b.pressed.connect(func() -> void: choice_made.emit(i))
		b.focus_entered.connect(func() -> void: Sfx.play("tick", 1.0, -10.0))
		_dlg_choices.add_child(b)
		if first == null:
			first = b
	first.grab_focus.call_deferred()
	var picked: int = await choice_made
	_dlg_choices.visible = false
	_dlg_hint.visible = true
	_dlg_panel.visible = false
	dialogue_active = false
	_dlg_closed_ms = Time.get_ticks_msec()
	return picked


## Talks to an NPC: AI-written lines when the player turned that on, the
## authored lines otherwise (or when the request fails).
func say_npc(npc_id: String, persona: String, authored: Array) -> void:
	dialogue_active = true
	if AIDialogue.is_enabled() and not auto_advance:
		_dlg_panel.visible = true
		_dlg_plate.visible = false
		_dlg_text.text = "..."
		_dlg_text.visible_ratio = 1.0
		_dlg_hint.text = ""
		var lines: Array = await AIDialogue.npc_lines(npc_id, persona, authored)
		_dlg_hint.text = _continue_hint()
		await say(lines)
		return
	await say(authored)


## Party conversation in the field: AI-written when enabled, else authored.
func say_banter(scene_id: String, situation: String, authored: Array) -> void:
	dialogue_active = true
	if AIDialogue.is_enabled() and not auto_advance:
		_dlg_panel.visible = true
		_dlg_plate.visible = false
		_dlg_text.text = "..."
		_dlg_text.visible_ratio = 1.0
		_dlg_hint.text = ""
		var lines: Array = await AIDialogue.banter_lines(scene_id, situation, authored)
		_dlg_hint.text = _continue_hint()
		await say(lines)
		return
	await say(authored)


## Full-screen story cards over black (prologue, chapter titles). Each card
## is a String; a card starting with "~" is a scripture verse.
func story_cards(cards: Array) -> void:
	dialogue_active = true
	_card_layer.visible = true
	var lbl: Label = _card_layer.get_node("Text")
	var hint: Label = _card_layer.get_node("Hint")
	hint.text = _continue_hint()
	for card: String in cards:
		var verse := card.begins_with("~")
		lbl.text = card.substr(1) if verse else card
		lbl.add_theme_font_override("font", UiTheme.font("italic" if verse else "regular"))
		lbl.add_theme_color_override("font_color", UiTheme.GOLD if verse else UiTheme.PARCHMENT)
		lbl.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(lbl, "modulate:a", 1.0, 0.6)
		_dlg_waiting = true
		if auto_advance:
			await get_tree().create_timer(0.05).timeout
			_dlg_waiting = false
		else:
			await dialogue_finished
		t.kill()
	var out := create_tween()
	out.tween_property(_card_layer, "modulate:a", 0.0, 0.6)
	await out.finished
	_card_layer.visible = false
	_card_layer.modulate.a = 1.0
	dialogue_active = false
	_dlg_closed_ms = Time.get_ticks_msec()


## True when the field may accept an interact press.
func can_interact() -> bool:
	return not dialogue_active and not _transitioning and not menu_open and Time.get_ticks_msec() - _dlg_closed_ms > 300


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
	return "(A)" if using_pad else "E / Enter"


func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_active or not _dlg_waiting:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _dlg_panel.visible and _dlg_text.visible_ratio < 1.0:
			_dlg_text.visible_ratio = 1.0
		else:
			_dlg_waiting = false
			dialogue_finished.emit()


# --- shared UI helpers ------------------------------------------------------------

static func panel_style(_bg: Color = Color(), _border: Color = Color()) -> StyleBox:
	return UiTheme.frame("panel")


static func bar(fill: Color, size: Vector2) -> ProgressBar:
	return UiTheme.bar(fill, size)


static func label(text: String, size: int = 28, color: Color = UiTheme.PARCHMENT) -> Label:
	return UiTheme.label(text, size, color)


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 50
	add_child(_ui)

	_dlg_panel = PanelContainer.new()
	_dlg_panel.add_theme_stylebox_override("panel", UiTheme.frame("panel"))
	_dlg_panel.anchor_left = 0.14
	_dlg_panel.anchor_right = 0.86
	_dlg_panel.anchor_top = 0.75
	_dlg_panel.anchor_bottom = 0.96
	_dlg_panel.visible = false
	_ui.add_child(_dlg_panel)
	var vb := VBoxContainer.new()
	_dlg_panel.add_child(vb)
	_dlg_text = UiTheme.label("", 34)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_dlg_text)
	_dlg_choices = HBoxContainer.new()
	_dlg_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_dlg_choices.add_theme_constant_override("separation", 24)
	_dlg_choices.visible = false
	vb.add_child(_dlg_choices)
	_dlg_hint = UiTheme.label(_continue_hint(), 24, UiTheme.DIM)
	_dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_dlg_hint)
	# The speaker's name sits on a plate over the frame's top edge.
	_dlg_plate = PanelContainer.new()
	_dlg_plate.add_theme_stylebox_override("panel", UiTheme.frame("plate"))
	_dlg_plate.anchor_left = 0.16
	_dlg_plate.anchor_top = 0.75
	_dlg_plate.offset_top = -34
	_dlg_plate.visible = false
	_ui.add_child(_dlg_plate)
	_dlg_speaker = UiTheme.label("", 32, UiTheme.GOLD, "bold")
	_dlg_plate.add_child(_dlg_speaker)
	_dlg_panel.visibility_changed.connect(func() -> void:
		if not _dlg_panel.visible:
			_dlg_plate.visible = false)

	_card_layer = Control.new()
	_card_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_layer.visible = false
	_card_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_card_layer)
	var black := ColorRect.new()
	black.color = Color(0.01, 0.005, 0.01)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_layer.add_child(black)
	var text := UiTheme.label("", 40)
	text.name = "Text"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.anchor_left = 0.18
	text.anchor_right = 0.82
	text.anchor_top = 0.2
	text.anchor_bottom = 0.8
	_card_layer.add_child(text)
	var hint := UiTheme.label("", 24, UiTheme.DIM)
	hint.name = "Hint"
	hint.anchor_left = 0.0
	hint.anchor_right = 0.95
	hint.anchor_top = 0.9
	hint.anchor_bottom = 0.95
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_card_layer.add_child(hint)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_fade)
