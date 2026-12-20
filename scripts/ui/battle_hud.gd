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

## Every colour is a master palette step (style guide, "UI style"): HP on
## the Blood ramp, Vigor and Battery in Concord, Prayer in Holy gold leaf.
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const RED := UiTheme.BLOOD_5
const BLUE := UiTheme.CONCORD_4
const GOLD := UiTheme.BRONZE_5
const BONE := UiTheme.BONE_5
const PRAYER := UiTheme.HOLY_4
## Low HP: numbers turn Ember 5 and the bar pulses below this share.
const LOW_HP := 0.25
const LOW := UiTheme.EMBER_5
## The pale trail that shows a hit's size, then drains after TRAIL_DELAY.
const TRAIL := UiTheme.BONE_4
const TRAIL_DELAY := 0.35
const TRAIL_SPEED := 0.8
## Idle Ward pips: Ash 5.
const PIP_GREY := UiTheme.ASH_5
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
var _boss_name: Label
## Each damage trail: {"bar": the HP bar, "trail": the pale bar behind it,
## "wait": seconds before it drains}.
var _trails: Array[Dictionary] = []
var _pulse := 0.0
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
	mv.add_child(_with_trail(_main_hp))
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
		var pb := GameState.bar(PRAYER, Vector2(189, 14))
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
		col.add_child(_with_trail(hp))
		var vg := GameState.bar(BLUE, Vector2(0, 7))
		col.add_child(vg)
		_ally_rows.append({"fighter": f, "label": l, "num": num, "hp": hp, "vg": vg, "card": card})

	# Controls help, bottom right.
	_help = GameState.label("", 26, UiTheme.BONE_4)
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

	# King bar, top centre.
	_boss_box = VBoxContainer.new()
	_boss_box.anchor_left = 0.22
	_boss_box.anchor_right = 0.78
	_boss_box.offset_top = 24
	_boss_box.visible = battle.boss != null
	add_child(_boss_box)
	# The king's name and title come from his data file (data/bosses/).
	_boss_name = GameState.label(boss_title(battle.boss), 36, GOLD)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	_boss_bar = GameState.bar(RED, Vector2(0, 24))
	_boss_box.add_child(_with_trail(_boss_bar))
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
	_gate_text = GameState.label("", 30, UiTheme.EMBER_4)
	_gate_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_box.add_child(_gate_text)
	_gate_bar = GameState.bar(UiTheme.EMBER_4, Vector2(0, 18))
	_gate_box.add_child(_gate_bar)

	_bark = _centered_label(36, 0.3, 0.37, BONE)
	_announce = _centered_label(72, 0.42, 0.52, GOLD)
	_skill = _centered_label(40, 0.37, 0.42, Color(0.72, 0.95, 0.96))

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)


## The king's bar heading: "NAME  ·  Title", from the boss's data.
static func boss_title(b) -> String:
	if b == null or not is_instance_valid(b):
		return ""
	var t: String = String(b.get("boss_title")) if b.get("boss_title") != null else ""
	return String(b.display_name).to_upper() + ("  ·  " + t if t != "" else "")


## Wraps an HP bar with a pale trail bar behind it: a hit leaves the lost
## share showing for TRAIL_DELAY seconds, then it drains (classic action JRPG
## feel, and the size of each hit reads at a glance).
func _with_trail(bar: ProgressBar) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = bar.custom_minimum_size
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var trail := GameState.bar(TRAIL, bar.custom_minimum_size)
	trail.name = "Trail"
	trail.set_anchors_preset(Control.PRESET_FULL_RECT)
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(trail)
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	holder.add_child(bar)
	_trails.append({"bar": bar, "trail": trail, "wait": 0.0})
	return holder


func _update_trails(delta: float) -> void:
	for t: Dictionary in _trails:
		var bar: ProgressBar = t["bar"]
		var trail: ProgressBar = t["trail"]
		trail.max_value = bar.max_value
		if trail.value <= bar.value:
			trail.value = bar.value
			t["wait"] = TRAIL_DELAY
		elif t["wait"] > 0.0:
			t["wait"] = float(t["wait"]) - delta
		else:
			trail.value = maxf(bar.value, trail.value - bar.max_value * TRAIL_SPEED * delta)


## Low HP: the bar breathes and its numbers turn Ember while under LOW_HP.
static func is_low(hp: float, max_hp: float) -> bool:
	return hp > 0.0 and max_hp > 0.0 and hp / max_hp < LOW_HP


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


func _process(delta: float) -> void:
	if battle == null:
		return
	_pulse = fmod(_pulse + delta * 4.0, TAU)
	var glow := 1.0 + 0.35 * (0.5 + 0.5 * sin(_pulse))
	var c = battle.controlled
	if c and is_instance_valid(c):
		_main_name.text = c.display_name + ("" if c.is_alive() else "  (down)")
		_main_hp_text.text = "HP  %d / %d      Ward  %s" % [c.hp, c.max_hp, pips_text(c)]
		_main_hp.max_value = c.max_hp
		_main_hp.value = c.hp
		var low := is_low(c.hp, c.max_hp)
		_main_hp.modulate = Color(glow, glow, glow) if low else Color(1, 1, 1)
		_main_hp_text.add_theme_color_override("font_color", PixelFont.snap(LOW if low else BONE))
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
		lab.text = f.display_name
		num.text = "%d / %d" % [f.hp, f.max_hp] if f.is_alive() else "(down)"
		row["hp"].max_value = f.max_hp
		row["hp"].value = f.hp
		var ally_low := is_low(f.hp, f.max_hp)
		num.add_theme_color_override("font_color", PixelFont.snap(LOW if ally_low else BONE))
		row["hp"].modulate = Color(glow, glow, glow) if ally_low else Color(1, 1, 1)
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
	_update_pips()
	_update_trails(delta)
	_bark.visible = not battle.ring.is_open()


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
	var hint := GameState.label("%s choose" % GameState.btn("confirm"), 24, UiTheme.DIM)
	hint.name = "DefeatHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	_menu_index = 0
	_menu_open = true
	_refresh_menu()
	var choice: String = await defeat_choice
	return choice


## The selected row is in gold leaf behind a diamond (style guide,
## "Selection"); the other is faded ink.
const MARK := "◆  "


func _refresh_menu() -> void:
	for i in _menu_rows.size():
		var on := i == _menu_index
		_menu_rows[i].add_theme_color_override("font_color", UiTheme.GOLD_LEAF if on else UiTheme.DIM)
		_menu_rows[i].text = (MARK if on else "") + _menu_rows[i].text.trim_prefix(MARK)


func _input(event: InputEvent) -> void:
	if not _menu_open:
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("move_down") \
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_menu_index = 1 - _menu_index
		Sfx.play("tick", 1.0, -10.0)
		_refresh_menu()
	elif event.is_action_pressed("attack") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		_menu_open = false
		Sfx.play("bell", 1.0, -6.0)
		defeat_choice.emit("retry" if _menu_index == 0 else "waystone")
	else:
		return
	get_viewport().set_input_as_handled()
