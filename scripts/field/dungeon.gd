extends Node3D
## The dungeon kit's scene (content scope, "Story dungeons"): builds any
## dungeon file in data/dungeons/ (the one GameState.dungeon_id names) and
## runs it. The party walks its rooms; fire hurts while the leader stands in
## it; a bulkhead holds open on its timer, then shuts for good; a Resolve
## door opens to those who stand firm; visible enemy groups start their
## fights on touch; the boss's fight starts when the leader walks into its
## room; story beats play once where the file puts them; the exit leaves.
## The meshes come from scripts/field/dungeon_builder.gd, the rules it shares
## with the battle and the smoke test from scripts/data/dungeons.gd, and its
## state (doors, timers, beats, the clock) lives in GameState.dungeon_state
## so it is saved. The Gates of Hades keep their own scene (field.gd).

const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const FieldWalker := preload("res://scripts/field/field_walker.gd")
const FieldEnemy := preload("res://scripts/field/field_enemy.gd")
const SpriteRig := preload("res://scripts/visual/sprite_rig.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const PixelFont := preload("res://scripts/ui/pixel_font.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const Chatter := preload("res://scripts/ui/chatter.gd")
const Places := preload("res://scripts/data/places.gd")
const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
const Dungeons := preload("res://scripts/data/dungeons.gd")
const DungeonBuilder := preload("res://scripts/field/dungeon_builder.gd")

## How often fire bites while the leader stands in it (seconds).
const BURN_STEP := 0.5
## How close to a Resolve door's edge the interact button reaches.
const DOOR_REACH := 2.0

## The dungeon's data (Dungeons.DUNGEONS entry). Tests may set it before the
## scene enters the tree; otherwise GameState.dungeon_id picks it.
var data: Dictionary = {}
var dungeon_id := ""
## Its data/places/ entry (the name on the banner and the save slot).
var place: Dictionary = {}
## False in tests: a fight or the way out is only recorded
## (requested_battle, left_to), the scene does not change.
var auto_battle := true
var auto_leave := true
var requested_battle := ""
var left_to := ""

## The floor grid (Dungeons.cells).
var grid: Dictionary = {}
var leader: FieldWalker
var followers: Array[FieldWalker] = []
## Companions who walk along but do not fight (the file's "guests").
var guests: Array[FieldWalker] = []
var enemies: Array[FieldEnemy] = []
## The boss standing in its room until its fight (null once beaten).
var boss: Node3D
## door id -> its body (DungeonBuilder.build_door), hazard id -> its root.
var doors: Dictionary = {}
var hazards: Dictionary = {}
var lights: Array[OmniLight3D] = []
var camera: Camera3D
var menu: CampMenu
## GameState.dungeon_state_of(dungeon_id): doors, timers, beats, the clock.
var state: Dictionary = {}

var _hud: CanvasLayer
var _status: Label
var _prompt: Label
var _timer_label: Label
var _busy := false
var _time := 0.0
var _burn_t := 0.0


func _ready() -> void:
	if data.is_empty():
		dungeon_id = GameState.dungeon_id
		if not Dungeons.DUNGEONS.has(dungeon_id) and not Dungeons.DUNGEONS.is_empty():
			dungeon_id = String(Dungeons.DUNGEONS.keys()[0])
		data = Dungeons.get_dungeon(dungeon_id)
	else:
		dungeon_id = String(data.get("id", GameState.dungeon_id))
	GameState.dungeon_id = dungeon_id
	GameState.location = "dungeon"
	place = Places.PLACES.get(String(data.get("place", dungeon_id)), {})
	GameState.place_name = String(place.get("name", dungeon_id.capitalize()))
	state = GameState.dungeon_state_of(dungeon_id)
	grid = Dungeons.cells(data)
	_build_world()
	_spawn_party()
	_spawn_enemies()
	_build_hud()
	menu = CampMenu.new()
	add_child(menu)
	_place_camera(true)
	_sync_doors(true)
	_update_hazards()
	_arrive.call_deferred()


## True while a beat, a fight's lead-in or the way out is playing.
func busy() -> bool:
	return _busy


# --- world --------------------------------------------------------------------

func _build_world() -> void:
	add_child(EnvBuilder.make_environment(String(data.get("environment", "ship"))))
	EnvBuilder.sun(self, 0.16, Color(0.55, 0.75, 0.9))
	DungeonBuilder.build_rooms(self, data)
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	var prop_list: Array = data.get("props", [])
	for i in prop_list.size():
		DungeonBuilder.build_prop(props, data, prop_list[i], i)
	var holder := Node3D.new()
	holder.name = "Lights"
	add_child(holder)
	var light_list: Array = data.get("lights", [])
	for i in light_list.size():
		lights.append(DungeonBuilder.build_light(holder, light_list[i], i))
	var hz_holder := Node3D.new()
	hz_holder.name = "Hazards"
	add_child(hz_holder)
	var smoke_color := PixelArt.ramp_color("ash", 1)
	smoke_color.a = 0.3
	for hz: Dictionary in data.get("hazards", []):
		var root := DungeonBuilder.build_hazard(hz_holder, data, hz)
		hazards[String(hz.get("id", ""))] = root
		# Smoke rolls off every fire and hangs under the deckhead.
		var smoke := EnvBuilder.smoke(Vector3(0, 1.6, 0), Vector3(1.2, 0.4, 1.2), 10, smoke_color, 1.8)
		smoke.name = "Smoke"
		root.add_child(smoke)
	var door_holder := Node3D.new()
	door_holder.name = "Doors"
	add_child(door_holder)
	for door: Dictionary in data.get("doors", []):
		var body := DungeonBuilder.build_door(door_holder, data, door)
		body.set_meta("door", door)
		doors[String(door.get("id", ""))] = body


func _spawn_party() -> void:
	var back: Vector3 = data.get("entrance_back", Vector3(0, 0, 1))
	leader = FieldWalker.new()
	leader.name = "Leader"
	add_child(leader)
	leader.setup(GameState.leader_id, true)
	leader.position = _start_pos()
	leader.seed_trail(back)
	var slot := 1
	for id: String in GameState.party_order:
		if id == GameState.leader_id:
			continue
		var f := FieldWalker.new()
		f.name = "Follower%d" % slot
		add_child(f)
		f.setup(id, false, leader, slot)
		f.position = leader.position + back * (slot * 1.3)
		followers.append(f)
		slot += 1
	for g: Dictionary in data.get("guests", []):
		var w := FieldWalker.new()
		w.name = "Guest_%s" % String(g.get("id", "guest"))
		add_child(w)
		w.setup(String(g.get("id", "dace")), false, leader, slot)
		w.position = leader.position + back * (slot * 1.3)
		w.set_meta("guest", g)
		guests.append(w)
		slot += 1
	_settle_guests()


## Where the leader stands on arrival: back where the party was (after a
## fight, a defeat's checkpoint or a save) when that is on the floor, else
## the entrance.
func _start_pos() -> Vector3:
	var p: Vector3 = GameState.dungeon_pos
	if p.is_finite() and Dungeons.on_floor(grid, p):
		return Vector3(p.x, 0.0, p.z)
	var e: Vector3 = data.get("entrance", Vector3.ZERO)
	return e


## Guests stop following once their flag is set and stay where the file
## puts them (Dace at the lever).
func _settle_guests() -> void:
	for w in guests:
		var g: Dictionary = w.get_meta("guest", {})
		var flag := String(g.get("stay_flag", ""))
		if flag != "" and GameState.flags.get(flag, false) and w.leader != null:
			w.leader = null
			var at: Vector3 = g.get("stay_at", w.position)
			w.position = at


func _spawn_enemies() -> void:
	for g: Dictionary in data.get("enemies", []):
		var gid := String(g.get("id", ""))
		var enc := Dungeons.encounter_id(dungeon_id, gid)
		if GameState.defeated.get(enc, false):
			continue
		if g.get("boss", false):
			boss = _build_boss(g)
			continue
		var at: Vector3 = g.get("pos", Vector3.ZERO)
		var e := FieldEnemy.new()
		e.name = "Group_%s" % gid
		add_child(e)
		e.setup(enc, String(g.get("sprite", "drone")), at)
		e.patrol = (g.get("patrol", []) as Array).duplicate()
		e.walkable_fn = _walkable
		e.target = leader
		e.touched.connect(_on_enemy_touched)
		enemies.append(e)


## The boss waits in its room, still, until the leader walks into its trigger.
func _build_boss(g: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Boss_%s" % String(g.get("id", "boss"))
	var at: Vector3 = g.get("pos", Vector3.ZERO)
	root.position = at
	add_child(root)
	var rig := SpriteRig.new()
	rig.name = "Sprite"
	root.add_child(rig)
	rig.setup(PixelArt.sheet(String(g.get("sprite", "drone"))), 0.04, 1.3)
	rig.play([0, 1], 3.0)
	rig.set_rim(Color(1.0, 0.3, 0.25), 1.2)
	return root


func _walkable(p: Vector3) -> bool:
	return Dungeons.on_floor(grid, p)


## On arrival: the title card the first time, then whatever a won fight
## leaves to say (its "after" lines and choice, its flag).
func _arrive() -> void:
	_busy = true
	if not state.get("entered", false):
		state["entered"] = true
		var card := String(data.get("card", ""))
		if card != "":
			await _area_card(card)
	await _play_after_fights()
	_settle_guests()
	_sync_doors(false)
	_busy = false


func _play_after_fights() -> void:
	var after: Dictionary = state["after"]
	for g: Dictionary in data.get("enemies", []):
		var gid := String(g.get("id", ""))
		if after.has(gid) or not GameState.defeated.get(Dungeons.encounter_id(dungeon_id, gid), false):
			continue
		after[gid] = true
		var flag := String(g.get("sets", ""))
		if flag != "":
			GameState.flags[flag] = true
		var lines: Array = g.get("after", [])
		if not lines.is_empty():
			await GameState.say(lines)
		var c: Dictionary = g.get("after_choice", {})
		if not c.is_empty():
			await _choice(c)


# --- loop -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_place_camera(false)
	_animate_lights()
	_update_hazards()
	_blink_lamps()
	_update_hud()
	var can_move: bool = not _busy and GameState.can_interact() and is_instance_valid(leader)
	for e in enemies:
		if is_instance_valid(e):
			e.set_physics_process(can_move)
	if not can_move:
		return
	state["clock"] = float(state.get("clock", 0.0)) + delta
	GameState.dungeon_pos = leader.position
	tick_doors(delta)
	_sync_doors(false)
	burn(delta)
	if _check_beats():
		return
	_check_boss()


func _place_camera(snap: bool) -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera"
		camera.fov = 42.0
		camera.attributes = EnvBuilder.make_camera_attributes(16.0)
		add_child(camera)
	if not is_instance_valid(leader):
		return
	# Close and high over the party, looking north down the corridor; the
	# walls toward the camera are cut away (DungeonData.cutaway).
	var focus := leader.position + Vector3(0, 1.4, -3.2)
	var want := leader.position + Vector3(0, 7.5, 9.0)
	if snap:
		camera.position = want
	else:
		camera.position = camera.position.lerp(want, 0.08)
	camera.look_at(camera.position + (focus - want).normalized(), Vector3.UP)


## Alarm strobes pulse, fires flicker, broken strips stutter.
func _animate_lights() -> void:
	for i in lights.size():
		var l := lights[i]
		var base := float(l.get_meta("base_energy", 1.0))
		match String(l.get_meta("kind", "strip")):
			"alarm":
				l.light_energy = base * (0.12 + 0.88 * (0.5 + 0.5 * sin(_time * 5.0 + i * 0.9)))
			"fire":
				l.light_energy = base + sin(_time * 9.0 + i * 1.7) * 0.3 + sin(_time * 23.0 + i) * 0.15
			_:
				if bool(l.get_meta("flicker", false)):
					l.light_energy = base if fmod(_time * 7.0 + i * 3.1, 5.0) > 0.7 else base * 0.12


## Flames stand tall while a hazard burns and gutter to pilot flames between
## bursts (rising again in the last half second, the tell); a spreading fire
## pushes its flames outward.
func _update_hazards() -> void:
	var clock := float(state.get("clock", 0.0))
	for hz: Dictionary in data.get("hazards", []):
		var root: Node3D = hazards.get(String(hz.get("id", "")))
		if root == null:
			continue
		var lit := Dungeons.hazard_lit(hz, clock)
		var size := 1.0 if lit else 0.22
		var period := float(hz.get("period", 0.0))
		if not lit and period > 0.0:
			var left := period * (1.0 - Dungeons.hazard_phase(hz, clock))
			if left < 0.5:
				size = lerpf(0.22, 0.6, 1.0 - left / 0.5)
		var radius := Dungeons.hazard_radius(hz, clock, _spread_since(hz))
		for c in root.get_children():
			if not c.has_meta("spot"):
				continue
			var n := c as Node3D
			if not hz.has("rect"):
				var spot: Vector3 = c.get_meta("spot")
				n.position = spot * radius
			n.scale = Vector3.ONE * size
		var glow := root.get_node_or_null("Glow") as OmniLight3D
		if glow != null:
			glow.light_energy = (2.4 if lit else 0.5) + sin(_time * 11.0 + radius) * 0.2


## When a spreading hazard began to spread (the dungeon clock), or -1.0 when
## it does not spread or its flag is not set yet.
func _spread_since(hz: Dictionary) -> float:
	if float(hz.get("spread", 0.0)) <= 0.0:
		return -1.0
	var flag := String(hz.get("spread_on", ""))
	if flag == "":
		return 0.0
	var sp: Dictionary = state["spread"]
	var id := String(hz.get("id", ""))
	if not sp.has(id):
		if not GameState.flags.get(flag, false):
			return -1.0
		sp[id] = float(state.get("clock", 0.0))
	return float(sp[id])


## Fire bites every BURN_STEP while the leader stands in a burning hazard
## (the worst one counts): each member loses its "dps" share of max HP a
## second, never below 1 HP. Returns the HP lost this call.
func burn(delta: float) -> int:
	var clock := float(state.get("clock", 0.0))
	var dps := 0.0
	for hz: Dictionary in data.get("hazards", []):
		if Dungeons.hazard_lit(hz, clock) and Dungeons.hazard_covers(hz, leader.position, clock, _spread_since(hz)):
			dps = maxf(dps, float(hz.get("dps", 0.05)))
	if dps <= 0.0:
		_burn_t = 0.0
		return 0
	_burn_t -= delta
	if _burn_t > 0.0:
		return 0
	_burn_t = BURN_STEP
	var lost := GameState.burn_party(dps * BURN_STEP)
	if lost > 0:
		var pop := PixelFont.label_3d(str(lost), PixelFont.POPUP_SCALE, PixelFont.HURT)
		pop.position = leader.position + Vector3(0, 2.2, 0)
		add_child(pop)
		var t := pop.create_tween()
		t.tween_property(pop, "position:y", pop.position.y + 0.8, 0.6)
		t.tween_callback(pop.queue_free)
		leader.sprite.flash(PixelFont.HURT, 0.8)
		Sfx.play("hit", 1.3, -8.0)
	return lost


# --- doors --------------------------------------------------------------------------

## A door's state: "open", "shut" or "holding" (a bulkhead on its timer). A
## plain door follows its flag; the others keep theirs in the dungeon state.
func door_state(id: String) -> String:
	var kept: Dictionary = state["doors"]
	if kept.has(id):
		return String(kept[id])
	var door := Dungeons.by_id(data.get("doors", []), id)
	match String(door.get("kind", "plain")):
		"bulkhead":
			return "open"
		"resolve":
			return "shut"
	var flag := String(door.get("opens_on", ""))
	if flag == "" or GameState.flags.get(flag, false):
		return "open"
	return "shut"


## Start a bulkhead's timer (a beat's "start_timer"): it holds open for its
## "timer" seconds of play, then shuts.
func start_timer(id: String) -> void:
	var door := Dungeons.by_id(data.get("doors", []), id)
	if door.is_empty() or door_state(id) != "open":
		return
	var kept: Dictionary = state["doors"]
	var timers: Dictionary = state["timers"]
	kept[id] = "holding"
	timers[id] = float(door.get("timer", 20.0))
	Sfx.play("bell")


## Count the bulkhead timers down (only while the party is free to move).
func tick_doors(delta: float) -> void:
	var timers: Dictionary = state["timers"]
	for id: String in timers.keys():
		if door_state(id) != "holding":
			continue
		var left: float = float(timers[id]) - delta
		timers[id] = left
		if left <= 0.0:
			_shut_door(id)


func _shut_door(id: String) -> void:
	var kept: Dictionary = state["doors"]
	var timers: Dictionary = state["timers"]
	kept[id] = "shut"
	timers.erase(id)
	var body: StaticBody3D = doors.get(id)
	if body != null and is_instance_valid(leader):
		_push_out(body)
	_sync_doors(false)


## A door that shuts on the leader pushes them back out of the doorway, to
## the side they stand on.
func _push_out(body: StaticBody3D) -> void:
	var door: Dictionary = body.get_meta("door", {})
	var half := float(door.get("width", 4.0)) * 0.5 + 0.4
	var off := leader.position - body.position
	if String(door.get("axis", "x")) == "x":
		if absf(off.z) < 0.7 and absf(off.x) < half:
			leader.position.z = body.position.z + (0.8 if off.z >= 0.0 else -0.8)
	elif absf(off.x) < 0.7 and absf(off.z) < half:
		leader.position.x = body.position.x + (0.8 if off.x >= 0.0 else -0.8)


## Make every door's body match its state: the panel sinks into the deck to
## open and slams up to shut, its collision follows, its lamp shows cyan
## only while the way is open for good.
func _sync_doors(snap: bool) -> void:
	for id: String in doors:
		var body: StaticBody3D = doors[id]
		var now := door_state(id)
		var lamp_open := now == "open"
		if not body.has_meta("shown_lamp") or bool(body.get_meta("shown_lamp")) != lamp_open:
			body.set_meta("shown_lamp", lamp_open)
			DungeonBuilder.set_lamp(body, lamp_open)
		var open := now != "shut"
		if body.has_meta("shown_open") and bool(body.get_meta("shown_open")) == open:
			continue
		body.set_meta("shown_open", open)
		var door: Dictionary = body.get_meta("door", {})
		var h := float(door.get("height", 3.6))
		var shape := body.get_node("Shape") as CollisionShape3D
		shape.set_deferred("disabled", open)
		var panel := body.get_node("Panel") as Node3D
		var y := -h - 0.05 if open else 0.0
		if snap:
			panel.position.y = y
		else:
			var t := create_tween()
			t.tween_property(panel, "position:y", y, 0.6 if open else 0.2)
			Sfx.play("open" if open else "slam")


## A holding bulkhead's lamp blinks.
func _blink_lamps() -> void:
	for id: String in doors:
		var body: StaticBody3D = doors[id]
		var l := body.get_node_or_null("LampLight") as OmniLight3D
		if l != null:
			l.visible = door_state(id) != "holding" or fmod(_time, 0.5) < 0.3


func _try_resolve_door(id: String) -> void:
	var door := Dungeons.by_id(data.get("doors", []), id)
	var need := int(door.get("check", 50))
	_busy = true
	if GameState.resolve >= need:
		var lines: Array = door.get("lines_open", [["", "You stand firm. The door gives.  (Resolve %d / %d)" % [GameState.resolve, need]]])
		await GameState.say(lines)
		var kept: Dictionary = state["doors"]
		kept[id] = "open"
		_sync_doors(false)
	else:
		var lines_shut: Array = door.get("lines_shut", [["", "The door does not move.  (Resolve %d / %d)" % [GameState.resolve, need]]])
		await GameState.say(lines_shut)
	_busy = false


# --- beats, fights and the way out -------------------------------------------------------

## Play the first beat whose rect the leader stands in (once each).
func _check_beats() -> bool:
	var done: Dictionary = state["beats"]
	for b: Dictionary in data.get("beats", []):
		if done.has(String(b.get("id", ""))):
			continue
		var req := String(b.get("requires", ""))
		if req != "" and not GameState.flags.get(req, false):
			continue
		var r: Rect2 = b.get("rect", Rect2())
		if Dungeons.in_rect(r, leader.position):
			play_beat(b)
			return true
	return false


## A story beat: its bulkhead timer starts (it runs once the lines are
## read), its lines play, its choice is asked, its flag is set.
func play_beat(b: Dictionary) -> void:
	_busy = true
	var done: Dictionary = state["beats"]
	done[String(b.get("id", ""))] = true
	var timer := String(b.get("start_timer", ""))
	if timer != "":
		start_timer(timer)
	var lines: Array = b.get("lines", [])
	if not lines.is_empty():
		await GameState.say(lines)
	var c: Dictionary = b.get("choice", {})
	if not c.is_empty():
		await _choice(c)
	var flag := String(b.get("sets", ""))
	if flag != "":
		GameState.flags[flag] = true
	_busy = false


func _choice(c: Dictionary) -> void:
	var options: Array = c.get("options", [])
	if options.is_empty():
		return
	var pick: int = await GameState.choose(String(c.get("question", "")), options)
	var effects: Array = c.get("effects", [])
	if pick >= 0 and pick < effects.size():
		var e: Dictionary = effects[pick]
		await apply_effect(e)


## One option's effect: Resolve, a flag, Affection, seconds added to (or,
## negative, taken from) the running bulkhead timers, and lines.
func apply_effect(e: Dictionary) -> void:
	if e.has("resolve"):
		GameState.change_resolve(int(e["resolve"]))
	var flag := String(e.get("flag", ""))
	if flag != "":
		GameState.flags[flag] = true
	var aff: Array = e.get("affection", [])
	if aff.size() == 3:
		GameState.change_affection(String(aff[0]), String(aff[1]), int(aff[2]))
	if e.has("timer"):
		var timers: Dictionary = state["timers"]
		for id: String in timers.keys():
			timers[id] = maxf(0.5, float(timers[id]) + float(e["timer"]))
	var lines: Array = e.get("lines", [])
	if not lines.is_empty():
		await GameState.say(lines)


## The boss's fight starts when the leader walks into its trigger.
func _check_boss() -> bool:
	var g := Dungeons.boss_group(data)
	if g.is_empty() or boss == null:
		return false
	var r: Rect2 = g.get("trigger", Rect2())
	if not Dungeons.in_rect(r, leader.position):
		return false
	_fight(g)
	return true


func _on_enemy_touched(encounter: String) -> void:
	if _busy:
		# Not now (a beat is playing): the group tries again in a moment.
		for e in enemies:
			if is_instance_valid(e) and e.encounter == encounter:
				e.set("_fired", false)
				e.grace = 1.0
		return
	var p := Dungeons.parse_encounter(encounter)
	_fight(Dungeons.by_id(data.get("enemies", []), p[1]))


## A group's lead-in lines, then its fight.
func _fight(g: Dictionary) -> void:
	if g.is_empty():
		return
	_busy = true
	var lines: Array = g.get("before", [])
	if not lines.is_empty():
		await GameState.say(lines)
	var gid := String(g.get("id", ""))
	var kinds: Array = g.get("enemies", [])
	var enc := Dungeons.encounter_id(dungeon_id, gid)
	requested_battle = enc
	if auto_battle:
		GameState.start_dungeon_battle(enc, kinds, leader.position)
	else:
		# Tests: the fight is set up but the scene stays.
		GameState.prepare_dungeon_battle(enc, kinds)
		GameState.dungeon_pos = leader.position
		_busy = false


## What the interact button would use here: {"kind": "thing", "it": the
## interactable} or {"kind": "door", "id": a shut Resolve door}, or {}.
func _nearby() -> Dictionary:
	var p := leader.position
	for it: Dictionary in data.get("interactables", []):
		var req := String(it.get("requires", ""))
		if req != "" and not GameState.flags.get(req, false):
			continue
		var at: Vector3 = it.get("pos", Vector3.ZERO)
		if Vector2(p.x - at.x, p.z - at.z).length() <= float(it.get("radius", 2.0)):
			return {"kind": "thing", "it": it}
	for id: String in doors:
		var body: StaticBody3D = doors[id]
		var door: Dictionary = body.get_meta("door", {})
		if String(door.get("kind", "")) != "resolve" or door_state(id) != "shut":
			continue
		if Vector2(p.x - body.position.x, p.z - body.position.z).length() < DOOR_REACH + float(door.get("width", 4.0)) * 0.5:
			return {"kind": "door", "id": id}
	return {}


## Use an interactable: a console's lines (and its healing), a waystone's
## prayer, or the way out.
func use(it: Dictionary) -> void:
	_busy = true
	var lines: Array = it.get("lines", [])
	match String(it.get("kind", "console")):
		"exit":
			if not lines.is_empty():
				await GameState.say(lines)
			var cards: Array = it.get("cards", [])
			if not cards.is_empty():
				await GameState.story_cards(cards)
			var flag := String(it.get("sets", ""))
			if flag != "":
				GameState.flags[flag] = true
			leave()
			return
		"waystone":
			GameState.restore_party()
			var ws := String(it.get("waystone", ""))
			if ws != "" and GameState.attune_waystone(ws):
				Sfx.play("ring")
			Sfx.play("gift")
			if not lines.is_empty():
				await GameState.say(lines)
		_:
			if not lines.is_empty():
				await GameState.say(lines)
			if it.get("restore", false):
				GameState.restore_party()
				Sfx.play("gift")
	var set_flag := String(it.get("sets", ""))
	if set_flag != "":
		GameState.flags[set_flag] = true
	_busy = false


## Leave by the exit: the exit flag, the party back together, then the
## location the file names.
func leave() -> void:
	_busy = true
	left_to = GameState.leave_dungeon(dungeon_id, data)
	if auto_leave:
		GameState.go_to(left_to)


func _unhandled_input(event: InputEvent) -> void:
	if _busy or not GameState.can_interact():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		menu.open()
	elif event.is_action_pressed("interact"):
		var near := _nearby()
		if near.is_empty():
			return
		get_viewport().set_input_as_handled()
		if String(near["kind"]) == "door":
			_try_resolve_door(String(near["id"]))
		else:
			use(near["it"])


# --- HUD ----------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	_hud.add_child(UiTheme.vignette())
	var panel := PanelContainer.new()
	panel.position = Vector2(28, 24)
	_hud.add_child(panel)
	_status = UiTheme.label("", 26)
	panel.add_child(_status)
	var obj := GameState.objective_label()
	obj.position = Vector2(36, 0)
	obj.anchor_top = 0.9
	obj.anchor_bottom = 0.9
	_hud.add_child(obj)
	_prompt = UiTheme.label("", 30, Color(1.0, 0.88, 0.6), "bold")
	_prompt.anchor_left = 0.0
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.66
	_prompt.anchor_bottom = 0.7
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_prompt)
	_timer_label = UiTheme.label("", 34, PixelArt.ramp_color("blood", 4), "bold")
	_timer_label.name = "BulkheadTimer"
	_timer_label.anchor_left = 0.0
	_timer_label.anchor_right = 1.0
	_timer_label.anchor_top = 0.12
	_timer_label.anchor_bottom = 0.17
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_timer_label)
	var mm := Minimap.new()
	_hud.add_child(mm)
	mm.setup(leader, 40.0)
	mm.markers_fn = _minimap_markers
	var marker := ObjectiveMarker.new()
	_hud.add_child(marker)
	marker.setup(self, leader)
	var where := String(place.get("chatter", ""))
	if where != "":
		var chatter := Chatter.new()
		add_child(chatter)
		chatter.setup(where, leader, _walkers, {})
	var hint := UiTheme.label("%s  Camp menu     %s  Map" % [GameState.btn("menu"), GameState.btn("minimap")], 24, UiTheme.DIM)
	hint.anchor_left = 0.0
	hint.anchor_right = 0.98
	hint.anchor_top = 0.95
	hint.anchor_bottom = 0.99
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud.add_child(hint)


