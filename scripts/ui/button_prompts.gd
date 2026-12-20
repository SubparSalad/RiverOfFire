extends RefCounted
## Button prompts (rule 4, controller first): the name of the key or pad
## button bound to an action, read from the InputMap so a rebinding shows at
## once, in the labels of the pad the player last touched. Pad buttons are
## positional (the bottom face button is JOY_BUTTON_A on every pad), so each
## family names the same index its own way.
##
## EB Garamond has no circles, squares or triangles: PlayStation face buttons
## are named in words.

## Families: "xbox" (also any pad we cannot name), "playstation", "nintendo",
## "deck" (the Steam Deck's own controls).
const FAMILIES := ["xbox", "playstation", "nintendo", "deck"]

const PAD_NAMES := {
	"xbox": {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_GUIDE: "Guide",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_MISC1: "Share",
	},
	"playstation": {
		JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
		JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_GUIDE: "PS",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_TOUCHPAD: "Touchpad",
		JOY_BUTTON_MISC1: "Mute",
	},
	"nintendo": {
		JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X",
		JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
		JOY_BUTTON_BACK: "Minus", JOY_BUTTON_START: "Plus", JOY_BUTTON_GUIDE: "Home",
		JOY_BUTTON_LEFT_STICK: "L-stick press", JOY_BUTTON_RIGHT_STICK: "R-stick press",
		JOY_BUTTON_MISC1: "Capture",
	},
	"deck": {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
		JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_GUIDE: "Steam",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	},
}
const DPAD := {
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}
const TRIGGERS := {
	"xbox": ["LT", "RT"], "playstation": ["L2", "R2"], "nintendo": ["ZL", "ZR"], "deck": ["L2", "R2"],
}

## Hint names that are not one action: [keyboard template, pad template].
## %s names come from the actions listed after them.
const COMPOSITE := {
	"move": ["WASD", "L-stick"],
	"switch": [["%s / %s", "switch_prev", "switch_next"], ["%s + %s / %s", "switch_mod", "art_1", "art_2"]],
	"target": [["%s / %s", "target_next", "target_nearest"], ["R-stick / %s", "target_nearest"]],
}
## Hint names that read another action.
const ALIAS := {"confirm": "ui_accept", "cancel": "ui_cancel", "menu": "pause"}


## The family of a pad from its name and USB vendor.
static func family_of(device: int) -> String:
	var name := Input.get_joy_name(device).to_lower()
	var info: Dictionary = Input.get_joy_info(device)
	var vendor := int(info.get("vendor_id", 0))
	return family_from(name, vendor)


static func family_from(name: String, vendor: int) -> String:
	name = name.to_lower()
	if name.contains("steam deck"):
		return "deck"
	if vendor == 0x054c or name.contains("playstation") or name.contains("dualshock") \
			or name.contains("dualsense") or name.contains("ps3") or name.contains("ps4") \
			or name.contains("ps5") or name.contains("sony"):
		return "playstation"
	if vendor == 0x057e or name.contains("nintendo") or name.contains("switch") \
			or name.contains("joy-con") or name.contains("pro controller"):
		return "nintendo"
	return "xbox"


## The prompt for a hint name or action, e.g. "(A)", "(Cross)", "E / Enter".
static func label(action: String, pad: bool, family: String) -> String:
	if action == "flee":
		return "Hold " + label("flee_press", pad, family)
	if action == "flee_press":
		action = "flee"
	if COMPOSITE.has(action):
		var spec = COMPOSITE[action][1 if pad else 0]
		if spec is String:
			return spec if not pad else "(%s)" % spec
		var names: Array = []
		for a: String in (spec as Array).slice(1):
			names.append(_bare(a, pad, family))
		var s := String(spec[0]) % names
		return "(%s)" % s if pad else s
	var bare := _bare(ALIAS.get(action, action), pad, family)
	return "(%s)" % bare if pad else bare


## One action's binding without brackets; keyboard shows up to two keys.
static func _bare(action: String, pad: bool, family: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	var keys: Array[String] = []
	for ev: InputEvent in InputMap.action_get_events(action):
		if pad:
			var n := pad_event_name(ev, family)
			if n != "":
				return n
		elif ev is InputEventKey:
			var n := key_name(ev as InputEventKey)
			if n != "" and not keys.has(n):
				keys.append(n)
				if keys.size() == 2:
					break
	if pad:
		return "?"
	return " / ".join(keys) if not keys.is_empty() else "?"


static func pad_event_name(ev: InputEvent, family: String) -> String:
	if not PAD_NAMES.has(family):
		family = "xbox"
	if ev is InputEventJoypadButton:
		var i := (ev as InputEventJoypadButton).button_index
		if DPAD.has(i):
			return DPAD[i]
		return String(PAD_NAMES[family].get(i, "Button %d" % i))
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		match m.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return TRIGGERS[family][0]
			JOY_AXIS_TRIGGER_RIGHT:
				return TRIGGERS[family][1]
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				return "L-stick"
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				return "R-stick"
	return ""


## A key's name on the player's own layout, keypad keys skipped (they repeat
## the main keys).
static func key_name(ev: InputEventKey) -> String:
	var code := ev.keycode
	if ev.physical_keycode != KEY_NONE:
		code = ev.physical_keycode
		# The headless server (tests, CI) has no keyboard layout to ask.
		if DisplayServer.get_name() != "headless":
			var mapped := DisplayServer.keyboard_get_keycode_from_physical(ev.physical_keycode)
			if mapped != KEY_NONE:
				code = mapped
	if code == KEY_NONE or (code >= KEY_KP_MULTIPLY and code <= KEY_KP_9) or code == KEY_KP_ENTER:
		return ""
	match code:
		KEY_ESCAPE:
			return "Esc"
		KEY_BACKSPACE:
			return "Backspace"
		KEY_CTRL:
			return "Ctrl"
	return OS.get_keycode_string(code)
