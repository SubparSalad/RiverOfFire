extends CanvasLayer
## The camp menu (the classic JRPG main menu), opened with Start / Tab / Esc in
## town, on the world map and in the field. It pauses the game.
##   Items        use consumables on a party member
##   Equip        weapon, the Armor of God slots, a charm, and ammunition
##   Craft        ammunition, gear, food, medicines, scrolls and fishing tackle
##   Quests       the Main and Optional quest log
##   Status       stats, gifts, Arts and the Armor of God slots
##   Tactics      how each AI-driven member fights, and who leads
##   Gifts & Arts what each member can do in battle
##   Options      graphics, retro filter, volume, AI dialogue and API key
##   Save         one save slot
##   Quit         back to the title
## The title screen reuses the Options page through open_options_only().

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Gear := preload("res://scripts/data/gear.gd")
const Quests := preload("res://scripts/data/quests.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")
const Endings := preload("res://scripts/data/endings.gd")
const EndingViewer := preload("res://scripts/ui/ending_viewer.gd")
const Collectibles := preload("res://scripts/data/collectibles.gd")
const Dungeons := preload("res://scripts/data/dungeons.gd")
const Places := preload("res://scripts/data/places.gd")
const DungeonContent := preload("res://scripts/data/content.gd")
const SceneRunner := preload("res://scripts/story/scene_runner.gd")
const Content := preload("res://scripts/data/content.gd")

signal closed

const PAGES := ["Items", "Equip", "Skills", "Craft", "Quests", "Log", "Status", "Tactics", "Gifts & Arts", "Options", "Save", "Quit to Title"]
## Names for GameState.act in the debug room (style guide, "The descent").
const ACT_NAMES := ["Opening", "Act I", "Act II", "Act III", "Act IV"]

var _root: Control
var _commands: VBoxContainer
var _cmd_panel: PanelContainer
var _content: VBoxContainer
var _content_title: Label
var _party_box: HBoxContainer
var _info: Label
var _toast: Label
var _page := ""
var _status_member := 0
var _options_only := false
var _last_command: Button
## The game script's scene the debug room is playing now (kept while it plays).
var _scene_runner: RefCounted


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	_options_only = false
	visible = true
	get_tree().paused = true
	GameState.menu_open = true
	Sfx.play("open", 1.0, -6.0)
	_cmd_panel.visible = true
	_party_box.get_parent().visible = true
	_refresh_party()
	_show_page("Items", false)
	(_commands.get_child(0) as Button).grab_focus()


## Title screen: just the Options page.
func open_options_only() -> void:
	_options_only = true
	visible = true
	GameState.menu_open = true
	_cmd_panel.visible = false
	_party_box.get_parent().visible = false
	_show_page("Options", true)


func close() -> void:
	if not visible:
		return
	visible = false
	if not _options_only:
		get_tree().paused = false
	GameState.menu_open = false
	GameState.save_settings()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (event.is_action_pressed("pause") and not _options_only):
		get_viewport().set_input_as_handled()
		var f := get_viewport().gui_get_focus_owner()
		if _options_only or f == null or f.get_parent() == _commands or event.is_action_pressed("pause"):
			close()
		elif _last_command:
			_last_command.grab_focus()
	elif (_page == "Status" or _page == "Equip" or _page == "Skills") and (event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left")):
		var f := get_viewport().gui_get_focus_owner()
		if f != null and f.get_parent() == _commands:
			return
		var n := GameState.party_order.size()
		_status_member = (_status_member + (1 if event.is_action_pressed("ui_right") else -1) + n) % n
		_show_page(_page, true)
		get_viewport().set_input_as_handled()


# --- layout -----------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.015, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	_root.add_child(UiTheme.vignette())

	var cmd_panel := PanelContainer.new()
	cmd_panel.anchor_left = 0.03
	cmd_panel.anchor_right = 0.25
	cmd_panel.anchor_top = 0.05
	cmd_panel.anchor_bottom = 0.73
	_root.add_child(cmd_panel)
	_cmd_panel = cmd_panel
	# Twelve commands fit the panel at 16:9 (the tightest shape; the Steam
	# Deck's 16:10 is taller). With Debug added the list scrolls with focus.
	var cmd_scroll := ScrollContainer.new()
	cmd_scroll.name = "CommandScroll"
	cmd_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cmd_scroll.follow_focus = true
	cmd_panel.add_child(cmd_scroll)
	_commands = VBoxContainer.new()
	_commands.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_commands.add_theme_constant_override("separation", 2)
	cmd_scroll.add_child(_commands)
	var pages: Array = PAGES.duplicate()
	if GameState.debug_mode:
		pages.insert(pages.size() - 1, "Debug")
	for p: String in pages:
		var b := UiTheme.button(p, 24)
		b.pressed.connect(_on_command.bind(p, b))
		b.focus_entered.connect(func() -> void:
			Sfx.play("tick", 1.0, -10.0)
			_last_command = b
			if _page != p and p != "Quit to Title" and p != "Save":
				_show_page(p, false))
		_commands.add_child(b)

	var info_panel := PanelContainer.new()
	info_panel.anchor_left = 0.03
	info_panel.anchor_right = 0.25
	info_panel.anchor_top = 0.75
	info_panel.anchor_bottom = 0.95
	_root.add_child(info_panel)
	_info = UiTheme.label("", 26)
	info_panel.add_child(_info)

	var party_panel := PanelContainer.new()
	party_panel.anchor_left = 0.27
	party_panel.anchor_right = 0.97
	party_panel.anchor_top = 0.05
	party_panel.anchor_bottom = 0.27
	_root.add_child(party_panel)
	_party_box = HBoxContainer.new()
	_party_box.add_theme_constant_override("separation", 40)
	party_panel.add_child(_party_box)

	var content_panel := PanelContainer.new()
	content_panel.anchor_left = 0.27
	content_panel.anchor_right = 0.97
	content_panel.anchor_top = 0.29
	content_panel.anchor_bottom = 0.95
	_root.add_child(content_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content_panel.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	scroll.add_child(vb)
	_content_title = UiTheme.title_label("", 40)
	vb.add_child(_content_title)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 10)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(_content)

	_toast = UiTheme.label("", 30, UiTheme.GOLD)
	_toast.anchor_left = 0.27
	_toast.anchor_right = 0.97
	_toast.anchor_top = 0.955
	_toast.anchor_bottom = 0.995
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_toast)


