extends RefCounted
## Loads the game's content from resource files under res://data/ (content
## scope, Phase 1: content defined as Godot resource files, not code).
##
##   data/items/<id>.tres          ItemData   -> items(), the GameState.ITEMS table
##   data/npcs/<town>/<id>.tres    NpcData    -> npcs(town), a town's PEOPLE table;
##                                 npc_talk(town), their lines in towns built from data
##   data/shops/<id>.tres          ShopData   -> shop(id)
##   data/gear/<id>.tres           GearData   -> gear(), Gear.GEAR
##   data/ammo/<id>.tres           AmmoData   -> ammo(), Gear.AMMO
##   data/materials/<id>.tres      MaterialData -> materials(), Gear.MATERIALS
##   data/recipes/<id>.tres        RecipeData -> recipes(), Gear.RECIPES
##   data/quests/<id>.tres         QuestData  -> quests(), Quests.QUESTS
##   data/quests/uniques/<id>.tres QuestData  -> unique_quests(), Quests.UNIQUE_QUESTS
##   data/enemies/<id>.tres        EnemyData  -> enemies(), EnemyFighter.KINDS
##   data/areas/<id>.tres          AreaData   -> areas(), Encounters.AREAS
##   data/party/<id>.tres          MemberData -> members(), GameState.MEMBERS
##   data/chatter/<place>.tres     ChatterData -> chatter(), Chatter.PARTY
##   NpcData.mutters               -> mutters(), Chatter.TOWNSFOLK
##   data/fellowship/<flag>.tres   FellowshipData -> fellowship(place), the town's FELLOWSHIP
##   data/bosses/<id>.tres         BossData   -> loaded by the king's script (boss_gall.gd)
##   data/skills/<id>.tres         SkillData  -> skills(), GameState.SKILLS
##   data/specialties/<id>.tres    SpecialtyData -> specialties(), GameState.SPECIALTIES
##   data/regions/<id>.tres        RegionData -> regions(), WorldTerrain.REGIONS
##   data/dressings/<id>.tres      DressingData -> dressings(), WorldTerrain.DRESSINGS
##   data/places/<id>.tres         PlaceData  -> places(), Places.PLACES (towns and dungeons)
##   data/endings/<id>.tres        EndingData -> endings(), Endings.ENDINGS (the named lead endings)
##   data/ending_tiers/<id>.tres   EndingTierData -> ending_tiers(), Endings.TIERS (rescue tiers)
##   data/waystones/<id>.tres      WaystoneData -> waystones(), Waystones.WAYSTONES (fast travel)
##   data/town_layouts/<id>.tres   TownLayoutData -> town_layout(id), a town's buildings, props, walls, lights and exits
##   data/fish/<id>.tres           FishData   -> fish(), Fishing.FISH (the fishing pool)
##   data/collectibles/<id>.tres   CollectibleData -> collectibles(), Collectibles.ALL (Lost Coins and Empty Jars)
##   data/coin_rewards/<id>.tres   CoinRewardData -> coin_rewards(), Collectibles.REWARDS (Widow Hanna's rewards)
##   data/dungeons/<id>.tres       DungeonData -> dungeons(), Dungeons.DUNGEONS (the dungeon kit: rooms, doors, hazards, lights, enemies, beats)
##   data/scenes/<id>.tres         SceneData  -> scenes(), scene(id): the game script's scenes, made from
##                                 script/ by tools/script_to_scenes.py (never edited by hand)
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


static func enemies() -> Dictionary:
	return table("enemies")


static func areas() -> Dictionary:
	return table("areas")


static func skills() -> Dictionary:
	return table("skills")


static func specialties() -> Dictionary:
	return table("specialties")


## The fishing pool [G]: id -> {material, waters, weight, level}, in order.
static func fish() -> Dictionary:
	return table("fish")


## The world map's regions (one grid tile each) and the looks they wear by act.
static func regions() -> Dictionary:
	return table("regions")


static func dressings() -> Dictionary:
	return table("dressings")


static func places() -> Dictionary:
	return table("places")


## The ten named lead endings, in the matrix's order, and the rescue tiers
## that lie on top of them (story bible, "Branching and endings").
static func endings() -> Dictionary:
	return table("endings")


static func ending_tiers() -> Dictionary:
	return table("ending_tiers")


## Pilgrim's waystones [G]: where each stands, in order of the Travel list.
static func waystones() -> Dictionary:
	return table("waystones")


## The hidden sets' finds (Lost Coins and Empty Jars), in order, and Widow
## Hanna's rewards for coins, in the order she gives them.
static func collectibles() -> Dictionary:
	return table("collectibles")


static func coin_rewards() -> Dictionary:
	return table("coin_rewards")


## Every town layout: id -> TownLayoutData.to_dict().
static func town_layouts() -> Dictionary:
	return table("town_layouts")


## One town's layout (the place file's `layout`), or {} when there is none.
static func town_layout(id: String) -> Dictionary:
	var path := ROOT.path_join("town_layouts").path_join(id + ".tres")
	if id == "" or not ResourceLoader.exists(path):
		return {}
	return load(path).call("to_dict")


## Every dungeon built by the dungeon kit (scenes/dungeon.tscn): id -> DungeonData.to_dict().
static func dungeons() -> Dictionary:
	return table("dungeons")


## Every scene of the game script, in story order: id -> SceneData.to_dict().
static func scenes() -> Dictionary:
	return table("scenes")


## One scene ("04c"), or {} when there is none.
static func scene(id: String) -> Dictionary:
	var path := ROOT.path_join("scenes").path_join(id + ".tres")
	if id == "" or not ResourceLoader.exists(path):
		return {}
	return load(path).call("to_dict")


## Every party member, leads first: id -> MemberData.to_dict().
static func members() -> Dictionary:
	return table("party")


## place -> exchanges, each an Array of [member id, line].
static func chatter() -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join("chatter"))):
		out[String(r.get("id"))] = r.call("to_list")
	return out


## The Fellowship scenes that play at a place, in play order: flag -> to_dict().
static func fellowship(place: String) -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join("fellowship"))):
		if String(r.get("place")) == place:
			out[String(r.get("id"))] = r.call("to_dict")
	return out


## Townsperson id -> the lines they mutter as the party passes, from every
## town under data/npcs/. People with nothing to mutter are left out.
static func mutters() -> Dictionary:
	var out := {}
	var towns := Array(ResourceLoader.list_directory(ROOT.path_join("npcs")))
	towns.sort()
	for t: String in towns:
		if not t.ends_with("/"):
			continue
		for r: Resource in _by_order(load_dir(ROOT.path_join("npcs").path_join(t.trim_suffix("/")))):
			var lines: PackedStringArray = r.get("mutters")
			if not lines.is_empty():
				out[String(r.get("id"))] = Array(lines)
	return out


## id -> [sheet, name, position, persona] for one town, in spawn order.
static func npcs(town: String) -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join("npcs").path_join(town))):
		out[String(r.get("id"))] = r.call("to_row")
	return out


## id -> {"talk", "post", "shares", "mutters"} for one town (NpcData.to_talk()):
## what each townsperson says when the town script has no lines for them.
static func npc_talk(town: String) -> Dictionary:
	var out := {}
	for r: Resource in _by_order(load_dir(ROOT.path_join("npcs").path_join(town))):
		out[String(r.get("id"))] = r.call("to_talk")
	return out


static func shop(id: String) -> Resource:
	var path := ROOT.path_join("shops").path_join(id + ".tres")
	return load(path) if ResourceLoader.exists(path) else null
