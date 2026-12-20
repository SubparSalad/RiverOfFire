extends RefCounted
## Pilgrim's waystones [G] (data/waystones/), id -> WaystoneData.to_dict(),
## in order. Bethabara's stands by the north gate, the Gates' in the camp
## below the crater, and one in each world map region, raised by that
## region's builder. GameState keeps which are attuned and runs the travel.

const Content := preload("res://scripts/data/content.gd")

static var WAYSTONES: Dictionary = Content.waystones()


## Every waystone in a scene ("town", "world", "gates"), id -> waystone.
static func in_location(location: String) -> Dictionary:
	var out := {}
	for id: String in WAYSTONES:
		if WAYSTONES[id]["location"] == location:
			out[id] = WAYSTONES[id]
	return out


## Every world map waystone in a region, id -> waystone.
static func in_region(region: String) -> Dictionary:
	var out := {}
	for id: String in WAYSTONES:
		if WAYSTONES[id]["location"] == "world" and WAYSTONES[id]["region"] == region:
			out[id] = WAYSTONES[id]
	return out


## Where the party appears beside a waystone, in its scene's coordinates
## (Vector3.INF for an unknown id).
static func arrival(id: String) -> Vector3:
	if not WAYSTONES.has(id):
		return Vector3.INF
	var at: Vector3 = WAYSTONES[id]["position"]
	var off: Vector3 = WAYSTONES[id]["arrive"]
	return at + off
