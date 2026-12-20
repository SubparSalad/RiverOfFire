extends Resource
## One skill (story bible, "Layer 1: Skills"; content scope, "The 48
## skills"), saved as a resource file in res://data/skills/. Members spend SP
## on ranks 0 to 10. Each rank raises one stat, and skills feed the
## specialties that open crafting (data/specialties/).

## Skill id used in member files and saves ("mineralogy"). Must match the file name.
@export var id := ""
@export var name := ""
## wisdom, senses, handcraft or battle (content scope).
@export var group := "handcraft"
## The stat one rank raises: hp, atk, def, faith or speed ("" for none).
@export var stat := ""
@export var per_rank := 1.0
## SP for rank 1; rank n costs cost x n.
@export var cost := 10
@export_multiline var desc := ""
## Menu order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"name": name, "group": group, "stat": stat, "per_rank": per_rank, "cost": cost, "desc": desc}
