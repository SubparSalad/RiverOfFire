extends RefCounted
## The endings (story bible, "Branching and endings"): the ten named lead
## endings (data/endings/, Layer 1 and the Serpent's Promise) and the three
## rescue tiers (data/ending_tiers/, Layer 2), with the rules that name the
## ending a run would reach. Everything here is static and pure: it reads a
## state Dictionary, never GameState, so tests can try any run.
## GameState.ending_state() builds that state from the current game:
##   lead      "rhys" or "ilka"
##   harvest   -100 to +100
##   rescued   the Swallowed brought out, 0 to 412
##   flags     story flags (the ones the endings read are in FLAGS)
##   marked    ids of the companions who took the Mark
##   party, names, resolve, affection   for the companion cards (Layer 3)

const Content := preload("res://scripts/data/content.gd")

## id -> EndingData.to_dict(), in the matrix's order.
static var ENDINGS: Dictionary = Content.endings()
## id -> EndingTierData.to_dict(), lowest tier first.
static var TIERS: Dictionary = Content.ending_tiers()

const RESCUE_TOTAL := 412

## Every story flag an ending reads, with the words the debug room shows.
## Nothing in the slice sets them yet; the debug room can [G].
const FLAGS := {
	"hidden_sets": "All four hidden sets found",
	"secret_fellowship": "Every secret Fellowship scene seen",
	"lead_marked": "The lead took the Mark at the Act IV offer",
	"babylon_path": "The Babylon path (took Ilsabet's Act II offer)",
	"captive_freed": "Freed the captive on the Shore",
	"eighth_realm": "Walked into the Eighth Realm",
	"throne_taken": "Sat on the throne in the Eighth Realm",
}

## Layer 4: each lead's last frame after the holy city comes down. Ilka's is
## the story bible's (1 Thess 4:13-17 [S], the hand [G]); Rhys's is the
## script's own (chapter 30, writer's notes) [G].
const LEAD_FRAMES := {
	"ilka": "Ilka's route: the last frame is her mother's hand, held out from the far side of the chasm, now with no chasm between them, close enough to take (1 Thess 4:16).",
	"rhys": "Rhys's route: the last frame is a wall panel in a ruined apartment, in a city that is gone. Starball. Two scores side by side, a small crown beside each.",
}

## Layer 3: the planned paired epilogues (story bible, "Layer 3: companion
## fates"), keyed by the pair's ids sorted, as GameState.affection is [G].
const PAIRS := {
	"ilka|rhys": "a wedding in rebuilt Harrowmere, Amos officiating",
	"rhys|veyla": "they travel the Cradle, telling the oracle-house towns what happened to her",
	"ilka|sable": "his empty vaults become Harrowmere's granary",
	"doran|juno": "the two former enforcers train the town's watch and argue about everything",
	"calder|tamsin": "he sings, she hunts",
	"amos|pell": "a grandfather she picked herself",
	"hesper|ys": "rebuilding Concord machines to serve rather than rule",
}


## The ending ids in pick order (lowest priority first).
static func by_priority() -> Array[String]:
	var ids: Array[String] = []
	for id: String in ENDINGS:
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return int(ENDINGS[a]["priority"]) < int(ENDINGS[b]["priority"]))
	return ids


## True when every condition of ending `id` holds for `state`.
static func matches(id: String, state: Dictionary) -> bool:
	var e: Dictionary = ENDINGS.get(id, {})
	if e.is_empty():
		return false
	var lead: String = String(state.get("lead", ""))
	if String(e["lead"]) != "" and String(e["lead"]) != lead:
		return false
	var harvest: int = int(state.get("harvest", 0))
	if harvest < int(e["harvest_min"]) or harvest > int(e["harvest_max"]):
		return false
	var rescued: int = int(state.get("rescued", 0))
	if rescued < int(e["rescued_min"]) or rescued > int(e["rescued_max"]):
		return false
	var marked: Array = state.get("marked", [])
	if bool(e["no_marked"]) and not marked.is_empty():
		return false
	var flags: Dictionary = state.get("flags", {})
	for f: String in (e["requires"] as PackedStringArray):
		if not flags.get(f, false):
			return false
	for f: String in (e["forbids"] as PackedStringArray):
		if flags.get(f, false):
			return false
	return true


