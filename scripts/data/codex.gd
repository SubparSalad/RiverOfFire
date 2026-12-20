extends RefCounted
## The codex (camp menu, Codex page): characters, places, lore and
## scripture from data/codex/, and a bestiary read from data/enemies/.
## Entries open as the run meets them (scripts/data/unlocks.gd).

const Content := preload("res://scripts/data/content.gd")
const Unlocks := preload("res://scripts/data/unlocks.gd")

## Tab order in the menu. "bestiary" is built from the enemy files.
const CATEGORIES := ["characters", "places", "lore", "scripture", "bestiary"]
const CATEGORY_NAMES := {
	"characters": "Characters", "places": "Places", "lore": "Lore", "scripture": "Scripture",
	"bestiary": "Bestiary",
}
## What each enemy family is, for the bestiary (content scope, "Enemy classes").
const FAMILIES := {
	"concord": "Concord: soldiers and machines of the merchant federation. [G]",
	"spirit": "Unclean spirit, wandering \"through dry places, seeking rest\" (Matt 12:43). [S]",
	"marked": "The Marked: people who took the Mark of the Beast (Rev 13:16-17). [S]",
	"beast": "A beast of the pit or the waste. [G]",
}

static var ENTRIES: Dictionary = Content.table("codex")
static var ENEMIES: Dictionary = Content.enemies()


## A category's entries as [[id, entry], ...], in order. Bestiary entries are
## the enemy kinds, opened by beating one.
static func entries(category: String) -> Array:
	var out := []
	if category == "bestiary":
		for kind: String in ENEMIES:
			out.append([kind, bestiary_entry(kind)])
		return out
	for id: String in ENTRIES:
		if ENTRIES[id]["category"] == category:
			out.append([id, ENTRIES[id]])
	return out


static func bestiary_entry(kind: String) -> Dictionary:
	var e: Dictionary = ENEMIES[kind]
	var lines: Array[String] = [String(FAMILIES.get(e.get("family", ""), ""))]
	# The enemy files may carry a lore line (the bestiary's text) in future.
	if String(e.get("lore", "")) != "":
		lines.append(String(e["lore"]))
	if e.get("unique", false):
		lines.append("A named Unique, met once.")
	lines.append("HP %d   ·   Attack %d   ·   Ward %d" % [int(e["hp"]), int(e["atk"]), int(e.get("pips", 1))])
	return {
		"category": "bestiary", "title": String(e["name"]), "body": "\n".join(lines),
		"verse": "", "reference": "", "unlock": "beaten:" + kind, "source": String(e.get("source", "[G]")),
	}


static func is_open(entry: Dictionary, gs: Object) -> bool:
	return Unlocks.met(String(entry["unlock"]), gs)


## [open, total] across every category.
static func progress(gs: Object) -> Array:
	var open := 0
	var total := 0
	for c: String in CATEGORIES:
		for pair: Array in entries(c):
			total += 1
			if is_open(pair[1], gs):
				open += 1
	return [open, total]
