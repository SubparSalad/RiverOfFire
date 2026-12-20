extends Resource
## One look of the surface, saved as a resource file in res://data/dressings/.
## The style guide builds each surface place as "one set, three looks": the
## same terrain and camera, with the sky, sun, ground, grass and water
## swapped as the world dies (full river, dry riverbed, dust). A region names
## the dressing it wears in each act (RegionData.dressings).

## Dressing id used by region files ("living"). Must match the file name.
@export var id := ""
@export var name := ""
## The painted sky (shaders/day_sky.gdshader).
@export var sky_top := Color(0.3, 0.5, 0.82)
@export var sky_horizon := Color(0.86, 0.8, 0.66)
@export var cloud_lit := Color(1.0, 0.95, 0.86)
@export var cloud_shade := Color(0.56, 0.6, 0.72)
@export var cloud_cover := 0.5
## The sun (key light), the sky's ambient fill, aerial haze and saturation.
@export var sun_color := Color(1.0, 0.86, 0.66)
@export var sun_energy := 1.5
@export var ambient_energy := 0.75
@export var fog_color := Color(0.62, 0.7, 0.82)
@export var fog_density := 0.004
@export var saturation := 1.12
## Ground colours: meadow dark and light, the gold on the rises, the riverbed
## and the road.
@export var meadow_dark := Color(0.22, 0.36, 0.12)
@export var meadow_light := Color(0.4, 0.5, 0.18)
@export var meadow_gold := Color(0.55, 0.5, 0.22)
@export var riverbed := Color(0.56, 0.52, 0.42)
@export var road := Color(0.52, 0.44, 0.32)
## Grass: how much of it (1 is the slice's meadows), its two tints and the
## share of tufts in flower.
@export var grass := 1.0
@export var grass_a := Color(0.34, 0.5, 0.17)
@export var grass_b := Color(0.56, 0.62, 0.24)
@export var flowers := 0.09
## Low scrub, from its dark to its light tint.
@export var scrub_dark := Color(0.22, 0.34, 0.12)
@export var scrub_light := Color(0.36, 0.46, 0.16)
## The share of trees standing dead.
@export var dead_trees := 0.0
## Water in the riverbed: "full" (wide between green banks), "stream" or "dry".
@export var water := "stream"
@export var water_color := Color(0.2, 0.38, 0.45, 0.82)
## Locust swarms on the horizon (Rev 9:2-3) and the party's lamp (style
## guide: off in daylight, lit once smoke darkens the sun).
@export var locusts := false
@export var party_lamp := true
## Its music and ambience bed (assets/audio/music/, assets/audio/ambience/;
## Music.TRACKS and Music.BEDS). "" keeps what is playing.
@export var music := ""
@export var ambience := ""
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order", "source"]:
			out[p["name"]] = get(p["name"])
	return out
