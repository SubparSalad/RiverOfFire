extends CanvasLayer
## Battle HUD: party panels, Prayer meter, boss bar with veil state and the
## gate-pressure meter, barks, announcements, skill names and results.

var battle

var _party_rows: Array = []
var _prayer_bar: ProgressBar
var _prayer_text: Label
var _gift_text: Label
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_state: Label
var _gate_box: VBoxContainer
var _gate_bar: ProgressBar
var _gate_text: Label
var _bark: Label
var _announce: Label
var _skill: Label
var _flash: ColorRect
var _result: PanelContainer
var _bark_tween: Tween
var _announce_tween: Tween
var _skill_tween: Tween


func setup(b) -> void:
	battle = b
	layer = 10

	# Party panels, bottom left.
	var party_panel := PanelContainer.new()
	party_panel.add_theme_stylebox_override("panel", GameState.panel_style())
	party_panel.anchor_top = 1.0
	party_panel.anchor_bottom = 1.0
	party_panel.offset_left = 28
	party_panel.offset_top = -250
	party_panel.offset_bottom = -28
	party_panel.offset_right = 560
	add_child(party_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	party_panel.add_child(pv)
	for f in battle.party:
		var name_l := GameState.label("", 24)
		pv.add_child(name_l)
		var hp := GameState.bar(Color(0.35, 0.8, 0.45), Vector2(480, 18))
		pv.add_child(hp)
		_party_rows.append({"fighter": f, "label": name_l, "bar": hp})
	_prayer_text = GameState.label("PRAYER", 24, Color(1.0, 0.85, 0.5))
	pv.add_child(_prayer_text)
	_prayer_bar = GameState.bar(Color(1.0, 0.78, 0.3), Vector2(480, 14))
	pv.add_child(_prayer_bar)

	# Gift list for the controlled member, bottom right.
	_gift_text = GameState.label("", 26, Color(0.92, 0.88, 0.8))
	_gift_text.anchor_left = 1.0
	_gift_text.anchor_right = 1.0
	_gift_text.anchor_top = 1.0
	_gift_text.anchor_bottom = 1.0
	_gift_text.offset_left = -640
	_gift_text.offset_right = -32
	_gift_text.offset_top = -170
	_gift_text.offset_bottom = -28
	_gift_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gift_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_gift_text)

	# Boss bar, top centre.
	_boss_box = VBoxContainer.new()
	_boss_box.anchor_left = 0.25
	_boss_box.anchor_right = 0.75
	_boss_box.offset_top = 24
	_boss_box.visible = battle.boss != null
	add_child(_boss_box)
	var bn := GameState.label("TADDEUS GALL  ·  The Porter", 30, Color(1.0, 0.8, 0.45))
	bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(bn)
	_boss_bar = GameState.bar(Color(0.85, 0.25, 0.2), Vector2(0, 22))
	_boss_box.add_child(_boss_bar)
	_boss_state = GameState.label("", 26)
	_boss_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_state)
	_gate_box = VBoxContainer.new()
	_gate_box.visible = false
	_boss_box.add_child(_gate_box)
	_gate_text = GameState.label("", 24, Color(1.0, 0.5, 0.35))
	_gate_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_box.add_child(_gate_text)
	_gate_bar = GameState.bar(Color(1.0, 0.45, 0.15), Vector2(0, 16))
	_gate_box.add_child(_gate_bar)

	_bark = _centered_label(32, 0.2, 0.26, Color(1.0, 0.95, 0.85))
	_announce = _centered_label(64, 0.36, 0.46, Color(1.0, 0.82, 0.5))
	_skill = _centered_label(36, 0.29, 0.34, Color(0.75, 0.9, 1.0))

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)


func _centered_label(size: int, top: float, bottom: float, color: Color) -> Label:
	var l := GameState.label("", size, color)
	l.anchor_left = 0.1
	l.anchor_right = 0.9
	l.anchor_top = top
	l.anchor_bottom = bottom
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate.a = 0.0
	add_child(l)
	return l


