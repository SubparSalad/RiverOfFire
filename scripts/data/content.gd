extends RefCounted
## Loads the game's content from resource files under res://data/ (content
## scope, Phase 1: content defined as Godot resource files, not code).
##
##   data/items/<id>.tres          ItemData   -> items(), the GameState.ITEMS table
##   data/npcs/<town>/<id>.tres    NpcData    -> npcs(town), a town's PEOPLE table
##   data/shops/<id>.tres          ShopData   -> shop(id)
##   data/gear/<id>.tres           GearData   -> gear(), Gear.GEAR
##   data/ammo/<id>.tres           AmmoData   -> ammo(), Gear.AMMO
##   data/materials/<id>.tres      MaterialData -> materials(), Gear.MATERIALS
##   data/recipes/<id>.tres        RecipeData -> recipes(), Gear.RECIPES
##   data/quests/<id>.tres         QuestData  -> quests(), Quests.QUESTS
##   data/quests/uniques/<id>.tres QuestData  -> unique_quests(), Quests.UNIQUE_QUESTS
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


## Every file in data/<folder>/ as id -> to_dict(), in order.
static func table(folder: String) -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join(folder))):
		out[String(r.get("id"))] = r.call("to_dict")
	return out


## id -> {name, desc, price, and hp / vigor / revive}, in menu order.
static func items() -> Dictionary:
	return table("items")


static func gear() -> Dictionary:
	return table("gear")


static func ammo() -> Dictionary:
	return table("ammo")


static func materials() -> Dictionary:
	return table("materials")


static func recipes() -> Dictionary:
	return table("recipes")


static func quests() -> Dictionary:
	return table("quests")


static func unique_quests() -> Dictionary:
	return table("quests/uniques")


## id -> [sheet, name, position, persona] for one town, in spawn order.
static func npcs(town: String) -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join("npcs").path_join(town))):
		out[String(r.get("id"))] = r.call("to_row")
	return out


static func shop(id: String) -> Resource:
	var path := ROOT.path_join("shops").path_join(id + ".tres")
	return load(path) if ResourceLoader.exists(path) else null