## Minimap markers: doors (red shut, cyan open), things to use, enemy
## groups, the boss and the objective.
func _minimap_markers() -> Array:
	var out: Array = []
	for id: String in doors:
		var body: StaticBody3D = doors[id]
		var shut := door_state(id) == "shut"
		out.append([body.position, PixelArt.ramp_color("blood", 4) if shut else PixelArt.ramp_color("concord", 4), "door"])
	for it: Dictionary in data.get("interactables", []):
		var at: Vector3 = it.get("pos", Vector3.ZERO)
		out.append([at, UiTheme.GOLD, "door" if String(it.get("kind", "")) == "exit" else "dot"])
	for e in enemies:
		if is_instance_valid(e):
			out.append([e.global_position, Color(0.9, 0.25, 0.2), "dot"])
	if boss != null:
		out.append([boss.position, Color(0.93, 0.45, 0.2), "star"])
	var goal: Variant = objective_target()
	if goal is Vector3:
		out.append([goal, UiTheme.GOLD, "objective"])
	return out


## The objective marker's point (scripts/ui/objective_marker.gd): the first
## of the file's goals whose flag is not set yet, or null.
func objective_target() -> Variant:
	for g: Dictionary in data.get("goals", []):
		var flag := String(g.get("until", ""))
		if flag != "" and GameState.flags.get(flag, false):
			continue
		var at: Vector3 = g.get("pos", Vector3.ZERO)
		return at
	return null


