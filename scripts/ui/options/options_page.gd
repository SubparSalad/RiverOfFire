extends VBoxContainer
## The Options page of the camp menu (and of the title screen): one row of
## tabs and the rows of the tab showing. Every row works on a pad: a choice
## steps with left and right (or cycles on confirm), a toggle flips on
## confirm. LB / RB (or U / I, Q / E) change tabs. Values go through
## Settings.set_value, which applies them at once; the camp menu saves the
## file when it closes.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const ControlsPageScript := preload("res://scripts/ui/options/controls_page.gd")

const TABS := ["Video", "Graphics", "Audio", "Controls", "Gameplay", "Accessibility", "AI Dialogue"]
const FONT := 26
const LABEL_W := 380
const VALUE_W := 420

var tab := "Video"
var tab_buttons := {}
## key -> the value button of its row (tests and screenshots read these).
var rows := {}
var controls: VBoxContainer
var _body: VBoxContainer
var _note: Label


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 6)
	for t: String in TABS:
		var b := UiTheme.button(t, 24)
		b.toggle_mode = true
		b.pressed.connect(show_tab.bind(t, true))
		tab_buttons[t] = b
		bar.add_child(b)
	add_child(bar)
	add_child(UiTheme.label("LB / RB change tabs.", 22, UiTheme.DIM))
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_body)
	show_tab(tab, false)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or (controls != null and bool(controls.get("listening"))):
		return
	var dir := 0
	if event.is_action_pressed("art_1") or event.is_action_pressed("switch_prev"):
		dir = -1
	elif event.is_action_pressed("art_2") or event.is_action_pressed("switch_next"):
		dir = 1
	if dir != 0:
		get_viewport().set_input_as_handled()
		show_tab(TABS[wrapi(TABS.find(tab) + dir, 0, TABS.size())], true)


func first_focus() -> Control:
	return tab_buttons[tab]


func show_tab(t: String, focus: bool) -> void:
	tab = t
	for k: String in tab_buttons:
		(tab_buttons[k] as Button).button_pressed = k == t
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	rows.clear()
	controls = null
	match t:
		"Video":
			_tab_video()
		"Graphics":
			_tab_graphics()
		"Audio":
			_tab_audio()
		"Controls":
			controls = ControlsPageScript.new()
			_body.add_child(controls)
		"Gameplay":
			_tab_gameplay()
		"Accessibility":
			_tab_access()
		"AI Dialogue":
			_tab_ai()
	if t != "Controls" and t != "AI Dialogue":
		var reset := UiTheme.button("Reset %s to defaults" % t.to_lower(), FONT)
		reset.pressed.connect(func() -> void:
			if t == "Graphics":
				Graphics.set_preset("ultra" if not Graphics.is_deck() else "deck")
			else:
				Settings.reset({"Video": "video", "Audio": "audio", "Gameplay": "gameplay", "Accessibility": "access"}[t])
			Sfx.play("bell", 1.0, -8.0)
			show_tab(t, true))
		_body.add_child(reset)
	if focus:
		(tab_buttons[t] as Button).grab_focus()
	Sfx.play("tick", 1.0, -10.0)


# --- tabs -------------------------------------------------------------------------

func _tab_video() -> void:
	_heading("Display")
	_choice("Window mode", "video/window_mode", Settings.WINDOW_MODES)
	var res: Array = []
	for r: String in Settings.RESOLUTIONS:
		res.append([r, r.replace("x", " x ")])
	_choice("Resolution (windowed)", "video/resolution", res)
	_choice("V-Sync", "video/vsync", Settings.VSYNC)
	var caps: Array = []
	for c: int in Settings.FPS_CAPS:
		caps.append([c, "Unlimited" if c == 0 else "%d fps" % c])
	_choice("Frame rate limit", "video/fps_cap", caps)
	_heading("Rendering")
	_steps("Render scale", "video/render_scale", 0.5, 1.0, 0.05, "%d%%", 100.0)
	_choice("Upscaler", "video/upscaler", Settings.UPSCALERS)
	_steps("Sharpness", "video/sharpness", 0.0, 1.0, 0.1, "%d%%", 100.0)
	_steps("Brightness", "video/brightness", 0.7, 1.4, 0.05, "%d%%", 100.0)
	_steps("Contrast", "video/contrast", 0.8, 1.25, 0.05, "%d%%", 100.0)
	_heading("PS1 mode")
	_toggle("PS1 mode (F2)", "video/ps1_mode")
	_choice("Resolution grid", "video/ps1_lines", Settings.PS1_LINES)
	_toggle("Dithering", "video/ps1_dither")
	_choice("Colour depth", "video/ps1_color_bits", [[5, "15-bit"], [6, "18-bit"], [8, "24-bit"]])
	_toggle("Vertex jitter", "video/ps1_jitter")
	_hint("A look, not a low resolution: it scales with the screen, so text and menus stay sharp.")


