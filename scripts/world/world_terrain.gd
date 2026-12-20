extends RefCounted
## The Cradle's world map as one height field over a grid of region tiles
## (content scope, Phase 1: "a world map that streams regions"). Each region
## (data/regions/) owns one square tile, TILE metres a side, centred on
## tile x TILE. Heights are one function of world position, so two regions
## meet without a seam whichever of them is built:
##
## - the rolling base noise and the Dry River's course are world-wide;
## - a region's own features (Bethabara's plateau, the crater, the lake, the
##   Hill Country's terraces, the sea off the Coast) fade
##   out well before its edges;
## - a mountain wall rises along every tile edge, except where a pass opens
##   between two regions that are both open in this act.
##
## One instance per world map scene, made for the current act.

const Content := preload("res://scripts/data/content.gd")
const DryRiver := preload("res://scripts/world/regions/dry_river.gd")
const Lake := preload("res://scripts/world/regions/lake.gd")
const Tombs := preload("res://scripts/world/regions/tombs.gd")
const HillCountry := preload("res://scripts/world/regions/hill_country.gd")
const AshWastes := preload("res://scripts/world/regions/ash_wastes.gd")
const Coast := preload("res://scripts/world/regions/coast.gd")

const TILE := 140.0
const HALF := 70.0
## The wall starts this far from a tile's centre; walkers stop at WALK.
const WALL := 52.0
const WALK := 54.0
## Over this many metres beside a pass the wall comes back to full height.
const SHOULDER := 10.0
## The river runs from the Lake's south shore (about z -125) south through
## the Dry River valley; north of that it is the lake.
const RIVER_SOURCE := Vector2(-130.0, -120.0)

## Every region and dressing file, id -> to_dict().
static var REGIONS: Dictionary = Content.regions()
static var DRESSINGS: Dictionary = Content.dressings()
## builder key -> script (data's RegionData.builder).
const BUILDERS := {"dry_river": DryRiver, "lake": Lake, "tombs": Tombs, "hill_country": HillCountry,
	"ash_wastes": AshWastes, "coast": Coast}

var act := 3
var noise := FastNoiseLite.new()
## Open regions only: tile -> region id.
var by_tile := {}
## Open passes by edge: Vector3i(tile x, tile y, 0 for an edge of constant z
## or 1 for one of constant x) -> Array of Vector2(at, half width). The
## north edge of tile (x, y) is (x, y, 0), its south edge (x, y + 1, 0), its
## west edge (x, y, 1) and its east edge (x + 1, y, 1), so two tiles that
## share an edge share its key.
var passes := {}


func _init(for_act: int = 3) -> void:
	act = for_act
	noise.seed = 1844
	noise.frequency = 0.022
	noise.fractal_octaves = 4
	for id: String in REGIONS:
		if is_open(id):
			by_tile[REGIONS[id]["tile"]] = id
	for id: String in by_tile.values():
		var t: Vector2i = REGIONS[id]["tile"]
		for p: Dictionary in REGIONS[id]["passes"]:
			var side: String = p.get("side", "")
			if not by_tile.has(t + side_dir(side)):
				continue
			var key := edge_key(t, side)
			var list: Array = passes.get(key, [])
			var v := Vector2(float(p.get("at", 0.0)), float(p.get("width", 6.0)))
			if not list.has(v):
				list.append(v)
			passes[key] = list


func is_open(id: String) -> bool:
	return REGIONS.has(id) and act >= int(REGIONS[id]["opens_act"])


## Is a region open in an act, without building a terrain (waystone travel
## asks this from the town and the Gates).
static func opens_in(id: String, for_act: int) -> bool:
	return REGIONS.has(id) and for_act >= int(REGIONS[id]["opens_act"])


static func side_dir(side: String) -> Vector2i:
	match side:
		"north":
			return Vector2i(0, -1)
		"south":
			return Vector2i(0, 1)
		"east":
			return Vector2i(1, 0)
		"west":
			return Vector2i(-1, 0)
	return Vector2i.ZERO


static func edge_key(t: Vector2i, side: String) -> Vector3i:
	match side:
		"north":
			return Vector3i(t.x, t.y, 0)
		"south":
			return Vector3i(t.x, t.y + 1, 0)
		"west":
			return Vector3i(t.x, t.y, 1)
	return Vector3i(t.x + 1, t.y, 1)


static func tile_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x + HALF) / TILE), floori((z + HALF) / TILE))


static func tile_center(t: Vector2i) -> Vector3:
	return Vector3(t.x * TILE, 0.0, t.y * TILE)


## The open region under a point, or "".
func region_at(x: float, z: float) -> String:
	return by_tile.get(tile_of(x, z), "")


## Metres from a point to a region's tile (0 inside it).
static func tile_distance(id: String, x: float, z: float) -> float:
	var c := tile_center(REGIONS[id]["tile"])
	var dx := maxf(absf(x - c.x) - HALF, 0.0)
	var dz := maxf(absf(z - c.z) - HALF, 0.0)
	return Vector2(dx, dz).length()


