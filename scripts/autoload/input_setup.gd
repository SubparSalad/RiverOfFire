extends Node
## Registers the game's input actions at startup, so keyboard and gamepad
## bindings live in one readable place instead of a long block in project.godot.
## A rebinding menu can later overwrite these with InputMap calls.

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"attack": [KEY_J, KEY_Z],
	"gift_1": [KEY_K, KEY_X],
	"gift_2": [KEY_L, KEY_C],
	"dodge": [KEY_SPACE, KEY_SHIFT],
	"switch_member": [KEY_TAB, KEY_Q],
	"interact": [KEY_E, KEY_ENTER],
	"pause": [KEY_ESCAPE],
}

const PADS := {
	"attack": [JOY_BUTTON_A],
	"gift_1": [JOY_BUTTON_X],
	"gift_2": [JOY_BUTTON_Y],
	"dodge": [JOY_BUTTON_B],
	"switch_member": [JOY_BUTTON_RIGHT_SHOULDER],
	"interact": [JOY_BUTTON_A],
	"pause": [JOY_BUTTON_START],
	"move_left": [JOY_BUTTON_DPAD_LEFT],
	"move_right": [JOY_BUTTON_DPAD_RIGHT],
	"move_up": [JOY_BUTTON_DPAD_UP],
	"move_down": [JOY_BUTTON_DPAD_DOWN],
}

const AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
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
		var ev := InputEventJoypadMotion.new()
		ev.axis = AXES[action][0]
		ev.axis_value = AXES[action][1]
		InputMap.action_add_event(action, ev)
