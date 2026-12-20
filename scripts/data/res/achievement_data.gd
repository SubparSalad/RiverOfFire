extends Resource
## One achievement (a Deed), saved as a resource file in res://data/achievements/.
## Achievements.ACHIEVEMENTS is built from them; Achievements.check() earns
## each one the moment its rule holds.

## Achievement id. Must match the file name.
@export var id := ""
@export var name := ""
## What earns it, as shown in the menu.
@export var desc := ""
## The rule that earns it (see scripts/data/unlocks.gd).
@export var unlock := ""
## Hidden achievements show "???" until earned.
@export var hidden := false
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"name": name, "desc": desc, "unlock": unlock, "hidden": hidden, "source": source}
