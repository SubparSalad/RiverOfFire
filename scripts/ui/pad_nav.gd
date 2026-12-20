extends Node
## Menu navigation on a pad (rule 4, controller first), for every screen at
## once. GameState adds one at startup.
##
## - Held D-pad or stick repeats a menu move, the way a held key already does
##   (the engine repeats keys but not pad buttons or axes).
## - If the focused control vanished (a page rebuilt, a panel closed), the
##   next menu press focuses the last control that had focus and is still
##   shown, so a pad is never left with nothing selected.
## - The right stick scrolls the scroll box around the focused control
##   (quest text, the dialogue log, an ending card).
## - When the pad in use is unplugged during play, the game pauses through the
##   scene's own pause action, so the camp menu opens and waits.

const DIRS := ["ui_up", "ui_down", "ui_left", "ui_right"]
## Seconds before a held direction starts repeating, then between repeats.
const REPEAT_DELAY := 0.4
const REPEAT_RATE := 0.08
## Pixels a second at full right-stick tilt.
const SCROLL_SPEED := 1400.0
const STICK_DEAD := 0.3

## The direction a pad is holding ("" when none), its device, and the clock.
var held := ""
var _held_device := 0
var _held_time := 0.0
var _next_repeat := 0.0
var _last_focus: Control
## The pad that sent the last pad input (-1 after the keyboard), so only
## losing the pad in the player's hands pauses.
var _pad_in_use := -1
## Counts repeats sent, for the smoke test.
var repeats := 0
## Counts pauses sent on an unplug, for the smoke test.
var pauses_sent := 0
## Tests turn this off to count pauses without opening a menu.
var send_pause := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _on_focus_changed(c: Control) -> void:
	_last_focus = c


func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventKey):
		return
	var nav := false
	for a: String in DIRS + ["ui_accept"]:
		if event.is_action_pressed(a):
			nav = true
	if nav:
		_recover_focus()
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		_pad_in_use = -1
		return
	if event is InputEventJoypadButton or absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		_pad_in_use = event.device
	for a: String in DIRS:
		if event.is_action_pressed(a):
			held = a
			_held_device = event.device
			_held_time = 0.0
			_next_repeat = REPEAT_DELAY
		elif event.is_action_released(a) and held == a:
			held = ""


## Gives focus back when nothing has it but a menu is showing.
func _recover_focus() -> void:
	var vp := get_viewport()
	if vp.gui_get_focus_owner() != null:
		return
	if is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree() \
			and _last_focus.focus_mode != Control.FOCUS_NONE:
		_last_focus.grab_focus()
		vp.set_input_as_handled()


func _process(delta: float) -> void:
	# Real time: the tree may be paused or slowed by the Prayer ring.
	var dt := delta / maxf(Engine.time_scale, 0.001)
	if held != "":
		if get_viewport().gui_get_focus_owner() == null:
			held = ""
		else:
			_held_time += dt
			if _held_time >= _next_repeat:
				_next_repeat += REPEAT_RATE
				var ev := InputEventAction.new()
				ev.action = held
				ev.pressed = true
				ev.device = _held_device
				repeats += 1
				Input.parse_input_event(ev)
	_scroll(dt)


func _scroll(dt: float) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f == null or not GameState.using_pad:
		return
	var y := 0.0
	for d: int in Input.get_connected_joypads():
		var v := Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)
		if absf(v) > absf(y):
			y = v
	if absf(y) < STICK_DEAD:
		return
	var n: Node = f
	while n != null and not (n is ScrollContainer):
		n = n.get_parent()
	if n == null:
		return
	var sc := n as ScrollContainer
	sc.scroll_vertical += int(y * SCROLL_SPEED * dt)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected or device != _pad_in_use:
		return
	held = ""
	_pad_in_use = -1
	if GameState.menu_open or GameState.dialogue_active or GameState.is_transitioning():
		return
	if get_tree().paused:
		return
	pauses_sent += 1
	if not send_pause:
		return
	var ev := InputEventAction.new()
	ev.action = "pause"
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()
	up.action = "pause"
	Input.parse_input_event(up)
