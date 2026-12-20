extends RefCounted
## Controls checks (options screen, Controls page): rebinding, swaps, reload,
## reset, prompt styles in hints, and the page itself. Every setting changed
## here is put back at the end.

const ControlsPageScript := preload("res://scripts/ui/options/controls_page.gd")


static func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	return ev


static func _pad(button: JoyButton, pressed: bool = true) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = pressed
	return ev


static func _has_key(action: String, code: Key) -> bool:
	return InputSetup.codes(action, false).has(int(code))


static func _has_pad(action: String, button: JoyButton) -> bool:
	return InputSetup.codes(action, true).has(int(button))


static func run(t: Node) -> void:
	print("[controls]")
	var saved := {}
	for k: String in ["controls/bindings", "controls/prompts", "controls/vibration", "controls/deadzone", "controls/hold_toggle"]:
		saved[k] = Settings._copy(Settings.get_value(k))
	var was_dirty: bool = Settings.is_dirty()
	var was_pad: bool = GameState.using_pad
	InputSetup.reset_bindings()

	# Defaults are the const tables.
	t.check(_has_key("attack", KEY_J) and _has_pad("attack", JOY_BUTTON_A) and _has_key("move_left", KEY_LEFT),
		"controls: default bindings come from InputSetup's tables")
	t.check(InputSetup.REBINDABLE.size() >= 20, "controls: %d rebindable actions" % InputSetup.REBINDABLE.size())

	# A rebind changes the InputMap and is stored in Settings.
	InputSetup.rebind("attack", _key(KEY_P))
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_P
	t.check(InputMap.action_has_event("attack", ev) and not _has_key("attack", KEY_J), "controls: rebinding attack to P changes the InputMap")
	var b: Dictionary = Settings.get_value("controls/bindings")
	t.check(b.has("attack") and (b["attack"] as Dictionary).get("keys", []) == [int(KEY_P)], "controls: the rebind is stored in controls/bindings")

	# Hints follow the rebind and the prompt style.
	Settings.set_value("controls/prompts", "keyboard")
	t.check(GameState.btn("attack") == "P", "controls: btn(attack) shows the rebound key (got %s)" % GameState.btn("attack"))
	t.check(GameState.btn("interact") == "E" and GameState.btn("menu") == "Tab / Esc", "controls: hints of untouched actions read as before")
	Settings.set_value("controls/prompts", "xbox")
	t.check(GameState.btn("attack") == "(A)" and GameState.btn("switch") == "RT + LB/RB", "controls: Xbox prompts read (A) and RT + LB/RB")
	Settings.set_value("controls/prompts", "playstation")
	t.check(GameState.btn("attack") == "(Cross)" and GameState.btn("art_1") == "(L1)", "controls: PlayStation prompts read (Cross) and (L1) (got %s)" % GameState.btn("attack"))
	t.check(GameState.btn("switch") == "R2 + L1/R1" and GameState.btn("flee") == "Hold (Create)", "controls: PlayStation compound hints (got %s, %s)" % [GameState.btn("switch"), GameState.btn("flee")])
	Settings.set_value("controls/prompts", "deck")
	t.check(GameState.btn("menu") == "(Menu)" and GameState.btn("minimap") == "(View)", "controls: Steam Deck prompts read (Menu) and (View)")
	InputSetup.rebind("attack", _pad(JOY_BUTTON_Y))
	Settings.set_value("controls/prompts", "xbox")
	t.check(GameState.btn("attack") == "(Y)" and _has_pad("attack", JOY_BUTTON_Y), "controls: a pad rebind shows in hints as (Y)")
	t.check(_has_pad("interact", JOY_BUTTON_A), "controls: interact keeps pad A (field and battle may share it)")

	# Swap: K belongs to backstep, a battle action like attack.
	InputSetup.rebind("attack", _key(KEY_K))
	t.check(_has_key("attack", KEY_K) and _has_key("backstep", KEY_P) and not _has_key("backstep", KEY_K),
		"controls: taking backstep's K gives backstep attack's old key")
	# E is switch_next's (battle) and interact's (field): only switch_next swaps.
	InputSetup.rebind("art_1", _key(KEY_E))
	t.check(_has_key("art_1", KEY_E) and _has_key("switch_next", KEY_U) and _has_key("interact", KEY_E),
		"controls: a swap only touches actions read in the same place")

	# A reload: the InputMap back to defaults, then the saved values applied.
	var stored: Dictionary = Settings._copy(Settings.get_value("controls/bindings"))
	Settings.values["controls/bindings"] = {}
	InputSetup.apply_bindings()
	t.check(_has_key("attack", KEY_J) and _has_key("backstep", KEY_K), "controls: empty bindings restore the defaults")
	Settings.values["controls/bindings"] = stored
	InputSetup.apply_bindings()
	t.check(_has_key("attack", KEY_K) and _has_key("backstep", KEY_P) and _has_pad("attack", JOY_BUTTON_Y),
		"controls: apply_bindings after a reload restores the rebinds")

	# Deadzone reaches the movement axes; menus keep at least 0.5.
	Settings.set_value("controls/deadzone", 0.4)
	t.check(is_equal_approx(InputMap.action_get_deadzone("move_left"), 0.4) and InputMap.action_get_deadzone("ui_left") >= 0.5,
		"controls: the deadzone applies to movement")

	# Reset.
	InputSetup.reset_bindings()
	t.check(_has_key("attack", KEY_J) and _has_key("backstep", KEY_K) and _has_pad("attack", JOY_BUTTON_A)
		and _has_key("switch_next", KEY_E) and (Settings.get_value("controls/bindings") as Dictionary).is_empty(),
		"controls: reset puts every default back")

	# Vibration at 0 is a no-op (and never errors without a pad).
	Settings.set_value("controls/vibration", 0.0)
	InputSetup.rumble(1.0, 1.0, 0.1)
	t.check(true, "controls: rumble at vibration 0 runs")

	# The page.
	var page: Node = ControlsPageScript.new()
	t.add_child(page)
	await t.get_tree().process_frame
	var all_focus := true
	for row: Array in InputSetup.REBINDABLE:
		var kb: Button = page.key_buttons.get(row[0])
		var pb: Button = page.pad_buttons.get(row[0])
		all_focus = all_focus and kb != null and pb != null and kb.focus_mode == Control.FOCUS_ALL and pb.focus_mode == Control.FOCUS_ALL
	t.check(all_focus and page.key_buttons.size() == InputSetup.REBINDABLE.size(), "controls: the page has a focusable key and pad button per action")
	var first: Control = page.first_focus()
	t.check(first != null and first.focus_mode == Control.FOCUS_ALL, "controls: the page's first row takes focus")

	# Listening: a key press is bound and consumed.
	page.start_listening("art_2", false)
	t.check(page.listening and (page.key_buttons["art_2"] as Button).text.begins_with("Press a key"), "controls: pressing a binding button listens")
	t.check(page.capture(_key(KEY_O)), "controls: capture takes the key")
	t.check(not page.listening and _has_key("art_2", KEY_O) and (page.key_buttons["art_2"] as Button).text == "O",
		"controls: the captured key is bound and shown")
	# Esc cancels; a pad press cancels key listening.
	page.start_listening("art_2", false)
	page.capture(_key(KEY_ESCAPE))
	t.check(not page.listening and _has_key("art_2", KEY_O), "controls: Esc cancels listening and keeps the binding")
	# A pad button through the real input path.
	page.start_listening("prayer_ring", true)
	Input.parse_input_event(_pad(JOY_BUTTON_Y))
	await t.get_tree().process_frame
	Input.parse_input_event(_pad(JOY_BUTTON_Y, false))
	await t.get_tree().process_frame
	t.check(not page.listening and _has_pad("prayer_ring", JOY_BUTTON_Y), "controls: a pad press while listening binds it")
	# The timeout ends listening.
	page.start_listening("flee", true)
	page._process(ControlsPageScript.LISTEN_SECS + 0.1)
	t.check(not page.listening and _has_pad("flee", JOY_BUTTON_BACK), "controls: listening times out without a press")
	# Prompt row steps with ui_right.
	Settings.set_value("controls/prompts", "auto")
	page._step_prompts(1)
	t.check(String(Settings.get_value("controls/prompts")) == "xbox", "controls: the prompts row steps to the next style")
	page.queue_free()
	await t.get_tree().process_frame

	# Put everything back.
	for k: String in saved:
		Settings.set_value(k, saved[k])
	InputSetup.apply_bindings()
	Settings._dirty = was_dirty
	GameState.using_pad = was_pad
