extends RefCounted
## Random encounters (content scope, "How random encounters work").
##
## A hidden danger meter fills with every step (1 m walked) outside a safe
## zone, scaled by the terrain's rate. When it passes a random threshold a
## fight starts and the meter resets. No fight for GRACE_STEPS after a
## battle, a scene or leaving town. About 1 fight in 8 is an ambush (the
## enemies act first) and 1 in 8 a first strike (they start stunned).
##
## Kinds are enemy ids from enemy_fighter.gd; "@veteran" and "@leader" set
## the tier. Rare formations (weight ~5%) carry a Leader.

const GRACE_STEPS := 40.0
const THRESHOLD_MIN := 70.0
const THRESHOLD_MAX := 150.0
const AMBUSH_CHANCE := 0.125
const FIRST_STRIKE_CHANCE := 0.125
const FLEE_COST := 0.05

## Terrain rate multipliers.
const RATES := {"road": 0.5, "open": 1.0, "forest": 1.25, "riverbed": 1.25, "dungeon": 1.5}

const AREAS := {
	# The valley of the Dry River, around Bethabara. Area level 10.
	"valley": {"name": "Valley of the Dry River", "level": 10, "formations": [
		{"w": 30, "enemies": ["jackal", "jackal"]},
		{"w": 20, "enemies": ["jackal", "jackal", "jackal"]},
		{"w": 18, "enemies": ["drone", "warder"]},
		{"w": 12, "enemies": ["warder", "warder"]},
		{"w": 10, "enemies": ["spirit", "jackal"]},
		{"w": 5, "enemies": ["drone", "drone", "warder"]},
		{"w": 5, "enemies": ["warder@leader", "drone", "warder"], "rare": true},
	]},
	# Near the crater the dark has broken through. Area level 13.
	"crater_rim": {"name": "The Crater's Edge", "level": 13, "formations": [
		{"w": 30, "enemies": ["locust", "locust", "locust"]},
		{"w": 25, "enemies": ["spirit", "locust"]},
		{"w": 20, "enemies": ["drone", "warder"]},
		{"w": 15, "enemies": ["inquisitor", "warder"]},
		{"w": 5, "enemies": ["locust@veteran", "locust", "locust", "locust"]},
		{"w": 5, "enemies": ["inquisitor@leader", "spirit", "locust"], "rare": true},
	]},
	# I. The Gates of Hades. Area level 14.
	"gates": {"name": "The Gates of Hades", "level": 14, "formations": [
		{"w": 25, "enemies": ["drone", "drone"]},
		{"w": 25, "enemies": ["spirit", "spirit", "spirit"]},
		{"w": 20, "enemies": ["drone", "spirit", "drone"]},
		{"w": 12, "enemies": ["inquisitor", "spirit"]},
		{"w": 8, "enemies": ["warder@veteran", "drone"]},
		{"w": 5, "enemies": ["locust", "locust", "spirit@veteran"]},
		{"w": 5, "enemies": ["warder@leader", "inquisitor", "drone"], "rare": true},
	]},
}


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
