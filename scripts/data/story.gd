extends RefCounted
## Story scenes as data (data/story/, made from script/ by
## tools/script_to_story.py) and the player that runs them through the
## dialogue box: GameState.say for lines, GameState.story_cards for cards and
## GameState.choose for choices. Staging (camera, walking, emotes over heads)
## belongs to the cutscene system; a step this file does not own is handed to
## it when it is there (Cutscene, scripts/cutscene/cutscene.gd).
##
## Steps (each may carry "when", a condition, below):
##   {"say": [[speaker, text], ...]}   speaker "" is narration; "LEAD" and
##                                     "CO-LEAD" become the two leads' names
##   {"cards": [text, ...]}            full-screen cards; "~" marks scripture
##   {"choice": q, "options": [...], "effects": [{...}], "store": flag,
##    "option_when": [cond, ...]}      the pick (its index among the options
##                                     shown) goes in flags[store]; effects
##                                     change harvest, resolve, affection and
##                                     flags ("set")
##   {"battle": text}                  a fight the chapter's own code starts;
##                                     play() stops there and returns it
##   {"set": {flag: value}}            story flags
##   {"stage": [[command, args...]]}   cutscene steps, for the cutscene system
##
## Conditions are Godot Expressions over: lead, colead ("rhys" / "ilka"),
## resolve, harvest, rescued, act, and the calls flag(name), in_party(id),
## alive(id) and affection(a, b) (see Ctx). The tool turns each script
## condition into one; the smoke test runs every one of them.

const Content := preload("res://scripts/data/content.gd")

## id -> StoryData.to_dict().
static var SCENES: Dictionary = Content.table("story")

const VARS: PackedStringArray = ["lead", "colead", "resolve", "harvest", "rescued", "act"]


## The names a condition can call. Reads a GameState.ending_state()-shaped
## Dictionary, so tests can try any run.
class Ctx:
	extends RefCounted
	var state: Dictionary

	func _init(s: Dictionary) -> void:
		state = s

	func flag(name: String) -> Variant:
		return state.get("flags", {}).get(name, false)

	func in_party(id: String) -> bool:
		return (state.get("party", []) as Array).has(id)

	## Alive unless the story killed them (flag dead_<id>, the Babylon path).
	func alive(id: String) -> bool:
		return not state.get("flags", {}).get("dead_" + id, false)

	func affection(a: String, b: String) -> int:
		var key := "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]
		return int(state.get("affection", {}).get(key, 0))


static func colead_of(lead: String) -> String:
	return "ilka" if lead == "rhys" else "rhys"


## The values a condition sees, in VARS order.
static func values(state: Dictionary) -> Array:
	var lead := String(state.get("lead", "rhys"))
	return [lead, colead_of(lead), int(state.get("resolve", 0)), int(state.get("harvest", 0)),
		int(state.get("rescued", 0)), int(state.get("act", 4))]


## Parses a condition; returns null and warns when it does not parse.
static func parse(cond: String) -> Expression:
	var e := Expression.new()
	if e.parse(cond, VARS) != OK:
		push_warning("story: bad condition %s: %s" % [cond, e.get_error_text()])
		return null
	return e


## True when `cond` ("" always holds) holds for `state`.
static func holds(cond: String, state: Dictionary) -> bool:
	if cond == "":
		return true
	var e := parse(cond)
	if e == null:
		return false
	var v: Variant = e.execute(values(state), Ctx.new(state))
	if e.has_execute_failed():
		push_warning("story: condition failed %s: %s" % [cond, e.get_error_text()])
		return false
	return bool(v)


## The steps of scene `id` that play for `state`, in order.
static func steps_for(id: String, state: Dictionary) -> Array:
	var out: Array = []
	for st: Dictionary in SCENES.get(id, {}).get("steps", []):
		if holds(String(st.get("when", "")), state):
			out.append(st)
	return out


