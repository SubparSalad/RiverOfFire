extends Node
## Persistent game state and the shared UI that lives above every scene:
## the party, inventory and money, the Prayer meter, Resolve, the Swallowed
## rescue count, story flags, save files and settings, scene transitions,
## fades, story cards and the dialogue box.

signal dialogue_finished
signal choice_made(index: int)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Gear := preload("res://scripts/data/gear.gd")
const Quests := preload("res://scripts/data/quests.gd")
const Encounters := preload("res://scripts/data/encounters.gd")
const Content := preload("res://scripts/data/content.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")
const FlameCursor := preload("res://scripts/ui/flame_cursor.gd")

const TITLE_SCENE := "res://scenes/main.tscn"
const TOWN_SCENE := "res://scenes/town.tscn"
const WORLD_SCENE := "res://scenes/world_map.tscn"
const FIELD_SCENE := "res://scenes/field.tscn"
const BATTLE_SCENE := "res://scenes/battle.tscn"

const SAVE_PATH := "user://save_1.json"
const SETTINGS_PATH := "user://settings.cfg"

## Field encounters: which enemies each field group fights as.
const ENCOUNTERS := {
	"drones_a": ["drone", "drone"],
	"spirits_a": ["spirit", "spirit", "spirit"],
	"mixed_a": ["drone", "spirit", "drone"],
	"warders_a": ["spirit", "drone"],
	"boss_gall": ["gall"],
}

const RESOLVE_DOOR_CHECK := 50
const WAYSTONE_POS := Vector3(-4.5, 0, 33.0)
const START_POS := Vector3(0, 0, 40.0)
const TOWN_START := Vector3(0, 0, 8.0)

## Items: id -> {name, desc, price, hp / vigor / revive}, loaded from the
## resource files in res://data/items/ (one ItemData per file).
var ITEMS: Dictionary = Content.items()

## Party tactics: how an AI-driven member fights (the genre's classic strategy menu).
const TACTICS := {
	"aggressive": {"name": "Attack with all your might", "desc": "Close in on the strongest foe and spend Arts freely."},
	"attack_nearest": {"name": "Attack the nearest enemy", "desc": "Fight whoever is closest. Arts when they will land."},
	"same_target": {"name": "Attack the leader's target", "desc": "Focus every blow on the enemy you are fighting."},
	"protect_leader": {"name": "Protect the leader", "desc": "Stay near you and strike whatever threatens you."},
	"stay_back_support": {"name": "Stay back and support", "desc": "Keep distance, heal early, sling from range."},
	"conserve": {"name": "Save Vigor and Battery", "desc": "Basic attacks only. Arts only to finish a Break."},
	"evade": {"name": "Stay out of harm's way", "desc": "Avoid enemies. Pray gifts and keep everyone alive."},
}

## Gift data (combat spec, "Gift list"): cost in Petitions (100 Prayer each),
## channel and cooldown in seconds. Steadfast gifts are not interrupted by hits.
const GIFTS := {
	"healing": {"name": "Healing", "cost": 1, "channel": 0.8, "cooldown": 8.0, "steadfast": false,
		"desc": "Heal one ally"},
	"laying_on_hands": {"name": "Laying on of Hands", "cost": 2, "channel": 1.2, "cooldown": 20.0, "steadfast": false,
		"desc": "Heal allies within 8 m"},
	"discernment": {"name": "Discernment", "cost": 1, "channel": 1.0, "cooldown": 15.0, "steadfast": false,
		"desc": "Expose a king's seraph disguise"},
	"wisdom": {"name": "Wisdom", "cost": 1, "channel": 0.6, "cooldown": 20.0, "steadfast": true,
		"desc": "Stand Firm window +6 frames for 15 s"},
}

## Arts on LB / RB. Each slot has a close and a far Art (6 m threshold).
## Rhys's are Concord techniques that run on his battery; Ilka's use Vigor.
## Costs were lowered after the first playtest (arts ran dry too fast).
const ARTS := {
	"rhys": [
		{"close": {"name": "Arc Lunge", "kind": "dash", "cost": 10, "power": 2.0, "ward": 50.0},
		 "far": {"name": "Arc Lunge", "kind": "dash", "cost": 10, "power": 2.0, "ward": 50.0}},
		{"close": {"name": "Breaker", "kind": "heavy", "cost": 14, "power": 2.6, "ward": 140.0},
		 "far": {"name": "Phase Wave", "kind": "projectile", "cost": 11, "power": 1.6, "ward": 40.0}},
	],
	"ilka": [
		{"close": {"name": "Shepherd's Sweep", "kind": "spin", "cost": 10, "power": 1.6, "ward": 40.0},
		 "far": {"name": "Slingstorm", "kind": "fan", "cost": 11, "power": 1.0, "ward": 20.0}},
		{"close": {"name": "Crook Crush", "kind": "heavy", "cost": 13, "power": 2.0, "ward": 100.0},
		 "far": {"name": "Millstone", "kind": "projectile", "cost": 13, "power": 2.2, "ward": 90.0}},
	],
	# Tamsin [G]: a longbow archer who fights from range at both distances.
	"tamsin": [
		{"close": {"name": "Point-Blank", "kind": "fan", "cost": 10, "power": 1.2, "ward": 30.0},
		 "far": {"name": "Hail of Arrows", "kind": "rain", "cost": 12, "power": 1.0, "ward": 25.0}},
		{"close": {"name": "Pinning Shot", "kind": "projectile", "cost": 12, "power": 2.4, "ward": 120.0},
		 "far": {"name": "Seventy-Seven", "kind": "volley", "cost": 14, "power": 0.6, "ward": 15.0}},
	],
	# Pell [G]: bombs and decoys from Concord salvage.
	"pell": [
		{"close": {"name": "Flashbang", "kind": "spin", "cost": 10, "power": 1.2, "ward": 60.0},
		 "far": {"name": "Lob", "kind": "bomb", "cost": 11, "power": 1.8, "ward": 80.0}},
		{"close": {"name": "Decoy Drone", "kind": "decoy", "cost": 14, "power": 0.0, "ward": 0.0},
		 "far": {"name": "Cluster Charge", "kind": "cluster", "cost": 15, "power": 1.2, "ward": 50.0}},
	],
}

## Every party member, from res://data/party/ (MemberData): id -> {name, title,
## founding, hp, atk, def, faith, speed, vigor, gifts, art_resource, tactic,
## level, ward_pips, starting}. Founding members start a new game in the party.
var MEMBERS: Dictionary = Content.members()
## Companions who join through optional quests (content scope, "How each
## companion is met"): the members not marked founding, same fields as MEMBERS.
var RECRUITS: Dictionary = _recruits()

## Skills and specialties (story bible, "Skills, specialties and arts"), from
## res://data/skills/ and res://data/specialties/. Members spend SP on skill
## ranks; a specialty opens when all its skills reach rank 1, and recipes
## need someone in the party with their specialty at the recipe's level.
var SKILLS: Dictionary = Content.skills()
var SPECIALTIES: Dictionary = Content.specialties()
const SKILL_MAX := 10
## SP each member earns per point of battle EXP (before EXP charms).
const SP_PER_EXP := 0.1

## The Armor of God (story bible): six named slots. Shown on the status page.
const ARMOR_SLOTS := ["Belt of Truth", "Breastplate of Righteousness", "Shoes of Readiness",
	"Shield of Faith", "Helmet of Salvation", "Sword of the Spirit"]

var party := {}
var party_order: Array[String] = ["rhys", "ilka"]
var prayer := 20.0
var resolve := 60
## Harvest [G], after Gal 6:7 [S]: the hidden good-and-evil score, -100
## (Babylon) to +100 (the Way). Never shown to the player outside the debug room.
var harvest := 0
## The story act (style guide, "Characters wear the journey"): 0 Prelude and
## Opening, 1 Act I, 2 Act II, 3 Act III (the seven realms), 4 Act IV. The slice
## is the start of Act III: Bethabara is where the lead rests before the Gates
## (content scope, "Changes the slice needs").
var act := 3
## Affection per pair of party members, "a|b" with the ids sorted, 0 to 100.
var affection := {}
## The debug room (camp menu) is on with the "--debug" command-line argument.
var debug_mode := false
var swallowed_rescued := 0
var defeated := {}
var door_open := false
var boss_defeated := false
var leader_pos := START_POS
var current_encounter := ""
var leader_id := "rhys"
## The lead the player chose on New Game, "rhys" or "ilka" (script/README.md,
## "Who is LEAD"): the game script's LEAD is this one, CO-LEAD the other, and
## the endings read it. Saves made before the choice load as Rhys. [G]
var lead := "rhys"
const LEADS: Array[String] = ["rhys", "ilka"]
var denarii := 0
var inventory := {}
## Where the party is: "town", "world" or "gates" (the field scene).
var location := "town"
## The name of where the party is, for the camp menu and the save slot: the
## town or dungeon's name (data/places/), or the world map region's.
var place_name := ""
var town_pos := TOWN_START
## The town the town scene builds (a data/places/ id). The world map sets it
## on entering a town; every other way into the town scene (a new game, the
## Gates' return route, waystone travel, the debug room) arrives at Bethabara.
var town_id := "bethabara"
var world_pos := Vector3.ZERO
var play_time := 0.0
## Story flags (prologue seen, intro seen, epilogue played, ...).
var flags := {}
## Quest progress: id -> {"stage": int, "done": bool}.
var quests := {}
## Random encounters: the danger meter, its threshold, grace steps left, and
## the counters the Uniques watch.
var danger := 0.0
var danger_threshold := 100.0
var grace_steps := 40.0
var steps_total := 0.0
var area_fights := {}
var idle_time := 0.0
var current_area := ""
var current_formation: Array = []
## "normal", "ambush" (enemies act first) or "first_strike" (they start stunned).
var encounter_opening := "normal"
## Uniques: met / defeated.
var uniques := {}
## Tests switch random encounters off so a walk does not start a fight.
var encounters_enabled := true
var _snapshot := {}
var _rng := RandomNumberGenerator.new()

## Settings, stored apart from save files.
var settings := {
	"ai_dialogue": false,
	"api_key": "",
	"sfx_volume": 0.8,
	"preset": "",
	"retro": false,
}

## True after the last input came from a gamepad; button hints follow it.
var using_pad := false

const BUTTONS := {
	"interact": ["E", "(A)"], "attack": ["J", "(A)"], "backstep": ["K", "(B)"],
	"prayer_ring": ["Space", "(X)"], "art_1": ["U", "(LB)"], "art_2": ["I", "(RB)"],
	"switch": ["Q / E", "RT + LB/RB"], "target": ["F / R", "R-stick / R3"],
	"move": ["WASD", "Stick"], "confirm": ["J / Enter", "(A)"], "cancel": ["K / Esc", "(B)"],
	"menu": ["Tab / Esc", "(Start)"], "flee": ["Hold L", "Hold (Back)"], "minimap": ["M", "(Back)"],
	"fast_forward": ["Ctrl", "(RB)"], "skip_scene": ["Backspace", "(Back)"],
	"sweep": ["Hold K", "Hold (B)"], "walk": ["Shift", "(L3)"],
}

