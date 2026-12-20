extends Resource
## One region of the Cradle's world map (story bible, "Regions and towns of
## the Cradle"), saved as a resource file in res://data/regions/.
## Content.regions() builds WorldTerrain.REGIONS from them. The world map is
## a grid of square tiles, WorldTerrain.TILE metres a side: a region owns one
## tile, a mountain wall runs along its edges, and passes open through the
## wall to the regions beside it. The streamer (scripts/world/world_streamer.gd)
## builds a region only while the party is near it.

## Region id used by saves and the streamer ("dry_river"). Must match the file name.
@export var id := ""
## The name on the area banner and the map HUD.
@export var name := ""
## The region's tile on the world grid; its centre is tile x TILE metres
## (x east, y south: the Lake is north of the Dry River at (0, -1)).
@export var tile := Vector2i.ZERO
## Encounter area for random fights here (data/areas/).
@export var area := ""
## The act the region opens in (content scope, "World content by act"). A
## closed region is not built, and no pass leads to it.
@export var opens_act := 1
## Passes through the wall: [{"side": "north", "east", "south" or "west",
## "at": metres along the edge from the tile's centre (x for north and south,
## z for east and west), "width": walkable half width}]. The region on the
## other side lists the same pass on its facing side.
@export var passes: Array = []
## The region's look in each act, by act number (0 Opening to 4 Act IV): a
## dressing id from data/dressings/ ("one set, three looks", style guide).
@export var dressings := PackedStringArray()
## How much of the ground is green under any dressing, 0 to 1. A wilderness
## of rock and tombs carries less than a river valley.
@export var greenery := 1.0
## Which builder in scripts/world/regions/ makes it ("dry_river", "lake", "tombs",
## "hill_country", "ash_wastes", "coast").
@export var builder := ""
## Seed for the region's scatter (rocks, trees, grass), so it is the same each visit.
@export var rng_seed := 1
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"name": name, "tile": tile, "area": area, "opens_act": opens_act, "passes": passes.duplicate(true),
		"dressings": Array(dressings), "greenery": greenery, "builder": builder, "rng_seed": rng_seed}
