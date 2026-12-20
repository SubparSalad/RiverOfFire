extends Node
## Plays field chatter (scripts/data/chatter.gd) in bubbles over heads: the
## party trade a line now and then while you explore, and townsfolk mutter as
## you pass. Bubbles never show during dialogue, menus or scene changes.

const ChatterData := preload("res://scripts/data/chatter.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

const FIRST_DELAY := 14.0
const GAP_MIN := 30.0
const GAP_MAX := 55.0
const LINE_TIME := 3.0
const NPC_RADIUS := 4.5
const NPC_COOLDOWN := 22.0

var place := "world"
## Callable returning a Dictionary: member id -> the Node3D walking for them.
var walkers_fn := Callable()
## Townsfolk id -> Node3D (town only).
var npcs := {}
var leader: Node3D
## Bubbles shown so far (tests).
var shown := 0

var _wait := FIRST_DELAY
var _playing := false
var _npc_next := {}
var _npc_check := 0.0
var _rng := RandomNumberGenerator.new()
var _last := -1


func setup(where: String, lead: Node3D, walkers: Callable, townsfolk: Dictionary = {}) -> void:
	place = where
	leader = lead
	walkers_fn = walkers
	npcs = townsfolk
	name = "Chatter"
	_rng.randomize()


func _quiet() -> bool:
	return GameState.dialogue_active or GameState.menu_open or GameState.is_transitioning() or GameState.auto_advance


func _process(delta: float) -> void:
	if leader == null or not is_instance_valid(leader) or _quiet():
		return
	# gameplay/party_chatter off: no party banter bubbles (townsfolk still
	# mutter as the party passes).
	if not _playing and bool(Settings.get_value("gameplay/party_chatter")):
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(GAP_MIN, GAP_MAX)
			_play_exchange()
	_npc_check -= delta
	if _npc_check <= 0.0 and not npcs.is_empty():
		_npc_check = 0.5
		_npc_mutter()


func _play_exchange() -> void:
	var options := ChatterData.exchanges(place, GameState.party_order)
	if options.is_empty():
		return
	var pick := _rng.randi_range(0, options.size() - 1)
	if pick == _last and options.size() > 1:
		pick = (pick + 1) % options.size()
	_last = pick
	_playing = true
	for line: Array in options[pick]:
		if _quiet() or not bool(Settings.get_value("gameplay/party_chatter")):
			break
		var who: Dictionary = walkers_fn.call() if walkers_fn.is_valid() else {}
		var node = who.get(line[0])
		if node != null and is_instance_valid(node):
			bubble(node, line[1], UiTheme.speaker_color(String(GameState.party[line[0]]["name"])))
		await get_tree().create_timer(LINE_TIME).timeout
		if not is_inside_tree():
			return
	_playing = false


func _npc_mutter() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for id: String in npcs:
		var n = npcs[id]
		if n == null or not is_instance_valid(n):
			continue
		if not ChatterData.TOWNSFOLK.has(id) or now < float(_npc_next.get(id, 0.0)):
			continue
		if (n as Node3D).global_position.distance_to(leader.global_position) > NPC_RADIUS:
			continue
		_npc_next[id] = now + NPC_COOLDOWN
		var lines: Array = ChatterData.TOWNSFOLK[id]
		bubble(n, lines[_rng.randi_range(0, lines.size() - 1)], UiTheme.PARCHMENT)
		return


## A line in a bubble over a head, gone in a few seconds.
func bubble(over: Node3D, text: String, color: Color = UiTheme.PARCHMENT) -> Label3D:
	for old in over.get_children():
		if old is Label3D and old.is_in_group("chatter_bubble"):
			old.queue_free()
	var l := Label3D.new()
	l.add_to_group("chatter_bubble")
	l.text = text
	l.font = UiTheme.font("bold")
	l.font_size = 64
	l.pixel_size = 0.0036
	l.outline_size = 20
	l.outline_modulate = Color(0.05, 0.035, 0.03, 0.92)
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 900.0
	l.position = Vector3(0, 2.75, 0)
	l.render_priority = 10
	over.add_child(l)
	shown += 1
	l.modulate.a = 0.0
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.2)
	t.parallel().tween_property(l, "position:y", 2.95, 0.25)
	t.tween_interval(LINE_TIME - 0.6)
	t.tween_property(l, "modulate:a", 0.0, 0.35)
	t.tween_callback(l.queue_free)
	return l