func _refresh_party() -> void:
	for c in _party_box.get_children():
		c.queue_free()
	var w := mini(520, int(1240.0 / maxf(1.0, GameState.party_order.size())) - 40)
	for id: String in GameState.party_order:
		var m: Dictionary = GameState.party[id]
		# Each member's painted face beside their bars, as in classic JRPG menus.
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 12)
		cell.add_child(_portrait_rect(Portraits.face(id), Vector2(84, 84), "face_" + id))
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(w - 96, 0)
		cell.add_child(col)
		w -= 96
		var lead := "   (leader)" if id == GameState.leader_id else ""
		col.add_child(UiTheme.label("%s%s" % [m["name"], lead], 32, UiTheme.speaker_color(m["name"]), "bold"))
		col.add_child(UiTheme.label("Lv %d   %s" % [m["level"], m["title"]], 24, UiTheme.DIM))
		var hp_bar := UiTheme.bar(Color(0.72, 0.16, 0.1), Vector2(w - 40, 18))
		hp_bar.max_value = GameState.stats(id)["max_hp"]
		hp_bar.value = m["hp"]
		col.add_child(UiTheme.label("HP  %d / %d" % [m["hp"], GameState.stats(id)["max_hp"]], 24))
		col.add_child(hp_bar)
		var res := "Battery" if m["art_resource"] == "battery" else "Vigor"
		var v_bar := UiTheme.bar(Color(0.25, 0.6, 0.72) if res == "Battery" else Color(0.75, 0.6, 0.25), Vector2(w - 40, 12))
		v_bar.max_value = m["max_vigor"]
		v_bar.value = m["vigor"]
		col.add_child(UiTheme.label("%s  %d / %d" % [res, m["vigor"], m["max_vigor"]], 24))
		col.add_child(v_bar)
		_party_box.add_child(cell)
		w += 96
	var t := int(GameState.play_time)
	var where: String = GameState.place_name if GameState.place_name != "" else GameState.place_for(GameState.location)
	_info.text = "%s\nDenarii  %d\nTime  %d:%02d\nSwallowed  %d / 412" % [where, GameState.denarii, t / 3600, (t / 60) % 60, GameState.swallowed_rescued]


func _on_command(p: String, b: Button) -> void:
	_last_command = b
	match p:
		"Save":
			_show_page("Save", true)
		"Quit to Title":
			close()
			GameState.return_to_title()
		_:
			_show_page(p, true)


func _clear() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()


func _toast_text(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(2.2)
	t.tween_property(_toast, "modulate:a", 0.0, 0.6)


## Builds a page. With focus = true the first control in it takes focus.
func _show_page(p: String, focus: bool) -> void:
	_page = p
	_clear()
	_content_title.text = p
	match p:
		"Items":
			_page_items()
		"Equip":
			_page_equip()
		"Skills":
			_page_skill_ranks()
		"Craft":
			_page_craft()
		"Quests":
			_page_quests()
		"Log":
			_page_log()
		"Debug":
			_page_debug()
		"Status":
			_page_status()
		"Tactics":
			_page_tactics()
		"Gifts & Arts":
			_page_skills()
		"Options":
			_page_options()
		"Save":
			_page_save()
	if focus and p != "Log":
		_focus_first.call_deferred()


func _focus_first() -> void:
	for c in _content.get_children():
		var ctl := _find_focusable(c)
		if ctl:
			ctl.grab_focus()
			return


func _find_focusable(n: Node) -> Control:
	if n is Control and (n as Control).focus_mode == Control.FOCUS_ALL and n.is_visible_in_tree():
		return n
	for c in n.get_children():
		var f := _find_focusable(c)
		if f:
			return f
	return null


# --- pages ------------------------------------------------------------------------

func _page_items() -> void:
	if GameState.inventory.is_empty():
		_content.add_child(UiTheme.label("The pack is empty.", 28, UiTheme.DIM))
		return
	for id: String in GameState.ITEMS:
		var n := GameState.item_count(id)
		if n <= 0:
			continue
		var it: Dictionary = GameState.ITEMS[id]
		var row := HBoxContainer.new()
		var b := UiTheme.button("%s   x%d" % [it["name"], n], 30)
		b.custom_minimum_size = Vector2(440, 0)
		b.pressed.connect(_choose_item_target.bind(id))
		row.add_child(b)
		row.add_child(UiTheme.label(it["desc"], 26, UiTheme.DIM))
		_content.add_child(row)
	_page_items_pack()


## Materials and spare ammunition, listed under the consumables.
func _page_items_pack() -> void:
	var rows: Array[String] = []
	for id: String in GameState.inventory:
		if GameState.ITEMS.has(id) or Gear.GEAR.has(id):
			continue
		rows.append("%s   x%d" % [GameState.item_name(id), GameState.item_count(id)])
	if rows.is_empty():
		return
	_content.add_child(UiTheme.label("Materials and ammunition", 28, UiTheme.GOLD, "bold"))
	for r in rows:
		_content.add_child(UiTheme.label(r, 26, UiTheme.DIM))


func _choose_item_target(id: String) -> void:
	# The party's food, salves and scrolls (the Act I crafts) need no target.
	if GameState.item_for_party(id):
		var msg := GameState.use_item(id, GameState.leader_id)
		_toast_text(msg if msg != "" else "It would do nothing now.")
		if msg != "":
			Sfx.play("gift")
		_refresh_party()
		_show_page("Items", true)
		return
	_clear()
	var it: Dictionary = GameState.ITEMS[id]
	_content_title.text = "Use %s on..." % it["name"]
	for mid: String in GameState.party_order:
		var m: Dictionary = GameState.party[mid]
		var b := UiTheme.button("%s     HP %d / %d" % [m["name"], m["hp"], GameState.stats(mid)["max_hp"]], 30)
		b.pressed.connect(func() -> void:
			var msg := GameState.use_item(id, mid)
			_toast_text(msg if msg != "" else "It would do nothing now.")
			if msg != "":
				Sfx.play("gift")
			_refresh_party()
			_show_page("Items", true))
		_content.add_child(b)
	_focus_first.call_deferred()


func _page_status() -> void:
	var id: String = GameState.party_order[_status_member % GameState.party_order.size()]
	var m: Dictionary = GameState.party[id]
	_content_title.text = "Status  ·  %s" % m["name"]
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 60)
	_content.add_child(cols)
	cols.add_child(_portrait_rect(Portraits.portrait(id), Vector2(256, 320), "portrait_" + id))
	var left := VBoxContainer.new()
	cols.add_child(left)
	var need: int = m["level"] * 40
	var res := "Battery" if m["art_resource"] == "battery" else "Vigor"
	for line: String in [
		m["title"],
		"Level  %d      EXP to next  %d" % [m["level"], need - int(m["exp"])],
		"HP  %d / %d" % [m["hp"], GameState.stats(id)["max_hp"]],
		"%s  %d / %d" % [res, m["vigor"], m["max_vigor"]],
		"Attack  %d      Defense  %d      Faith  %d" % [GameState.stats(id)["atk"], GameState.stats(id)["def"], GameState.stats(id)["faith"]],
		"Ward  %s" % "◆".repeat(int(m["ward_pips"])),
		"Tactic  %s" % GameState.TACTICS[m["tactic"]]["name"],
	]:
		left.add_child(UiTheme.label(line, 28))
	var right := VBoxContainer.new()
	cols.add_child(right)
	right.add_child(UiTheme.label("The Armor of God", 30, UiTheme.GOLD, "bold"))
	for slot: String in Gear.SLOTS:
		var gid: String = m.get("equip", {}).get(slot, "")
		var l := UiTheme.label("%s   %s" % [Gear.SLOT_NAMES[slot], Gear.name_of(gid) if gid != "" else "—"], 24,
			Gear.tier_color(gid) if gid != "" else UiTheme.DIM)
		right.add_child(l)
	var nav := UiTheme.button("◀  Next member  ▶", 26)
	nav.pressed.connect(func() -> void:
		_status_member += 1
		_show_page("Status", true))
	_content.add_child(nav)


