extends CanvasLayer
## Battle HUD (combat spec, "Battle UI"; style guide, "UI style"):
## - controlled member: large HP (red) and Vigor / Battery (blue-grey) bars
## - other members: small HP and Vigor bars
## - Prayer: a thin gold bar in three Petition segments
## - king bar: name, HP, Ward pips, Radiance state, gate pressure
## - Ward pips (iron shields) float over every enemy; Broken shows a countdown
## - barks, announcements, skill names, results, and the Retry menu
## Sizes are set for the 1920 x 1080 layout so they stay legible at 1280 x 800.
## Numbers and short tags (HP, Ward, Vigor, Prayer, the pips) are set in the
## chunky pixel font (pixel_font.gd); names and sentences stay in EB Garamond.

signal defeat_choice(choice: String)

const RED := Color(0.77, 0.29, 0.18)
const BLUE := Color(0.25, 0.64, 0.71)
const GOLD := Color(0.87, 0.75, 0.48)
const BONE := Color(0.91, 0.86, 0.75)
## Idle Ward pips: Ash 5.
const PIP_GREY := Color("#8A7F72")
const Portraits := preload("res://scripts/visual/portraits.gd")
const PixelFont := preload("res://scripts/ui/pixel_font.gd")

var battle

var _main_name: Label
var _main_face: TextureRect
var _main_hp: ProgressBar
var _main_hp_text: Label
var _main_vg: ProgressBar
var _main_vg_text: Label
var _ally_rows: Array = []
var _prayer_bars: Array[ProgressBar] = []
var _prayer_text: Label
var _help: Label
## Co-op: who is waiting for a member, and the join hint.
var _coop_line: Label
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_pips: Label
var _boss_state: Label
var _gate_box: VBoxContainer
var _gate_bar: ProgressBar
var _gate_text: Label
var _bark: Label
var _announce: Label
var _skill: Label
var _flash: ColorRect
var _pip_labels := {}
var _bark_tween: Tween
var _announce_tween: Tween
var _skill_tween: Tween
var _menu_open := false
var _menu_index := 0
var _menu_rows: Array[Label] = []


func setup(b) -> void:
	battle = b
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Controlled member, bottom left.
	var main := PanelContainer.new()
	main.add_theme_stylebox_override("panel", GameState.panel_style())
	main.anchor_top = 1.0
	main.anchor_bottom = 1.0
	main.offset_left = 28
	main.offset_top = -330
	main.offset_bottom = -28
	main.offset_right = 770
	add_child(main)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 14)
	main.add_child(mrow)
	_main_face = _face_rect(Vector2(112, 112))
	mrow.add_child(_main_face)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 4)
	mrow.add_child(mv)
	_main_name = GameState.label("", 36, GOLD)
	mv.add_child(_main_name)
	_main_hp_text = PixelFont.label("", PixelFont.HUD_SCALE, BONE)
	mv.add_child(_main_hp_text)
	_main_hp = GameState.bar(RED, Vector2(580, 26))
	mv.add_child(_main_hp)
	_main_vg_text = PixelFont.label("", PixelFont.HUD_SCALE, BONE)
	mv.add_child(_main_vg_text)
	_main_vg = GameState.bar(BLUE, Vector2(580, 16))
	mv.add_child(_main_vg)
	_prayer_text = PixelFont.label("PRAYER", PixelFont.HUD_SCALE, GOLD)
	mv.add_child(_prayer_text)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 6)
	mv.add_child(ph)
	for i in 3:
		var pb := GameState.bar(GOLD, Vector2(189, 14))
		pb.max_value = 100
		ph.add_child(pb)
		_prayer_bars.append(pb)

	# The rest of the party: a column of cards on the right, each with the
	# member's face, name and bars (classic JRPG party HUD).
	var allies := VBoxContainer.new()
	allies.anchor_left = 1.0
	allies.anchor_right = 1.0
	allies.anchor_top = 0.24
	allies.anchor_bottom = 0.24
	allies.offset_left = -470
	allies.offset_right = -28
	allies.add_theme_constant_override("separation", 10)
	add_child(allies)
	for f in battle.party:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", GameState.panel_style())
		card.add_to_group("ally_card")
		allies.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var face := _face_rect(Vector2(72, 72))
		face.texture = Portraits.face(String(f.member_id))
		row.add_child(face)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)
		# Name in EB Garamond, HP in the pixel font beside it.
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 12)
		col.add_child(top)
		var l := GameState.label("", 26, BONE)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		top.add_child(l)
		var num := PixelFont.label("", PixelFont.HUD_SCALE, BONE)
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(num)
		var hp := GameState.bar(RED, Vector2(0, 12))
		col.add_child(hp)
		var vg := GameState.bar(BLUE, Vector2(0, 7))
		col.add_child(vg)
		_ally_rows.append({"fighter": f, "label": l, "num": num, "hp": hp, "vg": vg, "card": card})

	# Controls help, bottom right.
	_help = GameState.label("", 26, Color(0.78, 0.69, 0.56))
	_help.anchor_left = 1.0
	_help.anchor_right = 1.0
	_help.anchor_top = 1.0
	_help.anchor_bottom = 1.0
	_help.offset_left = -700
	_help.offset_right = -32
	_help.offset_top = -230
	_help.offset_bottom = -28
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_help.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_help)

	# Co-op line, top left under the area name: join hint and who waits.
	_coop_line = GameState.label("", 24, BONE)
	_coop_line.name = "CoopLine"
	_coop_line.position = Vector2(32, 24)
	_coop_line.visible = false
	add_child(_coop_line)

	# King bar, top centre.
	_boss_box = VBoxContainer.new()
	_boss_box.anchor_left = 0.22
	_boss_box.anchor_right = 0.78
	_boss_box.offset_top = 24
	_boss_box.visible = battle.boss != null
	add_child(_boss_box)
	var bn := GameState.label("TADDEUS GALL  ·  The Porter", 36, GOLD)
	bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(bn)
	_boss_bar = GameState.bar(RED, Vector2(0, 24))
	_boss_box.add_child(_boss_bar)
	_boss_pips = PixelFont.label("", PixelFont.HUD_SCALE, PIP_GREY)
	_boss_pips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_pips)
	_boss_state = GameState.label("", 28, BONE)
	_boss_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_box.add_child(_boss_state)
	_gate_box = VBoxContainer.new()
	_gate_box.visible = false
	_boss_box.add_child(_gate_box)
	_gate_text = GameState.label("", 30, Color(0.93, 0.54, 0.15))
	_gate_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_box.add_child(_gate_text)
	_gate_bar = GameState.bar(Color(0.76, 0.34, 0.05), Vector2(0, 18))
	_gate_box.add_child(_gate_bar)

	_bark = _centered_label(36, 0.3, 0.37, BONE)
	_announce = _centered_label(72, 0.42, 0.52, GOLD)
	_skill = _centered_label(40, 0.37, 0.42, Color(0.72, 0.95, 0.96))

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)


