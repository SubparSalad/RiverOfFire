extends RefCounted
## Fishing [G] (content scope, "Which skills open each specialty": Net and
## Line, Stillness, Weather Sense): the numbers and the pool behind the
## fishing minigame (scripts/ui/fishing.gd). The fish are data
## (data/fish/), each pointing at the material its catch gives. The party's
## numbers come in as arguments: these functions keep no state.
##
## A cast waits a while, the float nibbles, then a fish bites and the float
## goes under: a press inside the bite window hooks it. The window widens
## with the party's Fishing level, the best Stillness rank, a reed rod and
## bait; the level (and bait) lets the shier fish bite, and Stillness makes
## them bite more often.
##
## "Simon Peter went up, and drew the net to land full of great fishes, an
## hundred and fifty and three" (John 21:11) [S]: GameState counts every fish
## landed, the first step toward that catch.

const Content := preload("res://scripts/data/content.gd")

## id -> {material, waters, weight, level}, from res://data/fish/.
static var FISH: Dictionary = Content.fish()

## The bite window in seconds: a base for anyone with a line, more per
## Fishing level and Stillness rank, for a reed rod and for bait, up to a cap.
const BASE_WINDOW := 0.5
const PER_LEVEL := 0.08
const PER_STILLNESS := 0.03
const ROD_BONUS := 0.12
const BAIT_BONUS := 0.1
const MAX_WINDOW := 1.2
## Seconds from the cast to the bite, picked between these.
const WAIT_MIN := 1.6
const WAIT_MAX := 3.6
## Each Stillness rank makes the shier fish (level 1 and up) this much likelier.
const SHY_PER_STILLNESS := 0.1
## The catch of John 21:11 [S].
const TARGET := 153
## Tools kept in the pack (data/materials/, made by Fishing recipes): the reed
## rod widens the window, the cast net brings up a second fish with each catch.
const ROD := "reed_rod"
const NET := "cast_net"
const BAIT := "bait"


static func window(level: int, stillness: int, rod: bool, bait: bool) -> float:
	var w := BASE_WINDOW + PER_LEVEL * maxi(level, 0) + PER_STILLNESS * maxi(stillness, 0)
	if rod:
		w += ROD_BONUS
	if bait:
		w += BAIT_BONUS
	return minf(w, MAX_WINDOW)


## The fish that can bite in a water at a Fishing level (bait already added):
## [[fish id, weight], ...], in pool order. Stillness raises the shy fish's weight.
static func pool(water: String, level: int, stillness: int = 0) -> Array:
	var out: Array = []
	for fid: String in FISH:
		var f: Dictionary = FISH[fid]
		if not (f["waters"] as Array).has(water) or int(f["level"]) > level:
			continue
		var w := float(f["weight"])
		if int(f["level"]) > 0:
			w *= 1.0 + SHY_PER_STILLNESS * maxi(stillness, 0)
		out.append([fid, w])
	return out


## One fish from the pool, by weight, or "" if nothing bites in that water.
static func pick(water: String, level: int, stillness: int, rng: RandomNumberGenerator) -> String:
	var list := pool(water, level, stillness)
	var total := 0.0
	for e: Array in list:
		total += float(e[1])
	if total <= 0.0:
		return ""
	var roll := rng.randf() * total
	for e: Array in list:
		roll -= float(e[1])
		if roll <= 0.0:
			return String(e[0])
	return String(list[-1][0])


## A press at time t (seconds since the cast) against a bite at bite_at that
## stays hooked for window seconds: "early" (the fish takes fright), "catch"
## or "late" (it slipped the hook).
static func judge(t: float, bite_at: float, window_s: float) -> String:
	if t < bite_at:
		return "early"
	if t <= bite_at + window_s:
		return "catch"
	return "late"


## The material a fish gives, or "".
static func material_of(fid: String) -> String:
	return String(FISH.get(fid, {}).get("material", ""))
