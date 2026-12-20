extends Resource
## How a town is laid out (content scope, Phase 1: towns as data), saved as a
## resource file in res://data/town_layouts/, one file per town; the place
## file (data/places/) names it in `layout`. Content.town_layout(id) gives it
## as a Dictionary, and town.gd's _build_world() builds whatever it lists with
## the same pieces the town has always used (EnvBuilder primitives, materials
## and collision).
##
## Positions are in metres in the town's own space: north is -z (the north
## gate), south +z, east +x. Every piece is drawn facing south and turned by
## `faces` ("south", "east", "north" or "west"): the side a building's door,
## a stall's front or a gate's inner face looks toward.
##
## Pieces are built in this order: ground, buildings, props, walls, gates,
## lamps, trees, grass. Trees and grass draw from one generator seeded with
## `rng_seed`, in the order listed, so the same file grows the same town.

## Layout id ("bethabara"). Must match the file name.
@export var id := ""
## The place (data/places/) this lays out.
@export var place := ""
## The WorldEnvironment preset (EnvBuilder.make_environment) and the sun.
@export var environment := "town"
@export var sun_energy := 1.5
@export var sun_color := Color(1.0, 0.86, 0.66)
## The sun's rotation in degrees.
@export var sun_rotation := Vector3(-32, -50, 0)
## Far-off things in the sky: [{"kind": "city", "pos", "scale"}] (a floating
## Concord city, town.gd's _sky_city) or [{"kind": "beam", "pos"}] (a false
## seraph's column of light).
@export var sky: Array = []
## Ground planes, lowest first: [{"size": Vector2, "pos": Vector3 centre,
## "mat": material id ("grass", "cobble")}].
@export var grounds: Array = []
## Buildings: [{"style": "house", "inn" or "chapel", "id" (optional; names
## the node, "inn" -> "Inn"), "pos", "faces", "size": Vector2 footprint
## (x along the front, y deep), "wall_h", "wall": wall material, "roof": roof
## material, "role": "inn" (where the party rests), "keeper": the townsperson
## id (data/npcs/) who serves there}]. A chapel has a fixed plan: a nave with
## a bell tower over its door.
@export var buildings: Array = []
## Props: [{"kind": "well", "stall" or "waystone", "id", "pos", "faces",
## "role": "shop" (where the party buys), "keeper"}]. A shepherd town has
## more: "fold" (a dry-stone sheepfold, its gap toward `faces`, with
## "radius" and "sheep", the flock grazing inside), "junk" (a heap of
## Concord scrap), "targets" (a sling gallery's straw targets on posts, their
## faces toward `faces`) and "loom" (a weaver's loom in the street).
@export var props: Array = []
## Wall segments, solid stone: [{"pos": Vector3 on the ground at the
## segment's centre, "size": Vector3 (x long, y high, z thick), "mat"}].
@export var walls: Array = []
## Gates: [{"id", "pos" (the arch's foot), "faces" (its inner side), "width",
## "height", "depth", "mat" (the arch), "tower": Vector3 size of the tower on
## each side, "tower_at": how far each tower stands from the middle,
## "torch_y": the height of the torch on each tower's inner face, "block":
## Vector3 size of the solid that closes the road outside (none if zero),
## "block_z": how far outside the arch it stands (negative is outward)}].
@export var gates: Array = []
## Free-standing light sources, warm and few (style guide: small warmth in a
## huge dark): [{"kind": "lamp_post", "pos"}].
@export var lamps: Array = []
## Trees: [{"kind": "olive", "oak" or "cypress", "pos", "height": a float, or
## a Vector2 range drawn at random, "jitter": Vector2 (how far the tree may
## stray at random in x and z; 0 draws nothing), "collide": false for trees
## the party cannot reach (default true)}].
@export var trees: Array = []
## Grass and wildflowers: patches [{"area": Rect2 in x and z, "count": tufts
## to keep, "tries": the most points to draw}]; points inside a clearing are
## thrown away. `flowers` is the share of tufts in flower.
@export var grass: Array = []
## Rect2s in x and z where no grass grows (the cobbled square and the road).
@export var clearings: Array = []
@export var flowers := 0.12
## The ways out: [{"id", "side": the wall it leaves through, "pos": the line
## the party crosses to leave (its centre), "to": the scene it opens
## (GameState.go_to), "gate": the gate id it passes through, "label": the
## button hint's words for it (optional; "North gate: the Dry River")}].
## The town scene leaves by the first exit, through the north wall.
@export var exits: Array = []
## The camera follows the leader south only this far (z), so it never backs
## into the buildings along the south wall.
@export var camera_max_z := 7.5
## Seed for the trees and grass.
@export var rng_seed := 1
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["id", "order", "source"]:
			var v: Variant = get(p["name"])
			out[p["name"]] = v.duplicate(true) if v is Array else v
	return out


## The building and prop entries of a layout dictionary that have the given
## role ("inn", "shop"), buildings first.
static func with_role(layout: Dictionary, role: String) -> Array:
	var out: Array = []
	for list: String in ["buildings", "props"]:
		for e: Dictionary in layout.get(list, []):
			if String(e.get("role", "")) == role:
				out.append(e)
	return out


## The waystone's position in a layout dictionary, or Vector3.INF.
static func waystone(layout: Dictionary) -> Vector3:
	for e: Dictionary in layout.get("props", []):
		if String(e.get("kind", "")) == "waystone":
			return e["pos"]
	return Vector3.INF