## Tests set this so dialogue advances by itself.
var auto_advance := false
var dialogue_active := false
## Every line said this session, newest last (the camp menu's Log page).
var dialogue_log: Array = []
const LOG_MAX := 200
## True while a menu that owns input is open (camp menu, shop).
var menu_open := false

## Fast-forward and skip (content scope, quality of life). Holding
## fast_forward shows each line whole and moves on after a read pause of
## FF_PAUSE + FF_PER_CHAR per character; a choice still waits for the player.
## A say() of SKIP_MIN_LINES lines or more is a scene skip_scene can skip.
const FF_PAUSE := 0.25
const FF_PER_CHAR := 0.01
const SKIP_MIN_LINES := 4
var _ff_time := 0.0
var _ff_len := 0
var _dlg_can_skip := false
var _skip_asked := false
## The frame a skip was confirmed in. A say() that the caller chains on in the
## same frame (no fade or wait between) is part of the same scene: its lines
## go to the log unseen too.
var _skipped_frame := -1
## The typewriter tween of the line showing. Revealing a line early kills it:
## a running tween sets visible_ratio again on its next step.
var _dlg_tween: Tween
## Quest toasts wait (hidden, their clocks stopped) while a menu is open.
var _toasts_held := false
const TOAST_STEP := 52

var _ui: CanvasLayer
var _fade: ColorRect
var _dlg_panel: PanelContainer
var _dlg_plate: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_hint: Label
var _dlg_qol: Label
var _dlg_choices: HBoxContainer
var _dlg_portrait: TextureRect
var _dlg_gap: Control
var _dlg_waiting := false
var _dlg_closed_ms := 0
var _transitioning := false
var _card_layer: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	using_pad = Input.get_connected_joypads().size() > 0
	load_settings()
	debug_mode = OS.get_cmdline_user_args().has("--debug") or OS.get_cmdline_args().has("--debug")
	get_tree().root.theme = UiTheme.theme()
	# The root Window's theme does not reach Controls under a CanvasLayer (every
	# menu, HUD and the dialogue box), which fell back to the engine's default
	# look: sans buttons with a white focus box. Merge the game's theme into
	# the default theme that every Control falls back to.
	UiTheme.install_default()
	_build_ui()
	add_child(FlameCursor.new())
	new_game()


func _process(delta: float) -> void:
	if not get_tree().paused:
		play_time += delta
	_fast_forward_step(delta)
	_hold_toasts()


func new_game() -> void:
	party = {}
	for id: String in MEMBERS:
		if MEMBERS[id]["founding"]:
			party[id] = _member(id)
	prayer = 60.0
	resolve = 60
	harvest = 0
	act = 3
	affection = {"ilka|rhys": 20}
	swallowed_rescued = 0
	defeated = {}
	door_open = false
	boss_defeated = false
	leader_pos = START_POS
	current_encounter = ""
	leader_id = "rhys"
	lead = "rhys"
	denarii = 120
	inventory = {"bread": 4, "balm": 1, "oil": 2, "myrrh": 1}
	location = "town"
	place_name = ""
	town_pos = TOWN_START
	town_id = "bethabara"
	world_pos = Vector3.ZERO
	play_time = 0.0
	flags = {}
	quests = {}
	danger = 0.0
	danger_threshold = 100.0
	grace_steps = Encounters.GRACE_STEPS
	steps_total = 0.0
	area_fights = {}
	idle_time = 0.0
	current_area = ""
	current_formation = []
	encounter_opening = "normal"
	uniques = {}
	waystones.clear()
	fish_caught = 0
	fish_log = {}
	collected = {}
	_reset_dungeons()
	party_order.assign(party.keys())
	for id: String in party:
		_equip_starting(id)
	# Start at full HP, counting what skills and gear add.
	restore_party()
	quest_start("expedition")
	_snapshot = {}


func _recruits() -> Dictionary:
	var out := {}
	for id: String in MEMBERS:
		if not MEMBERS[id]["founding"]:
			out[id] = MEMBERS[id]
	return out


## A member's party entry at the start, from their file in data/party/.
func _member(id: String) -> Dictionary:
	var d: Dictionary = MEMBERS[id]
	var hp: int = d["hp"]
	var pool: int = d["vigor"]
	return {
		"name": d["name"], "title": d["title"], "max_hp": hp, "hp": hp, "atk": d["atk"],
		"def": d["def"], "faith": d["faith"], "speed": d["speed"], "level": d["level"], "exp": 0,
		"gifts": (d["gifts"] as Array).duplicate(), "max_vigor": pool, "vigor": pool,
		"art_resource": d["art_resource"], "tactic": d["tactic"], "ward_pips": d["ward_pips"], "equip": {}, "ammo": "",
		"skills": (d["skills"] as Dictionary).duplicate(), "sp": d["sp"],
	}


func _equip_starting(id: String) -> void:
	var m: Dictionary = party[id]
	m["equip"] = (MEMBERS.get(id, {}).get("starting", {}) as Dictionary).duplicate()
	for ammo_id: String in Gear.AMMO:
		if Gear.AMMO[ammo_id]["user"] == id and Gear.AMMO[ammo_id].get("infinite", false):
			m["ammo"] = ammo_id


# --- party, equipment and recruits ---------------------------------------------

## Adds a companion to the party. Returns false if they are already in it.
func recruit(id: String) -> bool:
	if party.has(id) or not RECRUITS.has(id):
		return false
	party[id] = _member(id)
	# A recruit joins at the party's level.
	var lvl := 1
	for mid: String in party:
		lvl = maxi(lvl, int(party[mid]["level"]))
	while int(party[id]["level"]) < lvl:
		_level_up(party[id])
	_equip_starting(id)
	party[id]["hp"] = stats(id)["max_hp"]
	party_order.append(id)
	# A new friend starts warm with everyone who brought them in.
	for mid: String in party_order:
		if mid != id and not affection.has(pair_key(mid, id)):
			affection[pair_key(mid, id)] = 10
	return true


## Takes a recruit out of the party (debug room; later, the rig keeper).
func dismiss(id: String) -> bool:
	if not party.has(id) or not RECRUITS.has(id):
		return false
	party.erase(id)
	party_order.erase(id)
	if leader_id == id:
		leader_id = party_order[0]
	return true


## A member's stats with gear added: max_hp, atk, def, faith, speed, plus the
## charm effects (prayer_gain, encounter_rate, exp_rate, stand_window).
func stats(id: String) -> Dictionary:
	var m: Dictionary = party[id]
	var out := {"max_hp": int(m["max_hp"]), "atk": int(m["atk"]), "def": int(m["def"]), "faith": int(m["faith"]),
		"speed": float(m["speed"]), "prayer_gain": 0.0, "encounter_rate": 1.0, "exp_rate": 1.0, "stand_window": 0}
	for slot: String in m.get("equip", {}):
		var gid: String = m["equip"][slot]
		if not Gear.GEAR.has(gid):
			continue
		var g: Dictionary = Gear.GEAR[gid]
		out["max_hp"] += int(g.get("hp", 0))
		out["atk"] += int(g.get("atk", 0))
		out["def"] += int(g.get("def", 0))
		out["faith"] += int(g.get("faith", 0))
		out["speed"] += float(g.get("speed", 0.0))
		out["prayer_gain"] += float(g.get("prayer_gain", 0.0))
		out["encounter_rate"] *= float(g.get("encounter_rate", 1.0))
		out["exp_rate"] *= float(g.get("exp_rate", 1.0))
		out["stand_window"] += int(g.get("stand_window", 0))
	# Each skill rank raises its stat (data/skills/).
	var stat_keys := {"hp": "max_hp", "atk": "atk", "def": "def", "faith": "faith", "speed": "speed"}
	for sid: String in m.get("skills", {}):
		var sk: Dictionary = SKILLS.get(sid, {})
		var key: String = stat_keys.get(sk.get("stat", ""), "")
		if key == "":
			continue
		var bonus: float = float(sk["per_rank"]) * skill_rank(id, sid)
		if key == "speed":
			out["speed"] += bonus
		else:
			out[key] += roundi(bonus)
	return out


# --- skills and specialties --------------------------------------------------------

func skill_rank(id: String, sid: String) -> int:
	if not party.has(id):
		return 0
	return int(party[id].get("skills", {}).get(sid, 0))


## SP for a member's next rank of a skill (rank n costs the skill's cost x n),
## or -1 at the top rank.
func skill_cost(id: String, sid: String) -> int:
	var r := skill_rank(id, sid)
	if r >= SKILL_MAX or not SKILLS.has(sid):
		return -1
	return int(SKILLS[sid]["cost"]) * (r + 1)


## Spends SP on the next rank. Returns false if it can't be afforded.
func raise_skill(id: String, sid: String) -> bool:
	var cost := skill_cost(id, sid)
	if cost < 0 or not party.has(id) or int(party[id].get("sp", 0)) < cost:
		return false
	var m: Dictionary = party[id]
	m["sp"] = int(m.get("sp", 0)) - cost
	if not m.has("skills"):
		m["skills"] = {}
	m["skills"][sid] = skill_rank(id, sid) + 1
	return true


## A member's level in a specialty: 0 while any of its skills is at rank 0,
## otherwise the average of their ranks, rounded down.
func specialty_level(id: String, spec: String) -> int:
	if not SPECIALTIES.has(spec):
		return 0
	var total := 0
	var needs: Array = SPECIALTIES[spec]["skills"]
	for sid: String in needs:
		var r := skill_rank(id, sid)
		if r <= 0:
			return 0
		total += r
	return floori(float(total) / needs.size())


## The specialty id a recipe's craft names ("Smithing" -> "smithing"), or "".
func specialty_of(craft_name: String) -> String:
	for spec: String in SPECIALTIES:
		if String(SPECIALTIES[spec]["name"]) == craft_name:
			return spec
	return ""


## The party's best level in a specialty and who holds it: [level, member id].
func best_specialty(spec: String) -> Array:
	var best := [0, ""]
	for id: String in party_order:
		var lv := specialty_level(id, spec)
		if lv > int(best[0]):
			best = [lv, id]
	return best


## Why a recipe can't be made now, or "" if it can.
func craft_block(rid: String) -> String:
	var r: Dictionary = Gear.RECIPES[rid]
	var spec := specialty_of(String(r["craft"]))
	var need := int(r.get("level", 1))
	if spec != "" and int(best_specialty(spec)[0]) < need:
		return "Needs %s %d." % [r["craft"], need]
	for k: String in r["needs"]:
		if item_count(k) < int(r["needs"][k]):
			return "Missing materials."
	return ""


## The whole party's charm effect on one key (encounter_rate multiplies).
func party_effect(key: String) -> float:
	var v := 1.0 if key == "encounter_rate" else 0.0
	for id: String in party_order:
		var st := stats(id)
		v = v * float(st[key]) if key == "encounter_rate" else v + float(st[key])
	return v


