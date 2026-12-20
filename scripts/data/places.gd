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
