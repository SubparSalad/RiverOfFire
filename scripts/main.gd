extends Control
## Title screen: the Gates of Hades in firelight behind a gothic menu.
##
## It plays in three steps. The intro opens on black with a held note and a
## verse, then the dark lifts on the gates while the camera drifts in and the
## title is set letter by letter of light. "Press any button" waits under it,
## and any button brings up the menu: Continue (when a save exists), New Game,
## Options, Quit. Any button skips the intro; Back from the menu returns to
## the press prompt. Starting a game pushes the camera through the gates.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const SeraphVeil := preload("res://scripts/visual/seraph_veil.gd")

## [S] Revelation 1:18 (KJV): Christ holds the keys, so the descent is a rescue.
const EPIGRAPH := "\"I am he that liveth, and was dead; and, behold, I am alive for evermore, Amen;\nand have the keys of hell and of death.\""
const EPIGRAPH_REF := "Revelation 1:18"
## [S] Matthew 16:18 (KJV).
const VERSE := "\"...and the gates of hell shall not prevail against it.\"   Matthew 16:18"
## Seconds from the first frame until the press prompt shows.
const INTRO_LEN := 8.8
## Seconds of camera push through the gates after New Game or Continue.
const PUSH_LEN := 1.1

## intro, press, menu, confirm or leaving.
var state := "intro"

var _cam: Camera3D
var _time := 0.0
var _dolly := 1.0 ## 1 = far back at the start of the intro, 0 = at rest
var _push := 0.0 ## 0 = at rest, 1 = through the gates
var _intro_tw: Tween
var _menu_tw: Tween

var _black: ColorRect
var _epigraph: VBoxContainer
var _title_box: VBoxContainer
var _title: Label
var _kings: Label
var _verse: Label
var _press: Label
var _panel: PanelContainer
var _menu: VBoxContainer
var _summary: Label
var _confirm: PanelContainer
var _confirm_no: Button
var _foot_left: Label
var _foot_right: Label
var _options: CampMenu
var _first: Button
var _buttons: Array[Button] = []
var _last_focus: Button
var _hint_pad := false


func _ready() -> void:
	_build_backdrop()
	add_child(UiTheme.vignette())
	add_child(_title_shade())
	_build_title()
	_build_menu()
	_build_confirm()
	_build_footer()

	_options = CampMenu.new()
	add_child(_options)
	_options.closed.connect(func() -> void: _focus(_last_focus if _last_focus else _first))

	_black = ColorRect.new()
	_black.color = UiTheme.ASH_1
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_build_epigraph()
	_play_intro()


# --- building ---------------------------------------------------------------------------

## A dark band behind the title so the letters read over the lit gates.
func _title_shade() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	g.colors = PackedColorArray([Color(UiTheme.ASH_1, 0.82), Color(UiTheme.ASH_1, 0.55), Color(UiTheme.ASH_1, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 128
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.anchor_right = 1.0
	r.anchor_bottom = 0.5
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _build_title() -> void:
	_title_box = VBoxContainer.new()
	_title_box.anchor_left = 0.0
	_title_box.anchor_right = 1.0
	_title_box.anchor_top = 0.06
	_title_box.anchor_bottom = 0.42
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 2)
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_box)
	_title = UiTheme.title_label("REQUIEM", 150, UiTheme.BRONZE_5)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_box.add_child(_title)
	_kings = UiTheme.title_label("THE  TEN  KINGS", 54, UiTheme.BLOOD_5)
	_kings.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_box.add_child(_kings)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	_title_box.add_child(gap)
	_verse = UiTheme.label(VERSE, 26, UiTheme.BONE_4, "italic")
	_verse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_box.add_child(_verse)

	_press = UiTheme.label("Press any button", 34, UiTheme.BONE_5)
	_press.anchor_left = 0.0
	_press.anchor_right = 1.0
	_press.anchor_top = 0.68
	_press.anchor_bottom = 0.74
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_press.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_press)


func _build_menu() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.36
	_panel.anchor_right = 0.64
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.grow_vertical = Control.GROW_DIRECTION_END
	add_child(_panel)
	_menu = VBoxContainer.new()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 12)
	_panel.add_child(_menu)
	if GameState.has_save():
		_add_button("Continue", _continue)
		_summary = UiTheme.label(GameState.save_summary(), 24, UiTheme.DIM)
		_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_menu.add_child(_summary)
	_add_button("New Game", _new_game)
	_add_button("Options", _open_options)
	_add_button("Quit", _quit)
	_first = _buttons[0]
	# The list wraps: up from the top goes to the bottom and back.
	for i in _buttons.size():
		var b := _buttons[i]
		b.focus_neighbor_top = b.get_path_to(_buttons[(i - 1 + _buttons.size()) % _buttons.size()])
		b.focus_neighbor_bottom = b.get_path_to(_buttons[(i + 1) % _buttons.size()])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)
	_panel.visible = false