## Gear a member could wear in a slot: owned, unworn copies plus what they wear.
func gear_choices(id: String, slot: String) -> Array[String]:
	var out: Array[String] = []
	for gid: String in Gear.GEAR:
		var g: Dictionary = Gear.GEAR[gid]
		if g["slot"] != slot or (g.get("user", "") != "" and g["user"] != id):
			continue
		if item_count(gid) > 0 or party[id]["equip"].get(slot, "") == gid:
			out.append(gid)
	return out


## Puts on gear from the pack (the old piece goes back in). gid "" unequips.
func equip(id: String, slot: String, gid: String) -> bool:
	var m: Dictionary = party[id]
	var old: String = m["equip"].get(slot, "")
	if gid == old:
		return true
	if gid != "":
		if item_count(gid) <= 0 or not Gear.GEAR.has(gid) or Gear.GEAR[gid]["slot"] != slot:
			return false
		var user: String = Gear.GEAR[gid].get("user", "")
		if user != "" and user != id:
			return false
		add_item(gid, -1)
		m["equip"][slot] = gid
	else:
		if slot == "weapon":
			return false
		m["equip"].erase(slot)
	if old != "":
		add_item(old, 1)
	var st := stats(id)
	m["hp"] = mini(int(m["hp"]), int(st["max_hp"]))
	return true


func ammo_choices(id: String) -> Array[String]:
	var out: Array[String] = []
	for aid: String in Gear.AMMO:
		var a: Dictionary = Gear.AMMO[aid]
		if a["user"] == id and (a.get("infinite", false) or item_count(aid) > 0):
			out.append(aid)
	return out


## Spends one shot of a member's loaded ammo; falls back to the free kind
## when a stack runs out. Returns the ammo id fired.
func spend_ammo(id: String) -> String:
	if not party.has(id):
		return ""
	var aid: String = party[id].get("ammo", "")
	if aid == "" or not Gear.AMMO.has(aid):
		return ""
	if Gear.AMMO[aid].get("infinite", false):
		return aid
	if item_count(aid) <= 0:
		_equip_starting_ammo(id)
		return party[id]["ammo"]
	add_item(aid, -1)
	if item_count(aid) <= 0:
		_equip_starting_ammo(id)
	return aid


func _equip_starting_ammo(id: String) -> void:
	for ammo_id: String in Gear.AMMO:
		if Gear.AMMO[ammo_id]["user"] == id and Gear.AMMO[ammo_id].get("infinite", false):
			party[id]["ammo"] = ammo_id


func can_craft(rid: String) -> bool:
	return craft_block(rid) == ""


func craft(rid: String) -> bool:
	if not can_craft(rid):
		return false
	var r: Dictionary = Gear.RECIPES[rid]
	for k: String in r["needs"]:
		add_item(k, -int(r["needs"][k]))
	add_item(String(r["makes"][0]), int(r["makes"][1]))
	return true


# --- the Act I crafts: craft items, stall goods and fishing -----------------------------
# Content scope, "Recipes by specialty": Cooking, Compounding, Writing,
# Husbandry and Fishing (data/skills/, data/specialties/, data/recipes/).

const Fishing := preload("res://scripts/data/fishing.gd")

## Fish landed in this run, toward the hundred and fifty and three of John
## 21:11 [S], and how many of each kind (fish id -> count). Kept in saves.
var fish_caught := 0
var fish_log := {}


## The best rank anyone in the party has in a skill.
func best_rank(sid: String) -> int:
	var best := 0
	for id: String in party_order:
		best = maxi(best, skill_rank(id, sid))
	return best


## What a stall sells under an id: an item, or a material with a price
## ({name, desc, price}), or {} for neither.
func shop_entry(id: String) -> Dictionary:
	if ITEMS.has(id):
		return ITEMS[id]
	var mat: Dictionary = Gear.MATERIALS.get(id, {})
	if int(mat.get("price", 0)) > 0:
		return mat
	return {}


## True for an item whose effect reaches the whole party, the Resolve or the
## Prayer meter, so the camp menu uses it without asking on whom.
func item_for_party(id: String) -> bool:
	var it: Dictionary = ITEMS.get(id, {})
	return bool(it.get("party", false)) or it.has("resolve") or it.has("prayer")


## Items made by the Act I crafts that do more than one thing, or reach past
## one member: the party's food and salves, favourite foods and the scrolls.
func _is_craft_item(it: Dictionary) -> bool:
	return it.has("party") or it.has("resolve") or it.has("prayer") or it.has("favorite") \
		or (it.has("hp") and it.has("vigor"))


## Uses one of those items. Returns what happened, or "" if it would do
## nothing (the item is not spent).
func _use_craft_item(id: String, member_id: String) -> String:
	var it: Dictionary = ITEMS[id]
	var who: Array[String] = []
	if bool(it.get("party", false)):
		who.assign(party_order)
	else:
		who.append(member_id)
	var healed := 0
	var renewed := false
	var favourite := ""
	for mid: String in who:
		var m: Dictionary = party[mid]
		if int(m["hp"]) <= 0:
			continue
		var cap: int = stats(mid)["max_hp"]
		var amount := int(it.get("hp", 0))
		if String(it.get("favorite", "")) == mid:
			amount = cap
		if amount > 0 and int(m["hp"]) < cap:
			var before := int(m["hp"])
			m["hp"] = mini(cap, before + amount)
			healed += int(m["hp"]) - before
			if amount == cap and String(it.get("favorite", "")) == mid:
				favourite = String(m["name"])
		var vig := int(it.get("vigor", 0))
		if vig > 0 and int(m["vigor"]) < int(m["max_vigor"]):
			m["vigor"] = mini(int(m["max_vigor"]), int(m["vigor"]) + vig)
			renewed = true
	var said: Array[String] = []
	var one: String = String(party[member_id]["name"]) if who.size() == 1 else "The party"
	if favourite != "":
		said.append("%s's favourite: fully healed." % favourite)
	elif healed > 0:
		said.append("%s recovers %d HP." % [one, healed])
	if renewed:
		said.append("%s's Vigor is renewed." % one if who.size() == 1 else "The party's Vigor is renewed.")
	if int(it.get("resolve", 0)) > 0 and resolve < 100:
		change_resolve(int(it["resolve"]))
		said.append("Resolve rises to %d." % resolve)
	if int(it.get("prayer", 0)) > 0 and prayer < 300.0:
		add_prayer(float(it["prayer"]))
		said.append("Prayer rises to %d." % int(prayer))
	if said.is_empty():
		return ""
	add_item(id, -1)
	return " ".join(said)


## The party's Fishing level (its best member's), 0 when no one has it open.
func fishing_level() -> int:
	return int(best_specialty("fishing")[0])


## The bite window in seconds for the party now: Fishing level, the best
## Stillness rank, a reed rod in the pack, and bait if there is any.
func fishing_window(bait: bool) -> float:
	return Fishing.window(fishing_level(), best_rank("stillness"), item_count(Fishing.ROD) > 0, bait)


## A fish lands: its material goes in the pack (two with the cast net) and
## the count toward 153 goes up. Returns how many came up.
func land_fish(fid: String) -> int:
	var mat := Fishing.material_of(fid)
	if mat == "":
		return 0
	var n := 2 if item_count(Fishing.NET) > 0 else 1
	add_item(mat, n)
	fish_caught += n
	fish_log[fid] = int(fish_log.get(fid, 0)) + n
	return n


func _load_fishing(d: Dictionary) -> void:
	fish_caught = int(d.get("fish_caught", 0))
	fish_log = {}
	var log_in: Dictionary = d.get("fish_log", {})
	for k: String in log_in:
		fish_log[k] = int(log_in[k])


# --- quests -------------------------------------------------------------------

func quest_stage(id: String) -> int:
	return int(quests[id]["stage"]) if quests.has(id) else -1


func quest_active(id: String, stage: int = -1) -> bool:
	if not quests.has(id) or quests[id]["done"]:
		return false
	return stage < 0 or int(quests[id]["stage"]) == stage


func quest_done(id: String) -> bool:
	return quests.has(id) and bool(quests[id]["done"])


func quest_start(id: String) -> void:
	if not quests.has(id):
		quests[id] = {"stage": 0, "done": false}
		if is_inside_tree() and _ui != null and id != "expedition":
			_quest_toast("New quest:  " + _quest_title(id))


func quest_set(id: String, stage: int) -> void:
	quest_start(id)
	if quests[id]["done"]:
		return
	if stage > int(quests[id]["stage"]):
		quests[id]["stage"] = stage
		if _ui != null:
			_quest_toast("Quest updated:  " + _quest_title(id))


func quest_complete(id: String) -> void:
	quest_start(id)
	if quests[id]["done"]:
		return
	quests[id]["done"] = true
	if _ui != null:
		_quest_toast("Quest complete:  " + _quest_title(id))


func _quest_title(id: String) -> String:
	if Quests.QUESTS.has(id):
		return Quests.QUESTS[id]["title"]
	if Quests.UNIQUE_QUESTS.has(id):
		return Quests.UNIQUE_QUESTS[id]["title"]
	return id


func quest_objective(id: String) -> String:
	if not Quests.QUESTS.has(id):
		return ""
	var st: Array = Quests.QUESTS[id]["stages"]
	if quest_done(id):
		return "Done."
	return st[clampi(quest_stage(id), 0, st.size() - 1)]


## What to do next: the objective of the first unfinished Main quest.
func current_objective() -> String:
	for qid: String in Quests.QUESTS:
		if Quests.QUESTS[qid]["kind"] == "main" and quests.has(qid) and not quest_done(qid):
			return quest_objective(qid)
	return ""


## The quest the objective line and the objective marker follow: the first
## unfinished Main quest, or "".
func objective_quest() -> String:
	for qid: String in Quests.QUESTS:
		if Quests.QUESTS[qid]["kind"] == "main" and quests.has(qid) and not quest_done(qid):
			return qid
	return ""


## Where a quest's current stage sends the party: its stage target in
## data/quests/ ("place:gates", "spot:ewe", ...), or "" (objective marker).
func quest_target(id: String) -> String:
	if not Quests.QUESTS.has(id) or not quests.has(id) or quest_done(id):
		return ""
	var t: Array = Quests.QUESTS[id].get("targets", [])
	var i := quest_stage(id)
	return String(t[i]) if i >= 0 and i < t.size() else ""


## Where the current objective sends the party: the objective quest's stage
## target, or "" when there is none. Each scene's objective_target() turns it
## into a point (scripts/ui/objective_marker.gd).
func current_target() -> String:
	var q := objective_quest()
	return quest_target(q) if q != "" else ""