## The dressing a region wears in this act, as DressingData.to_dict().
func dressing_of(id: String) -> Dictionary:
	return DRESSINGS.get(dressing_id(id), {})


func dressing_id(id: String) -> String:
	var list: Array = REGIONS[id]["dressings"]
	if list.is_empty():
		return ""
	return list[clampi(act, 0, list.size() - 1)]


# --- height ---------------------------------------------------------------------------

## Course of the Dry River, as x for a given z (world-wide).
static func river_x(z: float) -> float:
	return 6.0 + sin(z * 0.045) * 16.0 + sin(z * 0.11 + 1.3) * 4.0


## 1 where the river runs, fading to 0 at its source in the Lake.
static func river_strength(z: float) -> float:
	return smoothstep(RIVER_SOURCE.x, RIVER_SOURCE.y, z)


func height(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 3.2 + 0.8
	# The riverbed: a broad cut with a flat sandy floor.
	var rd := absf(x - river_x(z))
	h -= 2.2 * (1.0 - smoothstep(2.5, 8.0, rd)) * river_strength(z)
	var t := tile_of(x, z)
	var id: String = by_tile.get(t, "")
	if id != "":
		h = shape(REGIONS[id]["builder"], x, z, h)
	return h + wall(x, z, t)


## A region's own features over the shared ground. Each builder's shape()
## leaves h unchanged near its tile's edges.
static func shape(builder: String, x: float, z: float, h: float) -> float:
	match builder:
		"dry_river":
			return DryRiver.shape(x, z, h)
		"lake":
			return Lake.shape(x, z, h)
		"tombs":
			return Tombs.shape(x, z, h)
		"hill_country":
			return HillCountry.shape(x, z, h)
		"ash_wastes":
			return AshWastes.shape(x, z, h)
		"coast":
			return Coast.shape(x, z, h)
	return h


## The mountain wall along a tile's four edges, cut where a pass opens.
func wall(x: float, z: float, t: Vector2i) -> float:
	var c := tile_center(t)
	var lx := x - c.x
	var lz := z - c.z
	var h := _edge(-lz, Vector3i(t.x, t.y, 0), lx)
	h = maxf(h, _edge(lz, Vector3i(t.x, t.y + 1, 0), lx))
	h = maxf(h, _edge(-lx, Vector3i(t.x, t.y, 1), lz))
	return maxf(h, _edge(lx, Vector3i(t.x + 1, t.y, 1), lz))


## e: metres from the tile's centre toward this edge; along: position along it.
func _edge(e: float, key: Vector3i, along: float) -> float:
	if e <= WALL:
		return 0.0
	var h := pow(e - WALL, 1.5) * 0.9
	for p: Vector2 in passes.get(key, []):
		h *= smoothstep(p.y, p.y + SHOULDER, absf(along - p.x))
	return h


# --- walking ---------------------------------------------------------------------------

## Can the party stand here? Inside an open region's walls, or in a pass
## between two open regions.
func walkable(x: float, z: float) -> bool:
	var t := tile_of(x, z)
	if not by_tile.has(t):
		return false
	var c := tile_center(t)
	var lx := x - c.x
	var lz := z - c.z
	var out_x := absf(lx) > WALK
	var out_z := absf(lz) > WALK
	if not out_x and not out_z:
		return not blocked(REGIONS[by_tile[t]]["builder"], x, z)
	if out_x and out_z:
		return false
	if out_z:
		return in_pass(Vector3i(t.x, t.y if lz < 0.0 else t.y + 1, 0), lx)
	return in_pass(Vector3i(t.x if lx < 0.0 else t.x + 1, t.y, 1), lz)


## Water inside a region that the party cannot wade into (the Lake, the sea).
static func blocked(builder: String, x: float, z: float) -> bool:
	match builder:
		"lake":
			return Lake.blocks(x, z)
		"coast":
			return Coast.blocks(x, z)
	return false


func in_pass(key: Vector3i, along: float) -> bool:
	for p: Vector2 in passes.get(key, []):
		if absf(along - p.x) <= p.y - 0.5:
			return true
	return false


## One region's open passes, each [world point on the edge, the region
## beyond, the side, the name of the region beyond, walkable half width]:
## where the cliffs break and the markers and minimap doors go.
func passes_of(id: String) -> Array:
	var out: Array = []
	var t: Vector2i = REGIONS[id]["tile"]
	var c := tile_center(t)
	for p: Dictionary in REGIONS[id]["passes"]:
		var side: String = p.get("side", "")
		var beyond: String = by_tile.get(t + side_dir(side), "")
		if beyond == "":
			continue
		var d := side_dir(side)
		var at := float(p.get("at", 0.0))
		var point := c + Vector3(d.x, 0, d.y) * HALF
		if d.x == 0:
			point.x += at
		else:
			point.z += at
		out.append([point, beyond, side, REGIONS[beyond]["name"], float(p.get("width", 6.0))])
	return out
