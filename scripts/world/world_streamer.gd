extends Node3D
## Streams the world map's regions (content scope, Phase 1): a region is
## built while the party is within LOAD_DIST of its tile and freed once it
## is farther than UNLOAD_DIST, so only the land around the party exists.
## A region is built in steps (Region.steps()), and each frame runs steps
## until BUDGET_USEC is spent, so walking into a new region never stalls a
## frame on the whole build. The region under the party at the start is
## built at once, before the first frame is drawn.

const WorldTerrain := preload("res://scripts/world/world_terrain.gd")

## Metres from the party to a region's tile.
const LOAD_DIST := 28.0
const UNLOAD_DIST := 44.0
## Build time per frame, in microseconds. At least one step always runs.
const BUDGET_USEC := 6000

signal region_built(id: String)
signal region_freed(id: String)

var terrain: WorldTerrain
## id -> Region node, built or being built.
var regions := {}
## Builds in progress: [region node, its steps, the next step's index].
var _queue: Array = []
## For tests and tuning: steps run, frames that ran any, and the longest
## single step (microseconds, and which region and step it was).
var stats := {"steps": 0, "frames": 0, "max_step_usec": 0, "max_step": ""}


func setup(t: WorldTerrain) -> void:
	terrain = t


## Load what is near p and free what is far. Call every frame.
func update(p: Vector3) -> void:
	for id: String in terrain.by_tile.values():
		var dist := WorldTerrain.tile_distance(id, p.x, p.z)
		if dist <= LOAD_DIST and not regions.has(id):
			_start(id)
		elif dist > UNLOAD_DIST and regions.has(id):
			free_region(id)
	# Nearest build first.
	_queue.sort_custom(func(a: Array, b: Array) -> bool:
		return WorldTerrain.tile_distance(a[0].id, p.x, p.z) < WorldTerrain.tile_distance(b[0].id, p.x, p.z))


## Build a region now, in one go (the start, and after the act changes).
func build_now(id: String) -> void:
	if not regions.has(id):
		_start(id)
	for job: Array in _queue.duplicate():
		if job[0].id == id:
			while not _run_step(job):
				pass


func is_built(id: String) -> bool:
	return regions.has(id) and regions[id].is_built


func loaded_ids() -> Array:
	var out := regions.keys()
	out.sort()
	return out


func building() -> bool:
	return not _queue.is_empty()


func free_region(id: String) -> void:
	if not regions.has(id):
		return
	var r: Node3D = regions[id]
	_queue = _queue.filter(func(job: Array) -> bool: return job[0] != r)
	regions.erase(id)
	r.queue_free()
	region_freed.emit(id)


## Free every region (the act changed: everything is dressed again).
func clear() -> void:
	for id: String in regions.keys():
		free_region(id)


func _start(id: String) -> void:
	var script: Script = WorldTerrain.BUILDERS.get(WorldTerrain.REGIONS[id]["builder"], null)
	if script == null:
		push_error("region %s names no known builder" % id)
		return
	var r = script.new()
	r.setup(id, WorldTerrain.REGIONS[id], terrain.dressing_of(id), terrain)
	add_child(r)
	regions[id] = r
	_queue.append([r, r.steps(), 0])


## Run the job's next step. True when the region is finished.
func _run_step(job: Array) -> bool:
	var r = job[0]
	var list: Array[Callable] = job[1]
	var i: int = job[2]
	if i < list.size():
		var t0 := Time.get_ticks_usec()
		list[i].call()
		stats["steps"] = int(stats["steps"]) + 1
		var took := Time.get_ticks_usec() - t0
		if took > int(stats["max_step_usec"]):
			stats["max_step_usec"] = took
			stats["max_step"] = "%s.%s" % [r.id, list[i].get_method()]
		i += 1
		if not r.more.is_empty():
			var added: Array = r.more.duplicate()
			r.more.clear()
			for k in added.size():
				list.insert(i + k, added[k])
		job[2] = i
	if i >= list.size():
		_queue.erase(job)
		r.finish()
		region_built.emit(r.id)
		return true
	return false


func _process(_delta: float) -> void:
	if _queue.is_empty():
		return
	stats["frames"] = int(stats["frames"]) + 1
	var t0 := Time.get_ticks_usec()
	while not _queue.is_empty():
		_run_step(_queue[0])
		if Time.get_ticks_usec() - t0 >= BUDGET_USEC:
			break
