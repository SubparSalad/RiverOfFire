extends VBoxContainer
class_name ControlsPage
## The Controls page of the options screen: button prompts, vibration, stick
## deadzone, hold-to-toggle, and a rebind row (keyboard and controller) for
## every action in InputSetup.REBINDABLE. Controller first: every control
## takes focus, ui_left / ui_right step a value, ui_accept presses.
##
## Rebinding: pressing a binding button "listens" for the next key (keyboard
## column) or pad button (controller column). Esc, a press from the other
## device or LISTEN_SECS of nothing cancels, so no button can soft-lock the
## pad. While `listening` is true the options screen must not close on
## ui_cancel: the press is being bound.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

signal binding_changed(action: String)
signal listening_changed(on: bool)

const LISTEN_SECS := 5.0
## Presses this soon after a capture are eaten too (the captured button's
## release, a bounce), so they do not press the focused button.
const SWALLOW_MS := 250
const FONT := 28
const LABEL_W := 400
const BIND_W := 300

## True while a binding button waits for a press.
var listening := false
## action -> its keyboard / controller Button.
var key_buttons := {}
var pad_buttons := {}

var _listen_action := ""
var _listen_pad := false
var _listen_btn: Button
var _listen_left := 0.0
var _swallow_until := 0
var _prompts_btn: Button
var _vib_btn: Button
var _dz_btn: Button
var _hold_btn: Button
var _reset_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 8)
	add_child(UiTheme.label("Controller and keyboard", 30, UiTheme.GOLD, "bold"))
	_prompts_btn = _option_row("Button prompts", _step_prompts)
	_vib_btn = _option_row("Vibration", _step_vibration)
	_dz_btn = _option_row("Stick deadzone", _step_deadzone)
	_hold_btn = _option_row("Held actions", _step_hold)

	add_child(HSeparator.new())
	add_child(UiTheme.label("Bindings", 30, UiTheme.GOLD, "bold"))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var h1 := UiTheme.label("Action", 24, UiTheme.DIM)
	h1.custom_minimum_size.x = LABEL_W
	head.add_child(h1)
	var h2 := UiTheme.label("Keyboard", 24, UiTheme.DIM)
	h2.custom_minimum_size.x = BIND_W
	head.add_child(h2)
	head.add_child(UiTheme.label("Controller", 24, UiTheme.DIM))
	add_child(head)
	for row: Array in InputSetup.REBINDABLE:
		var action: String = row[0]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		var l := UiTheme.label(String(row[1]), FONT)
		l.custom_minimum_size.x = LABEL_W
		line.add_child(l)
		var kb := UiTheme.button("", FONT)
		kb.custom_minimum_size.x = BIND_W
		kb.pressed.connect(start_listening.bind(action, false))
		line.add_child(kb)
		var pb := UiTheme.button("", FONT)
		pb.custom_minimum_size.x = BIND_W
		pb.pressed.connect(start_listening.bind(action, true))
		line.add_child(pb)
		key_buttons[action] = kb
		pad_buttons[action] = pb
		add_child(line)

	add_child(HSeparator.new())
	_reset_btn = UiTheme.button("Reset controls to defaults", FONT)
	_reset_btn.pressed.connect(_on_reset)
	add_child(_reset_btn)
	add_child(UiTheme.label("Menus always use the stock buttons as well, so a rebind never locks you out.", 24, UiTheme.DIM))
	refresh()


## The first control, for the options screen to focus.
func first_focus() -> Control:
	return _prompts_btn


func _option_row(text: String, step: Callable) -> Button:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	var l := UiTheme.label(text, FONT)
	l.custom_minimum_size.x = LABEL_W
	line.add_child(l)
	var b := UiTheme.button("", FONT)
	b.custom_minimum_size.x = BIND_W * 2
	b.pressed.connect(step.bind(1))
	b.gui_input.connect(_on_option_input.bind(b, step))
	line.add_child(b)
	add_child(line)
	return b


func _on_option_input(event: InputEvent, b: Button, step: Callable) -> void:
	if event.is_action_pressed("ui_left", true):
		step.call(-1)
		b.accept_event()
	elif event.is_action_pressed("ui_right", true):
		step.call(1)
		b.accept_event()


# --- option rows ---------------------------------------------------------------

func _step_prompts(dir: int) -> void:
	var cur := String(Settings.get_value("controls/prompts"))
	var i := 0
	for n in Settings.PROMPTS.size():
		if Settings.PROMPTS[n][0] == cur:
			i = n
	i = wrapi(i + dir, 0, Settings.PROMPTS.size())
	Settings.set_value("controls/prompts", Settings.PROMPTS[i][0])
	refresh()