## A palette-snapped portrait or face, scaled with hard pixel edges.
func _portrait_rect(tex: Texture2D, size: Vector2, node_name: String) -> TextureRect:
	var r := TextureRect.new()
	r.name = node_name
	r.add_to_group("portrait")
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return r


func _gear_bonus_text(gid: String) -> String:
	if not Gear.GEAR.has(gid):
		return ""
	var g: Dictionary = Gear.GEAR[gid]
	var parts: Array[String] = []
	for k: String in ["atk", "def", "hp", "faith"]:
		if g.has(k):
			parts.append("%s +%d" % [{"atk": "Atk", "def": "Def", "hp": "HP", "faith": "Faith"}[k], g[k]])
	if g.has("speed"):
		parts.append("Speed +%.1f" % g["speed"])
	return "  ".join(parts)


func _page_equip() -> void:
	var id: String = GameState.party_order[_status_member % GameState.party_order.size()]
	var m: Dictionary = GameState.party[id]
	_content_title.text = "Equip  ·  %s" % m["name"]
	var st := GameState.stats(id)
	_content.add_child(UiTheme.label("Attack %d    Defense %d    Faith %d    HP %d" % [st["atk"], st["def"], st["faith"], st["max_hp"]], 26, UiTheme.DIM))
	for slot: String in Gear.SLOTS:
		var gid: String = m["equip"].get(slot, "")
		var b := UiTheme.button("%s:   %s" % [Gear.SLOT_NAMES[slot], Gear.name_of(gid) if gid != "" else "—"], 26)
		if gid != "":
			b.add_theme_color_override("font_color", Gear.tier_color(gid))
		b.pressed.connect(_choose_gear.bind(id, slot))
		b.focus_entered.connect(func() -> void:
			_info.text = Gear.GEAR[gid]["desc"] if gid != "" else "Nothing worn.")
		_content.add_child(b)
	var ammo := GameState.ammo_choices(id)
	if not ammo.is_empty():
		var cur: String = m.get("ammo", "")
		var label := "%s   (%s)" % [Gear.name_of(cur), "unlimited" if Gear.AMMO.get(cur, {}).get("infinite", false) else "x%d" % GameState.item_count(cur)]
		var ab := UiTheme.button("Ammunition:   " + label, 26)
		ab.pressed.connect(func() -> void:
			var i := ammo.find(cur)
			m["ammo"] = ammo[(i + 1) % ammo.size()]
			_show_page("Equip", true))
		_content.add_child(ab)
	var nav := UiTheme.button("◀  Next member  ▶", 24)
	nav.pressed.connect(func() -> void:
		_status_member += 1
		_show_page("Equip", true))
	_content.add_child(nav)


