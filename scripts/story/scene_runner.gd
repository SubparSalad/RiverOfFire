extends RefCounted
## Plays a scene of the game script (content scope, Phase 2: the script in
## the game). Scenes are data/scenes/ files, made from script/ by
## tools/script_to_scenes.py; this runner walks a scene's steps in order:
##
##   lines        said through GameState.say(), a run of lines at a time (so
##                the Skip prompt covers the run); LEAD and CO-LEAD become the
##                chosen lead's and the other lead's names
##   [CARD]       GameState.story_cards() (a quoted verse shows as a verse card)
##   choices      GameState.choose() with the options for the lead's route;
##                the option's effects apply, then its lines play
##   {conditions} route:, flag:, party: and choice: blocks play when they hold;
##                any other condition skips its block, with one warning
##   effects      affection, Harvest, Resolve, story flags, a member joining,
##                the lead (the Prelude's last choice)
##   [SYSTEM], [ITEM], [CODEX], [PARTY]   narration lines (when `narrate`),
##                a signal, and an item added when its name is a known item
##   [BATTLE]     the `battle` signal; `battle_hook`, when set, is awaited with
##                the fight's name and its formation (the enemy kinds it names,
##                when every one exists). The runner never starts a fight itself.
##   directions   never shown; kept in `trace` (and `last_trace`, for the
##                debug room) with everything else that happened
##
## Keep a reference to the runner while it plays (it is a RefCounted):
##   var runner := SceneRunner.new()
##   await runner.play("04c")

const Content := preload("res://scripts/data/content.gd")
const Gear := preload("res://scripts/data/gear.gd")

## A line was queued: speaker (LEAD resolved) and its emote balloon.
signal emote(speaker: String, balloon: String)
## A [BATTLE]: its name, the whole text, and the formation ([] when the
## fight's enemies are not all in data/enemies/ yet).
signal battle(fight: String, text: String, enemies: Array)
## A [PARTY] line, or a member joining through a choice.
signal party_changed(text: String)
## A [CODEX] entry: its title and text.
signal codex(title: String, text: String)
## An [ITEM] or [CRAFT]: its name, the text, and the item id added ("" when
## the name is not an item the game has yet).
signal item(item_name: String, text: String, id: String)
## PARTY SPLIT (true) and PARTY REGROUP (false).
signal party_split(split: bool)
signal finished(id: String)

## Everything that happened, in order: "line: Ilka: ...", "direction: ...",
## "card: ...", "choice: 2 ...", "effect: ...", "skip: ..." and the rest.
var trace: Array[String] = []
## The lines shown, [speaker, text], in order (narration has speaker "").
var lines: Array = []
## The cards shown, as GameState.story_cards() got them.
var cards: Array[String] = []
## The option numbers picked (the script's numbering), in order.
var choices: Array[int] = []
## The last option picked: what {If option N} reads.
var last_choice := 0
## Show [SYSTEM], [ITEM], [CODEX] and [PARTY] as narration in the box.
var narrate := true
## When valid: awaited for each [BATTLE] as battle_hook.call(name, formation).
var battle_hook := Callable()

## The last finished scene's trace, for the debug room.
static var last_trace: Array[String] = []
static var _warned := {}
static var _kinds := {}

var _pending: Array = []
var _pending_cards: Array[String] = []


## Plays scene `id` ("04c"). False when there is no such scene.
func play(id: String) -> bool:
	var scene := Content.scene(id)
	if scene.is_empty():
		_warn("no scene '%s' in data/scenes/" % id)
		return false
	await play_scene(scene)
	return true


## Plays a scene given as a Dictionary (a scene file's to_dict(), or one
## built by hand, as the smoke test does).
func play_scene(scene: Dictionary) -> void:
	var id := String(scene.get("id", ""))
	_note("scene: %s %s" % [id, String(scene.get("title", ""))])
	var steps: Array = scene.get("steps", [])
	await _run(steps)
	await _flush()
	last_trace.assign(trace)
	finished.emit(id)


## Says a scene's (Post-conversation) lines, as when the player talks again.
func play_post(id: String) -> void:
	var scene := Content.scene(id)
	var post: Array = scene.get("post", [])
	for p: Variant in post:
		var row: Array = p
		_queue([_speaker(String(row[0])), String(row[1])])
	await _flush()