func _face_rect(size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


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


static func pips_text(who) -> String:
	var n: int = who.ward_pips()
	return "◆".repeat(n) + "◇".repeat(maxi(0, who.ward_pips_max - n))


func _process(_delta: float) -> void:
	if battle == null:
		return
	var c = battle.controlled
	var coop: bool = Coop.is_coop()
	if c and is_instance_valid(c):
		_main_name.text = ("P1 · " if coop else "") + c.display_name + ("" if c.is_alive() else "  (down)")
		_main_name.add_theme_color_override("font_color", Coop.color(0) if coop else GOLD)
		_main_hp_text.text = "HP  %d / %d      Ward  %s" % [c.hp, c.max_hp, pips_text(c)]
		_main_hp.max_value = c.max_hp
		_main_hp.value = c.hp
		_main_vg_text.text = "%s  %d / %d" % [c.resource_name(), int(c.vigor), c.max_vigor]
		_main_vg.max_value = c.max_vigor
		_main_vg.value = c.vigor
		_main_face.texture = Portraits.face(String(c.member_id)) if "member_id" in c else null
	for row: Dictionary in _ally_rows:
		var f = row["fighter"]
		var lab: Label = row["label"]
		var num: Label = row["num"]
		row["card"].visible = f != c
		row["card"].modulate = Color(1, 1, 1) if f.is_alive() else Color(0.55, 0.45, 0.45)
		var who: int = int(f.pilot) if coop and f.controlled else -1
		lab.text = ("P%d · " % (who + 1) if who >= 0 else "") + f.display_name
		lab.add_theme_color_override("font_color", Coop.color(who) if who >= 0 else BONE)
		num.text = "%d / %d" % [f.hp, f.max_hp] if f.is_alive() else "(down)"
		row["hp"].max_value = f.max_hp
		row["hp"].value = f.hp
		row["vg"].max_value = f.max_vigor
		row["vg"].value = f.vigor
	for i in 3:
		_prayer_bars[i].value = clampf(battle.prayer - i * 100.0, 0.0, 100.0)
	# The three bars show the Petitions; while Wisdom runs, its timer takes
	# their note's place so the line fits the panel in the pixel font.
	var note: String = "(%d Petitions)" % battle.petitions()
	if battle.wisdom_time > 0.0:
		note = "Wisdom %ds" % ceil(battle.wisdom_time)
	_prayer_text.text = "PRAYER  %d / 300  %s" % [int(battle.prayer), note]

	if not battle.all_ai:
		var lines: Array[String] = []
		if c and is_instance_valid(c):
			for slot in [1, 2]:
				var art: Dictionary = c.art_for(slot)
				if not art.is_empty():
					lines.append("%s  %s  (%d)" % [GameState.btn("art_%d" % slot), art["name"], art["cost"]])
		lines.append("%s attack   %s backstep / Stand Firm" % [GameState.btn("attack"), GameState.btn("backstep")])
		lines.append("%s Prayer ring   %s switch" % [GameState.btn("prayer_ring"), GameState.btn("switch")])
		if battle.can_flee():
			lines.append("%s flee" % GameState.btn("flee"))
		_help.text = "\n".join(lines)
	else:
		_help.text = ""

	var b = battle.boss
	if b and is_instance_valid(b):
		_boss_bar.max_value = b.max_hp
		_boss_bar.value = b.hp
		_boss_pips.text = "Ward  " + pips_text(b) + ("   PHASE %d" % b.phase)
		if not b.is_alive():
			_boss_state.text = "Defeated"
		elif b.is_broken():
			_boss_state.text = "BROKEN  %.1f s   every hit is critical" % b.broken_time
		elif b.disguised:
			_boss_state.text = "Radiance: damage absorbed. Ilka's Discernment can expose him."
		else:
			_boss_state.text = "Exposed  %d s" % ceil(b.exposed_time)
		var gp: float = battle.gate_pressure
		_gate_box.visible = gp >= 0.0
		if gp >= 0.0:
			_gate_bar.value = gp * 100.0
			_gate_text.text = "THE GATES ARE CLOSING   hold them: %d / %d hits" % [b.gate_hits, battle.gate_hits_needed]
	_update_coop_line()
	_update_pips()
	_bark.visible = not battle.ring.is_open()


## Co-op: names the players waiting for a free member and, when a controller
## nobody holds is connected, how to join.
func _update_coop_line() -> void:
	var parts: Array[String] = []
	for i in range(1, Coop.count()):
		if battle.pilot_of(i) == null:
			parts.append("P%d waiting" % (i + 1))
	if Coop.join_open and Coop.count() < Coop.MAX_PLAYERS and _free_pad():
		parts.append("Start on another controller: join")
	_coop_line.text = "   ·   ".join(parts)
	_coop_line.visible = not parts.is_empty()


func _free_pad() -> bool:
	for pad: int in Input.get_connected_joypads():
		if Coop.player_with_device(pad) < 0:
			return true
	return false


## Ward pips over every enemy (iron shields), Broken countdown.
func _update_pips() -> void:
	for e in battle.enemies:
		if not is_instance_valid(e):
			continue
		if e == battle.boss:
			continue
		var l: Label3D = _pip_labels.get(e)
		if l == null:
			l = PixelFont.label_3d("", PixelFont.PIP_SCALE, PIP_GREY)
			l.position = Vector3(0, (e.sprite.height if e.sprite else 2.0) + 0.9, 0)
			e.add_child(l)
			_pip_labels[e] = l
		l.visible = e.is_alive()
		if e.is_broken():
			l.text = "BROKEN %.1f" % e.broken_time
			l.modulate = PixelFont.snap(GOLD)
		else:
			l.text = pips_text(e)
			l.modulate = PixelFont.snap(PIP_GREY)


func petition_filled(_count: int) -> void:
	for pb in _prayer_bars:
		var t := create_tween()
		t.tween_property(pb, "modulate", Color(2.0, 1.8, 1.2), 0.1)
		t.tween_property(pb, "modulate", Color(1, 1, 1), 0.5)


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


func _result_panel(title: String, lines: Array) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GameState.panel_style())
	panel.anchor_left = 0.3
	panel.anchor_right = 0.7
	panel.anchor_top = 0.3
	panel.anchor_bottom = 0.62
	add_child(panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var t := GameState.label(title, 60, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for line in lines:
		var l := GameState.label(line, 32, BONE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return v


func show_result(title: String, lines: Array) -> void:
	_result_panel(title, lines)


## Defeat: Retry from the battle's start, or wake at the waystone.
## Returns "retry" or "waystone".
func show_defeat_menu() -> String:
	if battle.all_ai:
		show_result("THE PARTY HAS FALLEN", [])
		await get_tree().create_timer(1.0).timeout
		return "waystone"
	var v := _result_panel("THE PARTY HAS FALLEN", [])
	_menu_rows.clear()
	for text in ["Retry the battle", "Wake at the waystone  (Resolve -10)"]:
		var l := GameState.label(text, 34, BONE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		_menu_rows.append(l)
	_menu_index = 0
	_menu_open = true
	_refresh_menu()
	var choice: String = await defeat_choice
	return choice


func _refresh_menu() -> void:
	for i in _menu_rows.size():
		_menu_rows[i].modulate = Color(1, 1, 1) if i == _menu_index else Color(0.6, 0.56, 0.5)
		_menu_rows[i].text = ("▶ " if i == _menu_index else "") + _menu_rows[i].text.trim_prefix("▶ ")


func _input(event: InputEvent) -> void:
	if not _menu_open:
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("move_down") \
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_menu_index = 1 - _menu_index
		_refresh_menu()
	elif event.is_action_pressed("attack") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		_menu_open = false
		defeat_choice.emit("retry" if _menu_index == 0 else "waystone")
	else:
		return
	get_viewport().set_input_as_handled()
