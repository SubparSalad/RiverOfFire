extends Resource
## One realm below the Gates of Hades (content scope, Phase 4: the realm
## kit), saved as a resource file in res://data/realms/. Content.realms()
## builds Realms.REALMS from them, and scenes/realm.tscn builds the realm's
## hall from it: one long descent with a waystone camp at the top, the
## realm's look, encounter area and chatter, and the way down at the bottom.
## The Gates themselves (realm one) are still built by field.gd.

## Realm id ("sheol"). Must match the file name. It is also the realm
## scene's location (GameState.location), so it must not be "town",
## "world" or "gates".
@export var id := ""
## Roman numeral in the descent (story bible, "the seven realms").
@export var numeral := "II"
@export var name := ""
## The [SYSTEM] line that names the realm's rule on the way in (script).
@export_multiline var rule := ""
## Lines played the first time the party walks in: [speaker, line], with ""
## for narration. Lines from the script are kept word for word.
@export var intro: Array = []
## The realm's king (story bible, the ten kings) and its story dungeon
## number (content scope). The king's fight comes with a later build.
@export var king := ""
@export var dungeon := 11
## Encounter area (data/areas/) and field chatter place (data/chatter/).
@export var area := ""
@export var chatter := ""
## The realm below this one, or "" for the last. Its way down leads there.
@export var next := ""
## The waystone camp at the top of the hall (data/waystones/).
@export var waystone := ""
@export_group("Look")
## Style guide, "The seven realms": the fog and ambient light are the
## realm's darkest colour, the signature light its one warm source.
@export var background := Color(0.016, 0.008, 0.01)
@export var ambient := Color(0.5, 0.36, 0.32)
@export var ambient_energy := 0.42
@export var fog := Color(0.14, 0.05, 0.035)
@export var fog_density := 0.014
@export var light := Color(1.0, 0.6, 0.3)
@export var light_energy := 3.0
## Ground and wall look: a surface material id (EnvBuilder.material) for the
## floor, a rock palette for the cliffs, an ashlar for the pillars.
@export var floor_material := "hell_floor"
@export var rock_palette := "cave"
@export var pillar_material := "dark_ashlar"
## What runs along both sides of the walk: "lava", "chasm" (a drop into
## flame) or "dust" (nothing but the grey plain).
@export var sides := "lava"
## Dressing: hanging chains and cages, Concord banners, drifting embers,
## smoke, and how many pillars stand broken (0 to 1).
@export var chains := true
@export var banners := false
@export var embers := 60
@export var smoke := false
@export var broken := 0.15
@export_group("")
## File order (lower first): the order of the descent.
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order", "source"]:
			out[p["name"]] = get(p["name"])
	return out
