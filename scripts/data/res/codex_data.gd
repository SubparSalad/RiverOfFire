extends Resource
## One codex entry (a character, place, piece of lore or scripture), saved
## as a resource file in res://data/codex/. Codex.ENTRIES is built from them.
## The bestiary is not filed here: it is read from data/enemies/.

## Entry id. Must match the file name.
@export var id := ""
## characters, places, lore or scripture (Codex.CATEGORIES).
@export var category := "lore"
@export var title := ""
## The entry's text, a few sentences in the story bible's own words.
@export_multiline var body := ""
## A KJV line that goes with the entry, and its reference ("" for none).
@export_multiline var verse := ""
@export var reference := ""
## When the entry opens (see scripts/data/unlocks.gd); "" is open from the start.
@export var unlock := ""
## File order within the category (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {
		"category": category, "title": title, "body": body, "verse": verse, "reference": reference,
		"unlock": unlock, "source": source,
	}
