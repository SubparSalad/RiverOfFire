extends Resource
## A town or a dungeon (content scope, Phase 1: towns and dungeons as data),
## saved as a resource file in res://data/places/. Content.places() builds
## Places.PLACES from them. The file says where the place stands on the
## world map and what walking into it does, and what the place offers once
## inside: its townsfolk, shop, inn and Fellowship scenes, or a dungeon's
## encounter area. A town's layout is its own file (data/town_layouts/,
## named in `layout`); a dungeon's is still built by its scene script
## (field.gd).

## Place id ("bethabara"). Must match the file name.
@export var id := ""
## The name on the area banner, the camp menu and the save slot.
@export var name := ""
## "town" or "dungeon".
@export var kind := "town"
## The world map region it stands in (data/regions/), and where.
@export var region := ""
@export var map_pos := Vector3.ZERO
## The label over its model on the world map, when it differs from the name
## (the Gates are entered through Harrowmere Crater).
@export var map_label := ""
## How close the party must be on the map to enter, and the button prompt.
@export var enter_radius := 10.0
@export var prompt := ""
@export var marker_color := Color(0.55, 0.8, 0.95)
## The scene it opens (GameState.go_to: "town" or "gates") and where the
## party appears inside.
@export var location := ""
@export var arrive := Vector3.ZERO
## When it can be entered (Places.is_open): the first and last story act
## (GameState.act), a story flag that opens it before its first act, and one
## that closes it for good. Harrowmere stands in the Opening and Act I until
## it is swallowed (`harrowmere_swallowed`); the crater over the Gates opens
## then, or from Act II on.
@export var acts := Vector2i(0, 4)
@export var opened_by := ""
@export var closed_by := ""
## A quest stage set on entering (quest id, stage), if any.
@export var quest := ""
@export var quest_stage := 0
## Inside: random encounter area (data/areas/; "" is safe), field chatter
## place (data/chatter/), townsfolk folder (data/npcs/<folder>/), shop
## (data/shops/), inn price in denarii, and the place its Fellowship scenes
## play (data/fellowship/).
@export var area := ""
@export var chatter := ""
@export var npcs := ""
@export var shop := ""
@export var inn_cost := 0
@export var fellowship := ""
## A town's layout (data/town_layouts/): its buildings, props, walls and
## gates, lamps, trees, exits and waystone. "" for a dungeon.
@export var layout := ""
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order", "source"]:
			out[p["name"]] = get(p["name"])
	if out["map_label"] == "":
		out["map_label"] = name
	return out
