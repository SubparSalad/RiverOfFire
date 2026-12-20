extends RefCounted
## Dungeons built by the dungeon kit (data/dungeons/, DungeonData), id ->
## DungeonData.to_dict(), and the rules the scene, the battle and the smoke
## test share: the floor grid, the walls it raises, the encounter ids of the
## enemy groups and when a hazard burns. The scene itself is
## scripts/field/dungeon.gd; the meshes come from scripts/field/dungeon_builder.gd.

const Content := preload("res://scripts/data/content.gd")

## Encounter ids of dungeon fights: "dungeon:<dungeon>:<group>". The battle
## takes their enemies from GameState.current_formation.
const PREFIX := "dungeon:"
## Wall thickness in metres; a wall stands on its room's edge line.
const WALL := 0.3

static var DUNGEONS: Dictionary = Content.dungeons()


static func get_dungeon(id: String) -> Dictionary:
	return DUNGEONS.get(id, {})


static func encounter_id(dungeon: String, group: String) -> String:
	return "%s%s:%s" % [PREFIX, dungeon, group]


static func is_encounter(encounter: String) -> bool:
	return encounter.begins_with(PREFIX)


## [dungeon id, group id] of a dungeon encounter, or ["", ""].
static func parse_encounter(encounter: String) -> PackedStringArray:
	if not is_encounter(encounter):
		return PackedStringArray(["", ""])
	var parts := encounter.substr(PREFIX.length()).split(":")
	if parts.size() != 2:
		return PackedStringArray(["", ""])
	return parts


## The entry with this id in one of a dungeon's lists, or {}.
static func by_id(list: Array, id: String) -> Dictionary:
	for e: Dictionary in list:
		if String(e.get("id", "")) == id:
			return e
	return {}


static func group(dungeon: String, group_id: String) -> Dictionary:
	return by_id(get_dungeon(dungeon).get("enemies", []), group_id)


## The enemy kinds an encounter fights (a copy), or [] for an unknown one.
static func formation(encounter: String) -> Array:
	var p := parse_encounter(encounter)
	return (group(p[0], p[1]).get("enemies", []) as Array).duplicate()


## The dungeon's boss group ("boss": true), or {}.
static func boss_group(d: Dictionary) -> Dictionary:
	for g: Dictionary in d.get("enemies", []):
		if g.get("boss", false):
			return g
	return {}


# --- the floor grid --------------------------------------------------------------------

static func in_rect(r: Rect2, p: Vector3) -> bool:
	return r.has_point(Vector2(p.x, p.z))


## Floor cells (one metre each): Vector2i(x, z) of the cell's north-west
## corner -> the index of the room it belongs to (the first room listed wins).
static func cells(d: Dictionary) -> Dictionary:
	var out := {}
	var rooms: Array = d.get("rooms", [])
	for i in rooms.size():
		var r: Rect2 = rooms[i]["rect"]
		for x in range(int(floor(r.position.x)), int(ceil(r.end.x))):
			for z in range(int(floor(r.position.y)), int(ceil(r.end.y))):
				var c := Vector2i(x, z)
				if not out.has(c):
					out[c] = i
	return out


static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x)), int(floor(p.z)))


## True when a point stands on a room's floor.
static func on_floor(grid: Dictionary, p: Vector3) -> bool:
	return grid.has(cell_of(p))


## The room (its entry in rooms) a point stands in, or {}.
static func room_at(d: Dictionary, grid: Dictionary, p: Vector3) -> Dictionary:
	var c := cell_of(p)
	if not grid.has(c):
		return {}
	return d["rooms"][int(grid[c])]


## The walls the rooms raise: every cell edge with floor on one side and none
## on the other, merged into straight runs. Each is {"side": "north",
## "south", "west" or "east" (the room's side it closes), "line": the edge's z
## (north, south) or x (west, east), "from", "to": its ends along the other
## axis, "room": the room's index}. South walls face the camera.
static func wall_segments(d: Dictionary) -> Array:
	var grid := cells(d)
	var runs := {}
	const SIDES := {"north": Vector2i(0, -1), "south": Vector2i(0, 1), "west": Vector2i(-1, 0), "east": Vector2i(1, 0)}
	for c: Vector2i in grid:
		var ri: int = grid[c]
		for side: String in SIDES:
			if grid.has(c + (SIDES[side] as Vector2i)):
				continue
			var line := 0
			var along := 0
			match side:
				"north":
					line = c.y
					along = c.x
				"south":
					line = c.y + 1
					along = c.x
				"west":
					line = c.x
					along = c.y
				_:
					line = c.x + 1
					along = c.y
			var key := "%s|%d|%d" % [side, line, ri]
			if not runs.has(key):
				runs[key] = {"side": side, "line": line, "room": ri, "at": []}
			(runs[key]["at"] as Array).append(along)
	var out: Array = []
	var keys := runs.keys()
	keys.sort()
	for key: String in keys:
		var run: Dictionary = runs[key]
		var at: Array = run["at"]
		at.sort()
		var start: int = at[0]
		var prev: int = at[0]
		for i in range(1, at.size() + 1):
			var v: int = at[i] if i < at.size() else 999999
			if v == prev + 1:
				prev = v
				continue
			out.append({"side": run["side"], "line": float(run["line"]), "from": float(start), "to": float(prev + 1), "room": run["room"]})
			start = v
			prev = v
	return out


# --- hazards ----------------------------------------------------------------------------

## Is a hazard burning at this point of the dungeon's clock (seconds spent
## inside it)? Fire with period 0 always burns.
static func hazard_lit(hz: Dictionary, clock: float) -> bool:
	var period := float(hz.get("period", 0.0))
	if period <= 0.0:
		return true
	return fposmod(clock + float(hz.get("offset", 0.0)), period) < float(hz.get("on", period * 0.5))


## How far into its cycle a pulsing hazard is (0..1); 0 for a steady one.
static func hazard_phase(hz: Dictionary, clock: float) -> float:
	var period := float(hz.get("period", 0.0))
	if period <= 0.0:
		return 0.0
	return fposmod(clock + float(hz.get("offset", 0.0)), period) / period


## A round hazard's radius now: it grows by "spread" metres a second, from
## the start or from when the flag in "spread_on" was set (spread_since:
## the clock then; a negative value means not yet), up to "max_radius".
static func hazard_radius(hz: Dictionary, clock: float, spread_since: float = 0.0) -> float:
	var r := float(hz.get("radius", 0.0))
	var grow := float(hz.get("spread", 0.0))
	if grow <= 0.0 or spread_since < 0.0:
		return r
	return minf(maxf(float(hz.get("max_radius", r)), r), r + grow * maxf(clock - spread_since, 0.0))


## Does a hazard cover the point (burning or not)?
static func hazard_covers(hz: Dictionary, p: Vector3, clock: float, spread_since: float = 0.0) -> bool:
	if hz.has("rect"):
		return in_rect(hz["rect"], p)
	var c: Vector3 = hz.get("pos", Vector3.ZERO)
	return Vector2(p.x - c.x, p.z - c.z).length() <= hazard_radius(hz, clock, spread_since)


## The middle of a hazard on the floor.
static func hazard_center(hz: Dictionary) -> Vector3:
	if hz.has("rect"):
		var r: Rect2 = hz["rect"]
		return Vector3(r.get_center().x, 0.0, r.get_center().y)
	return hz.get("pos", Vector3.ZERO)
