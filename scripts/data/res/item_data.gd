extends Resource
## One consumable item, saved as a resource file in res://data/items/ (content
## scope, Phase 1: "items ... defined as Godot resource files, not code").
## Content.items() turns every file there into the GameState.ITEMS table.

## Key used in saves, shops and code ("bread"). Must match the file name.
@export var id := ""
@export var name := ""
@export_multiline var desc := ""
@export var price := 0
## Effects: HP restored, Vigor or Battery restored, or a fallen ally raised
## with this fraction of their HP. Leave the others at 0.
@export var hp := 0
@export var vigor := 0
@export_range(0.0, 1.0) var revive := 0.0
## More effects, for the Act I crafts (content scope, "Recipes by
## specialty"): party is true when the HP and Vigor reach every living member
## (the fish and loaves basket, the Psalm 23 scroll); resolve raises the
## party's Resolve and prayer fills the Prayer meter (the scrolls); favorite
## names the member it fully heals (a favourite food). Leave them unset.
@export var party := false
@export var resolve := 0
@export var prayer := 0
@export var favorite := ""
## Sort order in menus and shops (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1): [S] scripture, [T] tradition or
## [G] invented by the game, with the reference.
@export var source := "[G]"


## The dictionary shape the game has always read: only the effects it has.
func to_dict() -> Dictionary:
	var d := {"name": name, "desc": desc, "price": price}
	if hp > 0:
		d["hp"] = hp
	if vigor > 0:
		d["vigor"] = vigor
	if revive > 0.0:
		d["revive"] = revive
	if party:
		d["party"] = true
	if resolve > 0:
		d["resolve"] = resolve
	if prayer > 0:
		d["prayer"] = prayer
	if favorite != "":
		d["favorite"] = favorite
	return d
