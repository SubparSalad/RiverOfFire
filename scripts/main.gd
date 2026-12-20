extends Control
## Title screen: the Gates of Hades in firelight behind a gothic menu.
## New Game, Continue and Load (when a save exists), Options, Quit.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const SeraphVeil := preload("res://scripts/visual/seraph_veil.gd")

var _busy := false
var _cam: Camera3D
var _time := 0.0
var _menu: VBoxContainer
var _options: CampMenu
var _first: Button
var _loading := false


func _ready() -> void:
	_build_backdrop()
	add_child(UiTheme.vignette())

	var title_box := VBoxContainer.new()
	title_box.anchor_left = 0.0
	title_box.anchor_right = 1.0
	title_box.anchor_top = 0.07
	title_box.anchor_bottom = 0.4
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(title_box)
	var title := UiTheme.title_label("REQUIEM", 150, Color(0.95, 0.72, 0.38))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(title)
	var kings := UiTheme.title_label("THE  TEN  KINGS", 54, Color(0.82, 0.32, 0.18))
	kings.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(kings)
	var verse := UiTheme.label("\"...and the gates of Hades shall not prevail against it.\"   Matthew 16:18", 26, Color(0.78, 0.72, 0.64), "italic")
	verse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(verse)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.36
	panel.anchor_right = 0.64
	panel.anchor_top = 0.52
	panel.anchor_bottom = 0.86
	add_child(panel)
	_menu = VBoxContainer.new()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 12)
	panel.add_child(_menu)
	_build_main_menu()

	var foot := UiTheme.label("Vertical slice  ·  I. The Gates of Hades        %s / %s to choose" % ["(A)", "Enter"], 24, UiTheme.DIM)
	foot.anchor_left = 0.0
	foot.anchor_right = 0.98
	foot.anchor_top = 0.94
	foot.anchor_bottom = 0.99
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(foot)

	_options = CampMenu.new()
	add_child(_options)
	_options.closed.connect(func() -> void: _first.grab_focus())
	_first.grab_focus()


## New Game, Continue (the newest save, autosave included), Load (any slot),
## Options, Quit.
func _build_main_menu() -> void:
	_clear_menu()
	_first = _add_button("New Game", _new_game)
	var latest := GameState.latest_slot()
	var cont := _add_button("Continue", _continue)
	cont.disabled = latest < 0
	if latest >= 0:
		var sum := UiTheme.label("%s:   %s" % [GameState.slot_name(latest), GameState.save_summary(latest)], 24, UiTheme.DIM)
		sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_menu.add_child(sum)
		_first = cont
		_add_button("Load", _open_load)
	_add_button("Options", _open_options)
	_add_button("Quit", func() -> void: get_tree().quit())


func _clear_menu() -> void:
	for c: Node in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()


## The slot list: the autosave and each save slot, empty ones greyed out.
func _open_load() -> void:
	_clear_menu()
	var focus: Button = null
	for slot: int in range(0, GameState.SLOTS + 1):
		var sum := GameState.save_summary(slot)
		var b := _add_button("%s   %s" % [GameState.slot_name(slot), sum if sum != "" else "empty"], _load_slot.bind(slot))
		b.add_theme_font_size_override("font_size", UiTheme.px(24))
		b.clip_text = true
		b.disabled = sum == ""
		if focus == null and not b.disabled:
			focus = b
	var back := _add_button("Back", _close_load)
	(focus if focus != null else back).grab_focus()
	_loading = true


func _close_load() -> void:
	_loading = false
	_build_main_menu()
	_first.grab_focus()


func _load_slot(slot: int) -> void:
	if _busy:
		return
	_busy = true
	Sfx.play("bell")
	GameState.continue_game(slot)


func _unhandled_input(event: InputEvent) -> void:
	if _loading and not _busy and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_load()


func _add_button(text: String, cb: Callable) -> Button:
	var b := UiTheme.button(text, 36)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void: Sfx.play("tick", 1.0, -10.0))
	_menu.add_child(b)
	return b


func _new_game() -> void:
	if _busy:
		return
	_busy = true
	Sfx.play("bell")
	GameState.start_game()


func _continue() -> void:
	if _busy:
		return
	_busy = true
	Sfx.play("bell")
	GameState.continue_game()


func _open_options() -> void:
	_options.open_options_only()


## The gates, a faint seraph glow above them and drifting embers, seen through
## a slowly drifting camera.
func _build_backdrop() -> void:
	var container := SubViewportContainer.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.msaa_3d = Viewport.MSAA_2X
	container.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	world.add_child(EnvBuilder.make_environment("gates"))
	EnvBuilder.sun(world)
	EnvBuilder.cavern_floor(world, Vector2(80, 80), Vector3(0, 0, 0))
	EnvBuilder.gates(world, -14.0)
	for x: float in [-9.0, 9.0]:
		EnvBuilder.brazier(world, Vector3(x, 0, 2.0), true)
		EnvBuilder.pillar(world, Vector3(x * 1.3, 0, -6.0), 16.0)
	EnvBuilder.lava_channel(world, Vector3(-16, 0, 0), Vector3(-15, 0, -30), 3.0)
	EnvBuilder.lava_channel(world, Vector3(16, 0, 0), Vector3(15, 0, -30), 3.0)
	world.add_child(EnvBuilder.embers(Vector3(0, 0.5, -4), Vector3(16, 0.5, 10), 200))
	var veil := SeraphVeil.new()
	world.add_child(veil)
	veil.position = Vector3(0, 13, -12)
	veil.setup(8.0, 2.0)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	world.add_child(_cam)
	_place_cam()


func _place_cam() -> void:
	_cam.position = Vector3(sin(_time * 0.07) * 3.0, 4.0 + sin(_time * 0.11) * 0.4, 20.0)
	_cam.look_at(Vector3(0, 7.0, -14.0), Vector3.UP)


func _process(delta: float) -> void:
	_time += delta
	if _cam:
		_place_cam()
