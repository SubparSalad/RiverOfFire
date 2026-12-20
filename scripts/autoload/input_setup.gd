extends Node
## Registers the game's input actions at startup, so keyboard and gamepad
## bindings live in one readable place instead of a long block in project.godot.
## The Controls page rebinds them through rebind(); the player's changes are
## stored in Settings ("controls/bindings") and laid over these by
## apply_bindings().

## Layout from the combat spec: controller first (Xbox / Steam Deck labels),
## keyboard as fallback. Every binding can be remapped later through InputMap.
const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"attack": [KEY_J],
	"backstep": [KEY_K],
	"prayer_ring": [KEY_SPACE],
	"art_1": [KEY_U],
	"art_2": [KEY_I],
	"switch_prev": [KEY_Q],
	"switch_next": [KEY_E],
	"target_next": [KEY_F],
	"target_nearest": [KEY_R],
	"interact": [KEY_E, KEY_ENTER],
	"toggle_ps1": [KEY_F2],
	"flee": [KEY_L],
	"minimap": [KEY_M],
	"pause": [KEY_ESCAPE, KEY_TAB],
	# Dialogue (content scope, quality of life): hold to fast-forward, press to
	# skip a scene. Neither key is used anywhere else.
	"fast_forward": [KEY_CTRL],
	"skip_scene": [KEY_BACKSPACE],
}

const PADS := {
	"attack": [JOY_BUTTON_A],
	"backstep": [JOY_BUTTON_B],
	"prayer_ring": [JOY_BUTTON_X],
	"art_1": [JOY_BUTTON_LEFT_SHOULDER],
	"art_2": [JOY_BUTTON_RIGHT_SHOULDER],
	"target_nearest": [JOY_BUTTON_RIGHT_STICK],
	"interact": [JOY_BUTTON_A],
	"pause": [JOY_BUTTON_START],
	"flee": [JOY_BUTTON_BACK],
	"minimap": [JOY_BUTTON_BACK],
	"move_left": [JOY_BUTTON_DPAD_LEFT],
	"move_right": [JOY_BUTTON_DPAD_RIGHT],
	"move_up": [JOY_BUTTON_DPAD_UP],
	"move_down": [JOY_BUTTON_DPAD_DOWN],
	# RB is art_2 and Back is flee / minimap, but no dialogue plays in battle
	# and the minimap ignores Back while a conversation is up.
	"fast_forward": [JOY_BUTTON_RIGHT_SHOULDER],
	"skip_scene": [JOY_BUTTON_BACK],
}

## [axis, direction]. RT is the switch modifier: hold it and press LB / RB.
const AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"switch_mod": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"target_next": [JOY_AXIS_RIGHT_X, 1.0],
	"target_prev": [JOY_AXIS_RIGHT_X, -1.0],
}

## Menus: the built-in ui_* actions also answer to the pad and the left stick,
## so every menu works on a Steam Deck without a mouse.
const UI_PADS := {
	"ui_accept": [JOY_BUTTON_A],
	"ui_cancel": [JOY_BUTTON_B],
	"ui_up": [JOY_BUTTON_DPAD_UP],
	"ui_down": [JOY_BUTTON_DPAD_DOWN],
	"ui_left": [JOY_BUTTON_DPAD_LEFT],
	"ui_right": [JOY_BUTTON_DPAD_RIGHT],
}
const UI_AXES := {
	"ui_up": [JOY_AXIS_LEFT_Y, -1.0],
	"ui_down": [JOY_AXIS_LEFT_Y, 1.0],
	"ui_left": [JOY_AXIS_LEFT_X, -1.0],
	"ui_right": [JOY_AXIS_LEFT_X, 1.0],
}
const UI_KEYS := {
	"ui_accept": [KEY_J, KEY_E],
	"ui_cancel": [KEY_K],
	"ui_up": [KEY_W],
	"ui_down": [KEY_S],
	"ui_left": [KEY_A],
	"ui_right": [KEY_D],
}


