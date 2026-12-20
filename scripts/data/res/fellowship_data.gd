extends Resource
## One Fellowship scene (story bible, "Fellowship"), saved as a resource file
## in res://data/fellowship/. A scene plays once, at its place, when both of
## its members are in the party; if several are waiting, the lowest order
## plays first. Its lines are kept word for word in the game script (the
## source tag names the scene there).

## The story flag set when it has played ("fellowship_inn"). Saves keep it,
## so it never changes. Must match the file name.
@export var id := ""
## Where it plays: "bethabara_inn" (a rest at Hosea's inn).
@export var place := "bethabara_inn"
## The pair it is about. Both must be in the party.
@export var member := ""
@export var partner := ""
## Affection gained between the pair, and Resolve for the party.
@export var affection := 3
@export var resolve := 0
## What is happening, for the optional AI dialogue (AIDialogue.banter_lines).
@export_multiline var situation := ""
## The authored lines: [speaker, line]; "" is narration.
@export var lines: Array = []
## Play order when several scenes wait (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {
		"place": place, "member": member, "with": partner, "affection": affection, "resolve": resolve,
		"situation": situation, "lines": lines.duplicate(true),
	}
