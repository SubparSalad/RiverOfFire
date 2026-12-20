extends Resource
## A pilgrim's waystone [G] (content scope, Phase 1: waystone fast travel),
## saved as a resource file in res://data/waystones/. Content.waystones()
## builds Waystones.WAYSTONES from them. Praying at a waystone attunes it
## (GameState.waystones), and from any attuned waystone the party can travel
## to the other attuned ones that are open in this act. The idea of a stone
## set up as a marker on the road is scripture's (Jacob's pillar at Bethel,
## Gen 28:18-22; "Set thee up waymarks", Jer 31:21) [S]; the pilgrims'
## waystones and travel between them are the game's [G].

## Waystone id ("lake"). Must match the file name. A world map waystone's
## node is named "Waystone_<id>".
@export var id := ""
## The name in the Travel list and over the stone on the world map.
@export var name := ""
## The scene it stands in, as GameState.go_to names it: "town", "world" or
## "gates".
@export var location := "world"
## Where it stands, in that scene's coordinates. On the world map the
## region builder puts it on the ground (y is ignored there).
@export var position := Vector3.ZERO
## World map waystones: the region (data/regions/) whose builder raises it
## and whose opening act decides whether the party can travel there.
@export var region := ""
## Where the party appears on arriving, from the stone.
@export var arrive := Vector3(0, 0, 2.5)
## File order (lower first): the order of the Travel list.
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order", "source"]:
			out[p["name"]] = get(p["name"])
	return out
