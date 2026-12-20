extends Resource
## One quest-log entry, saved as a resource file in res://data/quests/
## (main and optional quests) or res://data/quests/uniques/ (the hidden
## entries for Uniques, shown once the Unique is met).

@export var id := ""
@export var title := ""
## "main", "optional" or "unique".
@export var kind := "optional"
## Main and optional quests: the stages, in order; the log shows the current
## one as the objective.
@export var stages: PackedStringArray = PackedStringArray()
## Main and optional quests: where each stage sends the party, parallel to
## stages ("" for a stage with no one place). The objective marker
## (scripts/ui/objective_marker.gd) points at it: "place:<id>" (data/places/),
## "spot:<id>" (ObjectiveMarker.SPOTS), "region:<id>" (data/regions/),
## "npc:<town>/<id>" (data/npcs/<town>/) or "pos:<location>:x,z".
@export var targets: PackedStringArray = PackedStringArray()
@export_multiline var desc := ""
## Uniques: the hint shown in the log.
@export var hint := ""
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	if kind == "unique":
		return {"title": title, "hint": hint}
	return {"title": title, "kind": kind, "stages": Array(stages), "desc": desc, "targets": Array(targets)}