## A small objective line for a field HUD, kept up to date (objective marker).
func objective_label() -> Label:
	var l := UiTheme.label("", 24, UiTheme.PARCHMENT)
	l.name = "Objective"
	l.add_to_group("objective")
	l.position = Vector2(36, 66)
	l.custom_minimum_size = Vector2(760, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var refresh := func() -> void:
		var o := current_objective()
		l.text = ("◆  " + o) if o != "" else ""
	refresh.call()
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(refresh)
	l.add_child(timer)
	return l


## The area-name banner shown on arrival: the name between two thin gold rules.
func area_banner(text: String) -> void:
	if _ui == null:
		return
	var box := VBoxContainer.new()
	box.anchor_left = 0.25
	box.anchor_right = 0.75
	box.anchor_top = 0.16
	box.anchor_bottom = 0.26
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiTheme.title_label(text, 52, UiTheme.PARCHMENT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var rule := ColorRect.new()
	rule.color = UiTheme.GOLD
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)
	box.modulate.a = 0.0
	_ui.add_child(box)
	var t := box.create_tween()
	t.tween_property(box, "modulate:a", 1.0, 0.6)
	t.tween_interval(2.2)
	t.tween_property(box, "modulate:a", 0.0, 0.9)
	t.tween_callback(box.queue_free)


func _quest_toast(text: String) -> void:
	var l := UiTheme.label(text, 30, UiTheme.GOLD, "bold")
	# Full width and centred (it was anchored at the centre and then offset
	# by half the screen again, which pushed it off the right edge).
	l.name = "QuestToast"
	l.add_to_group("quest_toast")
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	# Toasts that arrive together (a boss win updates two quests) stack
	# downward instead of printing over each other.
	var slot := _free_toast_slot()
	l.set_meta("slot", slot)
	l.offset_top = 90 + TOAST_STEP * slot
	l.offset_bottom = 140 + TOAST_STEP * slot
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(l)
	Sfx.play("bell", 1.3, -8.0)
	var t := l.create_tween()
	t.tween_interval(2.4)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)
	l.set_meta("tween", t)
	if menu_open:
		_hold_toasts()
		_hold_toast(l, true)


## The first stacking slot no live toast is using (0 is the top one).
func _free_toast_slot() -> int:
	var used := {}
	for n: Node in get_tree().get_nodes_in_group("quest_toast"):
		if not n.is_queued_for_deletion():
			used[int(n.get_meta("slot", 0))] = true
	var s := 0
	while used.has(s):
		s += 1
	return s


## The camp menu's party panel sits where toasts print, so while a menu is
## open every toast hides and its clock stops; it plays out in full once the
## menu closes.
func _hold_toasts() -> void:
	if menu_open == _toasts_held:
		return
	_toasts_held = menu_open
	for n: Node in get_tree().get_nodes_in_group("quest_toast"):
		_hold_toast(n as Control, menu_open)


func _hold_toast(l: Control, hold: bool) -> void:
	if l == null or l.is_queued_for_deletion():
		return
	l.visible = not hold
	var t: Tween = l.get_meta("tween", null)
	if t != null and t.is_valid():
		if hold:
			t.pause()
		else:
			t.play()


# --- random encounters -----------------------------------------------------------

## Called by the world map and the field as the leader walks. `meters` is the
## distance walked this frame; `terrain` a key of Encounters.RATES, or "safe".
## Returns true when a fight should start (current_formation is then set).
func walk_steps(area: String, terrain: String, meters: float) -> bool:
	if meters <= 0.0 or terrain == "safe":
		return false
	if not encounters_enabled:
		steps_total += meters
		return false
	steps_total += meters
	idle_time = 0.0
	if grace_steps > 0.0:
		grace_steps -= meters
		return false
	var rate: float = Encounters.RATES.get(terrain, 1.0) * party_effect("encounter_rate")
	danger += meters * rate
	if danger < danger_threshold:
		return false
	danger = 0.0
	danger_threshold = _rng.randf_range(Encounters.THRESHOLD_MIN, Encounters.THRESHOLD_MAX)
	current_area = area
	current_formation = Encounters.pick(area, _rng)
	var r := _rng.randf()
	encounter_opening = "ambush" if r < Encounters.AMBUSH_CHANCE else (
		"first_strike" if r < Encounters.AMBUSH_CHANCE + Encounters.FIRST_STRIKE_CHANCE else "normal")
	return true


## The enemy kinds for the battle about to start.
func encounter_enemies() -> Array:
	if current_encounter == "random" or current_encounter.begins_with("u_") or current_encounter.begins_with("quest_") \
			or Dungeons.is_encounter(current_encounter):
		return current_formation
	return ENCOUNTERS.get(current_encounter, ["drone"])


## The party's level against an area's: the Grinder watches for this.
func party_level() -> int:
	var lvl := 1
	for id: String in party_order:
		lvl = maxi(lvl, int(party[id]["level"]))
	return lvl


## Fleeing costs a little money (dropped on the run) and gives grace steps.
func flee_battle() -> void:
	pay_flee_cost()
	await change_scene(scene_for_location())


## Returns what the party dropped running away (5% of the purse, at least 1).
func pay_flee_cost() -> int:
	var lost := maxi(1, int(denarii * Encounters.FLEE_COST)) if denarii > 0 else 0
	denarii -= lost
	grace_steps = Encounters.GRACE_STEPS
	flags["last_flee_cost"] = lost
	return lost


func add_prayer(amount: float) -> void:
	prayer = clampf(prayer + amount, 0.0, 300.0)


## Which act's palette swap the party wears (PixelArt.sheet_for_act).
## Clean in the Opening, dust and soot by Act II, torn and scorched by Act III.
## Act III opens on the surface, so the party keeps the road's Act II dust until
## it first goes down through the Gates (flags.descended); from then on, Life
## and Sky leave their clothes too, as they leave everything below the Gates.
func party_look() -> int:
	if act == 3 and not flags.get("descended", false):
		return 2
	return act


func change_harvest(amount: int) -> void:
	harvest = clampi(harvest + amount, -100, 100)


static func pair_key(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


func affection_of(a: String, b: String) -> int:
	return int(affection.get(pair_key(a, b), 0))


func change_affection(a: String, b: String, amount: int) -> void:
	if a == b:
		return
	affection[pair_key(a, b)] = clampi(affection_of(a, b) + amount, 0, 100)


## The member closest to the lead (Counsel speaks first at big choices).
func closest_to(who: String) -> String:
	var best := ""
	var best_v := -1
	for id: String in party_order:
		if id != who and affection_of(id, who) > best_v:
			best = id
			best_v = affection_of(id, who)
	return best


func change_resolve(amount: int) -> void:
	resolve = clampi(resolve + amount, 0, 100)


## What the endings read from this run (scripts/data/endings.gd: pick(), the
## rescue tier and the companion cards in the debug room's ending viewer):
## the lead, Harvest, the Swallowed rescued, the story flags, the companions
## who took the Mark ("marked_<id>" flags; the lead's own Mark is the
## "lead_marked" flag, so the lead is never in that list), and the party's
## names, Resolve and affection. The lead is the one chosen on New Game
## (`lead`; the debug room's Lead button switches it).
func ending_state() -> Dictionary:
	var lead_id: String = lead if lead in LEADS else "rhys"
	var marked: Array[String] = []
	var names := {}
	for id: String in party_order:
		names[id] = String(party[id]["name"]) if party.has(id) else id
		if id != lead_id and flags.get("marked_" + id, false):
			marked.append(id)
	return {
		"lead": lead_id, "harvest": harvest, "rescued": swallowed_rescued, "flags": flags.duplicate(),
		"marked": marked, "party": party_order.duplicate(), "names": names, "resolve": resolve,
		"affection": affection.duplicate(),
	}


## The chosen lead's first name ("Rhys"): who the script's LEAD is.
func lead_name() -> String:
	return _first_name(lead)


## The other lead, the script's CO-LEAD ("ilka" when Rhys leads).
func co_lead() -> String:
	return "ilka" if lead == "rhys" else "rhys"


func co_lead_name() -> String:
	return _first_name(co_lead())


func _first_name(id: String) -> String:
	if MEMBERS.has(id):
		return String(MEMBERS[id]["name"]).split(" ")[0]
	return id.capitalize()


## Makes `id` the lead; anything but "rhys" or "ilka" is ignored.
func set_lead(id: String) -> void:
	if id in LEADS:
		lead = id


## Saves made before the lead choice have none: they load as Rhys.
func _load_lead(d: Dictionary) -> void:
	var id := String(d.get("lead", "rhys"))
	lead = id if id in LEADS else "rhys"


func restore_party() -> void:
	for id: String in party:
		party[id]["hp"] = stats(id)["max_hp"]
		party[id]["vigor"] = party[id]["max_vigor"]


# --- Fellowship ------------------------------------------------------------------------
## Fellowship scenes [G] (story bible, "Fellowship"): two-person scenes at a
## rest, at a town's inn or at a camp by a world map waystone.
## scripts/data/fellowship.gd decides which scene plays; these play it.

const Fellowship := preload("res://scripts/data/fellowship.gd")


## The run as the Fellowship rules read it. The lead is the endings' lead
## (the walking leader until the lead choice is built); region is the world
## map region of a camp rest ("" at an inn).
func fellowship_state(region: String = "") -> Dictionary:
	var lead := String(ending_state()["lead"])
	return {"party": party.keys(), "flags": flags, "act": act, "lead": lead, "region": region}


## The first Fellowship scene that can play at a place now ("bethabara_inn",
## "camp"), or "".
func fellowship_scene(place: String, region: String = "") -> String:
	return Fellowship.pick(place, fellowship_state(region))


## Plays one Fellowship scene, once: it is marked seen, gives its Affection
## and Resolve, and plays its lines (AI-written when that option is on and
## the scene has no choice). A scene with choices then asks for a response,
## plays it, and gives what it gives (affection only with members in the
## party, as the script's "if present").
func play_fellowship(id: String) -> void:
	var sc: Dictionary = Fellowship.SCENES.get(id, {})
	if sc.is_empty():
		return
	var st := fellowship_state()
	var p: Array[String] = Fellowship.pair(id, st)
	flags[id] = true
	if int(sc["resolve"]) != 0:
		change_resolve(int(sc["resolve"]))
	if p[1] != "" and int(sc["affection"]) != 0:
		change_affection(p[0], p[1], int(sc["affection"]))
	var lines: Array = Fellowship.lines(id, st)
	var picks: Array = Fellowship.responses(id, st)
	if picks.is_empty():
		await say_banter(id, String(sc["situation"]), lines)
		return
	await say(lines)
	var labels: Array = []
	for c: Dictionary in picks:
		labels.append(c["label"])
	var pick := await choose_response("Choose a response.", labels)
	var chosen: Dictionary = picks[clampi(pick, 0, picks.size() - 1)]
	var shown: Array = []
	shown.append_array(chosen["said"])
	shown.append_array(chosen["reply"])
	var applied := fellowship_effects(chosen)
	var close := Fellowship.closing_line(applied, int(chosen["resolve"]))
	if close != "":
		shown.append(["", close])
	if not shown.is_empty():
		await say(shown)


## Gives what a Fellowship response gives: affection (a pair counts only
## when both are in the party; "@all" is every member), Resolve, Harvest
## and its story flags. Returns the affection given, [a, b, amount] each.
func fellowship_effects(chosen: Dictionary) -> Array:
	var applied: Array = []
	var triples: Array = chosen.get("affection", [])
	for t: Array in triples:
		var b := String(t[1])
		var n := int(t[2])
		var givers: Array = [String(t[0])]
		if String(t[0]) == "@all":
			givers = Array(party_order)
		for a: String in givers:
			if a != b and party.has(a) and party.has(b) and n != 0:
				change_affection(a, b, n)
				applied.append([a, b, n])
	if int(chosen.get("resolve", 0)) != 0:
		change_resolve(int(chosen["resolve"]))
	if int(chosen.get("harvest", 0)) != 0:
		change_harvest(int(chosen["harvest"]))
	var set_flags: Array = chosen.get("flags", [])
	for f: String in set_flags:
		flags[f] = true
	return applied


## Asks for one of several responses, each a line long, listed one under
## another above the dialogue box (a Fellowship scene's choice); returns the
## chosen index. Like choose(), the first is picked at once under auto_advance.
func choose_response(question: String, options: Array, speaker: String = "") -> int:
	if auto_advance or options.is_empty():
		return 0
	dialogue_active = true
	_dlg_panel.visible = true
	_dlg_plate.visible = speaker != ""
	_dlg_speaker.text = speaker
	_show_portrait(speaker)
	_dlg_text.text = question
	_dlg_text.visible_ratio = 1.0
	_dlg_hint.visible = false
	var list := PanelContainer.new()
	list.name = "Responses"
	list.add_theme_stylebox_override("panel", UiTheme.frame("panel"))
	list.anchor_left = 0.18
	list.anchor_right = 0.82
	list.anchor_top = 0.73
	list.anchor_bottom = 0.73
	list.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ui.add_child(list)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	list.add_child(vb)
	var first: Button = null
	for i in options.size():
		var b := UiTheme.button(String(options[i]), 28)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: choice_made.emit(i))
		b.focus_entered.connect(func() -> void: Sfx.play("tick", 1.0, -10.0))
		vb.add_child(b)
		if first == null:
			first = b
	first.grab_focus.call_deferred()
	var picked: int = await choice_made
	list.queue_free()
	_dlg_hint.visible = true
	_dlg_panel.visible = false
	dialogue_active = false
	_dlg_closed_ms = Time.get_ticks_msec()
	return picked


