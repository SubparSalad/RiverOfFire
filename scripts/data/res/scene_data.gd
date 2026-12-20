extends Resource
## One scene of the game script (content scope, Phase 2: the script in the
## game), saved as a resource file in res://data/scenes/. The files are made
## from script/ by tools/script_to_scenes.py and never edited by hand: change
## the chapter and run the converter. scripts/story/scene_runner.gd plays them.
##
## The steps, in order (see the converter's docstring for every shape):
##   {"line": [speaker, text], "emote": "", "notes": [...]}   dialogue
##   {"direction": text}                     a stage direction, never shown
##   {"card": text}                          a full-screen caption card
##   {"choice": {"prompt", "options": [{"text", "effects", "steps", "route"}]}}
##   {"if": condition, "text": raw, "steps": [...]}    a {...} ... {End} block
##   {"battle" | "item" | "party" | "codex" | "system" | "craft": text, "name"}
##   {"split": true} / {"regroup": true}     PARTY SPLIT / PARTY REGROUP

## Scene id: the chapter and the sub-scene ("04c"; a part of a route-split
## chapter keeps its letter: "06a_c", "06c"). Must match the file name.
@export var id := ""
## The chapter ("04") and the heading as the script writes it ("4(c)").
@export var chapter := ""
@export var heading := ""
## The heading text ("HARROWMERE · MARKET MORNING (STILL DARK)") and its
## first part as a place name ("Harrowmere").
@export var title := ""
@export var place := ""
## "rhys" or "ilka" when only that lead's route plays the scene, else "".
@export var route := ""
## The scene, step by step.
@export var steps: Array = []
## The (Post-conversation) lines: [speaker, text], said on talking again.
@export var post: Array = []
## The scene or chapter the script's last arrow points at ("05", "06c").
@export var next := ""
## File order: the chapter times 100 plus the scene's place in it.
@export var order := 0
## The chapter's Sources box (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {
		"id": id, "chapter": chapter, "heading": heading, "title": title, "place": place,
		"route": route, "steps": steps, "post": post, "next": next, "source": source,
	}