func _choose_gear(id: String, slot: String) -> void:
	_clear()
	_content_title.text = "%s  ·  %s" % [GameState.party[id]["name"], Gear.SLOT_NAMES[slot]]
	var cur: String = GameState.party[id]["equip"].get(slot, "")
	for gid: String in GameState.gear_choices(id, slot):
		var g: Dictionary = Gear.GEAR[gid]
		var worn := "   (worn)" if gid == cur else ("   x%d" % GameState.item_count(gid))
		var b := UiTheme.button("%s%s     %s" % [g["name"], worn, _gear_bonus_text(gid)], 26)
		b.add_theme_color_override("font_color", Gear.tier_color(gid))
		b.focus_entered.connect(func() -> void: _info.text = "%s  ·  %s" % [Gear.TIERS[g["tier"]]["name"], g["desc"]])
		b.pressed.connect(func() -> void:
			GameState.equip(id, slot, gid)
			Sfx.play("coin", 0.8, -6.0)
			_refresh_party()
			_show_page("Equip", true))
		_content.add_child(b)
	if slot != "weapon" and cur != "":
		var off := UiTheme.button("Take it off", 26)
		off.pressed.connect(func() -> void:
			GameState.equip(id, slot, "")
			_refresh_party()
			_show_page("Equip", true))
		_content.add_child(off)
	var back := UiTheme.button("Back", 26)
	back.pressed.connect(func() -> void: _show_page("Equip", true))
	_content.add_child(back)
	_focus_first.call_deferred()


func _page_craft() -> void:
	var open: Array[String] = []
	for spec: String in GameState.SPECIALTIES:
		var best: Array = GameState.best_specialty(spec)
		if int(best[0]) > 0:
			open.append("%s %d (%s)" % [GameState.SPECIALTIES[spec]["name"], best[0], GameState.party[best[1]]["name"].split(" ")[0]])
	var head := UiTheme.label("Bezalel's Craft at the campfire:  " + (",  ".join(open) if not open.is_empty() else "no specialty open yet. Raise skills first."),
		24, UiTheme.DIM)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(head)
	var craft_shown := ""
	for rid: String in Gear.RECIPES:
		var r: Dictionary = Gear.RECIPES[rid]
		# A heading where the list moves on to the next craft.
		if String(r["craft"]) != craft_shown:
			craft_shown = String(r["craft"])
			var ch := UiTheme.label(craft_shown, 26, UiTheme.GOLD, "bold")
			ch.name = "craft_" + craft_shown.to_lower()
			_content.add_child(ch)
		var needs: Array[String] = []
		for k: String in r["needs"]:
			needs.append("%s %d/%d" % [GameState.item_name(k), GameState.item_count(k), r["needs"][k]])
		var makes := "%s x%d" % [GameState.item_name(r["makes"][0]), r["makes"][1]]
		var b := UiTheme.button("%s %d  ·  %s     %s" % [r["craft"], int(r.get("level", 1)), makes, ",  ".join(needs)], 24)
		b.name = "recipe_" + rid
		var block: String = GameState.craft_block(rid)
		if block != "":
			b.modulate = Color(1, 1, 1, 0.5)
		b.focus_entered.connect(func() -> void:
			_info.text = GameState.craft_block(rid) if GameState.craft_block(rid) != "" else "Ready to make.")
		b.pressed.connect(func() -> void:
			var why: String = GameState.craft_block(rid)
			if GameState.craft(rid):
				Sfx.play("bell", 1.2, -6.0)
				_toast_text("Made %s." % makes)
				_show_page("Craft", true)
			else:
				Sfx.play("scrape", 1.0, -6.0)
				_toast_text(why))
		_content.add_child(b)


## Skills (story bible, "Layer 1"): spend SP on ranks, see which specialties
## (Layer 2, Bezalel's Craft) are open. Left and right change the member.
func _page_skill_ranks() -> void:
	var id: String = GameState.party_order[_status_member % GameState.party_order.size()]
	var m: Dictionary = GameState.party[id]
	var sp := int(m.get("sp", 0))
	_content_title.text = "Skills  ·  %s" % m["name"]
	_content.add_child(UiTheme.label("%d SP to spend.  SP comes from battle." % sp, 26, UiTheme.GOLD))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	_content.add_child(cols)
	var grid := GridContainer.new()
	grid.name = "SkillGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	cols.add_child(grid)
	for sid: String in GameState.SKILLS:
		var sk: Dictionary = GameState.SKILLS[sid]
		var rank: int = GameState.skill_rank(id, sid)
		var cost: int = GameState.skill_cost(id, sid)
		var b := UiTheme.button(sk["name"], 24)
		b.name = "skill_" + sid
		b.custom_minimum_size.x = 250
		if cost < 0 or sp < cost:
			b.modulate = Color(1, 1, 1, 0.6)
		b.focus_entered.connect(func() -> void: _info.text = "%s  ·  %s" % [String(sk["group"]).capitalize(), sk["desc"]])
		b.pressed.connect(func() -> void:
			if GameState.raise_skill(id, sid):
				Sfx.play("bell", 1.2, -6.0)
				_toast_text("%s rank %d." % [sk["name"], GameState.skill_rank(id, sid)])
				_refresh_party()
			else:
				Sfx.play("scrape", 1.0, -6.0)
				_toast_text("Top rank." if GameState.skill_cost(id, sid) < 0 else "Not enough SP.")
			_show_page("Skills", false)
			_focus_named("skill_" + sid))
		grid.add_child(b)
		grid.add_child(UiTheme.label("◆".repeat(rank) + "◇".repeat(GameState.SKILL_MAX - rank), 24, UiTheme.GOLD if rank > 0 else UiTheme.DIM))
		grid.add_child(UiTheme.label("top" if cost < 0 else "%d SP" % cost, 24, UiTheme.PARCHMENT if cost >= 0 and sp >= cost else UiTheme.DIM))
	var right := VBoxContainer.new()
	right.name = "Specialties"
	cols.add_child(right)
	right.add_child(UiTheme.label("Bezalel's Craft", 28, UiTheme.GOLD, "bold"))
	for spec: String in GameState.SPECIALTIES:
		var sd: Dictionary = GameState.SPECIALTIES[spec]
		var lv: int = GameState.specialty_level(id, spec)
		right.add_child(UiTheme.label("%s   %s" % [sd["name"], "level %d" % lv if lv > 0 else "closed"], 26,
			UiTheme.PARCHMENT if lv > 0 else UiTheme.DIM))
		var names: Array[String] = []
		for sid: String in sd["skills"]:
			names.append(String(GameState.SKILLS.get(sid, {}).get("name", sid)))
		right.add_child(UiTheme.label("    " + " + ".join(names), 24, UiTheme.DIM))
	var nav := UiTheme.button("◀  Next member  ▶", 26)
	nav.pressed.connect(func() -> void:
		_status_member += 1
		_show_page("Skills", true))
	_content.add_child(nav)