func _add_button(text: String, cb: Callable) -> Button:
	var b := UiTheme.button(text, 36)
	b.name = text.replace(" ", "")
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void:
		_last_focus = b
		if state == "menu":
			Sfx.play("tick", 1.0, -10.0))
	b.mouse_entered.connect(func() -> void:
		if state == "menu" and not b.has_focus():
			b.grab_focus())
	_menu.add_child(b)
	_buttons.append(b)
	return b


## Asks before New Game when a save exists. The save is not touched until the
## player saves again, and the question says so.
func _build_confirm() -> void:
	_confirm = PanelContainer.new()
	_confirm.anchor_left = 0.3
	_confirm.anchor_right = 0.7
	_confirm.anchor_top = 0.5
	_confirm.anchor_bottom = 0.5
	_confirm.grow_vertical = Control.GROW_DIRECTION_END
	add_child(_confirm)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_confirm.add_child(box)
	var q := UiTheme.label("Begin a new journey?", 34, UiTheme.GOLD)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(q)
	var note := UiTheme.label("Your saved journey is kept until you save over it.", 24, UiTheme.DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var yes := UiTheme.button("Begin", 32)
	yes.name = "Begin"
	yes.custom_minimum_size = Vector2(180, 0)
	yes.alignment = HORIZONTAL_ALIGNMENT_CENTER
	yes.pressed.connect(_begin_new)
	row.add_child(yes)
	_confirm_no = UiTheme.button("Go back", 32)
	_confirm_no.name = "GoBack"
	_confirm_no.custom_minimum_size = Vector2(180, 0)
	_confirm_no.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_no.pressed.connect(_close_confirm)
	row.add_child(_confirm_no)
	for b: Button in [yes, _confirm_no]:
		b.focus_entered.connect(func() -> void: Sfx.play("tick", 1.0, -10.0))
		b.mouse_entered.connect(func() -> void: b.grab_focus())
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)
	_confirm.visible = false


func _build_footer() -> void:
	var version := String(ProjectSettings.get_setting("application/config/version", ""))
	_foot_left = UiTheme.label("Demo  ·  I. The Gates of Hades" + ("    v%s" % version if version != "" else ""), 24, UiTheme.DIM)
	_foot_left.anchor_left = 0.02
	_foot_left.anchor_right = 0.5
	_foot_left.anchor_top = 0.94
	_foot_left.anchor_bottom = 0.99
	add_child(_foot_left)
	_foot_right = UiTheme.label("", 24, UiTheme.DIM)
	_foot_right.anchor_left = 0.5
	_foot_right.anchor_right = 0.98
	_foot_right.anchor_top = 0.94
	_foot_right.anchor_bottom = 0.99
	_foot_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_foot_right)
	_update_hints()


func _build_epigraph() -> void:
	_epigraph = VBoxContainer.new()
	_epigraph.set_anchors_preset(Control.PRESET_FULL_RECT)
	_epigraph.alignment = BoxContainer.ALIGNMENT_CENTER
	_epigraph.add_theme_constant_override("separation", 18)
	_epigraph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_epigraph)
	var text := UiTheme.label(EPIGRAPH, 32, UiTheme.GOLD, "italic")
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epigraph.add_child(text)
	var ref := UiTheme.label(EPIGRAPH_REF, 26, UiTheme.DIM)
	ref.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epigraph.add_child(ref)


# --- the intro ----------------------------------------------------------------------------

