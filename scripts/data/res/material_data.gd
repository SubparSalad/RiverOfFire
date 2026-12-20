extends Resource
## One crafting material, saved as a resource file in res://data/materials/.

@export var id := ""
@export var name := ""
@export_multiline var desc := ""
## Denarii at a stall that stocks it (data/shops/); 0 means it is never sold.
@export var price := 0
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var d := {"name": name, "desc": desc}
	if price > 0:
		d["price"] = price
	return d
