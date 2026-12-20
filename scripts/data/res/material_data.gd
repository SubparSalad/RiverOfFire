extends Resource
## One crafting material, saved as a resource file in res://data/materials/.

@export var id := ""
@export var name := ""
@export_multiline var desc := ""
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"name": name, "desc": desc}
