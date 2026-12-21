extends RefCounted
## Skits: optional party conversations, offered by a prompt in the field and
## played as talking busts (scripts/ui/skit_player.gd). Data lives in
## res://data/skits/ (SkitData); this script decides which one is on offer.

const Content := preload("res://scripts/data/content.gd")

## id -> {title, place, members, requires, forbids, lines, order, source}.
static var SKITS: Dictionary = Content.table("skits")
## Cutaways ("Meanwhile..."), the same shape plus location and backdrop,
## from res://data/cutaways/. Their ids must not clash with a skit's.
static var CUTAWAYS: Dictionary = Content.table("cutaways")

## Emote balloons a line may carry, as in the script's format key.
## Drawn in EB Garamond, which has no hearts or notes: the diamond stands in.
const EMOTES := {"!": "!", "?": "?", "...": "...", "sweat": "~", "heart": "◆", "note": "~ ◇", "anger": "!!"}


## The flag set once a skit has played.
static func seen_flag(id: String) -> String:
	return ("cutaway_" if CUTAWAYS.has(id) else "skit_") + id


## A skit's or a cutaway's entry ({} when neither).
static func entry(id: String) -> Dictionary:
	return CUTAWAYS.get(id, SKITS.get(id, {}))


static func is_cutaway(id: String) -> bool:
	return CUTAWAYS.has(id)


## True when a story condition holds. Most are plain GameState.flags; a few
## name state that lives elsewhere: "boss_defeated", "door_open",
## "quest_done:<id>", "quest:<id>:<stage>" (at least that stage), and
## "recruited:<id>" (in the party).
static func condition(gs: Node, name: String) -> bool:
	if name == "boss_defeated":
		return bool(gs.get("boss_defeated"))
	if name == "door_open":
		return bool(gs.get("door_open"))
	if name.begins_with("quest_done:"):
		return bool(gs.call("quest_done", name.substr(11)))
	if name.begins_with("quest:"):
		var parts := name.split(":")
		return parts.size() == 3 and int(gs.call("quest_stage", parts[1])) >= int(parts[2])
	if name.begins_with("recruited:"):
		return (gs.get("party") as Dictionary).has(name.substr(10))
	return bool((gs.get("flags") as Dictionary).get(name, false))


## Whether one skit can be offered now at a place.
static func can_play(gs: Node, id: String, where: String) -> bool:
	var sk: Dictionary = entry(id)
	if sk.is_empty():
		return false
	var flags: Dictionary = gs.get("flags")
	if flags.get(seen_flag(id), false):
		return false
	var place := String(sk["place"])
	if place != "" and place != where:
		return false
	var order: Array = gs.get("party_order")
	for m: String in sk["members"]:
		if not order.has(m):
			return false
	for f: String in sk["requires"]:
		if not condition(gs, f):
			return false
	for f: String in sk["forbids"]:
		if condition(gs, f):
			return false
	return true


## The scene on offer at a place now ("" when none): a cutaway before a
## skit, each the lowest order first.
static func available(gs: Node, where: String) -> String:
	for id: String in CUTAWAYS:
		if can_play(gs, id, where):
			return id
	for id: String in SKITS:
		if can_play(gs, id, where):
			return id
	return ""


## Every skit that could be offered at a place now, in order.
static func all_available(gs: Node, where: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in CUTAWAYS.keys() + SKITS.keys():
		if can_play(gs, id, where):
			out.append(id)
	return out
