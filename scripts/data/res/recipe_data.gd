extends Resource
## One crafting recipe, saved as a resource file in res://data/recipes/.

@export var id := ""
## The craft it belongs to (Smithing, Weaving, Engineering, ...).
@export var craft := ""
## What it makes (an item, gear, ammo or material id) and how many.
@export var makes := ""
@export var count := 1
## What it uses: material or item id -> count.
@export var needs: Dictionary = {}
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"craft": craft, "makes": [makes, count], "needs": needs.duplicate()}