func _tab_graphics() -> void:
	var p := UiTheme.button("", FONT)
	var label := func() -> String:
		return "Preset:   %s%s" % [Graphics.preset.capitalize(), "  (custom)" if Graphics.is_custom() else ""]
	p.text = label.call()
	var step := func(d: int) -> void:
		Graphics.set_preset(Graphics.PRESETS[wrapi(Graphics.PRESETS.find(Graphics.preset) + d, 0, Graphics.PRESETS.size())])
		show_tab("Graphics", false)
		(rows["graphics/preset"] as Control).grab_focus.call_deferred()
	p.pressed.connect(step.bind(1))
	p.gui_input.connect(_lr.bind(p, step))
	rows["graphics/preset"] = p
	_body.add_child(p)
	_hint("Ultra for a strong PC. Deck keeps the look on Steam Deck with FSR upscaling. Changing any effect below makes the preset custom.")
	_heading("Anti-aliasing")
	_effect("MSAA", "msaa", Settings.MSAA)
	_effect("Screen-space AA", "screen_aa", Settings.SCREEN_AA)
	_effect("Temporal AA", "taa", [[false, "Off"], [true, "On"]])
	_heading("Lighting")
	_effect("Shadows", "shadows", Settings.SHADOWS)
	_effect("Ambient occlusion", "ssao", [[false, "Off"], [true, "On"]])
	_effect("Indirect light (SSIL)", "ssil", [[false, "Off"], [true, "On"]])
	_effect("Reflections (SSR)", "ssr", [[false, "Off"], [true, "On"]])
	_effect("Bloom", "bloom", [[false, "Off"], [true, "On"]])
	_effect("Fog", "fog", [[false, "Off"], [true, "On"]])
	_effect("Volumetric fog and light shafts", "volumetric_fog", [[false, "Off"], [true, "On"]])
	_heading("Detail")
	_effect("Grass and flowers", "clutter", [[0.25, "Low"], [0.45, "Medium"], [0.7, "High"], [1.0, "Ultra"]])
	_effect("Model detail", "lod", [[4.0, "Low"], [2.0, "Medium"], [1.0, "High"]])
	_hint("Grass density takes effect the next time an area loads.")


func _tab_audio() -> void:
	for b: Array in [["Master", "audio/master"], ["Music", "audio/music"], ["Sound effects", "audio/sfx"],
			["Ambience", "audio/ambience"], ["Voices", "audio/voice"], ["Menu sounds", "audio/ui"]]:
		_steps(b[0], b[1], 0.0, 1.0, 0.05, "%d%%", 100.0, true)
	_toggle("Mute when the window is in the background", "audio/mute_unfocused")
	_toggle("Mono audio", "audio/mono")


func _tab_gameplay() -> void:
	_choice("Difficulty", "gameplay/difficulty", Settings.DIFFICULTIES)
	_hint("Story: foes hit for half and fall faster. Hard: foes hit harder and take longer to fall. Change it any time.")
	_choice("Stand Firm timing window", "gameplay/stand_window", Settings.STAND_WINDOWS)
	_hint("How long the perfect backstep window stays open after a red flash.")
	_choice("Random encounters", "gameplay/encounter_rate", Settings.ENCOUNTER_RATES)
	_heading("Dialogue")
	_choice("Text speed", "gameplay/text_speed", Settings.TEXT_SPEEDS)
	_toggle("Auto-advance dialogue", "gameplay/auto_dialogue")
	_heading("Screen")
	_toggle("Damage numbers", "gameplay/damage_numbers")
	_toggle("Objective marker", "gameplay/objective_marker")
	_toggle("Minimap (M)", "gameplay/minimap")
	_toggle("Party chatter in the field", "gameplay/party_chatter")


func _tab_access() -> void:
	_choice("Dialogue text size", "access/text_scale", Settings.TEXT_SCALES)
	_steps("Dialogue box opacity", "access/textbox_opacity", 0.5, 1.0, 0.05, "%d%%", 100.0)
	_toggle("High-contrast dialogue", "access/high_contrast")
	_steps("Screen shake", "access/screen_shake", 0.0, 1.0, 0.25, "%d%%", 100.0)
	_steps("Screen flashes", "access/flashes", 0.0, 1.0, 0.25, "%d%%", 100.0)
	_toggle("Sound cue before a counterable attack", "access/attack_cue")
	_heading("Colour")
	_choice("Colour-vision filter", "access/colorblind", Settings.COLORBLIND)
	_steps("Filter strength", "access/colorblind_strength", 0.25, 1.0, 0.25, "%d%%", 100.0)
	_hint("The filter shifts the colours you may miss into ones you can tell apart. Held actions can be set to toggles on the Controls tab.")


