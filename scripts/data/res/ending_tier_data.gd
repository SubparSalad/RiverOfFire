extends Resource
## One rescue tier (story bible, "Branching and endings", Layer 2: the
## rescue tier), saved as a resource file in res://data/ending_tiers/.
## Content.ending_tiers() builds Endings.TIERS from them, and
## Endings.rescue_tier() names the tier a rescue count reaches. The tiers
## share their names with three Layer 1 endings and lie on top of the others
## that combine with them (Through Fire, The Eleventh Hour).

## Tier id, the same as the Layer 1 ending of that name. Must match the file name.
@export var id := ""
## The tier's name on the ending card.
@export var name := ""
## The Swallowed rescued, inclusive (0 to 412).
@export var rescued_min := 0
@export var rescued_max := 412
## True when no companion may have taken the Mark (Not One Lost).
@export var no_marked := false
## What happens (the bible's Layer 2 table, lightly paraphrased).
@export_multiline var summary := ""
## File order: lowest tier first.
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {
		"name": name, "rescued_min": rescued_min, "rescued_max": rescued_max, "no_marked": no_marked,
		"summary": summary, "source": source,
	}