func _focus_named(node_name: String) -> void:
	var n := _content.find_child(node_name, true, false)
	if n is Control:
		(n as Control).grab_focus()


func _page_quests() -> void:
	for kind: String in ["main", "optional"]:
		_content.add_child(UiTheme.label("Main" if kind == "main" else "Optional", 30, UiTheme.GOLD, "bold"))
		var any := false
		for qid: String in Quests.QUESTS:
			var q: Dictionary = Quests.QUESTS[qid]
			if q["kind"] != kind or not GameState.quests.has(qid):
				continue
			any = true
			var done := GameState.quest_done(qid)
			var b := UiTheme.button(("◆  " if done else "◇  ") + q["title"], 26)
			if done:
				b.modulate = Color(1, 1, 1, 0.55)
			b.focus_entered.connect(func() -> void: _info.text = q["desc"])
			_content.add_child(b)
			if not done:
				_content.add_child(UiTheme.label("      " + GameState.quest_objective(qid), 24, UiTheme.PARCHMENT))
		if kind == "optional":
			for uid: String in Quests.UNIQUE_QUESTS:
				if not GameState.uniques.has(uid):
					continue
				any = true
				var done: bool = GameState.uniques[uid] == "defeated"
				var u: Dictionary = Quests.UNIQUE_QUESTS[uid]
				var b := UiTheme.button(("◆  " if done else "◇  ") + u["title"], 26)
				b.add_theme_color_override("font_color", Gear.TIERS["unique"]["color"])
				b.focus_entered.connect(func() -> void: _info.text = u["hint"])
				_content.add_child(b)
		if not any:
			_content.add_child(UiTheme.label("      None yet.", 24, UiTheme.DIM))
	_deeds_section()


## The Book of Deeds, under the quest log: the hidden sets found so far (Lost
## Coins, Luke 15:8-10; Empty Jars, 2 Kgs 4:1-7) and what Widow Hanna gives
## next for coins. Each row takes focus and explains itself in the info box.
func _deeds_section() -> void:
	_content.add_child(UiTheme.label("Book of Deeds", 30, UiTheme.GOLD, "bold"))
	var coins := GameState.lost_coins()
	var jars := GameState.empty_jars()
	var rows: Array = [
		["DeedsCoins", "Lost Coins   %d / %d" % [coins, int(Collectibles.SET_SIZE["coin"])],
			"Coins glint by lamplight\nto a party at a walk (%s).\nHold %s to sweep." % [GameState.btn("walk"), GameState.btn("sweep").trim_prefix("Hold ")]],
		["DeedsJars", "Empty Jars   %d / %d" % [jars, int(Collectibles.SET_SIZE["jar"])],
			"\"Even empty vessels;\nborrow not a few.\"\n2 Kings 4:3"],
		["DeedsHanna", hanna_line(), "Widow Hanna travels\nwith the refugees.\nBring her Lost Coins."],
	]
	for r: Array in rows:
		var b := UiTheme.button("◇  " + String(r[1]), 26)
		b.name = String(r[0])
		var info := String(r[2])
		b.focus_entered.connect(func() -> void: _info.text = info)
		_content.add_child(b)


## Widow Hanna's line in the Book of Deeds: rewards waiting for her to give,
## the next one and the coins it needs, or every reward given.
func hanna_line() -> String:
	var due := GameState.hanna_rewards_due()
	if not due.is_empty():
		return "Widow Hanna has %d reward%s waiting" % [due.size(), "" if due.size() == 1 else "s"]
	var next := GameState.hanna_next_reward()
	if next == "":
		return "Widow Hanna has given every reward"
	var r: Dictionary = Collectibles.REWARDS[next]
	return "Widow Hanna's next reward at %d coins: %s" % [int(r["coins"]), String(r["name"])]


## The dialogue log: the last lines said, newest at the bottom. Each line
## takes focus so a pad scrolls through them.
func _page_log() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var lines: Array = GameState.dialogue_log.slice(maxi(0, GameState.dialogue_log.size() - 80))
	if lines.is_empty():
		list.add_child(UiTheme.label("Nothing said yet.", 24, UiTheme.DIM))
		return
	var last: Button = null
	for line: Array in lines:
		var speaker: String = line[0]
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = (speaker + ":  " if speaker != "" else "") + String(line[1])
		b.add_theme_font_size_override("font_size", UiTheme.px(24))
		b.add_theme_font_override("font", UiTheme.font("italic" if speaker == "" else "regular"))
		b.add_theme_color_override("font_color", UiTheme.speaker_color(speaker) if speaker != "" else UiTheme.DIM)
		b.add_theme_color_override("font_focus_color", UiTheme.GOLD)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(b)
		last = b
	# Open at the newest line.
	last.grab_focus.call_deferred()
	scroll.set_deferred("scroll_vertical", 1 << 20)


