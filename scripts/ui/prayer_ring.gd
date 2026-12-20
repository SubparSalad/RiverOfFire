extends CanvasLayer
## The Prayer ring (X / Space): pick a gift and the member who prays it.
##
## Pause rule from the combat spec: if the ring holds a gift that costs 2 or 3
## Petitions the battle fully pauses while it is open; with only 1-Petition
## gifts it slows the battle to 10% instead.

var battle
var _panel: PanelContainer
var _title: Label
var _list: VBoxContainer
var _hint: Label
var _entries: Array = []
var _rows: Array[Label] = []
var _index := 0
var _open := false
var _slowing := false
var _opened_ms := 0


func setup(b) -> void:
	battle = b
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", GameState.panel_style())
	_panel.anchor_left = 0.3
	_panel.anchor_right = 0.7
	_panel.anchor_top = 0.24
	_panel.anchor_bottom = 0.24
	_panel.visible = false
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	_title = GameState.label("PRAYER", 40, Color(0.87, 0.75, 0.48))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	_list = VBoxContainer.new()
	v.add_child(_list)
	_hint = GameState.label("", 26, Color(0.78, 0.69, 0.56))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GameState.live_hint(_hint, func() -> String:
		return "%s pray    %s close" % [GameState.btn("confirm"), GameState.btn("cancel")])
	v.add_child(_hint)


func is_open() -> bool:
	return _open


func is_slowing() -> bool:
	return _open and _slowing


func open() -> void:
	if _open:
		return
	_entries.clear()
	for f in battle.opponents_of(1):
		for id: String in f.gifts:
			_entries.append({"member": f, "gift": id})
	if _entries.is_empty():
		battle.bark("", "No one here can pray a gift.")
		return
	_open = true
	_opened_ms = Time.get_ticks_msec()
	_index = 0
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	var needs_pause := false
	for e: Dictionary in _entries:
		var g: Dictionary = GameState.GIFTS[e["gift"]]
		if g["cost"] >= 2:
			needs_pause = true
		var row := GameState.label("", 32)
		_list.add_child(row)
		_rows.append(row)
	_slowing = not needs_pause
	if needs_pause:
		battle.get_tree().paused = true
	else:
		Engine.time_scale = battle.base_time_scale() * 0.1
	_panel.visible = true
	_refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	_panel.visible = false
	if battle.get_tree():
		battle.get_tree().paused = false
	Engine.time_scale = battle.base_time_scale()


func _process(_delta: float) -> void:
	if _open:
		_refresh()


func _refresh() -> void:
	var pet: int = battle.petitions()
	_title.text = "PRAYER   " + "◆".repeat(pet) + "◇".repeat(3 - pet)
	for i in _entries.size():
		var e: Dictionary = _entries[i]
		var g: Dictionary = GameState.GIFTS[e["gift"]]
		var f = e["member"]
		var reason: String = f.gift_block_reason(e["gift"])
		var cost := "◆".repeat(g["cost"])
		var mark := "▶ " if i == _index else "   "
		var tail := "" if reason == "" else "   (%s)" % reason
		_rows[i].text = "%s%s · %s  %s%s" % [mark, f.display_name.split(" ")[0], g["name"], cost, tail]
		_rows[i].add_theme_color_override("font_color",
			Color(0.91, 0.86, 0.75) if reason == "" else Color(0.54, 0.5, 0.45))


func _input(event: InputEvent) -> void:
	if not _open:
		return
	# Ignore the press that opened the ring.
	if Time.get_ticks_msec() - _opened_ms < 120:
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_index = (_index - 1 + _entries.size()) % _entries.size()
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_index = (_index + 1) % _entries.size()
	elif event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		var e: Dictionary = _entries[_index]
		var f = e["member"]
		var reason: String = f.gift_block_reason(e["gift"])
		if reason == "":
			close()
			f.cast_gift(e["gift"])
		else:
			Sfx.play("scrape", 1.4, -8.0)
	elif event.is_action_pressed("backstep") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("prayer_ring"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()
