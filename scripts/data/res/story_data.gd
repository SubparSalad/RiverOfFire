extends Resource
## One story scene, saved as a resource file in res://data/story/. Made from
## the game script's Markdown by tools/script_to_story.py (never edit these
## files by hand: fix the script and run the tool again), and played by
## scripts/data/story.gd through GameState.say, choose and story_cards.

## Scene id: the chapter and sub-scene ("ch29_c") or the chapter and the
## heading's slug ("ch30_not_one_lost"). Must match the file name.
@export var id := ""
## The script's heading for the scene.
@export var title := ""
## The script file it came from.
@export var chapter := ""
## The scene's steps, in order (see story.gd for each kind).
@export var steps: Array = []
## Chapter order.
@export var order := 0
## Story source tags (CLAUDE.md rule 1): the chapter's Sources box.
@export_multiline var source := "[G]"


func to_dict() -> Dictionary:
	return {"title": title, "chapter": chapter, "steps": steps, "source": source}
