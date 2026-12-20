extends Resource
## One encounter area of the field or world map, saved as a resource file in
## res://data/areas/. Content.areas() builds Encounters.AREAS from them.

## Area key used by maps and saves ("valley"). Must match the file name.
@export var id := ""
@export var name := ""
## Area level: enemies scale toward it.
@export var level := 10
## Weighted formations: [{"w": weight, "enemies": [kind, ...], "rare": true?}].
## A kind is an enemy id from data/enemies/, with "@veteran" or "@leader"
## for the tier. Rare formations (weight about 5%) carry a Leader.
@export var formations: Array = []
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"name": name, "level": level, "formations": formations.duplicate(true)}