func _level_up(m: Dictionary) -> void:
	m["level"] += 1
	m["max_hp"] = int(m["max_hp"] * 1.06)
	m["hp"] = mini(m["hp"] + int(m["max_hp"] * 0.06), m["max_hp"])
	m["atk"] += 2
	m["def"] += 1


## Awards experience; returns the names of members who levelled up.
func award_exp(amount: int) -> Array[String]:
	var ups: Array[String] = []
	for id: String in party:
		var m: Dictionary = party[id]
		m["exp"] += int(amount * float(stats(id)["exp_rate"]))
		if amount > 0:
			m["sp"] = int(m.get("sp", 0)) + maxi(1, int(amount * SP_PER_EXP))
		var need: int = m["level"] * 40
		while m["exp"] >= need:
			m["exp"] -= need
			_level_up(m)
			need = m["level"] * 40
			if not ups.has(m["name"]):
				ups.append(m["name"])
	return ups


# --- items ---------------------------------------------------------------------------

func item_name(id: String) -> String:
	if ITEMS.has(id):
		return ITEMS[id]["name"]
	return Gear.name_of(id)


func item_count(id: String) -> int:
	return inventory.get(id, 0)


func add_item(id: String, n: int = 1) -> void:
	inventory[id] = item_count(id) + n
	if inventory[id] <= 0:
		inventory.erase(id)


## Uses an item from the camp menu on a party member. Returns a message, or
## "" if it would have no effect (the item is not spent).
func use_item(id: String, member_id: String) -> String:
	if item_count(id) <= 0 or not ITEMS.has(id) or not party.has(member_id):
		return ""
	var it: Dictionary = ITEMS[id]
	if _is_craft_item(it):
		return _use_craft_item(id, member_id)
	var m: Dictionary = party[member_id]
	var msg := ""
	if it.has("revive"):
		if m["hp"] > 0:
			return ""
		m["hp"] = int(stats(member_id)["max_hp"] * it["revive"])
		msg = "%s rises." % m["name"]
	elif it.has("hp"):
		var cap: int = stats(member_id)["max_hp"]
		if m["hp"] <= 0 or m["hp"] >= cap:
			return ""
		var before: int = m["hp"]
		m["hp"] = mini(cap, m["hp"] + int(it["hp"]))
		msg = "%s recovers %d HP." % [m["name"], m["hp"] - before]
	elif it.has("vigor"):
		if m["vigor"] >= m["max_vigor"]:
			return ""
		m["vigor"] = mini(m["max_vigor"], m["vigor"] + int(it["vigor"]))
		msg = "%s's %s is renewed." % [m["name"], "battery" if m["art_resource"] == "battery" else "Vigor"]
	add_item(id, -1)
	return msg


# --- scene flow -----------------------------------------------------------------

func start_game() -> void:
	new_game()
	await change_scene(TOWN_SCENE)


## New Game with the lead chosen on the title screen: the lead walks first
## and stands first in the party.
func start_game_as(id: String) -> void:
	new_game_as(id)
	await change_scene(TOWN_SCENE)


## A new game with `id` as the lead, without leaving the scene.
func new_game_as(id: String) -> void:
	new_game()
	set_lead(id)
	if party.has(lead):
		leader_id = lead
		party_order.erase(lead)
		party_order.insert(0, lead)


func go_to(where: String) -> void:
	location = where
	match where:
		"town":
			await change_scene(TOWN_SCENE)
		"world":
			await change_scene(WORLD_SCENE)
		"dungeon":
			await change_scene(DUNGEON_SCENE)
		_:
			await change_scene(FIELD_SCENE)


func scene_for_location() -> String:
	match location:
		"town":
			return TOWN_SCENE
		"world":
			return WORLD_SCENE
		"dungeon":
			return DUNGEON_SCENE
	return FIELD_SCENE


func start_battle(encounter: String, from_pos: Vector3) -> void:
	if _transitioning:
		return
	current_encounter = encounter
	if location == "gates":
		leader_pos = from_pos
	elif location == "world":
		world_pos = from_pos
	elif location == "dungeon":
		dungeon_pos = from_pos
	if encounter != "random":
		encounter_opening = "normal"
	_snapshot = {"party": party.duplicate(true), "prayer": prayer, "leader_id": leader_id, "inventory": inventory.duplicate(),
		"formation": current_formation.duplicate()}
	await change_scene(BATTLE_SCENE, Color(1, 1, 1))


## Retry (combat spec): restart the same battle from the state it began in.
func retry_battle() -> void:
	if not _snapshot.is_empty():
		party = _snapshot["party"].duplicate(true)
		prayer = _snapshot["prayer"]
		leader_id = _snapshot["leader_id"]
		inventory = _snapshot["inventory"].duplicate()
		current_formation = (_snapshot["formation"] as Array).duplicate()
	# "Again" [G]: a Unique that turns up after the third retry of one boss.
	if ENCOUNTERS.has(current_encounter) and current_encounter.begins_with("boss_"):
		var key := "retries_" + current_encounter
		flags[key] = int(flags.get(key, 0)) + 1
	await change_scene(BATTLE_SCENE)


## Called by the battle when it ends. result is "victory" or "defeat".
func finish_battle(result: String) -> void:
	record_battle_result(result)
	await change_scene(scene_for_location())


## The bookkeeping after a battle, without the scene change (tests call it).
func record_battle_result(result: String) -> void:
	grace_steps = Encounters.GRACE_STEPS
	if result == "victory":
		if current_encounter == "random":
			area_fights[current_area] = int(area_fights.get(current_area, 0)) + 1
		elif current_encounter.begins_with("u_"):
			uniques[current_encounter] = "defeated"
			quest_complete(current_encounter)
		else:
			defeated[current_encounter] = true
		if current_encounter == "boss_gall":
			boss_defeated = true
			quest_set("the_seal", 2)
			quest_start("tamsins_trail")
		elif current_encounter == "quest_pack_leader":
			quest_set("tamsins_trail", 2)
	else:
		# The party wakes at the waystone. Losing costs Resolve.
		change_resolve(-10)
		restore_party()
		if location == "gates":
			leader_pos = WAYSTONE_POS + Vector3(0, 0, 2.0)
		elif location == "dungeon":
			var cp: Vector3 = Dungeons.get_dungeon(dungeon_id).get("checkpoint", Vector3.INF)
			dungeon_pos = cp


func return_to_title() -> void:
	await change_scene(TITLE_SCENE)


func change_scene(path: String, flash: Color = Color(0, 0, 0)) -> void:
	_transitioning = true
	await fade_out(0.35, flash)
	get_tree().paused = false
	menu_open = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_in(0.45)
	_transitioning = false


func fade_out(time: float = 0.35, color: Color = Color(0, 0, 0)) -> void:
	_fade.color = Color(color.r, color.g, color.b, _fade.color.a)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, time)
	await t.finished


func fade_in(time: float = 0.45) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, time)
	await t.finished


# --- waystones ----------------------------------------------------------------------
## Pilgrim's waystones [G] (data/waystones/; content scope, Phase 1: waystone
## fast travel). Praying at one attunes it, and from any attuned waystone
## the party can travel to the others that are open in this act.

const Waystones := preload("res://scripts/data/waystones.gd")
const Places := preload("res://scripts/data/places.gd")
const WorldTerrain := preload("res://scripts/world/world_terrain.gd")

## Attuned waystone ids, in the order they were attuned.
var waystones: Array[String] = []


func waystone_attuned(id: String) -> bool:
	return waystones.has(id)


## Attune a waystone. True the first time; false if it already was, or the
## id is unknown.
func attune_waystone(id: String) -> bool:
	if waystones.has(id) or not Waystones.WAYSTONES.has(id):
		return false
	waystones.append(id)
	return true


## Can the party travel to this waystone in this act? A world map waystone
## needs its region open (data/regions/ opens_act); Bethabara's always; the
## Gates' once the party has gone down or prayed there.
func waystone_open(id: String) -> bool:
	var w: Dictionary = Waystones.WAYSTONES.get(id, {})
	match String(w.get("location", "")):
		"world":
			return WorldTerrain.opens_in(String(w.get("region", "")), act)
		"town":
			return true
		"gates":
			return bool(flags.get("descended", false)) or waystone_attuned(id)
	return false


