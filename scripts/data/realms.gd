extends RefCounted
## The realms below the Gates of Hades (data/realms/), id -> RealmData.to_dict(),
## in the order of the descent. scenes/realm.tscn builds the one at
## GameState.location; the Gates (realm one) stay in field.gd.

const Content := preload("res://scripts/data/content.gd")

static var REALMS: Dictionary = Content.realms()


## True when a location names a realm scene.
static func is_realm(location: String) -> bool:
	return REALMS.has(location)


## The first realm below the Gates ("sheol"), or "".
static func first() -> String:
	return String(REALMS.keys()[0]) if not REALMS.is_empty() else ""


## The realm above this one, or "gates" for the first.
static func above(id: String) -> String:
	for other: String in REALMS:
		if String(REALMS[other]["next"]) == id:
			return other
	return "gates"


## Where in the descent a realm is: 1 for the first below the Gates.
static func depth(id: String) -> int:
	return REALMS.keys().find(id) + 1