## The debug room (roadmap phase 1), shown with --debug: party picker,
## Harvest and affection editors, story flags, money and materials, and
## jumps to each scene. Every control is a button, so it works on a pad.
func _page_debug() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var add := func(text: String, f: Callable) -> Button:
		var b := UiTheme.button(text, 24)
		b.pressed.connect(func() -> void:
			f.call(b)
			Sfx.play("tick")
			_refresh_party())
		list.add_child(b)
		return b
	list.add_child(UiTheme.label("Party", 26, UiTheme.GOLD, "bold"))
	for id: String in GameState.RECRUITS:
		add.call("%s:   %s" % [GameState.RECRUITS[id]["name"], "in the party" if GameState.party.has(id) else "away"], func(b: Button) -> void:
			if GameState.party.has(id):
				GameState.dismiss(id)
			else:
				GameState.recruit(id)
			b.text = "%s:   %s" % [GameState.RECRUITS[id]["name"], "in the party" if GameState.party.has(id) else "away"])
	add.call("Level up the party (+5)", func(_b: Button) -> void:
		for id: String in GameState.party:
			for i in 5:
				GameState._level_up(GameState.party[id])
		GameState.restore_party())
	list.add_child(UiTheme.label("Harvest and affection (hidden in play)", 26, UiTheme.GOLD, "bold"))
	add.call("Harvest:   %d   (press: +20, wraps)" % GameState.harvest, func(b: Button) -> void:
		GameState.harvest = -100 if GameState.harvest >= 100 else mini(100, GameState.harvest + 20)
		b.text = "Harvest:   %d   (press: +20, wraps)" % GameState.harvest)
	for i in GameState.party_order.size():
		for j in range(i + 1, GameState.party_order.size()):
			var a: String = GameState.party_order[i]
			var c: String = GameState.party_order[j]
			var label := "%s & %s" % [GameState.party[a]["name"].split(" ")[0], GameState.party[c]["name"].split(" ")[0]]
			add.call("%s:   %d" % [label, GameState.affection_of(a, c)], func(b: Button) -> void:
				var v := GameState.affection_of(a, c)
				GameState.change_affection(a, c, -v if v >= 100 else 10)
				b.text = "%s:   %d" % [label, GameState.affection_of(a, c)])
	list.add_child(UiTheme.label("Story flags", 26, UiTheme.GOLD, "bold"))
	var act_text := func() -> String:
		return "Act:   %s   (party wears %s)" % [ACT_NAMES[GameState.act], ACT_NAMES[GameState.party_look()]]
	add.call(act_text.call(), func(b: Button) -> void:
		GameState.act = (GameState.act + 1) % ACT_NAMES.size()
		get_tree().call_group("party_walker", "refresh_look")
		b.text = act_text.call())
	add.call("The Porter defeated:   %s" % GameState.boss_defeated, func(b: Button) -> void:
		GameState.boss_defeated = not GameState.boss_defeated
		b.text = "The Porter defeated:   %s" % GameState.boss_defeated)
	add.call("Bulkhead open:   %s" % GameState.door_open, func(b: Button) -> void:
		GameState.door_open = not GameState.door_open
		b.text = "Bulkhead open:   %s" % GameState.door_open)
	for f: String in ["prologue", "intro", "waystone_seen", "descended", "epilogue", "reunion"]:
		add.call("%s:   %s" % [f, GameState.flags.get(f, false)], func(b: Button) -> void:
			GameState.flags[f] = not GameState.flags.get(f, false)
			get_tree().call_group("party_walker", "refresh_look")
			b.text = "%s:   %s" % [f, GameState.flags[f]])
	add.call("Resolve:   %d   (press: +10, wraps)" % GameState.resolve, func(b: Button) -> void:
		GameState.resolve = 0 if GameState.resolve >= 100 else mini(100, GameState.resolve + 10)
		b.text = "Resolve:   %d   (press: +10, wraps)" % GameState.resolve)
	list.add_child(UiTheme.label("Supplies", 26, UiTheme.GOLD, "bold"))
	add.call("+500 denarii", func(_b: Button) -> void: GameState.denarii += 500)
	add.call("+5 of every material", func(_b: Button) -> void:
		for mid: String in Gear.MATERIALS:
			GameState.add_item(mid, 5))
	_debug_endings(list, add)
	list.add_child(UiTheme.label("Go to", 26, UiTheme.GOLD, "bold"))
	for dest: Array in [["Bethabara", "town"], ["The valley", "world"], ["The Gates", "gates"]]:
		add.call(String(dest[0]), func(_b: Button) -> void:
			close()
			GameState.town_id = "bethabara"
			GameState.go_to(String(dest[1])))
	add.call("Fight the Porter", func(_b: Button) -> void:
		close()
		GameState.start_battle("boss_gall", Vector3.ZERO))
	_debug_dungeons(add)
	# Last, as the longest list: the game script's scenes.
	_debug_scenes(list, add)


## The debug room's dungeons (the dungeon kit, data/dungeons/): walk each
## one from its entrance, and fight its boss straight away (the fight returns
## to the dungeon). `add` is the debug page's button maker.
func _debug_dungeons(add: Callable) -> void:
	for id: String in Dungeons.DUNGEONS:
		var d: Dictionary = Dungeons.DUNGEONS[id]
		var where := String(Places.PLACES.get(String(d.get("place", id)), {}).get("name", id.capitalize()))
		var go: Button = add.call("Go to: %s" % where.replace("The ", "the "), func(_b: Button) -> void:
			close()
			GameState.start_dungeon(id))
		go.name = "Dungeon_" + id
		var g := Dungeons.boss_group(d)
		if g.is_empty():
			continue
		var kinds: Array = g.get("enemies", [])
		var boss_name := "boss"
		if not kinds.is_empty():
			boss_name = String(DungeonContent.enemies().get(String(kinds[0]), {}).get("name", "boss")).to_lower()
		# The party comes back a few steps short of where the boss stood.
		var at: Vector3 = g.get("pos", Vector3.ZERO)
		var fight: Button = add.call("Fight the %s" % boss_name, func(_b: Button) -> void:
			close()
			if GameState.enter_dungeon(id):
				GameState.location = "dungeon"
				GameState.start_dungeon_battle(Dungeons.encounter_id(id, String(g.get("id", "boss"))), kinds, at + Vector3(0, 0, 4)))
		fight.name = "DungeonBoss_" + id


