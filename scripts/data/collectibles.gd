extends RefCounted
## The hidden sets' finds (data/collectibles/), id -> CollectibleData.to_dict(),
## in order, and Widow Hanna's rewards for Lost Coins (data/coin_rewards/).
## GameState keeps which finds the party has swept and found; each scene's
## HiddenFinds (scripts/field/hidden_finds.gd) lays out the ones in it.
##
## Lost Coins [S] Luke 15:8-10 and Empty Jars [S] 2 Kgs 4:1-7 (story bible,
## "The four hidden sets"); where they lie is the game's [G].

const Content := preload("res://scripts/data/content.gd")
const Places := preload("res://scripts/data/places.gd")

static var ALL: Dictionary = Content.collectibles()
static var REWARDS: Dictionary = Content.coin_rewards()

const KINDS := ["coin", "jar"]
const HIDING := ["", "rubble", "ash"]
## How many of each the whole game hides (story bible).
const SET_SIZE := {"coin": 50, "jar": 24}
## What the toasts and the Book of Deeds call one of each.
const NAMES := {"coin": "Lost Coin", "jar": "Empty Jar"}
## The content scope's "Where the hidden sets sit" table: row -> [Lost Coins,
## Empty Jars]. A find's `scope` names its row. Four of the Dry River basin's
## six jars are in Harrowmere (recoverable in Sheol); the seven realms hold
## one or two coins each.
const PLAN := {
	"prelude": [1, 0], "dry_river": [5, 6], "lake": [4, 2], "tombs": [3, 1], "hill_country": [5, 3],
	"wheat_plains": [4, 3], "salt_sea": [3, 2], "coast": [4, 2], "ash_wastes": [3, 1],
	"burning_valley": [3, 1], "aurelion": [5, 2], "realms": [10, 1],
}
## Harrowmere's share of the Dry River basin's jars (content scope).
const HARROWMERE_JARS := 4


## Every find in a scene ("world", "town", "gates"), id -> find; for a town
## or a dungeon, only those in the given place.
static func in_scene(location: String, place: String = "") -> Dictionary:
	var out := {}
	for id: String in ALL:
		var c: Dictionary = ALL[id]
		if c["location"] == location and (place == "" or c["place"] == place):
			out[id] = c
	return out


## Every world map find in a region, id -> find.
static func in_region(region: String) -> Dictionary:
	var out := {}
	for id: String in ALL:
		if ALL[id]["location"] == "world" and ALL[id]["region"] == region:
			out[id] = ALL[id]
	return out


## How many finds of a kind the files place, in one content scope row or
## (with "") in all.
static func placed(kind: String, scope: String = "") -> int:
	var n := 0
	for id: String in ALL:
		if ALL[id]["kind"] == kind and (scope == "" or ALL[id]["scope"] == scope):
			n += 1
	return n


## A scene's place id from its place dictionary (Places.PLACES leaves the id
## out of each entry): the place with the same name and location, or "".
static func place_id(place: Dictionary) -> String:
	for id: String in Places.PLACES:
		var p: Dictionary = Places.PLACES[id]
		if p["name"] == place.get("name", "") and p["location"] == place.get("location", ""):
			return id
	return ""
