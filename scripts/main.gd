extends Control
## Title screen: the Gates of Hades in firelight behind a gothic menu.
## New Game, Continue (when a save exists), Options, Quit. New Game first asks
## whose story to follow (the lead: Rhys or Ilka).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const SeraphVeil := preload("res://scripts/visual/seraph_veil.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")

## The lead choice, word for word from the Prelude's last choice
## (script/00-prelude.md, 0(l), "Whose story do you follow?"). [G]
const LEAD_PROMPT := "Whose story do you follow?"
const LEAD_CHOICES := [
	["rhys", "Rhys Kade", "Ensign, Concord flagship Daystar. Nineteen."],
	["ilka", "Ilka Venn", "Shepherd's daughter, Harrowmere. Eighteen."],
]

var _busy := false
var _cam: Camera3D
var _time := 0.0
var _menu: VBoxContainer
var _options: CampMenu
var _first: Button
var _panel: PanelContainer
var _new_btn: Button
var _lead_panel: PanelContainer
var _lead_hint: Label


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
	_panel = panel
	_menu = VBoxContainer.new()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 12)
	panel.add_child(_menu)
	_first = _add_button("New Game", _new_game)
	_new_btn = _first
	var cont := _add_button("Continue", _continue)
	cont.disabled = not GameState.has_save()
	if GameState.has_save():
		var sum := UiTheme.label(GameState.save_summary(), 24, UiTheme.DIM)
		sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_menu.add_child(sum)
		_first = cont
	_add_button("Options", _open_options)
	_add_button("Quit", func() -> void: get_tree().quit())

	var foot := UiTheme.label("Vertical slice  ·  I. The Gates of Hades        %s / %s to choose" % ["(A)", "Enter"], 24, UiTheme.DIM)
	foot.anchor_left = 0.0
	foot.anchor_right = 0.98
	foot.anchor_top = 0.94
	foot.anchor_bottom = 0.99
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(foot)

	_build_lead_choice()

	_options = CampMenu.new()
	add_child(_options)
	_options.closed.connect(func() -> void: _first.grab_focus())
	_first.grab_focus()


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
	Sfx.play("tick")
	show_lead_choice()


## New Game's lead choice: the two leads side by side, a portrait, a name to
## press and the script's one line about each. Left and right move between
## them, confirm starts the game as that lead, cancel goes back to the menu.
func show_lead_choice() -> void:
	_panel.visible = false
	_lead_panel.visible = true
	_lead_hint.text = "%s  Choose          %s  Back" % [GameState.btn("confirm"), GameState.btn("cancel")]
	(_lead_panel.find_child("Pick_rhys", true, false) as Button).grab_focus()


## Back from the lead choice to the title menu.
func hide_lead_choice() -> void:
	_lead_panel.visible = false
	_panel.visible = true
	_new_btn.grab_focus()


func lead_choice_open() -> bool:
	return _lead_panel.visible


func _build_lead_choice() -> void:
	_lead_panel = PanelContainer.new()
	_lead_panel.name = "LeadChoice"
	_lead_panel.anchor_left = 0.25
	_lead_panel.anchor_right = 0.75
	_lead_panel.anchor_top = 0.42
	_lead_panel.anchor_bottom = 0.92
	_lead_panel.visible = false
	add_child(_lead_panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	_lead_panel.add_child(vb)
	var ask := UiTheme.label(LEAD_PROMPT, 36, UiTheme.GOLD)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ask)
	var row := HBoxContainer.new()
	row.name = "Leads"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 48)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(row)
	for c: Array in LEAD_CHOICES:
		var id: String = c[0]
		var col := VBoxContainer.new()
		col.name = "Lead_" + id
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		row.add_child(col)
		var face := TextureRect.new()
		face.texture = Portraits.portrait(id)
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(0, 220)
		face.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(face)
		var b := UiTheme.button(String(c[1]), 36)
		b.name = "Pick_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(_pick_lead.bind(id))
		b.focus_entered.connect(func() -> void: Sfx.play("tick", 1.0, -10.0))
		col.add_child(b)
		var about := UiTheme.label(String(c[2]), 26, UiTheme.PARCHMENT)
		about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(about)
	_lead_hint = UiTheme.label("", 24, UiTheme.DIM)
	_lead_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_lead_hint)


func _pick_lead(id: String) -> void:
	if _busy:
		return
	_busy = true
	Sfx.play("bell")
	GameState.start_game_as(id)


func _unhandled_input(event: InputEvent) -> void:
	if _lead_panel != null and _lead_panel.visible and not _busy and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide_lead_choice()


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