## The debug room's endings (roadmap phase 1: an ending viewer, so every
## ending can be tested): the ending this run would reach, the rescue count,
## the flags and Marks the endings read, and one button per named ending that
## opens its card. `add` is the debug page's button maker.
func _debug_endings(list: VBoxContainer, add: Callable) -> void:
	list.add_child(UiTheme.label("Endings", 26, UiTheme.GOLD, "bold"))
	var would := UiTheme.label("", 24, UiTheme.PARCHMENT)
	would.name = "EndingWould"
	list.add_child(would)
	var update := func() -> void:
		var id := Endings.pick(GameState.ending_state())
		would.text = "This run would end:   %s" % String(Endings.ENDINGS[id]["name"])
	update.call()
	add.call("Rescued:   %d   (press: +50, wraps at 412)" % GameState.swallowed_rescued, func(b: Button) -> void:
		GameState.swallowed_rescued = 0 if GameState.swallowed_rescued >= Endings.RESCUE_TOTAL else mini(Endings.RESCUE_TOTAL, GameState.swallowed_rescued + 50)
		b.text = "Rescued:   %d   (press: +50, wraps at 412)" % GameState.swallowed_rescued)
	for f: String in Endings.FLAGS:
		var what: String = Endings.FLAGS[f]
		add.call("%s:   %s" % [what, GameState.flags.get(f, false)], func(b: Button) -> void:
			GameState.flags[f] = not GameState.flags.get(f, false)
			b.text = "%s:   %s" % [what, GameState.flags[f]])
	for mid: String in GameState.party_order:
		var who: String = String(GameState.party[mid]["name"]).split(" ")[0]
		var flag := "marked_" + mid
		add.call("%s took the Mark:   %s" % [who, GameState.flags.get(flag, false)], func(b: Button) -> void:
			GameState.flags[flag] = not GameState.flags.get(flag, false)
			b.text = "%s took the Mark:   %s" % [who, GameState.flags[flag]])
	for id: String in Endings.ENDINGS:
		var e: Dictionary = Endings.ENDINGS[id]
		var note: String = ("   (%s)" % String(e["note"])) if String(e["note"]) != "" else ""
		var b: Button = add.call("%s%s   ·   %s" % [String(e["name"]), note, String(e["path_name"])], func(btn: Button) -> void:
			open_ending(id, btn))
		b.name = "Ending_" + id
	# Harvest, Resolve, the party and these flags all change the ending, so
	# the line above follows every press on the page.
	for c in list.get_children():
		if c is Button:
			(c as Button).pressed.connect(update)


## The debug room's script preview (content scope, Phase 2: the script in
## the game): the lead, and every scene made from the game script, each a
## button that closes the menu and plays it where the party stands. Scenes
## play on the run's own state, so their choices change Harvest, affection
## and flags as they would in the story. `add` is the debug page's button maker.
func _debug_scenes(list: VBoxContainer, add: Callable) -> void:
	list.add_child(UiTheme.label("The game script", 26, UiTheme.GOLD, "bold"))
	var lead_text := func() -> String:
		return "Lead:   %s   (co-lead %s)" % [GameState.lead_name(), GameState.co_lead_name()]
	var lb: Button = add.call(lead_text.call(), func(b: Button) -> void:
		GameState.set_lead(GameState.co_lead())
		b.text = lead_text.call())
	lb.name = "LeadToggle"
	var head := UiTheme.label("Play a scene", 24, UiTheme.DIM)
	head.name = "PlaySceneList"
	list.add_child(head)
	var scenes := Content.scenes()
	for sid: String in scenes:
		var sc: Dictionary = scenes[sid]
		var route := String(sc.get("route", ""))
		var only := ("   (%s route)" % route.capitalize()) if route != "" else ""
		var b: Button = add.call("%s   %s%s" % [sid, String(sc.get("title", "")), only], func(_b: Button) -> void:
			close()
			play_scene(sid))
		b.name = "Scene_" + sid


## Plays scene `id` of the game script where the party stands (the debug room).
func play_scene(id: String) -> void:
	var runner := SceneRunner.new()
	_scene_runner = runner
	await runner.play(id)
	if _scene_runner == runner:
		_scene_runner = null


## Opens the ending card viewer for ending `id` over the menu, with the
## current run's state. Closing it gives focus back to `from`.
func open_ending(id: String, from: Control = null) -> CanvasLayer:
	var old := get_node_or_null("EndingViewer")
	if old:
		remove_child(old)
		old.queue_free()
	var v := EndingViewer.new()
	v.name = "EndingViewer"
	add_child(v)
	v.show_ending(id, GameState.ending_state())
	v.closed.connect(func() -> void:
		if is_instance_valid(from) and from.is_visible_in_tree():
			from.grab_focus())
	# Closing the menu closes the card with it.
	closed.connect(v.close, CONNECT_ONE_SHOT)
	return v


