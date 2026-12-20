extends Resource
## One townsperson, saved as a resource file in res://data/npcs/<town>/.
## What they say still lives in the town's script (it depends on story
## flags); this file holds who they are and where they stand.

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
## Spawn order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


## The row shape town.gd has always read: [sheet, name, position, persona].
func to_row() -> Array:
	return [sheet, name, position, persona]
