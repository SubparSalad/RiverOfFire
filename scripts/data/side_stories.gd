extends RefCounted
## Side stories (content scope, "Side quests"): optional quests played out
## from their data/quests/ file alone, with no code of their own. A quest is
## a side story when it has scenes. Each scene asks the GameState passed in
## (the autoload), so the functions here stay static and testable.
##
## The flow: open_due() starts the stories whose "opens" rule holds; spots()
## lists the points the current stages send the party to in one location
## ("pos:<location>:x,z" targets whose "requires" holds); a scene shows an
## interact prompt there, and play() runs the stage's dialogue, moves the
## quest on and pays the reward after the last stage.

const Quests := preload("res://scripts/data/quests.gd")

## How close (metres, on the ground plane) the leader must stand to a point.
const REACH := 2.6


static func is_story(id: String) -> bool:
	return Quests.QUESTS.has(id) and not (Quests.QUESTS[id].get("scenes", []) as Array).is_empty()


static func ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in Quests.QUESTS:
		if is_story(id):
			out.append(id)
	return out


static func in_act(gs: Node, id: String) -> bool:
	var q: Dictionary = Quests.QUESTS[id]
	return int(gs.act) >= int(q.get("act_min", 0)) and int(gs.act) <= int(q.get("act_max", 4))


## True when a "requires" or "opens" condition holds.
static func met(gs: Node, cond: String, location: String = "") -> bool:
	if cond == "":
		return true
	if cond.begins_with("!"):
		return not met(gs, cond.substr(1), location)
	var p := cond.split(":")
	match p[0]:
		"flag":
			return bool(gs.flags.get(p[1], false))
		"party":
			return gs.party.has(p[1])
		"item":
			return gs.item_count(p[1]) > 0
		"enter":
			return p[1] == location
		"stage":
			return p.size() == 3 and (gs.quest_done(p[1]) or gs.quest_stage(p[1]) >= int(p[2]))
	return false


## Starts every side story whose "opens" rule holds now, in this act.
static func open_due(gs: Node, location: String) -> void:
	for id in ids():
		var o: String = Quests.QUESTS[id].get("opens", "")
		if o != "" and not gs.quests.has(id) and in_act(gs, id) and met(gs, o, location):
			gs.quest_start(id)


## "pos:<location>:x,z" -> Vector3, or null when it names another location.
static func point(target: String, location: String) -> Variant:
	var p := target.split(":")
	if p.size() != 3 or p[0] != "pos" or p[1] != location:
		return null
	var xz := p[2].split(",")
	if xz.size() != 2:
		return null
	return Vector3(float(xz[0]), 0.0, float(xz[1]))


## The points the active side stories send the party to in this location:
## quest id -> {"pos": Vector3, "prompt": String, "title": String}.
static func spots(gs: Node, location: String) -> Dictionary:
	var out := {}
	for id in ids():
		if not gs.quest_active(id) or not in_act(gs, id):
			continue
		var q: Dictionary = Quests.QUESTS[id]
		var i: int = gs.quest_stage(id)
		var scenes: Array = q["scenes"]
		if i < 0 or i >= scenes.size() or (scenes[i] as Array).is_empty():
			continue
		var targets: Array = q.get("targets", [])
		var at: Variant = point(String(targets[i]) if i < targets.size() else "", location)
		if at == null:
			continue
		var reqs: Array = q.get("requires", [])
		if i < reqs.size() and not met(gs, String(reqs[i]), location):
			continue
		var prompts: Array = q.get("prompts", [])
		var prompt: String = String(prompts[i]) if i < prompts.size() else ""
		out[id] = {"pos": at, "prompt": prompt if prompt != "" else "Look closer", "title": q["title"]}
	return out


## The side story whose point is within reach of pos, or "".
static func near(gs: Node, location: String, pos: Vector3) -> String:
	var s := spots(gs, location)
	for id: String in s:
		var p: Vector3 = s[id]["pos"]
		if Vector2(p.x - pos.x, p.z - pos.z).length() < REACH:
			return id
	return ""


## Plays the current stage's scene, then moves the quest on (and pays the
## reward when it was the last stage).
static func play(gs: Node, id: String) -> void:
	var q: Dictionary = Quests.QUESTS[id]
	var i: int = gs.quest_stage(id)
	var scenes: Array = q["scenes"]
	if i >= 0 and i < scenes.size():
		await run_scene(gs, scenes[i])
	advance(gs, id)


## Plays a scene: [speaker, line] pairs, and choices. A choice is the entry
## ["CHOICE", question, options], each option {"text", "lines" (a scene played
## after it is picked, which may hold a choice of its own), "reward" (paid as it is picked), "cost" (denarii it
## needs and spends; an option the party cannot afford is not offered)}.
## Returns the index of the last option picked in the full list, or -1.
static func run_scene(gs: Node, scene: Array) -> int:
	var picked := -1
	var buffer: Array = []
	for entry: Array in scene:
		if entry.size() >= 3 and String(entry[0]) == "CHOICE":
			if not buffer.is_empty():
				await gs.say(lines(gs, buffer))
				buffer = []
			picked = await choose(gs, String(entry[1]), entry[2])
		else:
			buffer.append(entry)
	if not buffer.is_empty():
		await gs.say(lines(gs, buffer))
	return picked


## Offers a choice's affordable options, then plays and pays the one picked.
## Returns its index in the full option list.
static func choose(gs: Node, question: String, options: Array) -> int:
	var shown: Array[int] = []
	var texts: Array = []
	for k in options.size():
		var o: Dictionary = options[k]
		if int(gs.denarii) >= int(o.get("cost", 0)):
			shown.append(k)
			texts.append(String(o.get("text", "")))
	if shown.is_empty():
		return -1
	var at: int = await gs.choose(question, texts)
	var pick: int = shown[clampi(at, 0, shown.size() - 1)]
	var chosen: Dictionary = options[pick]
	gs.denarii -= int(chosen.get("cost", 0))
	pay(gs, chosen.get("reward", {}))
	var after: Array = chosen.get("lines", [])
	if not after.is_empty():
		await run_scene(gs, after)
	return pick


## A scene's lines with "LEAD" (the script's word for the walking leader)
## turned into the leader's name.
static func lines(gs: Node, scene: Array) -> Array:
	var out: Array = []
	for l: Array in scene:
		if l.size() < 2:
			continue
		var who := String(l[0])
		if who == "LEAD":
			who = String(gs.party.get(gs.leader_id, {}).get("name", "Rhys"))
		out.append([who, String(l[1])])
	return out


## Moves a side story past its current stage without its scene (tests,
## and the scene above once its lines are done).
static func advance(gs: Node, id: String) -> void:
	var q: Dictionary = Quests.QUESTS[id]
	var next: int = gs.quest_stage(id) + 1
	if next >= (q["stages"] as Array).size():
		gs.quest_complete(id)
		pay(gs, q.get("reward", {}))
	else:
		gs.quest_set(id, next)


static func pay(gs: Node, reward: Dictionary) -> void:
	gs.denarii += int(reward.get("denarii", 0))
	if reward.has("harvest"):
		gs.change_harvest(int(reward["harvest"]))
	if reward.has("resolve"):
		gs.change_resolve(int(reward["resolve"]))
	for f: String in reward.get("flags", []):
		gs.flags[f] = true
	var items: Dictionary = reward.get("items", {})
	for k: String in items:
		gs.add_item(k, int(items[k]))