func _page_tactics() -> void:
	_content.add_child(UiTheme.label("How each member fights when you are not controlling them.", 26, UiTheme.DIM))
	for id: String in GameState.party_order:
		var m: Dictionary = GameState.party[id]
		var row := VBoxContainer.new()
		var b := UiTheme.button("%s:   %s" % [m["name"], GameState.TACTICS[m["tactic"]]["name"]], 30)
		var desc := UiTheme.label(GameState.TACTICS[m["tactic"]]["desc"], 24, UiTheme.DIM)
		b.pressed.connect(func() -> void:
			var keys: Array = GameState.TACTICS.keys()
			var next: String = keys[(keys.find(m["tactic"]) + 1) % keys.size()]
			m["tactic"] = next
			b.text = "%s:   %s" % [m["name"], GameState.TACTICS[next]["name"]]
			desc.text = GameState.TACTICS[next]["desc"]
			Sfx.play("tick"))
		row.add_child(b)
		row.add_child(desc)
		_content.add_child(row)
	var lead := UiTheme.button("Leader:   %s" % GameState.party[GameState.leader_id]["name"], 30)
	lead.pressed.connect(func() -> void:
		var order := GameState.party_order
		GameState.leader_id = order[(order.find(GameState.leader_id) + 1) % order.size()]
		lead.text = "Leader:   %s" % GameState.party[GameState.leader_id]["name"]
		_refresh_party())
	_content.add_child(lead)
	_content.add_child(UiTheme.label("The leader is who you control when a battle starts.", 24, UiTheme.DIM))


func _page_skills() -> void:
	for id: String in GameState.party_order:
		var m: Dictionary = GameState.party[id]
		_content.add_child(UiTheme.label(m["name"], 32, UiTheme.speaker_color(m["name"]), "bold"))
		var res := "Battery" if m["art_resource"] == "battery" else "Vigor"
		var arts: Array = GameState.ARTS.get(id, [])
		for i in arts.size():
			var slot: Dictionary = arts[i]
			var btn_name := GameState.btn("art_%d" % (i + 1))
			var close_a: Dictionary = slot["close"]
			var far_a: Dictionary = slot["far"]
			var txt := "%s   %s (%d %s)" % [btn_name, close_a["name"], close_a["cost"], res]
			if far_a["name"] != close_a["name"]:
				txt += "   ·   at range: %s (%d)" % [far_a["name"], far_a["cost"]]
			_content.add_child(UiTheme.label(txt, 26))
		for g: String in m["gifts"]:
			var gd: Dictionary = GameState.GIFTS[g]
			_content.add_child(UiTheme.label("Gift  ·  %s  (%d Petition%s)   %s" % [gd["name"], gd["cost"], "" if gd["cost"] == 1 else "s", gd["desc"]], 26, UiTheme.GOLD))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	_content.add_child(spacer)
	var ok := UiTheme.button("Back", 26)
	ok.pressed.connect(func() -> void:
		if _last_command:
			_last_command.grab_focus())
	_content.add_child(ok)


func _page_options() -> void:
	var s := GameState.settings
	var preset := UiTheme.button("Graphics:   %s" % Graphics.preset.capitalize(), 30)
	preset.pressed.connect(func() -> void:
		var i := Graphics.PRESETS.find(Graphics.preset)
		Graphics.preset = Graphics.PRESETS[(i + 1) % Graphics.PRESETS.size()]
		Graphics.apply()
		s["preset"] = Graphics.preset
		preset.text = "Graphics:   %s" % Graphics.preset.capitalize())
	_content.add_child(preset)
	_content.add_child(UiTheme.label("Ultra for a strong PC. Deck keeps the look on Steam Deck with FSR upscaling.", 24, UiTheme.DIM))
	var retro := UiTheme.button("Retro PS1 filter:   %s" % ("On" if Graphics.retro_filter else "Off"), 30)
	retro.pressed.connect(func() -> void:
		Graphics.set_retro(not Graphics.retro_filter)
		s["retro"] = Graphics.retro_filter
		retro.text = "Retro PS1 filter:   %s" % ("On" if Graphics.retro_filter else "Off"))
	_content.add_child(retro)
	var vol := UiTheme.button("Sound effects:   %d%%" % int(round(Sfx.volume * 100)), 30)
	vol.pressed.connect(func() -> void:
		var v := Sfx.volume + 0.1
		if v > 1.01:
			v = 0.0
		Sfx.volume = v
		s["sfx_volume"] = v
		vol.text = "Sound effects:   %d%%" % int(round(v * 100))
		Sfx.play("bell"))
	_content.add_child(vol)

	_content.add_child(UiTheme.label("AI dialogue", 32, UiTheme.GOLD, "bold"))
	var ai := UiTheme.button("AI-written NPC and party dialogue:   %s" % ("On" if s["ai_dialogue"] else "Off"), 30)
	ai.pressed.connect(func() -> void:
		s["ai_dialogue"] = not s["ai_dialogue"]
		ai.text = "AI-written NPC and party dialogue:   %s" % ("On" if s["ai_dialogue"] else "Off"))
	_content.add_child(ai)
	_content.add_child(UiTheme.label("Townsfolk and the party speak fresh lines written by Claude, in the voice of the story bible. "
		+ "Written lines play whenever it is off or the connection fails. Needs an Anthropic API key and the internet.", 24, UiTheme.DIM))
	var key_row := HBoxContainer.new()
	key_row.add_child(UiTheme.label("API key", 28))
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
	_content.add_child(key_row)
	if s.get("_key_from_env", false):
		_content.add_child(UiTheme.label("Using ANTHROPIC_API_KEY from the environment (not saved).", 24, UiTheme.DIM))
	var status := UiTheme.label("", 26, UiTheme.SKY)
	var test := UiTheme.button("Test connection", 28)
	test.pressed.connect(func() -> void:
		status.text = "Asking..."
		status.text = await AIDialogue.test_connection())
	_content.add_child(test)
	_content.add_child(status)
	_content.add_child(UiTheme.label("The key is stored in your settings file on this computer.", 24, UiTheme.DIM))


func _page_save() -> void:
	var where := GameState.save_summary()
	_content.add_child(UiTheme.label("Slot 1:   %s" % (where if where != "" else "empty"), 28))
	var b := UiTheme.button("Save here", 30)
	b.pressed.connect(func() -> void:
		var ok := GameState.save_game()
		_toast_text("Saved." if ok else "Could not save.")
		Sfx.play("bell" if ok else "scrape")
		_show_page("Save", true))
	_content.add_child(b)
