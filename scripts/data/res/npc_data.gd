extends Resource
## One townsperson, saved as a resource file in res://data/npcs/<town>/.
## What Bethabara's townsfolk say still lives in the town's script (it
## depends on story flags); this file holds who they are and where they
## stand. Townsfolk the town script has no lines for speak from `talk` and
## `post` here (towns built from data: Harrowmere).

## Key used by the town's talk code ("miriam"). Must match the file name.
@export var id := ""
## Sprite sheet from PixelArt (NPCS or CHARACTERS).
@export var sheet := ""
@export var name := ""
@export var position := Vector3.ZERO
## Who they are, for the optional AI dialogue (AIDialogue) and for writers.
@export_multiline var persona := ""
## What they mutter as the party passes close (field chatter), shown in a
## bubble over their head.
@export var mutters: PackedStringArray = PackedStringArray()
## What they say the first time the party talks to them, when the town
## script has no lines of its own for them: [speaker, text] pairs, word for
## word from the game script (speaker "" is narration).
@export var talk: Array = []
## What they say after that, every time (the script's "Post-conversation"
## line). Empty: they say `talk` again.
@export var post: Array = []
## A townsperson standing with this one (data/npcs/ id in the same town):
## whichever of the two the party talks to first speaks for both, and the
## other then repeats that exchange (Farmer Joel and his wife, script 2(c)).
@export var shares := ""
## Spawn order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


## The row shape town.gd has always read: [sheet, name, position, persona].
func to_row() -> Array:
	return [sheet, name, position, persona]


## What they say and mutter, for towns built from data: {"talk", "post",
## "shares", "mutters"}.
func to_talk() -> Dictionary:
	return {"talk": talk.duplicate(true), "post": post.duplicate(true), "shares": shares, "mutters": Array(mutters)}
