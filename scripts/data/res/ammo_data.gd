extends Resource
## One kind of ammunition, saved as a resource file in res://data/ammo/.

@export var id := ""
@export var name := ""
## The member who fires it (ilka, tamsin, pell).
@export var user := ""
## Never runs out (the basic kind for each shooter).
@export var infinite := false
## Damage and Ward damage multipliers.
@export var power := 1.0
@export var ward := 1.0
## "", "burn" (damage over time), "bleed" (extra Ward damage) or "blast"
## (hits everything near the impact).
@export var effect := ""
## Price per shot; 0 for kinds that are never sold.
@export var price := 0
@export_multiline var desc := ""
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var d := {"name": name, "user": user, "power": power, "ward": ward, "desc": desc}
	if infinite:
		d["infinite"] = true
	if effect != "":
		d["effect"] = effect
	if price > 0:
		d["price"] = price
	return d
