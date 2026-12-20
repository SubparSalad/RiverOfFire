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
## Side stories (scripts/data/side_stories.gd): a quest played out from this
## file alone. scenes[i] is the dialogue ([speaker, line] pairs) that plays
## when the party reaches stage i's target, a "pos:<location>:x,z" point that
## gets an interact prompt; then the quest moves to stage i + 1, and past the
## last stage it is done and pays its reward. A stage with no scene (or no
## "pos:" target) is waited on: the quest stays open there until a later
## build adds it.
@export var scenes: Array = []
## Side stories: the interact prompt at each stage's point ("" for the default).
@export var prompts: PackedStringArray = PackedStringArray()
## Side stories: what each stage needs before its point appears, parallel to
## stages: "" (nothing), "flag:<name>" or "!flag:<name>" (GameState.flags),
## "party:<member>" or "item:<id>".
@export var requires: PackedStringArray = PackedStringArray()
## Side stories: when the quest opens by itself. "" (code or a townsperson
## starts it), "enter:<location>" ("world", "town" or "gates"),
## "flag:<name>", or "stage:<quest>:<n>" (another quest at stage n or done).
@export var opens := ""
## Side stories: the acts it can open and be played in (GameState.act).
@export var act_min := 0
@export var act_max := 4
## Side stories: paid when the last stage is played. Keys: "denarii",
## "harvest", "resolve", "items" ({id: count}), "flags" ([name], set true).
@export var reward: Dictionary = {}
## Uniques: the hint shown in the log.
@export var hint := ""
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	if kind == "unique":
		return {"title": title, "hint": hint}
	return {"title": title, "kind": kind, "stages": Array(stages), "desc": desc, "targets": Array(targets),
		"scenes": scenes.duplicate(true), "prompts": Array(prompts), "requires": Array(requires), "opens": opens,
		"act_min": act_min, "act_max": act_max, "reward": reward.duplicate(true), "source": source}