func _tab_ai() -> void:
	var s := GameState.settings
	var ai := UiTheme.button("AI-written NPC and party dialogue:   %s" % ("On" if s["ai_dialogue"] else "Off"), FONT)
	ai.pressed.connect(func() -> void:
		s["ai_dialogue"] = not s["ai_dialogue"]
		ai.text = "AI-written NPC and party dialogue:   %s" % ("On" if s["ai_dialogue"] else "Off"))
	rows["ai_dialogue"] = ai
	_body.add_child(ai)
	_hint("Townsfolk and the party speak fresh lines written by Claude, in the voice of the story bible. "
		+ "Written lines play whenever it is off or the connection fails. Needs an Anthropic API key and the internet.")
	var key_row := HBoxContainer.new()
	key_row.add_child(UiTheme.label("API key", FONT))
	var key := LineEdit.new()
	key.secret = true
	key.placeholder_text = "sk-ant-..."
	key.text = s["api_key"]
	key.custom_minimum_size = Vector2(620, 50)
	key.add_theme_font_size_override("font_size", UiTheme.px(26))
	key.focus_mode = Control.FOCUS_ALL
	key.text_changed.connect(func(t: String) -> void:
		s["api_key"] = t.strip_edges()
		s.erase("_key_from_env"))
	key_row.add_child(key)
	_body.add_child(key_row)
	if s.get("_key_from_env", false):
		_hint("Using ANTHROPIC_API_KEY from the environment (not saved).")
	var status := UiTheme.label("", 26, UiTheme.SKY)
	var test := UiTheme.button("Test connection", FONT)
	test.pressed.connect(func() -> void:
		status.text = "Asking..."
		status.text = await AIDialogue.test_connection())
	_body.add_child(test)
	_body.add_child(status)
	_hint("The key is stored in your settings file on this computer.")


# --- rows -------------------------------------------------------------------------

func _heading(text: String) -> void:
	_body.add_child(UiTheme.label(text, 28, UiTheme.GOLD, "bold"))


func _hint(text: String) -> void:
	var l := UiTheme.label(text, 22, UiTheme.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = LABEL_W + VALUE_W
	_body.add_child(l)


## A label and a value button. step(dir) changes the value; the button's text
## comes from text().
func _row(label: String, key: String, text: Callable, step: Callable) -> Button:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	var l := UiTheme.label(label, FONT)
	l.custom_minimum_size.x = LABEL_W
	line.add_child(l)
	var b := UiTheme.button("‹  %s  ›" % text.call(), FONT)
	b.custom_minimum_size.x = VALUE_W
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var act := func(d: int) -> void:
		step.call(d)
		b.text = "‹  %s  ›" % text.call()
		Sfx.play("tick", 1.0, -8.0)
	b.pressed.connect(act.bind(1))
	b.gui_input.connect(_lr.bind(b, act))
	line.add_child(b)
	_body.add_child(line)
	rows[key] = b
	return b


func _lr(event: InputEvent, b: Button, step: Callable) -> void:
	if event.is_action_pressed("ui_left", true):
		step.call(-1)
		b.accept_event()
	elif event.is_action_pressed("ui_right", true):
		step.call(1)
		b.accept_event()


static func _index_of(choices: Array, v: Variant) -> int:
	for i in choices.size():
		var c: Variant = choices[i][0]
		if c == v or ((c is float or c is int) and (v is float or v is int) and is_equal_approx(float(c), float(v))):
			return i
	return -1


func _choice(label: String, key: String, choices: Array) -> Button:
	return _row(label, key,
		func() -> String:
			var i := _index_of(choices, Settings.get_value(key))
			return String(choices[i][1]) if i >= 0 else str(Settings.get_value(key)),
		func(d: int) -> void:
			var i := _index_of(choices, Settings.get_value(key))
			Settings.set_value(key, choices[wrapi(i + d, 0, choices.size())][0]))


func _toggle(label: String, key: String) -> Button:
	return _choice(label, key, [[false, "Off"], [true, "On"]])


## A number from lo to hi in steps; shown as fmt % (value * show).
func _steps(label: String, key: String, lo: float, hi: float, step: float, fmt: String, show: float, sound: bool = false) -> Button:
	return _row(label, key,
		func() -> String:
			return fmt % int(round(float(Settings.get_value(key)) * show)),
		func(d: int) -> void:
			var v := float(Settings.get_value(key)) + step * d
			if v > hi + 0.001:
				v = lo
			elif v < lo - 0.001:
				v = hi
			Settings.set_value(key, snappedf(clampf(v, lo, hi), 0.001))
			if sound:
				Sfx.play("bell", 1.0, -6.0))


## A GPU effect row: an override on top of the preset.
func _effect(label: String, name: String, choices: Array) -> Button:
	return _row(label, "graphics/" + name,
		func() -> String:
			var i := _index_of(choices, Graphics.effect(name))
			return String(choices[i][1]) if i >= 0 else str(Graphics.effect(name)),
		func(d: int) -> void:
			var i := _index_of(choices, Graphics.effect(name))
			var o: Dictionary = (Settings.get_value("graphics/overrides") as Dictionary).duplicate()
			o[name] = choices[wrapi(i + d, 0, choices.size())][0]
			var base: Variant = Graphics.PRESET_VALUES[Graphics.preset].get(name)
			if _index_of([[base]], o[name]) == 0:
				o.erase(name)
			Settings.set_value("graphics/overrides", o)
			var p := rows.get("graphics/preset") as Button
			if p:
				p.text = "Preset:   %s%s" % [Graphics.preset.capitalize(), "  (custom)" if Graphics.is_custom() else ""])