## True when a scene's condition holds for this run. Unknown conditions are
## false (their block is skipped) and warned about once.
func holds(cond: String) -> bool:
	var kind := cond.get_slice(":", 0)
	var arg := cond.substr(kind.length() + 1)
	match kind:
		"route", "lead":
			return arg == GameState.lead
		"flag":
			return bool(GameState.flags.get(arg, false))
		"party":
			return GameState.party.has(arg) or bool(GameState.flags.get("joined_" + arg, false))
		"choice":
			return arg.to_int() == last_choice
	_warn("unknown condition, its block is skipped: %s" % cond.trim_prefix("?"))
	return false


## Applies one effect from a choice ({"harvest": 2}, {"affection": [a, b, n]}...).
func apply(eff: Dictionary) -> void:
	var cond := String(eff.get("if", ""))
	if cond != "" and not holds(cond):
		_note("skip effect: %s" % [eff])
		return
	_note("effect: %s" % [eff])
	if eff.has("affection"):
		var a: Array = eff["affection"]
		GameState.change_affection(_member(String(a[0])), _member(String(a[1])), int(a[2]))
	elif eff.has("harvest"):
		GameState.change_harvest(int(eff["harvest"]))
	elif eff.has("resolve"):
		GameState.change_resolve(int(eff["resolve"]))
	elif eff.has("flag"):
		GameState.flags[String(eff["flag"])] = true
	elif eff.has("join"):
		var id := String(eff["join"])
		GameState.flags["joined_" + id] = true
		if GameState.RECRUITS.has(id) and not GameState.party.has(id):
			GameState.recruit(id)
		party_changed.emit(id)
	elif eff.has("lead"):
		GameState.set_lead(String(eff["lead"]))


## The item, gear or material id an [ITEM] names, or "" when the game has
## none by that name yet.
func item_id(item_name: String) -> String:
	var guess := item_name.to_lower().replace("'", "").replace(" ", "_")
	for t: Variant in [GameState.ITEMS, Gear.GEAR, Gear.MATERIALS]:
		var table: Dictionary = t
		if table.has(guess):
			return guess
		for id: String in table:
			var row: Dictionary = table[id]
			if String(row.get("name", "")) == item_name:
				return id
	return ""


## The enemy kinds a [BATTLE] names ("Warder ×2" -> ["warder", "warder"]),
## or [] unless every one is in data/enemies/.
func formation(text: String) -> Array[String]:
	var out: Array[String] = []
	if _kinds.is_empty():
		_kinds = Content.enemies()
	var rx := RegEx.create_from_string("([A-Za-z][A-Za-z' -]*?)\\s*×\\s*(\\d+)")
	for m: RegExMatch in rx.search_all(text):
		var want := m.get_string(1).strip_edges().to_lower()
		var found := ""
		for id: String in _kinds:
			var row: Dictionary = _kinds[id]
			if id == want or String(row.get("name", "")).to_lower() == want:
				found = id
		if found == "":
			out.clear()
			return out
		for _i in m.get_string(2).to_int():
			out.append(found)
	return out


# --- steps ---------------------------------------------------------------

func _run(steps: Array) -> void:
	for s: Variant in steps:
		if not s is Dictionary:
			continue
		var step: Dictionary = s
		if step.has("line"):
			await _flush_cards()
			var line: Array = step["line"]
			var who := _speaker(String(line[0]))
			_queue([who, String(line[1])])
			var balloon := String(step.get("emote", ""))
			if balloon != "":
				emote.emit(who, balloon)
			var notes: Array = step.get("notes", [])
			for n: Variant in notes:
				_note("direction: (%s) %s" % [who, String(n)])
		elif step.has("direction"):
			_note("direction: " + String(step["direction"]))
		elif step.has("card"):
			await _flush_lines()
			var card := _card_text(String(step["card"]))
			_pending_cards.append(card)
			cards.append(card)
			_note("card: " + String(step["card"]))
		elif step.has("if"):
			var cond := String(step["if"])
			if holds(cond):
				var inner: Array = step.get("steps", [])
				await _run(inner)
			else:
				_note("skip: {%s}" % String(step.get("text", cond)))
		elif step.has("choice"):
			await _flush()
			var choice: Dictionary = step["choice"]
			await _choose(choice)
		elif step.has("battle"):
			await _flush()
			await _battle(step)
		elif step.has("split") or step.has("regroup"):
			_note("party split" if step.has("split") else "party regroup")
			party_split.emit(step.has("split"))
		else:
			await _tag(step)


