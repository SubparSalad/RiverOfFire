extends Resource
## One ability a piece of gear can teach [G] (combat spec, "Abilities learned
## from gear"), saved as a resource file in res://data/abilities/. A member
## wearing gear that teaches it can use it at once; AP from victories builds
## toward its cost, and at the cost the member keeps it for good.

## Ability id used in gear files and saves. Must match the file name.
@export var id := ""
@export var name := ""
@export_multiline var desc := ""
## AP needed to learn it for good.
@export var ap := 8
## Only "passive" for now: always on while known or taught.
@export var kind := "passive"
## What it does, read by GameState.stats() and the battle code:
## hp_pct (max HP x 1+value), ward_pips (extra pips), stand_window (ticks),
## vigor_regen (regen x 1+value), break_heal (fraction of max HP healed on
## landing a Break), prayer_gain (added to the charm effect), start_vigor
## (Vigor at the start of a battle), broken_damage (damage x 1+value on a
## Broken target).
@export var effect := ""
@export var value := 0.0
## Menu order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"name": name, "desc": desc, "ap": ap, "kind": kind, "effect": effect, "value": value, "source": source}
