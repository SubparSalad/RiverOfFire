extends Resource
## One crafting recipe, saved as a resource file in res://data/recipes/.

@export var id := ""
## The craft it belongs to: a specialty's name from data/specialties/
## (Smithing, Weaving, Engineering, ...).
@export var craft := ""
## What it makes (an item, gear, ammo or material id) and how many.
@export var makes := ""
@export var count := 1
## What it uses: material or item id -> count.
@export var needs: Dictionary = {}
## The specialty level someone in the party needs to make it.
@export var level := 1
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"craft": craft, "makes": [makes, count], "needs": needs.duplicate(), "level": level}
