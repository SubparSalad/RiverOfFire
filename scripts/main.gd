extends Control
## Title screen for the vertical slice.

var _started := false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var glow := ColorRect.new()
	glow.color = Color(0.5, 0.14, 0.04, 0.25)
	glow.anchor_left = 0.0
	glow.anchor_right = 1.0
	glow.anchor_top = 0.62
	glow.anchor_bottom = 1.0
	add_child(glow)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	box.anchor_left = 0.1
	box.anchor_right = 0.9
	box.anchor_top = 0.2
	box.anchor_bottom = 0.85
	add_child(box)

	var title := GameState.label("REQUIEM", 112, Color(1.0, 0.8, 0.45))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var kings := GameState.label("THE TEN KINGS", 48, Color(0.95, 0.6, 0.35))
	kings.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(kings)
	var sub := GameState.label("Vertical slice  ·  I. The Gates of Hades", 36)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var verse := GameState.label("\"...and the gates of Hades will not prevail against it.\"  Matthew 16:18", 24, Color(0.75, 0.7, 0.65))
	verse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(verse)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 60)
	box.add_child(spacer)
	var start := GameState.label("Press Enter / (A) to begin", 34, Color(1.0, 0.95, 0.85))
	start.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(start)
	var t := create_tween().set_loops()
	t.tween_property(start, "modulate:a", 0.35, 0.9)
	t.tween_property(start, "modulate:a", 1.0, 0.9)
	var controls := GameState.label(
		"Controller / Steam Deck:  Attack (A)   Backstep (B)   Prayer ring (X)   Arts LB, RB   Switch RT + LB/RB\n"
		+ "Keyboard:  Move WASD   Attack J   Backstep K   Prayer ring Space   Arts U, I   Switch Q, E   Talk E\n"
		+ "F2 retro filter    F3 graphics preset", 28, Color(0.7, 0.66, 0.62))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(controls)


func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		_started = true
		GameState.start_game()