func _process(_delta: float) -> void:
	if battle == null:
		return
	for row: Dictionary in _party_rows:
		var f = row["fighter"]
		var mark := "▶ " if f == battle.controlled and not battle.all_ai else "   "
		var shield := "  [Shield]" if battle.party_shield > 0.0 and f.is_alive() else ""
		var down := "  (down)" if not f.is_alive() else ""
		row["label"].text = "%s%s   %d / %d%s%s" % [mark, f.display_name, f.hp, f.max_hp, shield, down]
		row["bar"].max_value = f.max_hp
		row["bar"].value = f.hp
	_prayer_bar.value = battle.prayer
	_prayer_text.text = "PRAYER  %d" % int(battle.prayer)

	var c = battle.controlled
	if c and is_instance_valid(c) and not battle.all_ai:
		var lines: Array[String] = ["%s" % c.display_name]
		var keys := [GameState.btn("gift_1"), GameState.btn("gift_2")]
		for slot in [1, 2]:
			var g: Dictionary = c.gift_info(slot)
			if g.is_empty():
				continue
			var cost := "  (%d)" % g["cost"] if g["cost"] > 0 else ""
			var avail := "" if c.can_use_gift(slot) else "  ·"
			lines.append("%s  %s%s%s" % [keys[slot - 1], g["name"], cost, avail])
		lines.append("%s attack   %s dodge   %s switch" % [GameState.btn("attack"), GameState.btn("dodge"), GameState.btn("switch_member")])
		_gift_text.text = "\n".join(lines)
	else:
		_gift_text.text = ""

	var b = battle.boss
	if b and is_instance_valid(b):
		_boss_bar.max_value = b.max_hp
		_boss_bar.value = b.hp
		if not b.is_alive():
			_boss_state.text = "Defeated"
		elif b.disguised:
			_boss_state.text = "Seraph veil: damage absorbed.  Ilka's Discernment can expose him."
		elif b.state == "broken":
			_boss_state.text = "Broken: taking extra damage!"
		else:
			_boss_state.text = "Exposed"
		var gp: float = battle.gate_pressure
		_gate_box.visible = gp >= 0.0
		if gp >= 0.0:
			_gate_bar.value = gp * 100.0
			_gate_text.text = "THE GATES ARE CLOSING   hold them: %d / %d hits" % [b.gate_hits, battle.gate_hits_needed]


func bark(speaker: String, text: String) -> void:
	_bark.text = "%s:  \"%s\"" % [speaker, text] if speaker != "" else text
	if _bark_tween:
		_bark_tween.kill()
	_bark.modulate.a = 1.0
	_bark_tween = create_tween()
	_bark_tween.tween_interval(2.6)
	_bark_tween.tween_property(_bark, "modulate:a", 0.0, 0.5)


func announce(text: String, time: float = 1.4) -> void:
	_announce.text = text
	if _announce_tween:
		_announce_tween.kill()
	_announce.modulate.a = 0.0
	_announce_tween = create_tween()
	_announce_tween.tween_property(_announce, "modulate:a", 1.0, 0.2)
	_announce_tween.tween_interval(time)
	_announce_tween.tween_property(_announce, "modulate:a", 0.0, 0.4)


func skill_name(who: String, skill: String) -> void:
	_skill.text = "%s  ·  %s" % [who, skill]
	if _skill_tween:
		_skill_tween.kill()
	_skill.modulate.a = 1.0
	_skill_tween = create_tween()
	_skill_tween.tween_interval(1.0)
	_skill_tween.tween_property(_skill, "modulate:a", 0.0, 0.3)


func flash(color: Color, time: float) -> void:
	_flash.color = Color(color.r, color.g, color.b, 0.7)
	var t := create_tween()
	t.tween_property(_flash, "color:a", 0.0, time)


func show_result(title: String, lines: Array) -> void:
	_result = PanelContainer.new()
	_result.add_theme_stylebox_override("panel", GameState.panel_style())
	_result.anchor_left = 0.32
	_result.anchor_right = 0.68
	_result.anchor_top = 0.3
	_result.anchor_bottom = 0.6
	add_child(_result)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_result.add_child(v)
	var t := GameState.label(title, 56, Color(1.0, 0.82, 0.5))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for line in lines:
		var l := GameState.label(line, 28)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
