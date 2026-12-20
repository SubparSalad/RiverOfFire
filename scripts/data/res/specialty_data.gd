extends Resource
## One specialty of Bezalel's Craft (story bible, "Layer 2: Specialties";
## Exod 31:1-5 [S]), saved as a resource file in res://data/specialties/. It
## opens for a member when all its skills reach rank 1, and its level is the
## average of their ranks, rounded down. Recipes name the specialty they need
## (RecipeData.craft) and the level (RecipeData.level).

## Specialty id ("smithing"). Must match the file name.
@export var id := ""
## Shown name; recipes name it in their craft field ("Smithing").
@export var name := ""
## The skill ids it needs, from data/skills/.
@export var skills := PackedStringArray()
@export_multiline var desc := ""
## Menu order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {"name": name, "skills": Array(skills), "desc": desc}