## The ending a run in `state` reaches: the first ending, by priority, whose
## conditions all hold (the matrix). The Serpent's Promise comes first, then
## the lead's Mark (The Second Death), then the Babylon path, then the Way
## from the best ending down.
static func pick(state: Dictionary) -> String:
	for id: String in by_priority():
		if matches(id, state):
			return id
	return fallback(state)


## [G] The matrix leaves a few runs without a row; these rules close the gaps:
## - On the Babylon path the path decides, not the Harvest at the end (the
##   -60 opened the path at the Act II offer): freeing the captive is The
##   Eleventh Hour, refusing is One Hour of Kings.
## - On the Way, any Harvest below zero is Through Fire (the matrix gives
##   -1 to -59; a lead who stayed on the Way below that still refused the Mark).
## - On the Way with Harvest 0 or more, all 412 rescued that misses Not One
##   Lost (Harvest under +60, or a companion Marked) is The Gathered; fewer
##   than 200 is A Remnant.
static func fallback(state: Dictionary) -> String:
	var flags: Dictionary = state.get("flags", {})
	if flags.get("babylon_path", false):
		return "the_eleventh_hour" if flags.get("captive_freed", false) else "one_hour_of_kings"
	if int(state.get("harvest", 0)) < 0:
		return "through_fire"
	return "the_gathered" if int(state.get("rescued", 0)) >= 200 else "a_remnant"


## The rescue tier (Layer 2) for a rescue count: the best tier whose range
## holds it. [G] All 412 with a companion Marked misses Not One Lost and is
## The Gathered.
static func rescue_tier(rescued: int, any_marked: bool = false) -> String:
	var ids: Array = TIERS.keys()
	ids.reverse()
	for id: String in ids:
		var t: Dictionary = TIERS[id]
		if rescued >= int(t["rescued_min"]) and rescued <= int(t["rescued_max"]) and not (bool(t["no_marked"]) and any_marked):
			return id
	return "the_gathered" if rescued >= 200 else "a_remnant"


static func _pair(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


## Layer 3, one member's card for `state` [G]: a companion who took the Mark
## gets a silent card; a party at Resolve 0 falls at its Mark scenes (the
## bible: Resolve 0 at the Mark scene takes the Mark; the slice keeps one
## Resolve for the whole party); everyone else stood firm, with a paired
## epilogue when their highest affection in the party is above 70, or a solo
## one. The lead's own fate is the ending, so the lead is never Marked here.
static func companion_card(id: String, state: Dictionary) -> String:
	var lead: String = String(state.get("lead", ""))
	var marked: Array = state.get("marked", [])
	var resolve: int = int(state.get("resolve", 0))
	if id != lead and marked.has(id):
		return "Took the Mark. A silent card: the name alone, somewhere grey."
	if id != lead and resolve <= 0:
		return "Resolve 0: takes the Mark at their scene. A silent card."
	var head: String = ("The lead (Resolve %d)." if id == lead else "Stood firm (Resolve %d).") % resolve
	var party: Array = state.get("party", [])
	var affection: Dictionary = state.get("affection", {})
	var names: Dictionary = state.get("names", {})
	var best := ""
	var best_v := -1
	for other: String in party:
		if other == id or (other != lead and marked.has(other)):
			continue
		var v: int = int(affection.get(_pair(id, other), 0))
		if v > best_v:
			best = other
			best_v = v
	if best != "" and best_v > 70:
		var what: String = String(PAIRS.get(_pair(id, best), "an epilogue of their own"))
		return "%s A paired epilogue with %s (affection %d): %s." % [head, String(names.get(best, best)), best_v, what]
	return "%s A solo epilogue." % head
