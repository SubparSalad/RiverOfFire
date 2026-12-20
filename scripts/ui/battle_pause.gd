extends CanvasLayer
## The battle's pause menu (combat spec, buttons: Menu [Options] "Full pause
## with status, settings, retry"). Start / Esc opens it during a fight; it
## stops the battle, shows each member's HP and Vigor, and offers Resume,
## Retry, Options and Quit to Title. Every row is a button, so a pad drives it.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")

var battle
var _panel: PanelContainer
var _status: VBoxContainer
var _buttons: VBoxContainer
var _options: CampMenu
var _confirm_quit := false
var _was_time_scale := 1.0
var _opened_frame := -1


func setup(b) -> void:
	battle = b
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.015, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.name = "PausePanel"
	_panel.anchor_left = 0.34
	_panel.anchor_right = 0.66
	_panel.anchor_top = 0.2
	_panel.anchor_bottom = 0.8
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)
	var title := UiTheme.title_label("PAUSED", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_status = VBoxContainer.new()
	_status.name = "Status"
	v.add_child(_status)
	_buttons = VBoxContainer.new()
	_buttons.name = "Buttons"
	_buttons.add_theme_constant_override("separation", 6)
	v.add_child(_buttons)
	_add("Resume", close)
	_add("Retry", _retry)
	_add("Options", _open_options)
	_add("Quit to Title", _quit)
	var hint := UiTheme.label("", 24, UiTheme.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GameState.live_hint(hint, func() -> String:
		return "%s  Choose     %s  Resume" % [GameState.btn("confirm"), GameState.btn("cancel")])
	v.add_child(hint)
	_options = CampMenu.new()
	add_child(_options)
	_options.closed.connect(func() -> void:
		GameState.menu_open = true
		_focus("Options"))


func _add(text: String, cb: Callable) -> void:
	var b := UiTheme.button(text, 30)
	b.name = text.replace(" ", "")
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void: Sfx.play("tick", 1.0, -10.0))
	_buttons.add_child(b)


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	_opened_frame = Engine.get_process_frames()
	_confirm_quit = false
	(_buttons.get_node("QuittoTitle") as Button).text = "Quit to Title"
	_was_time_scale = Engine.time_scale
	get_tree().paused = true
	GameState.menu_open = true
	Sfx.play("open", 1.0, -6.0)
	for c in _status.get_children():
		c.queue_free()
	for f in battle.party:
		var line := UiTheme.label("%s    HP %d / %d    Vigor %d" % [f.display_name, f.hp, f.max_hp, int(f.vigor)], 26,
			UiTheme.PARCHMENT if f.is_alive() else UiTheme.DIM)
		_status.add_child(line)
	_focus("Resume")


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Engine.time_scale = _was_time_scale
	GameState.menu_open = false


func _focus(button: String) -> void:
	(_buttons.get_node(button) as Button).grab_focus.call_deferred()


func _retry() -> void:
	close()
	GameState.retry_battle()


func _open_options() -> void:
	_options.open_options_only()


## Quitting loses the fight's progress: the first press asks, the second goes.
func _quit() -> void:
	var b := _buttons.get_node("QuittoTitle") as Button
	if not _confirm_quit:
		_confirm_quit = true
		b.text = "Quit to Title?  Press again"
		return
	close()
	GameState.return_to_title()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _options.is_open():
		return
	# The press that opened the menu must not close it in the same frame.
	if Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