## Where the party can travel from a waystone: every other attuned
## waystone that is open in this act, in file order.
func waystone_destinations(from_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in Waystones.WAYSTONES:
		if id != from_id and waystone_attuned(id) and waystone_open(id):
			out.append(id)
	return out


## The Travel list at a waystone: "Not now" first (the safe default on a
## pad), then each destination by name, leaving out the ids in skip (a
## waystone whose own choice already offers that road). Returns the chosen
## waystone's id, or "" to stay. Shows nothing when there is nowhere to go.
func waystone_menu(from_id: String, skip: Array = []) -> String:
	var dest: Array[String] = []
	for id: String in waystone_destinations(from_id):
		if not skip.has(id):
			dest.append(id)
	if dest.is_empty():
		return ""
	var options: Array = ["Not now"]
	for id: String in dest:
		options.append(String(Waystones.WAYSTONES[id]["name"]))
	var pick := await choose("Travel to which waystone?", options)
	if pick <= 0 or pick > dest.size():
		return ""
	return dest[pick - 1]


## Arriving at a waystone: sets where the party appears in its scene (the
## stone plus its arrive offset) and returns that scene's location ("town",
## "world" or "gates"), or "" for an unknown id. Changes no scene.
func waystone_arrival(id: String) -> String:
	if not Waystones.WAYSTONES.has(id):
		return ""
	var at: Vector3 = Waystones.arrival(id)
	var where := String(Waystones.WAYSTONES[id]["location"])
	match where:
		"town":
			town_pos = at
			# A town's waystone shares its town's id (Bethabara's is the only
			# one so far).
			town_id = id if String(Places.PLACES.get(id, {}).get("location", "")) == "town" else "bethabara"
		"world":
			world_pos = Vector3(at.x, 0, at.z)
		"gates":
			leader_pos = at
	return where


## Travel to a waystone in another scene.
func travel_to_waystone(id: String) -> void:
	var where := waystone_arrival(id)
	if where != "":
		await go_to(where)


## Attuned waystones from a save. Saves made before waystones were kept
## count the Gates' as attuned once the party has prayed there.
func _load_waystones(d: Dictionary) -> void:
	waystones.clear()
	var list: Variant = d.get("waystones", [])
	if list is Array:
		for v: Variant in list:
			attune_waystone(String(v))
	if flags.get("waystone_seen", false):
		attune_waystone("gates_camp")


# --- hidden sets --------------------------------------------------------------------
## Lost Coins [S] Luke 15:8-10 and Empty Jars [S] 2 Kgs 4:1-7 (story bible,
## "The four hidden sets"; data/collectibles/), tracked from the first hour.
## `collected` keeps every find the party has touched: "swept" once a sweep
## turns up a coin hidden under rubble or ash, "found" once it is picked up.
## Widow Hanna [G] rewards Lost Coins (data/coin_rewards/); a reward she has
## given is the flag "<reward id>_given". She travels with the refugees to
## Ashgate, which comes later: hanna_rewards_due() is the hook her scene uses.

const Collectibles := preload("res://scripts/data/collectibles.gd")

## Find id -> "swept" or "found".
var collected := {}


func has_found(id: String) -> bool:
	return collected.get(id, "") == "found"


## Is a find out in the open: never hidden, swept, or already found?
func is_uncovered(id: String) -> bool:
	var c: Dictionary = Collectibles.ALL.get(id, {})
	return String(c.get("hidden_under", "")) == "" or collected.has(id)


## A sweep turned up a hidden coin. True the first time; false if it was
## already uncovered or the id is unknown.
func sweep_find(id: String) -> bool:
	if not Collectibles.ALL.has(id) or is_uncovered(id):
		return false
	collected[id] = "swept"
	return true


## Pick up a find: it counts toward its set and a toast says how many. True
## the first time; false for one already found, still buried, or unknown.
func collect(id: String) -> bool:
	if not Collectibles.ALL.has(id) or has_found(id) or not is_uncovered(id):
		return false
	collected[id] = "found"
	var kind := String(Collectibles.ALL[id]["kind"])
	_quest_toast("%s found   %d / %d" % [Collectibles.NAMES.get(kind, kind), found_count(kind), int(Collectibles.SET_SIZE.get(kind, 0))])
	return true


## How many finds of a kind ("coin", "jar") the party has picked up.
func found_count(kind: String) -> int:
	var n := 0
	for id: String in collected:
		if collected[id] == "found" and Collectibles.ALL.has(id) and Collectibles.ALL[id]["kind"] == kind:
			n += 1
	return n


func lost_coins() -> int:
	return found_count("coin")


## Empty Jars found: the Widow's Jar recipe [S] 2 Kgs 4:1-7 grows with them.
func empty_jars() -> int:
	return found_count("jar")


## How far a coin's glint carries (metres): 7, plus any gear's "glint_radius"
## (the Lamp of Naioth and Engineering's lamp lens widen it).
func glint_radius() -> float:
	var r := 7.0
	for id: String in party_order:
		var eq: Dictionary = party[id].get("equip", {})
		for slot: String in eq:
			r += float(Gear.GEAR.get(eq[slot], {}).get("glint_radius", 0.0))
	return r


## Widow Hanna's rewards the party has earned and she has not given yet, in
## the order she gives them (data/coin_rewards/).
func hanna_rewards_due() -> Array[String]:
	var out: Array[String] = []
	for rid: String in Collectibles.REWARDS:
		if lost_coins() >= int(Collectibles.REWARDS[rid]["coins"]) and not flags.get(rid + "_given", false):
			out.append(rid)
	return out


## The first reward the party has not earned yet, or "" past the last.
func hanna_next_reward() -> String:
	for rid: String in Collectibles.REWARDS:
		if lost_coins() < int(Collectibles.REWARDS[rid]["coins"]):
			return rid
	return ""


## Hanna gives a reward that is due: its item goes in the pack, and the flag
## marks it given (a scene reward also sets the flag "<scene>_open"). False
## when it is not due.
func give_hanna_reward(rid: String) -> bool:
	if not hanna_rewards_due().has(rid):
		return false
	var r: Dictionary = Collectibles.REWARDS[rid]
	if String(r["item"]) != "":
		add_item(String(r["item"]), int(r["count"]))
	if String(r["scene"]) != "":
		flags[String(r["scene"]) + "_open"] = true
	flags[rid + "_given"] = true
	return true


## Finds from a save. Saves made before the hidden sets were kept have none;
## ids no file knows any more, and unknown states, are dropped.
func _load_collected(d: Dictionary) -> void:
	collected = {}
	var saved: Variant = d.get("collected", {})
	if not saved is Dictionary:
		return
	for k: Variant in saved:
		var state := String(saved[k])
		if Collectibles.ALL.has(String(k)) and (state == "swept" or state == "found"):
			collected[String(k)] = state


# --- saving -----------------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_summary() -> String:
	if not has_save():
		return ""
	var d: Variant = _read_save()
	if not d is Dictionary:
		return ""
	var where := String(d.get("place", ""))
	if where == "":
		where = place_for(String(d.get("location", "")))
	var t := int(d.get("play_time", 0.0))
	return "%s   ·   %d:%02d   ·   Swallowed rescued %d / 412" % [where, t / 3600, (t / 60) % 60, int(d.get("swallowed_rescued", 0))]


## Where a location is, by name, for saves made before place names were
## kept (and for scenes that have not set one yet).
func place_for(where: String) -> String:
	return {"town": "Bethabara", "world": "The Dry River", "gates": "The Gates of Hades"}.get(where, "?")


func save_game() -> bool:
	var d := {
		"version": 2,
		"party": party, "party_order": party_order, "prayer": prayer, "resolve": resolve,
		"harvest": harvest, "affection": affection, "act": act,
		"swallowed_rescued": swallowed_rescued, "defeated": defeated, "door_open": door_open,
		"boss_defeated": boss_defeated, "leader_pos": _v3(leader_pos), "leader_id": leader_id,
		"denarii": denarii, "inventory": inventory, "location": location, "place": place_name,
		"town_pos": _v3(town_pos), "town_id": town_id, "world_pos": _v3(world_pos), "play_time": play_time, "flags": flags,
		"quests": quests, "steps_total": steps_total, "area_fights": area_fights, "uniques": uniques,
	}
	d["waystones"] = waystones
	d["fish_caught"] = fish_caught
	d["fish_log"] = fish_log
	d["collected"] = collected
	_save_dungeons(d)
	d["lead"] = lead
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "\t"))
	return true


func load_game() -> bool:
	var d: Variant = _read_save()
	if not d is Dictionary:
		return false
	new_game()
	for id: String in d.get("party", {}):
		if not party.has(id) and RECRUITS.has(id):
			recruit(id)
	for id: String in party:
		if d["party"].has(id):
			for k: String in d["party"][id]:
				var v: Variant = d["party"][id][k]
				# JSON numbers come back as floats.
				party[id][k] = int(v) if v is float and party[id].get(k) is int else v
			var ranks := {}
			for sid: String in party[id].get("skills", {}):
				ranks[sid] = int(party[id]["skills"][sid])
			party[id]["skills"] = ranks
	prayer = float(d.get("prayer", prayer))
	resolve = int(d.get("resolve", resolve))
	harvest = int(d.get("harvest", 0))
	act = clampi(int(d.get("act", 3)), 0, 4)
	var aff: Dictionary = d.get("affection", {})
	for k: String in aff:
		affection[k] = int(aff[k])
	swallowed_rescued = int(d.get("swallowed_rescued", 0))
	defeated = d.get("defeated", {})
	door_open = bool(d.get("door_open", false))
	boss_defeated = bool(d.get("boss_defeated", false))
	leader_pos = _to_v3(d.get("leader_pos", []), START_POS)
	leader_id = String(d.get("leader_id", "rhys"))
	denarii = int(d.get("denarii", 0))
	inventory = {}
	for k: String in d.get("inventory", {}):
		inventory[k] = int(d["inventory"][k])
	location = String(d.get("location", "town"))
	place_name = String(d.get("place", ""))
	town_pos = _to_v3(d.get("town_pos", []), TOWN_START)
	town_id = String(d.get("town_id", "bethabara"))
	world_pos = _to_v3(d.get("world_pos", []), Vector3.ZERO)
	play_time = float(d.get("play_time", 0.0))
	flags = d.get("flags", {})
	quests = {}
	var q: Dictionary = d.get("quests", {})
	for k: String in q:
		quests[k] = {"stage": int(q[k].get("stage", 0)), "done": bool(q[k].get("done", false))}
	if not quests.has("expedition"):
		quests["expedition"] = {"stage": 0, "done": false}
	steps_total = float(d.get("steps_total", 0.0))
	area_fights = {}
	var af: Dictionary = d.get("area_fights", {})
	for k: String in af:
		area_fights[k] = int(af[k])
	uniques = d.get("uniques", {})
	_load_waystones(d)
	_load_fishing(d)
	_load_collected(d)
	_load_dungeons(d)
	_load_lead(d)
	var order: Array = d.get("party_order", ["rhys", "ilka"])
	party_order.clear()
	for id: Variant in order:
		if party.has(String(id)):
			party_order.append(String(id))
	return true


func continue_game() -> void:
	if load_game():
		await change_scene(scene_for_location())


func _read_save() -> Variant:
	if not has_save():
		return null
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	return JSON.parse_string(text)


