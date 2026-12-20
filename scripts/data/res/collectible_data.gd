extends Resource
## One find of the hidden sets (story bible, "The four hidden sets"; content
## scope, "Where the hidden sets sit"), saved as a resource file in
## res://data/collectibles/. Content.collectibles() builds
## Collectibles.ALL from them, and each scene's HiddenFinds
## (scripts/field/hidden_finds.gd) lays out the ones that stand in it.
##
## Lost Coins [S] Luke 15:8-10: the woman who lights a candle and sweeps the
## house for one lost piece of silver. A coin glints only when the party's
## lamp is lit and the leader walks slowly or stands still; one hidden under
## rubble or ash needs the sweep field action first. Empty Jars [S] 2 Kgs
## 4:1-7: "borrow thee vessels abroad ... even empty vessels; borrow not a
## few", plain jars to search in houses, cellars and ruins. Where each one
## lies, and the hint, are the game's [G].

## Find id ("coin_valley_road"). Must match the file name.
@export var id := ""
## "coin" (a Lost Coin) or "jar" (an Empty Jar).
@export var kind := "coin"
## The scene it lies in, as GameState.go_to names it: "world", "town" or
## "gates".
@export var location := "world"
## World map finds: the region it lies in (data/regions/); it shows only
## while that region is open in the act.
@export var region := ""
## Town and dungeon finds: the place it lies in (data/places/).
@export var place := ""
## Where it lies, in that scene's coordinates. On the world map the finder
## puts it on the ground (y is ignored there).
@export var position := Vector3.ZERO
## A coin hidden "under rubble" or "under ash" stays buried, with no glint,
## until the party sweeps beside it. "" lies in the open. Jars never hide.
@export var hidden_under := ""
## The row of the content scope's "Where the hidden sets sit" table it counts
## toward: a region id ("dry_river", "lake", "tombs" and the regions to come),
## "realms" for the seven realms below, or "prelude".
@export var scope := ""
## A short clue in the game's voice, for the Lost and Found class at Naioth
## and Pell's nagging (content scope); not shown on the map.
@export var hint := ""
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order", "source"]:
			out[p["name"]] = get(p["name"])
	return out
