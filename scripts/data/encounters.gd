extends RefCounted
## Random encounters (content scope, "How random encounters work").
##
## A hidden danger meter fills with every step (1 m walked) outside a safe
## zone, scaled by the terrain's rate. When it passes a random threshold a
## fight starts and the meter resets. No fight for GRACE_STEPS after a
## battle, a scene or leaving town. About 1 fight in 8 is an ambush (the
## enemies act first) and 1 in 8 a first strike (they start stunned).
##
## Kinds are enemy ids from data/enemies/; "@veteran" and "@leader" set
## the tier. Rare formations (weight ~5%) carry a Leader.

const Content := preload("res://scripts/data/content.gd")

const GRACE_STEPS := 40.0
const THRESHOLD_MIN := 70.0
const THRESHOLD_MAX := 150.0
const AMBUSH_CHANCE := 0.125
const FIRST_STRIKE_CHANCE := 0.125
const FLEE_COST := 0.05

## Terrain rate multipliers.
const RATES := {"road": 0.5, "open": 1.0, "forest": 1.25, "riverbed": 1.25, "dungeon": 1.5}

## Areas: id -> {name, level, formations}, from res://data/areas/ (AreaData).
## A formation is {"w": weight, "enemies": [kind, ...], "rare": true?}.
static var AREAS: Dictionary = Content.areas()


## Picks a formation for an area, weighted. Returns a copy of its enemy list.
static func pick(area: String, rng: RandomNumberGenerator) -> Array:
	var forms: Array = AREAS[area]["formations"]
	var total := 0
	for f: Dictionary in forms:
		total += int(f["w"])
	var roll := rng.randi_range(1, total)
	for f: Dictionary in forms:
		roll -= int(f["w"])
		if roll <= 0:
			return (f["enemies"] as Array).duplicate()
	return (forms[0]["enemies"] as Array).duplicate()