static func _v3(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _to_v3(a: Variant, fallback: Vector3) -> Vector3:
	if a is Array and a.size() == 3:
		return Vector3(a[0], a[1], a[2])
	return fallback


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k: String in settings:
			settings[k] = cfg.get_value("settings", k, settings[k])
	if settings["api_key"] == "" and OS.has_environment("ANTHROPIC_API_KEY"):
		settings["api_key"] = OS.get_environment("ANTHROPIC_API_KEY")
		settings["_key_from_env"] = true
	if settings["preset"] != "" and not "--preset=" in " ".join(OS.get_cmdline_user_args() + OS.get_cmdline_args()):
		Graphics.preset = settings["preset"]
	if settings["retro"]:
		Graphics.retro_filter = true
	Sfx.volume = settings["sfx_volume"]


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k: String in settings:
		if k.begins_with("_"):
			continue
		if k == "api_key" and settings.get("_key_from_env", false):
			continue
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)


# --- dialogue ---------------------------------------------------------------------

## Shows lines one at a time. Each line is [speaker, text]; an empty speaker
## is narration. Await this to continue after the player reads them.
##
## A say() of SKIP_MIN_LINES lines or more can be skipped (skip_scene, then
## "Skip" on the prompt): the lines left go into the log unseen and say()
## returns as if they were read, so whatever the caller does next (flags,
## quests, items) still runs; a say() it chains on at once is skipped too. A
## choose() after it is never skipped.
func say(lines: Array) -> void:
	if Engine.get_process_frames() == _skipped_frame:
		for unseen: Array in lines:
			_log_line(String(unseen[0]), String(unseen[1]))
		return
	dialogue_active = true
	_dlg_panel.visible = true
	_dlg_can_skip = lines.size() >= SKIP_MIN_LINES
	var i := 0
	while i < lines.size():
		var line: Array = lines[i]
		var speaker: String = line[0]
		var text := String(line[1])
		_log_line(speaker, text)
		var asked: bool = await _show_line(speaker, text)
		while asked:
			var skip: bool = await _confirm_skip()
			if skip:
				for rest: Array in lines.slice(i + 1):
					_log_line(String(rest[0]), String(rest[1]))
				_skipped_frame = Engine.get_process_frames()
				i = lines.size()
				break
			asked = await _show_line(speaker, text)
		i += 1
	_dlg_can_skip = false
	_dlg_panel.visible = false
	dialogue_active = false
	_dlg_closed_ms = Time.get_ticks_msec()


func _log_line(speaker: String, text: String) -> void:
	dialogue_log.append([speaker, text])
	if dialogue_log.size() > LOG_MAX:
		dialogue_log.pop_front()


## Shows one line and waits for the player, or for fast-forward. Returns true
## when the player pressed skip_scene instead.
func _show_line(speaker: String, text: String) -> bool:
	_dlg_plate.visible = speaker != ""
	_dlg_speaker.text = speaker
	_dlg_speaker.add_theme_color_override("font_color", UiTheme.speaker_color(speaker))
	_show_portrait(speaker)
	_dlg_text.text = text
	var narration := speaker == ""
	_dlg_text.add_theme_font_override("font", UiTheme.font("italic" if narration else "regular"))
	_dlg_text.add_theme_color_override("font_color", Color(0.8, 0.76, 0.68) if narration else UiTheme.PARCHMENT)
	_dlg_text.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(_dlg_text, "visible_ratio", 1.0, clampf(_dlg_text.text.length() * 0.018, 0.2, 1.6))
	_dlg_tween = t
	_ff_time = 0.0
	_ff_len = text.length()
	_skip_asked = false
	_dlg_qol.text = dialogue_hints()
	_dlg_qol.visible = true
	_dlg_waiting = true
	if auto_advance:
		await get_tree().create_timer(0.05).timeout
		_dlg_waiting = false
	else:
		await dialogue_finished
	t.kill()
	_dlg_qol.visible = false
	var asked := _skip_asked
	_skip_asked = false
	return asked


## "Skip this scene?" in the dialogue box; "Keep watching" has the focus.
## Returns true to skip. The box comes back up either way.
func _confirm_skip() -> bool:
	var pick := await choose("Skip this scene?", ["Keep watching", "Skip"])
	dialogue_active = true
	_dlg_panel.visible = true
	return pick == 1


## The read pause before fast-forward moves on from a line of n characters.
func fast_forward_pause(n: int) -> float:
	return FF_PAUSE + FF_PER_CHAR * n


func fast_forward_held() -> bool:
	return InputMap.has_action("fast_forward") and Input.is_action_pressed("fast_forward")


## True while the line showing belongs to a conversation that can be skipped.
func dialogue_can_skip() -> bool:
	return dialogue_active and _dlg_can_skip


## The small hints under a line: fast-forward always, Skip where allowed.
func dialogue_hints() -> String:
	var s := "%s  Hold to fast-forward" % btn("fast_forward")
	if _dlg_can_skip:
		s += "     %s  Skip" % btn("skip_scene")
	return s


## While fast-forward is held, the line (or story card) waiting for the
## player shows whole and moves on after its read pause. choose() never sets
## _dlg_waiting, so a choice is never picked for the player.
func _fast_forward_step(delta: float) -> void:
	if not dialogue_active or not _dlg_waiting or not fast_forward_held():
		return
	if _dlg_panel.visible and _dlg_text.visible_ratio < 1.0:
		_reveal_line()
	_ff_time += delta
	if _ff_time >= fast_forward_pause(_ff_len):
		_dlg_waiting = false
		dialogue_finished.emit()


## Shows the whole line at once and stops its typewriter.
func _reveal_line() -> void:
	if _dlg_tween != null and _dlg_tween.is_valid():
		_dlg_tween.kill()
	_dlg_text.visible_ratio = 1.0


## The speaker's painted portrait stands at the left of the box, classic JRPG style;
## the text moves over to make room. Narration and unknown speakers get none.
func _show_portrait(speaker: String) -> void:
	var tex: Texture2D = Portraits.for_speaker(speaker)
	var changed: bool = _dlg_portrait.texture != tex
	_dlg_portrait.texture = tex
	_dlg_portrait.visible = tex != null
	_dlg_gap.visible = tex != null
	_dlg_plate.offset_left = 300.0 if tex != null else 0.0
	if tex != null and changed:
		_dlg_portrait.modulate.a = 0.0
		create_tween().tween_property(_dlg_portrait, "modulate:a", 1.0, 0.18)


## The name of the portrait showing now ("" when none), for tests.
func dialogue_portrait_speaker() -> String:
	return _dlg_speaker.text if _dlg_portrait.visible else ""


## Asks a question in the dialogue box; returns the chosen option's index.
func choose(question: String, options: Array, speaker: String = "") -> int:
	if auto_advance:
		return 0
	dialogue_active = true
	_dlg_panel.visible = true
	_dlg_plate.visible = speaker != ""
	_dlg_speaker.text = speaker
	_show_portrait(speaker)
	_dlg_text.text = question
	_dlg_text.visible_ratio = 1.0
	_dlg_hint.visible = false
	_dlg_choices.visible = true
	for c in _dlg_choices.get_children():
		c.queue_free()
	var first: Button = null
	for i in options.size():
		var b := UiTheme.button(String(options[i]), 30)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(220, 0)
		_fit_choice(b, options)
		b.pressed.connect(func() -> void: choice_made.emit(i))
		b.focus_entered.connect(func() -> void: Sfx.play("tick", 1.0, -10.0))
		_dlg_choices.add_child(b)
		if first == null:
			first = b
	first.grab_focus.call_deferred()
	var picked: int = await choice_made
	_dlg_choices.visible = false
	_dlg_hint.visible = true
	_dlg_panel.visible = false
	dialogue_active = false
	_dlg_closed_ms = Time.get_ticks_msec()
	return picked


## Long options (the game script's choices run to a sentence each) wrap and
## share the row, so three fit the box at 1280x800, and a box grown taller
## rises instead of running off the screen. Short ones keep their width.
func _fit_choice(b: Button, options: Array) -> void:
	var total := 0
	var longest := 0
	for o: Variant in options:
		total += String(o).length()
		longest = maxi(longest, String(o).length())
	var wide := longest > 32 or total > 80
	_dlg_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if wide else Control.GROW_DIRECTION_END
	if not wide:
		return
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(160, 0)


## Talks to an NPC: AI-written lines when the player turned that on, the
## authored lines otherwise (or when the request fails).
func say_npc(npc_id: String, persona: String, authored: Array) -> void:
	dialogue_active = true
	if AIDialogue.is_enabled() and not auto_advance:
		_dlg_panel.visible = true
		_dlg_plate.visible = false
		_dlg_text.text = "..."
		_dlg_text.visible_ratio = 1.0
		_dlg_hint.text = ""
		var lines: Array = await AIDialogue.npc_lines(npc_id, persona, authored)
		_dlg_hint.text = _continue_hint()
		await say(lines)
		return
	await say(authored)


## Party conversation in the field: AI-written when enabled, else authored.
func say_banter(scene_id: String, situation: String, authored: Array) -> void:
	dialogue_active = true
	if AIDialogue.is_enabled() and not auto_advance:
		_dlg_panel.visible = true
		_dlg_plate.visible = false
		_dlg_text.text = "..."
		_dlg_text.visible_ratio = 1.0
		_dlg_hint.text = ""
		var lines: Array = await AIDialogue.banter_lines(scene_id, situation, authored)
		_dlg_hint.text = _continue_hint()
		await say(lines)
		return
	await say(authored)


## Full-screen story cards over black (prologue, chapter titles). Each card
## is a String; a card starting with "~" is a scripture verse.
func story_cards(cards: Array) -> void:
	dialogue_active = true
	_card_layer.visible = true
	var lbl: Label = _card_layer.get_node("Text")
	var hint: Label = _card_layer.get_node("Hint")
	hint.text = "%s  Hold to fast-forward          %s" % [btn("fast_forward"), _continue_hint()]
	for card: String in cards:
		var verse := card.begins_with("~")
		lbl.text = card.substr(1) if verse else card
		lbl.add_theme_font_override("font", UiTheme.font("italic" if verse else "regular"))
		lbl.add_theme_color_override("font_color", UiTheme.GOLD if verse else UiTheme.PARCHMENT)
		lbl.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(lbl, "modulate:a", 1.0, 0.6)
		_ff_time = 0.0
		_ff_len = card.length()
		_dlg_waiting = true
		if auto_advance:
			await get_tree().create_timer(0.05).timeout
			_dlg_waiting = false
		else:
			await dialogue_finished
		t.kill()
	var out := create_tween()
	out.tween_property(_card_layer, "modulate:a", 0.0, 0.6)
	await out.finished
	_card_layer.visible = false
	_card_layer.modulate.a = 1.0
	dialogue_active = false
	_dlg_closed_ms = Time.get_ticks_msec()


## True when the field may accept an interact press.
func can_interact() -> bool:
	return not dialogue_active and not _transitioning and not menu_open and Time.get_ticks_msec() - _dlg_closed_ms > 300


func is_transitioning() -> bool:
	return _transitioning


## The key or pad button for an action, matching the last device used.
func btn(action: String) -> String:
	var pair: Array = BUTTONS.get(action, ["?", "?"])
	return pair[1] if using_pad else pair[0]


