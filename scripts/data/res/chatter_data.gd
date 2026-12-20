extends Resource
## The party's field chatter for one place (town, world, gates), saved as a
## resource file in res://data/chatter/. Content.chatter() builds
## Chatter.PARTY from them. Townsfolk mutters live in their own files under
## data/npcs/ (NpcData.mutters).

## Place key: "town", "world" or "gates". Must match the file name.
@export var id := ""
## Exchanges: each is an Array of [member id, line]. An exchange plays only
## when every member in it is in the party. Scripture is KJV, with the
## reference beside the line.
@export var exchanges: Array = []
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_list() -> Array:
	return exchanges.duplicate(true)