func _step_vibration(dir: int) -> void:
	var v: float = Settings.get_value("controls/vibration")
	v = clampf(snappedf(v + 0.1 * dir, 0.1), 0.0, 1.0)
	Settings.set_value("controls/vibration", v)
	if v > 0.0:
		InputSetup.rumble(0.3, 0.5, 0.2)
	refresh()


func _step_deadzone(dir: int) -> void:
	var v: float = Settings.get_value("controls/deadzone")
	v = clampf(snappedf(v + 0.05 * dir, 0.05), 0.05, 0.6)
	Settings.set_value("controls/deadzone", v)
	refresh()


func _step_hold(_dir: int) -> void:
	Settings.set_value("controls/hold_toggle", not bool(Settings.get_value("controls/hold_toggle")))
	refresh()


func _on_reset() -> void:
	cancel_listening()
	InputSetup.reset_bindings()
	refresh()
	binding_changed.emit("")


## The glyph style the controller column shows.
func _pad_style() -> String:
	return InputSetup.pad_style(Settings.prompt_style(true))


## Rewrites every value and binding button from Settings and the InputMap.
func refresh() -> void:
	if _prompts_btn == null:
		return
	var p := String(Settings.get_value("controls/prompts"))
	var label := p
	for row: Array in Settings.PROMPTS:
		if row[0] == p:
			label = row[1]
	_prompts_btn.text = "‹  %s  ›" % label
	_vib_btn.text = "‹  %d%%  ›" % roundi(100.0 * float(Settings.get_value("controls/vibration")))
	_dz_btn.text = "‹  %d%%  ›" % roundi(100.0 * float(Settings.get_value("controls/deadzone")))
	_hold_btn.text = "Press to toggle" if bool(Settings.get_value("controls/hold_toggle")) else "Hold"
	var style := _pad_style()
	for action: String in key_buttons:
		var kb: Button = key_buttons[action]
		var pb: Button = pad_buttons[action]
		if listening and action == _listen_action:
			continue
		kb.text = InputSetup.binding_text(action, false)
		pb.text = InputSetup.binding_text(action, true, style)


# --- listening -----------------------------------------------------------------

## Waits for the next key (pad false) or pad button (pad true) for the action.
func start_listening(action: String, pad: bool) -> void:
	if listening:
		cancel_listening()
	_listen_action = action
	_listen_pad = pad
	_listen_btn = pad_buttons[action] if pad else key_buttons[action]
	_listen_left = LISTEN_SECS
	listening = true
	_listen_btn.text = "Press a button..." if pad else "Press a key..."
	listening_changed.emit(true)


func cancel_listening() -> void:
	if not listening:
		return
	_stop_listening()
	refresh()


func _stop_listening() -> void:
	listening = false
	_swallow_until = Time.get_ticks_msec() + SWALLOW_MS
	listening_changed.emit(false)


## Offers an event to the listening button. Returns true when the event was
## used (bound or cancelled): the caller marks it handled.
func capture(event: InputEvent) -> bool:
	if not listening:
		return false
	var key := event as InputEventKey
	var joy := event as InputEventJoypadButton
	var mouse := event as InputEventMouseButton
	if key != null:
		if not key.pressed or key.echo:
			return true
		if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE or _listen_pad:
			cancel_listening()
			return true
		_bind(event)
		return true
	if joy != null:
		if not joy.pressed:
			return true
		if not _listen_pad:
			cancel_listening()
			return true
		_bind(event)
		return true
	if mouse != null:
		if mouse.pressed:
			cancel_listening()
		return true
	return false


func _bind(event: InputEvent) -> void:
	var action := _listen_action
	_stop_listening()
	InputSetup.rebind(action, event)
	refresh()
	binding_changed.emit(action)


func _input(event: InputEvent) -> void:
	if listening:
		if capture(event):
			get_viewport().set_input_as_handled()
		return
	if Time.get_ticks_msec() < _swallow_until and (event is InputEventKey or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not listening:
		return
	_listen_left -= delta
	if _listen_left <= 0.0:
		cancel_listening()
	elif _listen_btn:
		_listen_btn.text = ("Press a button...  %d" if _listen_pad else "Press a key...  %d") % ceili(_listen_left)


func _exit_tree() -> void:
	listening = false
	if Settings.changed.is_connected(_on_setting):
		Settings.changed.disconnect(_on_setting)


func _enter_tree() -> void:
	if not Settings.changed.is_connected(_on_setting):
		Settings.changed.connect(_on_setting)


func _on_setting(key: String, _value: Variant) -> void:
	if key.begins_with("controls/") and is_inside_tree():
		refresh()