func _enter_tree() -> void:
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for key: int in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	for action: String in PADS:
		for button: int in PADS[action]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = button
			InputMap.action_add_event(action, ev)
	for action: String in AXES:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		var ev := InputEventJoypadMotion.new()
		ev.axis = AXES[action][0]
		ev.axis_value = AXES[action][1]
		InputMap.action_add_event(action, ev)
	for action: String in UI_PADS:
		for button: int in UI_PADS[action]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = button
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)
	for action: String in UI_AXES:
		var ev := InputEventJoypadMotion.new()
		ev.axis = UI_AXES[action][0]
		ev.axis_value = UI_AXES[action][1]
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)
	for action: String in UI_KEYS:
		for key: int in UI_KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)


# --- rebinding (options screen, Controls page) ----------------------------------

## The actions the player can rebind, in the order the Controls page lists
## them: [action, label].
const REBINDABLE := [
	["move_up", "Move up"],
	["move_down", "Move down"],
	["move_left", "Move left"],
	["move_right", "Move right"],
	["attack", "Attack"],
	["backstep", "Backstep (Stand Firm)"],
	["prayer_ring", "Prayer ring"],
	["art_1", "Art 1"],
	["art_2", "Art 2"],
	["switch_prev", "Switch to previous"],
	["switch_next", "Switch to next"],
	["target_next", "Next target"],
	["target_nearest", "Nearest target"],
	["interact", "Interact / talk"],
	["flee", "Flee (hold)"],
	["minimap", "Map"],
	["pause", "Camp menu"],
	["fast_forward", "Fast-forward dialogue"],
	["skip_scene", "Skip scene"],
	["toggle_ps1", "PS1 mode toggle"],
]

## Where each action is read. Two actions may share an input only when they
## never share a place (pad A is attack in battle and interact in the field);
## "all" is read everywhere. A rebind that takes another action's input in a
## shared place swaps it, so nothing is left unbound.
const CONTEXTS := {
	"move_up": ["battle", "field"], "move_down": ["battle", "field"],
	"move_left": ["battle", "field"], "move_right": ["battle", "field"],
	"attack": ["battle"], "backstep": ["battle"], "prayer_ring": ["battle"],
	"art_1": ["battle"], "art_2": ["battle"], "switch_prev": ["battle"],
	"switch_next": ["battle"], "target_next": ["battle"], "target_nearest": ["battle"],
	"flee": ["battle"], "interact": ["field", "dialogue"], "minimap": ["field"],
	"fast_forward": ["dialogue"], "skip_scene": ["dialogue"],
	"pause": ["all"], "toggle_ps1": ["all"],
}

## Pad button names per glyph style, by JoyButton index (0..20).
const PAD_NAMES := {
	"xbox": ["A", "B", "X", "Y", "Back", "Guide", "Start", "L3", "R3", "LB", "RB",
		"D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right", "Share", "P1", "P2", "P3", "P4", "Touchpad"],
	"playstation": ["Cross", "Circle", "Square", "Triangle", "Create", "PS", "Options", "L3", "R3", "L1", "R1",
		"D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right", "Mute", "P1", "P2", "P3", "P4", "Touchpad"],
	"deck": ["A", "B", "X", "Y", "View", "Steam", "Menu", "L3", "R3", "L1", "R1",
		"D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right", "Quick access", "L4", "R4", "L5", "R5", "Trackpad"],
}
const TRIGGER_NAMES := {"xbox": ["LT", "RT"], "playstation": ["L2", "R2"], "deck": ["L2", "R2"]}

## Actions whose stick axes take the player's deadzone.
const MOVE_AXES := ["move_left", "move_right", "move_up", "move_down"]
const UI_AXIS_ACTIONS := ["ui_left", "ui_right", "ui_up", "ui_down"]
## Menus never answer to less of a stick push than this (the engine's 0.5),
## so a small deadzone for walking does not make menus skip rows.
const UI_MIN_DEADZONE := 0.5

## action -> Array of the default InputEvents, taken after _enter_tree.
var _defaults := {}


func _ready() -> void:
	_snapshot_defaults()


func _snapshot_defaults() -> void:
	if not _defaults.is_empty():
		return
	for row: Array in REBINDABLE:
		var action: String = row[0]
		var evs: Array = []
		if InputMap.has_action(action):
			for ev: InputEvent in InputMap.action_get_events(action):
				evs.append(ev.duplicate())
		_defaults[action] = evs


