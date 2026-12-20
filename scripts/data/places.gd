extends RefCounted
## Towns and dungeons (data/places/), id -> PlaceData.to_dict(), in order.
## The world map enters them, and each scene reads what it offers.

const Content := preload("res://scripts/data/content.gd")

static var PLACES: Dictionary = Content.places()


## The place a scene shows ("town", "gates"), or {}.
static func for_location(location: String) -> Dictionary:
	for id: String in PLACES:
		if PLACES[id]["location"] == location:
			return PLACES[id]
	return {}


## Every place in a world map region, id -> place.
static func in_region(region: String) -> Dictionary:
	var out := {}
	for id: String in PLACES:
		if PLACES[id]["region"] == region:
			out[id] = PLACES[id]
	return out


## Whether a place can be entered in an act with these story flags: within
## its acts, or opened early by its `opened_by` flag, and never once its
## `closed_by` flag is set. False for an unknown place.
static func is_open(id: String, act: int, flags: Dictionary) -> bool:
	if not PLACES.has(id):
		return false
	var p: Dictionary = PLACES[id]
	var closer := String(p.get("closed_by", ""))
	if closer != "" and bool(flags.get(closer, false)):
		return false
	var acts: Vector2i = p.get("acts", Vector2i(0, 4))
	if act >= acts.x and act <= acts.y:
		return true
	var opener := String(p.get("opened_by", ""))
	return opener != "" and bool(flags.get(opener, false))