func _choose(choice: Dictionary) -> void:
	var prompt := String(choice.get("prompt", ""))
	var shown: Array[Dictionary] = []
	var labels: Array[String] = []
	var options: Array = choice.get("options", [])
	for o: Variant in options:
		var opt: Dictionary = o
		var route := String(opt.get("route", ""))
		if route == "" or route == GameState.lead:
			shown.append(opt)
			labels.append(String(opt.get("text", "")))
	if shown.is_empty():
		_note("skip: a choice with no option on this route")
		return
	var pick: int = await GameState.choose(prompt, labels)
	pick = clampi(pick, 0, shown.size() - 1)
	var picked: Dictionary = shown[pick]
	last_choice = int(picked.get("number", pick + 1))
	choices.append(last_choice)
	_note("choice: %d %s" % [last_choice, labels[pick]])
	var effects: Array = picked.get("effects", [])
	for e: Variant in effects:
		apply(e as Dictionary)
	var after: Array = picked.get("steps", [])
	await _run(after)
	await _flush()


func _battle(step: Dictionary) -> void:
	var text := String(step["battle"])
	var fight := String(step.get("name", text))
	var enemies := formation(text)
	_note("battle: %s%s" % [text, ("   (formation: %s)" % ", ".join(PackedStringArray(enemies))) if not enemies.is_empty() else ""])
	battle.emit(fight, text, enemies)
	if battle_hook.is_valid():
		await battle_hook.call(fight, enemies)


## [SYSTEM], [ITEM], [CRAFT], [CODEX], [PARTY] and any tag the script adds.
func _tag(step: Dictionary) -> void:
	for k: String in ["system", "item", "craft", "codex", "party"]:
		if not step.has(k):
			continue
		var text := String(step[k])
		var what := String(step.get("name", ""))
		_note("%s: %s" % [k, text])
		var shown := text
		match k:
			"item", "craft":
				var id := item_id(what)
				if id != "":
					GameState.add_item(id)
				item.emit(what, text, id)
			"codex":
				codex.emit(what, text)
				shown = "Codex  ·  " + text
			"party":
				party_changed.emit(text)
		if narrate:
			await _flush_cards()
			_queue(["", shown])
		return
	_note("unknown step: %s" % [step])


# --- helpers -------------------------------------------------------------

func _queue(line: Array) -> void:
	_pending.append(line)
	lines.append(line)
	_note("line: %s: %s" % [String(line[0]), String(line[1])])


func _flush() -> void:
	await _flush_lines()
	await _flush_cards()


func _flush_lines() -> void:
	if _pending.is_empty():
		return
	var batch: Array = _pending.duplicate()
	_pending.clear()
	await GameState.say(batch)


func _flush_cards() -> void:
	if _pending_cards.is_empty():
		return
	var batch: Array = _pending_cards.duplicate()
	_pending_cards.clear()
	await GameState.story_cards(batch)


func _speaker(s: String) -> String:
	if s == "LEAD":
		return GameState.lead_name()
	if s == "CO-LEAD":
		return GameState.co_lead_name()
	return s


func _member(who: String) -> String:
	match who:
		"lead":
			return GameState.lead
		"co_lead":
			return GameState.co_lead()
		"party":
			return GameState.lead
	return who


## '"Verse." · Revelation 9:1 (KJV)' becomes a verse card ("~" first, the
## reference on its own line), as GameState.story_cards() shows them.
static func _card_text(text: String) -> String:
	var at := text.find("\" · ")
	if text.begins_with("\"") and at > 0:
		return "~" + text.substr(0, at + 1) + "\n" + text.substr(at + 4)
	return text


func _note(what: String) -> void:
	trace.append(what)


func _warn(what: String) -> void:
	if _warned.has(what):
		return
	_warned[what] = true
	push_warning("SceneRunner: " + what)