static func _is_family(ev: InputEvent, pad: bool) -> bool:
	return ev is InputEventJoypadButton if pad else ev is InputEventKey


static func _key_code(ev: InputEventKey) -> int:
	return ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode


static func _code(ev: InputEvent) -> int:
	if ev is InputEventKey:
		return _key_code(ev as InputEventKey)
	if ev is InputEventJoypadButton:
		return (ev as InputEventJoypadButton).button_index
	return -1


static func _make(code: int, pad: bool) -> InputEvent:
	if pad:
		var b := InputEventJoypadButton.new()
		b.button_index = code as JoyButton
		return b
	var k := InputEventKey.new()
	k.physical_keycode = code as Key
	return k


## The bound codes of one family (physical keycodes or JoyButtons), in order.
func codes(action: String, pad: bool) -> Array:
	var out: Array = []
	if not InputMap.has_action(action):
		return out
	for ev: InputEvent in InputMap.action_get_events(action):
		if _is_family(ev, pad):
			var c := _code(ev)
			if c >= 0 and not out.has(c):
				out.append(c)
	return out


func default_codes(action: String, pad: bool) -> Array:
	_snapshot_defaults()
	var out: Array = []
	for ev: InputEvent in _defaults.get(action, []):
		if _is_family(ev, pad):
			var c := _code(ev)
			if not out.has(c):
				out.append(c)
	return out


func _set_family(action: String, pad: bool, list: Array) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if _is_family(ev, pad):
			InputMap.action_erase_event(action, ev)
	for c: int in list:
		InputMap.action_add_event(action, _make(c, pad))


## Applies the player's rebinds (Settings "controls/bindings") over the
## defaults above, and the stick deadzone. Joypad axis events are never
## touched: the stick always moves and the triggers stay modifiers.
func apply_bindings() -> void:
	_snapshot_defaults()
	var settings := get_node_or_null("/root/Settings")
	var bindings: Dictionary = {}
	var dz := 0.25
	if settings:
		var b: Variant = settings.get_value("controls/bindings")
		if b is Dictionary:
			bindings = b
		dz = clampf(float(settings.get_value("controls/deadzone")), 0.05, 0.6)
	for row: Array in REBINDABLE:
		var action: String = row[0]
		if not InputMap.has_action(action):
			continue
		var entry: Dictionary = bindings.get(action, {}) if bindings.get(action) is Dictionary else {}
		for pad: bool in [false, true]:
			var fam := "pads" if pad else "keys"
			var list: Array = default_codes(action, pad)
			if entry.get(fam) is Array:
				list = []
				for c: Variant in entry[fam]:
					if (c is int or c is float) and not list.has(int(c)):
						list.append(int(c))
			_set_family(action, pad, list)
	for action: String in MOVE_AXES:
		if InputMap.has_action(action):
			InputMap.action_set_deadzone(action, dz)
	for action: String in UI_AXIS_ACTIONS:
		if InputMap.has_action(action):
			InputMap.action_set_deadzone(action, maxf(dz, UI_MIN_DEADZONE))


func _shares_place(a: String, b: String) -> bool:
	var ca: Array = CONTEXTS.get(a, ["all"])
	var cb: Array = CONTEXTS.get(b, ["all"])
	if ca.has("all") or cb.has("all"):
		return true
	for c: String in ca:
		if cb.has(c):
			return true
	return false


static func is_rebindable(action: String) -> bool:
	for row: Array in REBINDABLE:
		if row[0] == action:
			return true
	return false


