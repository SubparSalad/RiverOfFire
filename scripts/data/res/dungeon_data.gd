extends Resource
## A dungeon's layout and events (content scope, "Story dungeons": the dungeon
## kit), saved as a resource file in res://data/dungeons/, one file per
## dungeon. Content.dungeons() builds Dungeons.DUNGEONS from them, and
## scenes/dungeon.tscn (scripts/field/dungeon.gd) builds whichever one
## GameState.dungeon_id names. The Gates of Hades keep their own scene
## (field.gd).
##
## Positions are metres in the dungeon's own space: north is -z, the camera
## looks north from the south (+z), east is +x. A Rect2 here is (x, z, width
## along x, depth along z) on the floor. Lines are [speaker, text] pairs, word
## for word from the game script (script/), with the scene named in the
## entry's "source"; "" as the speaker is narration.

## Dungeon id ("daystar"). Must match the file name.
@export var id := ""
## The place file (data/places/) it belongs to: the name on the banner, the
## camp menu and the save slot.
@export var place := ""
## The title card on the first entry ("I.  THE DAYSTAR, FALLING").
@export var card := ""
## The WorldEnvironment preset (EnvBuilder.make_environment): "ship" is the
## Concord interior (cold blue-black, alarm red).
@export var environment := "ship"
## Surfaces by palette ramp: key -> {"pattern": surface shader pattern (0
## flagstone, 1 ashlar, 2 planks, 3 cobble, 4 noise, 5 shingles, 6 panels),
## "a", "b", "mortar": "ramp:step" colours from PixelArt's master palette
## ("concord:4"), "scale", "grime", "bump", "metallic", "roughness", "glow",
## "glow_color": "ramp:step"}, or {"flat": true, "a", "metallic",
## "roughness", "emit": "ramp:step", "energy"} for a plain material (screens,
## glass, warning lamps). 3D surfaces may blend between palette colours, never
## leave them (CLAUDE.md rule 3).
@export var materials: Dictionary = {}
## Rooms and corridors, boxes on a one-metre grid: [{"id", "name", "rect":
## Rect2 (whole metres), "floor": material key, "wall": material key,
## "height": wall height}]. Walls rise wherever a room's edge meets no other
## room; rooms that touch are open to each other.
@export var rooms: Array = []
## Walls that face the camera (the south side of a room) are drawn this low,
## so the party is never hidden; they still block at full height.
@export var cutaway := 1.1
## Doors across an opening: [{"id", "kind": "plain" (opens when the flag in
## "opens_on" is set; always open without one), "bulkhead" (open, until a
## beat starts its "timer" in seconds; then it shuts for good) or "resolve"
## (shut; the party opens it by standing firm: Resolve >= "check"), "pos" (the
## middle of the doorway on the floor), "axis": "x" (spans along x, blocks
## north-south travel) or "z", "width", "height", "label" (minimap and
## prompt), "lines_shut" and "lines_open" for a Resolve door}].
@export var doors: Array = []
## Hazards: [{"id", "kind": "fire", "rect": Rect2 or "pos" + "radius",
## "dps": share of each member's max HP lost per second while the leader
## stands in it (never below 1 HP), "period" and "on" (seconds: it burns for
## "on" out of every "period"; period 0 burns always), "offset" (seconds into
## the cycle at the start), "spread" (metres per second its radius grows
## after "spread_on" is set as a flag, or from the start when there is none)
## and "max_radius"}].
@export var hazards: Array = []
## Lights: [{"kind": "strip" (cold Concord panel light), "alarm" (red
## emergency strobe), "fire" (a burning light), "screen" (a console's glow),
## "pos", "energy", "range", "flicker": true for a broken strip}].
@export var lights: Array = []
## Dressing: [{"kind": "console", "crate", "beam", "conduit", "pipe",
## "pod", "core", "lever", "glass", "chair", "rack", "frame" or "statue",
## "pos", "size": Vector3, "rot_y" (degrees), "mat": material key}].
@export var props: Array = []
## Enemy groups the party can see: [{"id", "enemies": [enemy ids from
## data/enemies/, "@veteran" or "@leader" for the tier], "sprite": the field
## sprite (a PixelArt sheet), "pos", "patrol": [points it walks between],
## "before": lines when it catches the party, "after": lines once it is
## beaten, "boss": true for the dungeon's boss (it stands still and its
## fight starts when the leader walks into "trigger", a Rect2), "after_choice"
## (a choice, as a beat's) and "sets": the flag set once it is beaten}].
@export var enemies: Array = []
## Things to use with the interact button: [{"id", "kind": "console" (lines;
## "restore": true heals the party), "waystone" (prays: restores and attunes
## "waystone") or "exit" (lines, then "cards", then the dungeon is left),
## "pos", "radius", "prompt", "requires": a flag, "lines", "cards"}].
@export var interactables: Array = []
## Story beats that play when the leader first walks into "rect": [{"id",
## "rect", "requires": a flag, "lines", "start_timer": a bulkhead's id, "sets":
## a flag, "choice": {"question", "options", "effects": one per option,
## [{"resolve": int, "flag": String, "timer": seconds added to running
## bulkhead timers, "affection": [a, b, amount], "lines": [...]}]},
## "source"}]. A beat plays once.
@export var beats: Array = []
## Where the party enters, and which way the line of followers trails.
@export var entrance := Vector3.ZERO
@export var entrance_back := Vector3(0, 0, 1)
## Where the party wakes after losing a fight.
@export var checkpoint := Vector3.ZERO
## Where the objective marker points, in order: [{"until": flag, "pos"}];
## the first whose flag is not set yet is the goal.
@export var goals: Array = []
## The members who walk this dungeon (a story dungeon on one lead's route);
## [] keeps the whole party. The party is restored on the way out.
@export var party: Array = []
## Companions who walk along but do not fight: [{"id": sprite sheet, "name",
## "stay_flag": once set they stay at "stay_at"}].
@export var guests: Array = []
## On the way out: the flag set, and where the party goes ("world", "town"
## or a location for GameState.go_to) and stands ("world_pos").
@export var exit_flag := ""
@export var exit_to := "world"
@export var exit_pos := Vector3.ZERO
## The battle arena's look for this dungeon's fights: {"floor", "wall":
## material keys, "fires": number of burning wrecks}.
@export var arena: Dictionary = {}
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	var out := {}
	for p: Dictionary in get_property_list():
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and p["name"] not in ["order"]:
			var v: Variant = get(p["name"])
			out[p["name"]] = v.duplicate(true) if (v is Array or v is Dictionary) else v
	return out