func _play_intro() -> void:
	state = "intro"
	for c: Control in [_title, _kings, _verse, _press, _foot_left, _foot_right]:
		c.modulate.a = 0.0
	_epigraph.modulate.a = 0.0
	_dolly = 1.0
	_intro_tw = create_tween()
	_intro_tw.tween_callback(func() -> void: Sfx.play("slam", 0.8, -6.0)).set_delay(0.3)
	_intro_tw.tween_property(_epigraph, "modulate:a", 1.0, 1.2)
	_intro_tw.tween_property(_epigraph, "modulate:a", 0.0, 0.9).set_delay(2.2)
	_intro_tw.tween_property(_black, "color:a", 0.0, 2.2).set_trans(Tween.TRANS_SINE)
	_intro_tw.parallel().tween_property(self, "_dolly", 0.0, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_intro_tw.parallel().tween_callback(func() -> void: Sfx.play("bell", 0.5, -8.0)).set_delay(1.6)
	_intro_tw.parallel().tween_property(_title, "modulate:a", 1.0, 1.4).set_delay(1.6)
	_intro_tw.parallel().tween_property(_kings, "modulate:a", 1.0, 1.0).set_delay(2.6)
	_intro_tw.parallel().tween_property(_verse, "modulate:a", 1.0, 1.0).set_delay(3.2)
	_intro_tw.tween_callback(_to_press)


## Ends the intro at once: everything in its final place, the prompt showing.
func skip_intro() -> void:
	if state != "intro":
		return
	if _intro_tw:
		_intro_tw.kill()
	_epigraph.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(_black, "color:a", 0.0, 0.25)
	t.tween_property(self, "_dolly", 0.0, 0.4).set_ease(Tween.EASE_OUT)
	for c: Control in [_title, _kings, _verse]:
		t.tween_property(c, "modulate:a", 1.0, 0.25)
	_to_press()


func _to_press() -> void:
	state = "press"
	_panel.visible = false
	_press.visible = true
	_press.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(_foot_left, "modulate:a", 1.0, 0.4)
	t.tween_property(_foot_right, "modulate:a", 1.0, 0.4)
	_update_hints()


## Opens the menu from the press prompt.
func open_menu() -> void:
	if state == "intro":
		skip_intro()
	state = "menu"
	_press.visible = false
	_panel.visible = true
	_panel.modulate.a = 0.0
	_panel.offset_top = 18.0
	if _menu_tw:
		_menu_tw.kill()
	_menu_tw = create_tween().set_parallel()
	_menu_tw.tween_property(_panel, "modulate:a", 1.0, 0.25)
	_menu_tw.tween_property(_panel, "offset_top", 0.0, 0.25).set_ease(Tween.EASE_OUT)
	Sfx.play("open", 1.0, -8.0)
	_focus.call_deferred(_first)
	_update_hints()


func _back_to_press() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f:
		f.release_focus()
	_to_press()


func _focus(b: Control) -> void:
	if b and is_instance_valid(b) and b.is_visible_in_tree():
		b.grab_focus()


# --- menu actions ----------------------------------------------------------------------

func _new_game() -> void:
	if state != "menu":
		return
	if GameState.has_save():
		state = "confirm"
		_panel.visible = false
		_confirm.visible = true
		_focus.call_deferred(_confirm_no)
		_update_hints()
		return
	_begin_new()


func _close_confirm() -> void:
	if state != "confirm":
		return
	_confirm.visible = false
	state = "menu"
	_panel.visible = true
	_focus.call_deferred(_last_focus if _last_focus else _first)
	_update_hints()


func _begin_new() -> void:
	if state != "menu" and state != "confirm":
		return
	await _leave()
	GameState.start_game()


func _continue() -> void:
	if state != "menu":
		return
	await _leave()
	GameState.continue_game()


func _open_options() -> void:
	if state != "menu":
		return
	_options.open_options_only()


func _quit() -> void:
	if state != "menu":
		return
	get_tree().quit()


## The bell, the menu fades, and the camera pushes in toward the gates.
func _leave() -> void:
	state = "leaving"
	var f := get_viewport().gui_get_focus_owner()
	if f:
		f.release_focus()
	Sfx.play("bell")
	_update_hints()
	var t := create_tween().set_parallel()
	for c: Control in [_panel, _confirm, _title_box, _foot_left, _foot_right]:
		t.tween_property(c, "modulate:a", 0.0, 0.35)
	t.tween_property(self, "_push", 1.0, PUSH_LEN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(PUSH_LEN * 0.6).timeout


# --- input ---------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if GameState.menu_open:
		return
	match state:
		"intro", "press":
			if _is_press(event):
				get_viewport().set_input_as_handled()
				if state == "intro":
					skip_intro()
				else:
					open_menu()
		"menu":
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				Sfx.play("tick", 0.8, -10.0)
				_back_to_press()
		"confirm":
			if event.is_action_pressed("ui_cancel"):
				get_viewport().set_input_as_handled()
				_close_confirm()


## A key, a pad button or a click, never a stick drift or a held key's echo.
static func _is_press(event: InputEvent) -> bool:
	if event.is_echo() or not event.is_pressed():
		return false
	return event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton


func _update_hints() -> void:
	_hint_pad = GameState.using_pad
	var a := "(A)" if _hint_pad else "Enter"
	var b := "(B)" if _hint_pad else "Esc"
	match state:
		"menu", "confirm":
			_foot_right.text = "%s  Choose        %s  Back" % [a, b]
		"press":
			_foot_right.text = "%s  Begin" % a
		_:
			_foot_right.text = ""


# --- the backdrop ---------------------------------------------------------------------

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
	var z := 20.0 + _dolly * 14.0 - _push * 22.0
	var y := 4.0 - _dolly * 1.8 + sin(_time * 0.11) * 0.4
	_cam.position = Vector3(sin(_time * 0.07) * 3.0 * (1.0 - _push), y, z)
	_cam.look_at(Vector3(0, 7.0 - _dolly * 1.5, -14.0), Vector3.UP)


func _process(delta: float) -> void:
	_time += delta
	if _cam:
		_place_cam()
	if state == "press":
		_press.modulate.a = 0.55 + 0.45 * sin(_time * 2.6)
	if _hint_pad != GameState.using_pad:
		_update_hints()