## Binds `ev` (an InputEventKey or InputEventJoypadButton) as the action's
## first input of that family; any other inputs of the family stay (arrows
## beside WASD). If another rebindable action read in the same place already
## has the input, that action takes this one's old first input instead.
## Stores the result in Settings and applies it. Returns false for an event
## it cannot bind.
func rebind(action: String, ev: InputEvent) -> bool:
	if not is_rebindable(action) or not (ev is InputEventKey or ev is InputEventJoypadButton):
		return false
	var pad := ev is InputEventJoypadButton
	var code := _code(ev)
	if code <= 0 and not pad:
		return false
	var fam := "pads" if pad else "keys"
	var settings := get_node_or_null("/root/Settings")
	var bindings: Dictionary = {}
	if settings and settings.get_value("controls/bindings") is Dictionary:
		bindings = (settings.get_value("controls/bindings") as Dictionary).duplicate(true)
	var mine := codes(action, pad)
	var old: int = mine[0] if mine.size() > 0 else -1
	if old == code:
		return true
	mine.erase(code)
	if mine.is_empty():
		mine.append(code)
	else:
		mine[0] = code
	var changed := {action: mine}
	for row: Array in REBINDABLE:
		var other: String = row[0]
		if other == action or not _shares_place(action, other):
			continue
		var theirs := codes(other, pad)
		var at := theirs.find(code)
		if at == -1:
			continue
		if old >= 0 and not theirs.has(old):
			theirs[at] = old
		else:
			theirs.remove_at(at)
		changed[other] = theirs
	for a: String in changed:
		var entry: Dictionary = bindings.get(a, {}) if bindings.get(a) is Dictionary else {}
		if changed[a] == default_codes(a, pad):
			entry.erase(fam)
		else:
			entry[fam] = changed[a]
		if entry.is_empty():
			bindings.erase(a)
		else:
			bindings[a] = entry
	if settings:
		settings.set_value("controls/bindings", bindings)
	else:
		for a: String in changed:
			_set_family(a, pad, changed[a])
	return true


## Puts every action back on its default keys and buttons.
func reset_bindings() -> void:
	var settings := get_node_or_null("/root/Settings")
	if settings:
		settings.set_value("controls/bindings", {})
	else:
		apply_bindings()


## True when the player has rebound this action's keys (pad false) or pad
## buttons (pad true).
func is_rebound(action: String, pad: bool) -> bool:
	return codes(action, pad) != default_codes(action, pad)


## A pad glyph style for a style that may be "keyboard" or "auto".
static func pad_style(style: String) -> String:
	if PAD_NAMES.has(style):
		return style
	return "deck" if OS.get_environment("SteamDeck") == "1" else "xbox"


static func key_name(code: int) -> String:
	match code:
		KEY_ESCAPE:
			return "Esc"
		KEY_CTRL:
			return "Ctrl"
	return OS.get_keycode_string(code as Key)


static func pad_name(button: int, style: String) -> String:
	var names: Array = PAD_NAMES[pad_style(style)]
	if button >= 0 and button < names.size():
		return names[button]
	return "Button %d" % button


static func trigger_name(right: bool, style: String) -> String:
	return TRIGGER_NAMES[pad_style(style)][1 if right else 0]


## A readable name for a key, a pad button or a pad axis in a glyph style
## ("xbox", "playstation", "deck"; keys ignore the style).
static func event_label(ev: InputEvent, style: String) -> String:
	if ev is InputEventKey:
		return key_name(_key_code(ev as InputEventKey))
	if ev is InputEventJoypadButton:
		return pad_name((ev as InputEventJoypadButton).button_index, style)
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		match m.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return trigger_name(false, style)
			JOY_AXIS_TRIGGER_RIGHT:
				return trigger_name(true, style)
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				return "L-stick"
			_:
				return "R-stick"
	return "?"


## The action's first key (pad false) or pad button (pad true) as text, or
## "Unbound". For pads the style picks the glyph names.
func binding_text(action: String, pad: bool, style: String = "") -> String:
	var list := codes(action, pad)
	if list.is_empty():
		return "Unbound"
	return pad_name(list[0], style) if pad else key_name(list[0])


# --- vibration -------------------------------------------------------------------

## Rumbles the first pad, scaled by the Vibration setting; nothing at 0.
func rumble(weak: float, strong: float, secs: float) -> void:
	var settings := get_node_or_null("/root/Settings")
	var k := 1.0
	if settings:
		k = clampf(float(settings.get_value("controls/vibration")), 0.0, 1.0)
	if k <= 0.0 or secs <= 0.0:
		return
	Input.start_joy_vibration(0, clampf(weak * k, 0.0, 1.0), clampf(strong * k, 0.0, 1.0), secs)
