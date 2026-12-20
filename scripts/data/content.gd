extends RefCounted
## Loads the game's content from resource files under res://data/ (content
## scope, Phase 1: content defined as Godot resource files, not code).
##
##   data/items/<id>.tres          ItemData   -> items(), the GameState.ITEMS table
##   data/npcs/<town>/<id>.tres    NpcData    -> npcs(town), a town's PEOPLE table
##   data/shops/<id>.tres          ShopData   -> shop(id)
##
## Adding a file adds the content; no code changes. Lists use
## ResourceLoader.list_directory, which also works in exported builds where
## text resources are remapped to binary.

const ROOT := "res://data"


## Every resource directly in a folder, loaded, sorted by file name.
static func load_dir(path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	if not DirAccess.dir_exists_absolute(path):
		return out
	var names := Array(ResourceLoader.list_directory(path))
	names.sort()
	for f: String in names:
		if f.ends_with("/"):
			continue
		var r := load(path.path_join(f))
		if r != null:
			out.append(r)
	return out


static func _by_order(list: Array[Resource]) -> Array[Resource]:
	var sorted: Array[Resource] = list.duplicate()
	sorted.sort_custom(func(a: Resource, b: Resource) -> bool:
		return int(a.get("order")) < int(b.get("order")))
	return sorted


## id -> {name, desc, price, and hp / vigor / revive}, in menu order.
static func items() -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join("items"))):
		out[String(r.get("id"))] = r.call("to_dict")
	return out


## id -> [sheet, name, position, persona] for one town, in spawn order.
static func npcs(town: String) -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join("npcs").path_join(town))):
		out[String(r.get("id"))] = r.call("to_row")
	return out


static func shop(id: String) -> Resource:
	var path := ROOT.path_join("shops").path_join(id + ".tres")
	return load(path) if ResourceLoader.exists(path) else null
