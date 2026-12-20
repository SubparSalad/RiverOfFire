extends Resource
## One named ending for the lead (story bible, "Branching and endings",
## Layer 1: the endings matrix, and the Serpent's Promise), saved as a
## resource file in res://data/endings/. Content.endings() builds
## Endings.ENDINGS from them, and Endings.pick() walks them by priority to
## name the ending a run would reach. Nothing in the slice plays an ending
## yet: the debug room shows each one as a card (scripts/ui/ending_viewer.gd).
## The scenes themselves are in script/endings/30-endings.md.

## Ending id ("not_one_lost"). Must match the file name.
@export var id := ""
## The name on the ending card and in the ending list.
@export var name := ""
## The lead's path: "way", "babylon" (One Hour of Kings, and The Eleventh
## Hour's Babylon-then-the-Way) or "serpent" (the Serpent's Promise).
@export var path := "way"
## The path as the card says it ("Babylon, then the Way").
@export var path_name := "The Way"
## The bible's note beside the name ("secret", "best", "worst, Way path"), or "".
@export var note := ""
## The lead it belongs to: "" for either lead, "rhys" or "ilka".
@export var lead := ""
## Harvest at the end, inclusive (-100 to +100).
@export var harvest_min := -100
@export var harvest_max := 100
## The Swallowed rescued at the end, inclusive (0 to 412).
@export var rescued_min := 0
@export var rescued_max := 412
## True when no companion may have taken the Mark.
@export var no_marked := false
## Story flags that must be set, and flags that must not be (Endings.FLAGS
## names every flag an ending may read; the smoke test checks the spelling).
@export var requires := PackedStringArray()
@export var forbids := PackedStringArray()
## The matrix's Harvest and key choices, as the card says them.
@export_multiline var how := ""
## What happens (the matrix's "What happens", lightly paraphrased).
@export_multiline var summary := ""
## The scripture card the ending shows, KJV, word for word from chapter 30
## ("" when the chapter gives it none).
@export_multiline var card := ""
## Layer 2 and Layer 3: whether the rescue tier and the companion cards play.
@export var rescue_tier := true
@export var companion_cards := true
## Layer 4: the closing image. `lead_frame` is true when the lead's own last
## frame (Endings.LEAD_FRAMES) follows the shared shot of the holy city.
@export_multiline var last_image := ""
@export var lead_frame := true
## Pick order: Endings.pick() returns the first ending, lowest priority
## first, whose conditions all hold.
@export var priority := 0
## File order: the matrix's order, for lists and the debug room.
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order"]:
			out[p["name"]] = get(p["name"])
	return out