## The spots a stage target can name here: none yet.
func objective_spots() -> Dictionary:
	return {}


func _update_hud() -> void:
	if _status == null:
		return
	var lines: Array[String] = []
	for id: String in GameState.party_order:
		var m: Dictionary = GameState.party[id]
		lines.append("%s   Lv %d   HP %d / %d" % [m["name"], m["level"], m["hp"], GameState.stats(id)["max_hp"]])
	lines.append("Resolve %d" % GameState.resolve)
	_status.text = "\n".join(lines)
	var near: Dictionary = {}
	if not _busy and GameState.can_interact() and is_instance_valid(leader):
		near = _nearby()
	if near.is_empty():
		_prompt.text = ""
	elif String(near["kind"]) == "door":
		_prompt.text = "%s  Stand firm  (Resolve check)" % GameState.btn("interact")
	else:
		var it: Dictionary = near["it"]
		_prompt.text = "%s  %s" % [GameState.btn("interact"), String(it.get("prompt", "Use"))]
	var countdown := ""
	var timers: Dictionary = state.get("timers", {})
	for id: String in timers:
		if door_state(id) == "holding":
			var door := Dungeons.by_id(data.get("doors", []), id)
			countdown = "%s shuts in %d" % [String(door.get("label", "The bulkhead")), int(ceil(float(timers[id])))]
	_timer_label.text = countdown


func _area_card(text: String) -> void:
	var l := UiTheme.title_label(text, 72, UiTheme.GOLD)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 0.36
	l.anchor_bottom = 0.5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_hud.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.8)
	t.tween_interval(1.4 if not GameState.auto_advance else 0.05)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	await t.finished
	l.queue_free()


## Who is walking for which party member, for chatter bubbles.
func _walkers() -> Dictionary:
	var d := {}
	if is_instance_valid(leader):
		d[leader.member_id] = leader
	for f in followers:
		if is_instance_valid(f):
			d[f.member_id] = f
	return d