func _input(event: InputEvent) -> void:
	var motion := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (motion != null and absf(motion.axis_value) > 0.5):
		if not using_pad:
			using_pad = true
			_dlg_hint.text = _continue_hint()
			_dlg_qol.text = dialogue_hints()
	elif event is InputEventKey or event is InputEventMouseButton:
		if using_pad:
			using_pad = false
			_dlg_hint.text = _continue_hint()
			_dlg_qol.text = dialogue_hints()


func _continue_hint() -> String:
	return "(A)" if using_pad else "E / Enter"


func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_active or not _dlg_waiting:
		return
	if _dlg_can_skip and _dlg_panel.visible and event.is_action_pressed("skip_scene"):
		get_viewport().set_input_as_handled()
		_skip_asked = true
		_dlg_waiting = false
		dialogue_finished.emit()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _dlg_panel.visible and _dlg_text.visible_ratio < 1.0:
			_reveal_line()
		else:
			_dlg_waiting = false
			dialogue_finished.emit()


# --- shared UI helpers ------------------------------------------------------------

static func panel_style(_bg: Color = Color(), _border: Color = Color()) -> StyleBox:
	return UiTheme.frame("panel")


static func bar(fill: Color, size: Vector2) -> ProgressBar:
	return UiTheme.bar(fill, size)


static func label(text: String, size: int = 28, color: Color = UiTheme.PARCHMENT) -> Label:
	return UiTheme.label(text, size, color)


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 50
	add_child(_ui)

	_dlg_panel = PanelContainer.new()
	_dlg_panel.add_theme_stylebox_override("panel", UiTheme.frame("panel"))
	_dlg_panel.anchor_left = 0.14
	_dlg_panel.anchor_right = 0.86
	_dlg_panel.anchor_top = 0.75
	_dlg_panel.anchor_bottom = 0.96
	_dlg_panel.visible = false
	_ui.add_child(_dlg_panel)
	var row := HBoxContainer.new()
	_dlg_panel.add_child(row)
	_dlg_gap = Control.new()
	_dlg_gap.custom_minimum_size = Vector2(280, 0)
	_dlg_gap.visible = false
	row.add_child(_dlg_gap)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(vb)
	_dlg_text = UiTheme.label("", 34)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_dlg_text)
	_dlg_choices = HBoxContainer.new()
	_dlg_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_dlg_choices.add_theme_constant_override("separation", 24)
	_dlg_choices.visible = false
	vb.add_child(_dlg_choices)
	# The bottom line: fast-forward and skip at the left (only while a line
	# waits), the continue button at the right.
	var hint_row := HBoxContainer.new()
	hint_row.name = "HintRow"
	vb.add_child(hint_row)
	_dlg_qol = UiTheme.label("", 24, UiTheme.DIM)
	_dlg_qol.name = "DialogueHints"
	_dlg_qol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_qol.visible = false
	hint_row.add_child(_dlg_qol)
	_dlg_hint = UiTheme.label(_continue_hint(), 24, UiTheme.DIM)
	_dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_row.add_child(_dlg_hint)
	# The speaker's name sits on a plate over the frame's top edge.
	_dlg_plate = PanelContainer.new()
	_dlg_plate.add_theme_stylebox_override("panel", UiTheme.frame("plate"))
	_dlg_plate.anchor_left = 0.16
	_dlg_plate.anchor_top = 0.75
	_dlg_plate.offset_top = -34
	_dlg_plate.visible = false
	_ui.add_child(_dlg_plate)
	_dlg_speaker = UiTheme.label("", 32, UiTheme.GOLD, "bold")
	_dlg_plate.add_child(_dlg_speaker)
	# The portrait: 128x160 painted at 2.25x, its feet on the box's bottom
	# edge and its head rising above the box.
	_dlg_portrait = TextureRect.new()
	_dlg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.anchor_left = 0.14
	_dlg_portrait.anchor_right = 0.14
	_dlg_portrait.anchor_top = 0.96
	_dlg_portrait.anchor_bottom = 0.96
	_dlg_portrait.offset_left = 8
	_dlg_portrait.offset_right = 8 + 288
	_dlg_portrait.offset_top = -12 - 360
	_dlg_portrait.offset_bottom = -12
	_dlg_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_portrait.visible = false
	_ui.add_child(_dlg_portrait)
	_dlg_panel.visibility_changed.connect(func() -> void:
		if not _dlg_panel.visible:
			_dlg_plate.visible = false
			_dlg_portrait.visible = false)

	_card_layer = Control.new()
	_card_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_layer.visible = false
	_card_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_card_layer)
	var black := ColorRect.new()
	black.color = Color(0.01, 0.005, 0.01)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_layer.add_child(black)
	var text := UiTheme.label("", 40)
	text.name = "Text"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.anchor_left = 0.18
	text.anchor_right = 0.82
	text.anchor_top = 0.2
	text.anchor_bottom = 0.8
	_card_layer.add_child(text)
	var hint := UiTheme.label("", 24, UiTheme.DIM)
	hint.name = "Hint"
	hint.anchor_left = 0.0
	hint.anchor_right = 0.95
	hint.anchor_top = 0.9
	hint.anchor_bottom = 0.95
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_card_layer.add_child(hint)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_fade)


# --- dungeons -------------------------------------------------------------------------
## The dungeon kit (scenes/dungeon.tscn, scripts/field/dungeon.gd, files in
## data/dungeons/): which dungeon the party is in, where its leader stands,
## and each dungeon's own state (doors, bulkhead timers, beats played, its
## clock, the party that waited outside), all kept in saves.

const DUNGEON_SCENE := "res://scenes/dungeon.tscn"
const Dungeons := preload("res://scripts/data/dungeons.gd")

## The dungeon being walked (a data/dungeons/ id), and where its leader
## stands (Vector3.INF: at its entrance).
var dungeon_id := ""
var dungeon_pos := Vector3.INF
## id -> {"doors": {door id: "open", "shut" or "holding"}, "timers": {door
## id: seconds left}, "beats": {beat id: true}, "after": {group id: true},
## "spread": {hazard id: the clock when it began to spread}, "clock":
## seconds spent inside, "party_before": the party order on the way in}.
var dungeon_state := {}


func _reset_dungeons() -> void:
	dungeon_id = ""
	dungeon_pos = Vector3.INF
	dungeon_state = {}


## One dungeon's state, made on first use.
func dungeon_state_of(id: String) -> Dictionary:
	if not dungeon_state.has(id) or not dungeon_state[id] is Dictionary:
		dungeon_state[id] = {}
	var st: Dictionary = dungeon_state[id]
	for k: String in ["doors", "timers", "beats", "after", "spread"]:
		if not st.has(k) or not st[k] is Dictionary:
			st[k] = {}
	if not st.has("clock"):
		st["clock"] = 0.0
	return st


## Enter a dungeon at its start, from a story beat (the Rhys route's start
## calls start_dungeon("daystar")) or the debug room. Changes the scene.
func start_dungeon(id: String) -> void:
	if enter_dungeon(id):
		await go_to("dungeon")


## start_dungeon's bookkeeping, without the scene change (tests): a fresh
## run, walked by the members the file names when they are in the party (the
## rest wait outside and come back on the way out). False for an unknown id.
func enter_dungeon(id: String) -> bool:
	var d := Dungeons.get_dungeon(id)
	if d.is_empty():
		return false
	dungeon_id = id
	dungeon_pos = Vector3.INF
	dungeon_state.erase(id)
	var st := dungeon_state_of(id)
	st["party_before"] = Array(party_order)
	var walkers: Array[String] = []
	for m: Variant in d.get("party", []):
		if party.has(String(m)):
			walkers.append(String(m))
	if not walkers.is_empty():
		party_order.assign(walkers)
		if not walkers.has(leader_id):
			leader_id = walkers[0]
	grace_steps = Encounters.GRACE_STEPS
	return true


## Leaving a dungeon by its exit: the exit flag is set, the party that
## waited outside comes back, and the party is placed where the file sends
## it. Returns the location to go to ("world", "town", ...); changes no scene
## (the dungeon scene does). `d` is the dungeon's data (its file by default).
func leave_dungeon(id: String, d: Dictionary = {}) -> String:
	if d.is_empty():
		d = Dungeons.get_dungeon(id)
	var st := dungeon_state_of(id)
	var flag := String(d.get("exit_flag", ""))
	if flag != "":
		flags[flag] = true
	var order: Array[String] = []
	for m: Variant in st.get("party_before", []):
		if party.has(String(m)):
			order.append(String(m))
	if not order.is_empty():
		party_order.assign(order)
		if not order.has(leader_id):
			leader_id = order[0]
	dungeon_id = ""
	dungeon_pos = Vector3.INF
	var to := String(d.get("exit_to", "world"))
	var at: Vector3 = d.get("exit_pos", Vector3.ZERO)
	match to:
		"world":
			world_pos = Vector3(at.x, 0, at.z)
		"town":
			town_pos = at if at != Vector3.ZERO else TOWN_START
		"gates":
			leader_pos = at if at != Vector3.ZERO else START_POS
	location = to
	grace_steps = Encounters.GRACE_STEPS
	return to


## A dungeon fight: its enemies go in current_formation (the battle reads
## them for "dungeon:" encounters), then the battle starts.
func start_dungeon_battle(encounter: String, kinds: Array, from_pos: Vector3) -> void:
	prepare_dungeon_battle(encounter, kinds)
	await start_battle(encounter, from_pos)


## start_dungeon_battle without the scene change (tests).
func prepare_dungeon_battle(encounter: String, kinds: Array) -> void:
	current_encounter = encounter
	current_formation = kinds.duplicate()
	encounter_opening = "normal"


## Fire and other dungeon hazards: each member still standing loses `share`
## of their max HP (at least 1), never dropping below 1 HP. Returns the HP
## lost in all.
func burn_party(share: float) -> int:
	var lost := 0
	for id: String in party_order:
		var m: Dictionary = party[id]
		var now := int(m["hp"])
		if now <= 1:
			continue
		var cap := int(stats(id)["max_hp"])
		var dmg := maxi(1, int(ceil(cap * share)))
		var after := maxi(1, now - dmg)
		lost += now - after
		m["hp"] = after
	return lost


func _save_dungeons(d: Dictionary) -> void:
	d["dungeon"] = {"id": dungeon_id, "pos": _v3(dungeon_pos) if dungeon_pos.is_finite() else [], "state": dungeon_state}


## Dungeon state from a save. A save made inside a dungeon that no longer
## exists wakes in town.
func _load_dungeons(d: Dictionary) -> void:
	_reset_dungeons()
	var dd: Variant = d.get("dungeon", {})
	if dd is Dictionary:
		var saved: Dictionary = dd
		dungeon_id = String(saved.get("id", ""))
		var pos: Variant = saved.get("pos", [])
		if pos is Array and (pos as Array).size() == 3:
			dungeon_pos = _to_v3(pos, Vector3.INF)
		var st: Variant = saved.get("state", {})
		if st is Dictionary:
			dungeon_state = st
	if location == "dungeon" and not Dungeons.DUNGEONS.has(dungeon_id):
		location = "town"