## A speaker's name as the box shows it: LEAD and CO-LEAD become the leads.
static func speaker(name: String, state: Dictionary) -> String:
	var lead := String(state.get("lead", "rhys"))
	var names: Dictionary = state.get("names", {})
	match name:
		"LEAD":
			return _first(String(names.get(lead, lead.capitalize())))
		"CO-LEAD":
			var co := colead_of(lead)
			return _first(String(names.get(co, co.capitalize())))
	return name


static func _first(full: String) -> String:
	return full.split(" ")[0]


## Text with LEAD and CO-LEAD (whole words) swapped for the leads' names.
static func text(t: String, state: Dictionary) -> String:
	if not t.contains("LEAD"):
		return t
	t = t.replace("CO-LEAD", speaker("CO-LEAD", state))
	var re := RegEx.create_from_string("\\bLEAD\\b")
	return re.sub(t, speaker("LEAD", state), true)


## The run as story conditions see it: GameState.ending_state() plus the act.
static func state_now() -> Dictionary:
	var s: Dictionary = GameState.ending_state()
	s["act"] = GameState.act
	return s


## The options of a choice step that show for `state`, as
## [[option index, text], ...].
static func options_for(st: Dictionary, state: Dictionary) -> Array:
	var out: Array = []
	var opts: Array = st.get("options", [])
	var ow: Array = st.get("option_when", [])
	for i in opts.size():
		if i < ow.size() and not holds(String(ow[i]), state):
			continue
		out.append([i, text(String(opts[i]), state)])
	return out


## Applies one option's effects to the game.
static func apply(effects: Dictionary, state: Dictionary) -> void:
	GameState.harvest = clampi(GameState.harvest + int(effects.get("harvest", 0)), -100, 100)
	GameState.resolve = clampi(GameState.resolve + int(effects.get("resolve", 0)), 0, 100)
	var lead := String(state.get("lead", "rhys"))
	var aff: Dictionary = effects.get("affection", {})
	for who: String in aff:
		var other := colead_of(lead) if who == "colead" else who
		if other != lead and GameState.party.has(other) and GameState.party.has(lead):
			GameState.change_affection(lead, other, int(aff[who]))
	var sets: Dictionary = effects.get("set", {})
	for f: String in sets:
		GameState.flags[f] = sets[f]


## Plays scene `id` in the dialogue box. Returns "" when it plays to the end,
## or the text of the [BATTLE] step it stopped at (the caller starts that
## fight, then may play the rest with `from`). `from` is a step index into
## the scene's full step list.
static func play(id: String, from: int = 0) -> String:
	var all: Array = SCENES.get(id, {}).get("steps", [])
	var i := from
	while i < all.size():
		var st: Dictionary = all[i]
		i += 1
		var state := state_now()
		if not holds(String(st.get("when", "")), state):
			continue
		if st.has("say"):
			var lines: Array = []
			for l: Array in st["say"]:
				lines.append([speaker(String(l[0]), state), text(String(l[1]), state)])
			await GameState.say(lines)
		elif st.has("cards"):
			var cards: Array = []
			for c: String in st["cards"]:
				cards.append(text(c, state))
			await GameState.story_cards(cards)
		elif st.has("choice"):
			var shown := options_for(st, state)
			if shown.is_empty():
				continue
			var labels: Array = shown.map(func(o: Array) -> String: return o[1])
			var pick: int = await GameState.choose(text(String(st["choice"]), state), labels)
			var picked: int = shown[pick][0]
			GameState.flags[String(st.get("store", id + "_choice"))] = picked
			var eff: Array = st.get("effects", [])
			if picked < eff.size():
				apply(eff[picked], state)
		elif st.has("set"):
			apply({"set": st["set"]}, state)
		elif st.has("battle"):
			GameState.flags["story_resume_" + id] = i
			return String(st["battle"])
		elif st.has("stage"):
			await _stage(st["stage"])
	return ""


## Cutscene steps, when the cutscene system is in the build.
static func _stage(steps: Array) -> void:
	const PATH := "res://scripts/cutscene/cutscene.gd"
	if not ResourceLoader.exists(PATH):
		return
	var scene := GameState.get_tree().current_scene
	var cs: Variant = load(PATH)
	if cs != null:
		await cs.play(scene, steps)
