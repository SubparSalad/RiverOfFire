extends Node
## Registers the game's input actions at startup, so keyboard and gamepad
## bindings live in one readable place instead of a long block in project.godot.
## A rebinding menu can later overwrite these with InputMap calls.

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
	"target_prev": [KEY_G],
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


## Frame and event of the last stick push that tap() let through, per stick
## direction ("device:axis:sign"), so move_down and ui_down on the same stick
## share one push.
static var _tap_frame: Dictionary = {}
static var _tap_event: Dictionary = {}


## Like event.is_action_pressed(action) for one-step menu moves, but a stick
## counts once per push: every analog motion event past the deadzone reads as
## pressed, so one flick would otherwise step a menu dozens of times. Several
## handlers (or several actions on the same stick) may ask about the same
## event; each gets the same answer.
static func tap(event: InputEvent, action: StringName) -> bool:
	if not event.is_action_pressed(action):
		return false
	var jm := event as InputEventJoypadMotion
	if jm == null:
		return true
	var key := "%d:%d:%d" % [jm.device, jm.axis, signi(int(signf(jm.axis_value)))]
	var id := event.get_instance_id()
	if _tap_event.get(key, 0) == id:
		return true
	var frame := Engine.get_process_frames()
	if not Input.is_action_just_pressed(action) or _tap_frame.get(key, -1) == frame:
		return false
	_tap_frame[key] = frame
	_tap_event[key] = id
	return true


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
