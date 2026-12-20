extends Node
## Headless smoke test for the vertical slice. Run with:
##   godot --headless --path . res://tests/smoke.tscn
## Exits 0 when every check passes, 1 otherwise. CI also fails on any
## "SCRIPT ERROR" in the log, so runtime errors are caught even when a check
## still passes.

const FieldScene := preload("res://scenes/field.tscn")
const BattleScene := preload("res://scenes/battle.tscn")
const TownScene := preload("res://scenes/town.tscn")
const WorldScene := preload("res://scenes/world_map.tscn")
const TownScript := preload("res://scripts/town/town.gd")
const WorldScript := preload("res://scripts/world/world_map.gd")
const WorldTerrain := preload("res://scripts/world/world_terrain.gd")
const WorldStreamer := preload("res://scripts/world/world_streamer.gd")
const Places := preload("res://scripts/data/places.gd")
const CampMenu := preload("res://scripts/ui/camp_menu.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const EnvBuilder := preload("res://scripts/visual/env_builder.gd")
const Gear := preload("res://scripts/data/gear.gd")
const EnemyFighter := preload("res://scripts/battle/enemy_fighter.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")
const ChatterData := preload("res://scripts/data/chatter.gd")
const DungeonScene := preload("res://scenes/dungeon.tscn")
const Dungeons := preload("res://scripts/data/dungeons.gd")
const DungeonBuilder := preload("res://scripts/field/dungeon_builder.gd")

const SCRIPTS := [
	"res://scripts/main.gd",
	"res://scripts/autoload/game_state.gd",
	"res://scripts/autoload/input_setup.gd",
	"res://scripts/autoload/graphics.gd",
	"res://scripts/autoload/sfx.gd",
	"res://scripts/visual/pixel_art.gd",
	"res://scripts/visual/sprite_rig.gd",
	"res://scripts/visual/env_builder.gd",
	"res://scripts/visual/seraph_veil.gd",
	"res://scripts/field/field.gd",
	"res://scripts/field/field_walker.gd",
	"res://scripts/field/field_enemy.gd",
	"res://scripts/battle/battle.gd",
	"res://scripts/battle/combatant.gd",
	"res://scripts/battle/party_fighter.gd",
	"res://scripts/battle/enemy_fighter.gd",
	"res://scripts/battle/boss_gall.gd",
	"res://scripts/battle/projectile.gd",
	"res://scripts/ui/battle_hud.gd",
	"res://scripts/ui/prayer_ring.gd",
	"res://scripts/ui/ui_theme.gd",
	"res://scripts/ui/camp_menu.gd",
	"res://scripts/autoload/ai_dialogue.gd",
	"res://scripts/town/town.gd",
	"res://scripts/town/npc.gd",
	"res://scripts/world/world_map.gd",
	"res://scripts/world/world_terrain.gd",
	"res://scripts/world/world_streamer.gd",
	"res://scripts/world/region.gd",
	"res://scripts/world/regions/dry_river.gd",
	"res://scripts/world/regions/lake.gd",
	"res://scripts/world/regions/tombs.gd",
	"res://scripts/data/gear.gd",
	"res://scripts/data/quests.gd",
	"res://scripts/data/encounters.gd",
	"res://scripts/visual/fx.gd",
	"res://scripts/visual/portraits.gd",
	"res://scripts/ui/minimap.gd",
	"res://scripts/ui/chatter.gd",
	"res://scripts/data/chatter.gd",
	"res://scripts/data/content.gd",
	"res://scripts/data/res/item_data.gd",
	"res://scripts/data/res/npc_data.gd",
	"res://scripts/data/res/shop_data.gd",
	"res://scripts/data/res/gear_data.gd",
	"res://scripts/data/res/ammo_data.gd",
	"res://scripts/data/res/material_data.gd",
	"res://scripts/data/res/recipe_data.gd",
	"res://scripts/data/res/quest_data.gd",
	"res://scripts/data/res/enemy_data.gd",
	"res://scripts/data/res/area_data.gd",
	"res://scripts/data/res/member_data.gd",
	"res://scripts/data/res/chatter_data.gd",
	"res://scripts/data/res/fellowship_data.gd",
	"res://scripts/data/res/boss_data.gd",
	"res://scripts/data/res/skill_data.gd",
	"res://scripts/data/res/specialty_data.gd",
	"res://scripts/data/res/region_data.gd",
	"res://scripts/data/res/dressing_data.gd",
	"res://scripts/data/res/place_data.gd",
	"res://scripts/data/res/town_layout_data.gd",
	"res://scripts/data/places.gd",
	"res://scripts/ui/flame_cursor.gd",
	"res://scripts/data/res/ending_data.gd",
	"res://scripts/data/res/ending_tier_data.gd",
	"res://scripts/data/endings.gd",
	"res://scripts/ui/ending_viewer.gd",
	"res://scripts/ui/objective_marker.gd",
	"res://scripts/data/res/fish_data.gd",
	"res://scripts/data/fishing.gd",
	"res://scripts/ui/fishing.gd",
	"res://scripts/field/dungeon.gd",
	"res://scripts/field/dungeon_builder.gd",
	"res://scripts/data/dungeons.gd",
	"res://scripts/data/res/dungeon_data.gd",
	"res://scripts/data/res/scene_data.gd",
	"res://scripts/story/scene_runner.gd",
]

var failures: Array[String] = []
var checks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.auto_advance = true
	# Random encounters are tested on their own; walks elsewhere stay calm.
	GameState.encounters_enabled = false
	await get_tree().process_frame
	_test_scripts_load()
	_test_content()
	_test_content_links()
	_test_input_map()
	_test_pixel_art()
	_test_act_palette_swap()
	_test_party_look()
	_test_portraits()
	_test_ui_frames()
	await _test_flame_cursor()
	_test_fonts()
	_test_items_and_saves()
	await _test_camp_menu()
	await _test_endings()
	await _test_dialogue_flow()
	await _test_scenes()
	await _test_town()
	await _test_town_layout()
	await _test_recruit_fellowship()
	await _test_world_map()
	await _test_world_streaming()
	await _test_waystones()
	await _test_harrowmere()
	await _test_collectibles()
	await _test_fellowship_act1()
	await _test_field()
	await _test_objective_marker()
	await _test_dungeon_kit()
	_test_gear_and_crafting()
	_test_skills()
	await _test_act1_crafts()
	await _test_quests_and_recruits()
	await _test_random_encounters()
	await _test_enemy_classes()
	await _test_uniques()
	await _test_recruits_in_battle()
	await _test_core_combat()
	await _test_party_ai()
	await _test_boss_battle()
	await _test_auto_battle()
	await _test_pixel_font()
	await _test_boss_balance()
	Engine.time_scale = 1.0
	print("")
	print("SMOKE: %d checks, %d failed" % [checks, failures.size()])
	for f in failures:
		print("  FAILED: ", f)
	get_tree().quit(1 if failures.size() > 0 else 0)


func check(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("  ok    ", what)
	else:
		print("  FAIL  ", what)
		failures.append(what)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func wait_until(cond: Callable, timeout: float) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(timeout * 1000.0):
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


# --- tests ------------------------------------------------------------------------

## Content scope, Phase 1: items, townsfolk and shops are resource files under
## res://data, and the game reads them exactly as it read the old tables.
func _test_content() -> void:
	print("[content files]")
	const Content := preload("res://scripts/data/content.gd")
	var files := 0
	var bad: Array[String] = []
	var dirs: Array[String] = [Content.ROOT]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for f in ResourceLoader.list_directory(d):
			if f.ends_with("/"):
				dirs.append(d.path_join(f.trim_suffix("/")))
				continue
			files += 1
			var r := load(d.path_join(f))
			var id: String = String(r.get("id")) if r != null else ""
			var src: String = String(r.get("source")) if r != null else ""
			if r == null or r.get_script() == null or id != f.get_basename() \
					or not (src.contains("[S]") or src.contains("[T]") or src.contains("[G]")):
				bad.append(d.path_join(f))
	check(files >= 131 and bad.is_empty(), "%d content files load, each id matches its file and carries a source tag (bad: %s)" % [files, bad])
	var expected := {
		"bread": {"name": "Barley Loaf", "desc": "Restores 160 HP to one ally.", "price": 12, "hp": 160},
		"balm": {"name": "Balm of Gilead", "desc": "Restores 450 HP to one ally.", "price": 40, "hp": 450},
		"oil": {"name": "Lamp Oil", "desc": "Restores 40 Vigor or Battery.", "price": 25, "vigor": 40},
		"myrrh": {"name": "Myrrh", "desc": "Raises a fallen ally with half their HP.", "price": 90, "revive": 0.5},
	}
	# The four first items keep their numbers and lead the menu; the Act I
	# crafts' items follow them (checked in _test_act1_crafts).
	var first_items: Array = GameState.ITEMS.keys().slice(0, expected.size())
	var same_items := first_items == expected.keys()
	for k: String in expected:
		same_items = same_items and GameState.ITEMS.get(k, {}) == expected[k]
	check(same_items, "the item files give the same items, numbers and menu order as before (%s)" % [first_items])
	var people := Content.npcs("bethabara")
	check(people.keys() == ["miriam", "hosea", "lydia", "bram", "joss", "pell", "ezra"], "Bethabara's townsfolk load in spawn order (%s)" % [people.keys()])
	var miriam: Array = people.get("miriam", [])
	var mpos: Vector3 = miriam[2] if miriam.size() == 4 else Vector3.INF
	check(miriam.size() == 4 and miriam[0] == "npc_elder" and miriam[1] == "Elder Miriam"
		and mpos.is_equal_approx(Vector3(11, 0, -6)) and String(miriam[3]).begins_with("Elder Miriam"),
		"a townsperson file keeps sheet, name, place and persona")
	var shop := Content.shop("lydia")
	var stock: PackedStringArray = shop.get("stock") if shop else PackedStringArray()
	var stocked := true
	for iid in stock:
		stocked = stocked and not GameState.shop_entry(iid).is_empty()
	check(shop != null and String(shop.get("title")) == "Lydia's Stall" and Array(stock).slice(0, 4) == ["bread", "balm", "oil", "myrrh"] and stocked,
		"Lydia's stall stocks its four items first, and every item or priced material in its file is known (%s)" % [stock])
	check(Content.load_dir("res://data/nowhere").is_empty() and Content.shop("nowhere") == null, "missing content is empty, not an error")
	# Gear, ammo, materials, recipes and quests: same ids, same order, same fields.
	const Quests := preload("res://scripts/data/quests.gd")
	var orders := {
		"gear": [Gear.GEAR.keys(), ["phase_blade", "tempered_blade", "shepherds_staff", "olive_staff", "almond_rod", "reed_bow", "yew_longbow", "scrap_satchel", "rig_satchel", "rope_girdle", "leather_girdle", "quilted_jerkin", "scale_coat", "sandals", "pilgrim_boots", "wicker_buckler", "oxhide_shield", "felt_cap", "bronze_helm", "olive_token", "sabbath_stone", "pedometer_charm", "humility_band", "patience_band"]],
		"ammo": [Gear.AMMO.keys(), ["river_stone", "flint_stone", "iron_stone", "reed_arrow", "barbed_arrow", "fire_arrow", "scrap_bomb", "powder_bomb"]],
		"materials": [Gear.MATERIALS.keys(), ["iron_scrap", "jackal_hide", "reed_bundle", "flint", "locust_wing", "ash_cloth"]],
		"recipes": [Gear.RECIPES.keys(), ["barbed_arrows", "fire_arrows", "flint_stones", "iron_shot", "powder_kegs", "leather_girdle", "pilgrim_boots", "bronze_helm", "almond_rod"]],
		"quests": [Quests.QUESTS.keys(), ["expedition", "the_seal", "lost_ewe", "pells_junk_run", "tamsins_trail", "tobins_trail", "mending_nets", "locust_season", "man_at_the_tombs"]],
		"uniques": [Quests.UNIQUE_QUESTS.keys(), ["u_waited", "u_tally", "u_again", "u_grinder"]],
	}
	# Gear, materials and recipes keep their old entries first; the Act I
	# crafts add theirs after (checked in _test_act1_crafts).
	for k: String in orders:
		var loaded: Array = orders[k][0]
		if k in ["gear", "materials", "recipes"]:
			loaded = loaded.slice(0, (orders[k][1] as Array).size())
		check(loaded == orders[k][1], "%s load from their files in the old order (%d)" % [k, (orders[k][0] as Array).size()])
	check(Gear.GEAR.get("olive_staff", {}) == {"name": "Olivewood Staff", "slot": "weapon", "user": "ilka", "tier": "fine", "atk": 5, "faith": 4,
		"price": 240, "desc": "Hard, oily, grown on the slopes above Bethabara. [G]"}, "a gear file keeps every field and stat")
	check(Gear.GEAR.get("phase_blade", {}).get("atk", -1) == 0 and not Gear.GEAR.get("rope_girdle", {}).has("user"),
		"zero stats survive and shared gear has no user")
	check(is_equal_approx(float(Gear.GEAR.get("sabbath_stone", {}).get("prayer_gain", 0.0)), 0.25), "float stats survive")
	check(Gear.AMMO.get("river_stone", {}) == {"name": "River Stones", "user": "ilka", "infinite": true, "power": 1.0, "ward": 1.0,
		"desc": "Smooth stones from the brook (1 Sam 17:40). [S] reference"}, "an ammo file keeps its fields, with no price when infinite")
	check(Gear.RECIPES.get("almond_rod", {}) == {"craft": "Smithing", "makes": ["almond_rod", 1], "needs": {"ash_cloth": 2, "locust_wing": 2, "iron_scrap": 2}, "level": 3},
		"a recipe file keeps craft, product, needs and the specialty level it needs")
	var ewe: Dictionary = Quests.QUESTS.get("lost_ewe", {})
	check(ewe.get("kind", "") == "optional" and ewe.get("stages", []) is Array and (ewe.get("stages", []) as Array).size() == 2,
		"a quest file gives its stages as an Array")
	check(Quests.UNIQUE_QUESTS.get("u_tally", {}) == {"title": "Tally", "hint": "Something counts every step taken outside the walls."},
		"a Unique's log entry keeps title and hint")

	# Enemies, encounter areas, party members and chatter.
	const Encounters := preload("res://scripts/data/encounters.gd")
	var orders2 := {
		"enemies": [EnemyFighter.KINDS.keys(), ["drone", "spirit", "jackal", "warder", "locust", "inquisitor", "u_waited", "u_tally", "u_again", "u_grinder", "sentry_drone", "fire_drone"]],
		"areas": [Encounters.AREAS.keys(), ["valley", "crater_rim", "gates", "lake_shore", "tombs"]],
		"regions": [WorldTerrain.REGIONS.keys(), ["dry_river", "lake", "tombs"]],
		"dressings": [WorldTerrain.DRESSINGS.keys(), ["full", "dry", "dust", "living"]],
		"places": [Places.PLACES.keys(), ["bethabara", "gates", "harrowmere", "daystar"]],
		"dungeons": [Dungeons.DUNGEONS.keys(), ["daystar"]],
		"town layouts": [Content.town_layouts().keys(), ["bethabara", "harrowmere"]],
		"members": [GameState.MEMBERS.keys(), ["rhys", "ilka", "tamsin", "pell"]],
		"recruits": [GameState.RECRUITS.keys(), ["tamsin", "pell"]],
		"chatter places": [ChatterData.PARTY.keys(), ["town", "world", "gates"]],
		"skills": [GameState.SKILLS.keys(), ["mineralogy", "concord_tech", "color_sense", "hammer_and_anvil", "needle_and_loom", "tools_and_wiring"]],
		"specialties": [GameState.SPECIALTIES.keys(), ["smithing", "weaving", "engineering"]],
	}
	for k: String in orders2:
		var loaded2: Array = orders2[k][0]
		if k in ["skills", "specialties"]:
			loaded2 = loaded2.slice(0, (orders2[k][1] as Array).size())
		check(loaded2 == orders2[k][1], "%s load from their files in the old order (%s)" % [k, orders2[k][0]])
	check(EnemyFighter.KINDS.get("jackal", {}) == {"name": "Jackal", "family": "beast", "ai": "lunger", "hp": 110, "atk": 30, "def": 2,
		"speed": 5.0, "exp": 22, "pips": 1, "hover": 0.0, "lunge_speed": 11.0, "windup": 28, "money": [2, 6],
		"drops": [["jackal_hide", 0.45], ["reed_bundle", 0.2]]}, "an enemy file keeps every number, its money and drops")
	var drone: Dictionary = EnemyFighter.KINDS.get("drone", {})
	check(not drone.has("sheet") and not drone.has("windup") and not drone.has("unique") and not drone.has("tint")
		and not drone.has("start") and not drone.has("humanoid"), "unset optional enemy fields stay out, so defaults hold")
	var tally: Dictionary = EnemyFighter.KINDS.get("u_tally", {})
	var tint: Color = tally.get("tint", Color.WHITE)
	check(tally.get("unique", false) and tally.get("sheet", "") == "drone" and tint.is_equal_approx(Color(1.0, 0.86, 0.45))
		and tally.get("start", "") == "Ten thousand steps. You're looking for something." and tally.get("end", "") == "Ten thousand and one.",
		"a Unique's file keeps its sheet, tint and barks")
	var valley: Dictionary = Encounters.AREAS.get("valley", {})
	var forms: Array = valley.get("formations", [])
	check(valley.get("level", 0) == 10 and forms.size() == 7 and forms[0] == {"w": 30, "enemies": ["jackal", "jackal"]}
		and forms[6] == {"w": 5, "enemies": ["warder@leader", "drone", "warder"], "rare": true},
		"an area file keeps its level and weighted formations")
	var beth: Dictionary = Places.PLACES.get("bethabara", {})
	var gates: Dictionary = Places.PLACES.get("gates", {})
	check(beth.get("name", "") == "Bethabara" and beth.get("map_label", "") == "Bethabara" and beth.get("inn_cost", 0) == 10
		and beth.get("shop", "") == "lydia" and beth.get("npcs", "") == "bethabara" and beth.get("fellowship", "") == "bethabara_inn"
		and beth.get("location", "") == "town" and beth.get("area", "x") == "" and TownScript.INN_COST == 10,
		"Bethabara's place file keeps its name, inn price, shop, townsfolk and Fellowship scenes")
	check(gates.get("map_label", "") == "Harrowmere Crater" and gates.get("location", "") == "gates" and gates.get("area", "") == "gates"
		and gates.get("quest", "") == "expedition" and gates.get("quest_stage", 0) == 2 and gates.get("arrive", Vector3.ZERO) == GameState.START_POS,
		"the Gates' place file keeps its crater entrance, encounter area and the quest stage it sets")
	var sizes := forms.map(func(f: Dictionary) -> int: return (f["enemies"] as Array).size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 30:
		Encounters.pick("valley", rng).append("x")
	check(forms.map(func(f: Dictionary) -> int: return (f["enemies"] as Array).size()) == sizes, "a picked formation is a copy")
	GameState.new_game()
	var rhys: Dictionary = GameState.party.get("rhys", {})
	check(GameState.party.keys() == ["rhys", "ilka"] and Array(GameState.party_order) == ["rhys", "ilka"],
		"a new game starts with the founding members, leads first")
	check(rhys.get("name", "") == "Rhys Kade" and rhys.get("title", "") == "Concord Ensign" and rhys.get("max_hp", 0) == 320
		and rhys.get("atk", 0) == 24 and rhys.get("def", 0) == 12 and rhys.get("faith", 0) == 14 and is_equal_approx(float(rhys.get("speed", 0.0)), 6.0)
		and rhys.get("max_vigor", 0) == 80 and rhys.get("gifts", []) == ["wisdom"] and rhys.get("art_resource", "") == "battery"
		and rhys.get("tactic", "") == "attack_nearest" and rhys.get("level", 0) == 12 and rhys.get("ward_pips", 0) == 3,
		"Rhys's file gives the same starting stats as before")
	check(rhys.get("equip", {}) == {"weapon": "phase_blade", "breastplate": "quilted_jerkin", "shoes": "sandals"}
		and GameState.party["ilka"]["equip"] == {"weapon": "shepherds_staff", "belt": "rope_girdle", "shoes": "sandals"},
		"starting equipment comes from the member files")
	(GameState.party["ilka"]["gifts"] as Array).append("x")
	(GameState.party["ilka"]["equip"] as Dictionary)["charm"] = "x"
	check(GameState.MEMBERS["ilka"]["gifts"] == ["healing", "laying_on_hands", "discernment"]
		and not (GameState.MEMBERS["ilka"]["starting"] as Dictionary).has("charm"), "changing a member in play leaves their file's data alone")
	GameState.recruit("pell")
	var pell: Dictionary = GameState.party.get("pell", {})
	check(pell.get("title", "") == "Salvage Scavenger" and pell.get("equip", {}) == {"weapon": "scrap_satchel", "shoes": "sandals", "helmet": "felt_cap"}
		and pell.get("ammo", "") != "", "a recruit joins from their file, with starting gear and their endless ammo")
	GameState.new_game()
	var world_lines: Array = ChatterData.PARTY.get("world", [])
	check((ChatterData.PARTY.get("town", []) as Array).size() == 6 and world_lines.size() == 8 and (ChatterData.PARTY.get("gates", []) as Array).size() == 6
		and world_lines[0][2] == ["ilka", "Both. Matthew twelve, forty-three."], "chatter files keep every exchange in order")
	check(ChatterData.TOWNSFOLK.size() == 7 and ChatterData.TOWNSFOLK.get("bram", []) == ["Ninety-nine... ninety-nine...", "Mam'll be home soon."],
		"townsfolk mutters come from their own files (%d)" % ChatterData.TOWNSFOLK.size())
	# Fellowship scenes and the Porter's numbers.
	var inn := Content.fellowship("bethabara_inn")
	var first: Dictionary = inn.get("fellowship_inn", {})
	check(inn.keys() == ["fellowship_inn", "fellowship_pell_1", "fellowship_tamsin_1"], "the inn's Fellowship scenes load in play order (%s)" % [inn.keys()])
	check(first.get("member", "") == "ilka" and first.get("with", "") == "rhys" and first.get("resolve", 0) == 5 and first.get("affection", 0) == 3
		and (first.get("lines", []) as Array).size() == 6 and first["lines"][1] == ["Ilka", "You eat like a soldier. Elbows out, guarding the bowl."]
		and String(first.get("situation", "")).begins_with("Late at night by the inn's fire"),
		"the first night's scene keeps its pair, Resolve +5, Affection +3 and its lines word for word")
	check(Content.fellowship("nowhere").is_empty(), "a place with no scenes has none")
	const BossGall := preload("res://scripts/battle/boss_gall.gd")
	var n := BossGall.NUM
	check(n != null and n.name == "Taddeus Gall" and n.hp == 1800 and n.atk == 34 and n.defense == 6 and n.pips == 10 and n.experience == 600
		and is_equal_approx(n.speed, 1.9) and is_equal_approx(n.poise, 0.85) and is_equal_approx(n.expose_time, 25.0),
		"the Porter's file keeps his HP, attack, defence, Ward, EXP and exposure time")
	check(n != null and Array(n.shut_interval) == [24.0, 20.0, 16.0] and Array(n.shut_hits) == [6, 7, 8] and is_equal_approx(n.shut_channel, 4.5)
		and is_equal_approx(n.shut_first, 10.0) and is_equal_approx(n.shut_phase_cap, 6.0) and n.windup == Vector2i(44, 62)
		and n.beat.size() == 3 and n.beat[0].is_equal_approx(Vector2(1.8, 2.8)) and n.beat[2].is_equal_approx(Vector2(1.0, 1.6))
		and is_equal_approx(n.phase3_haste, 1.2), "the Porter's file keeps his phase timings")
	check(n != null and is_equal_approx(n.hook_reach, 4.6) and is_equal_approx(n.hook_arc, 170.0) and is_equal_approx(n.hook_power, 1.3)
		and is_equal_approx(n.hook_ward, 35.0) and is_equal_approx(n.hook_notice, 5.5) and is_equal_approx(n.chain_ward, 50.0)
		and is_equal_approx(n.chain_speed, 24.0) and is_equal_approx(n.chain_min_range, 4.0) and Array(n.chain_cooldown) == [5.0, 5.0, 3.5]
		and is_equal_approx(n.slam_power, 2.6) and is_equal_approx(n.slam_ward, 80.0), "the Porter's file keeps the power of each move")


## Content files point at each other by id. A writer editing one file should
## hear about a broken link here, not from a crash in a fight.
func _test_content_links() -> void:
	print("[content links]")
	const Content := preload("res://scripts/data/content.gd")
	const Encounters := preload("res://scripts/data/encounters.gd")
	const Quests := preload("res://scripts/data/quests.gd")
	var known_loot := {}
	for table: Dictionary in [Gear.GEAR, Gear.AMMO, Gear.MATERIALS, GameState.ITEMS]:
		for k: String in table:
			known_loot[k] = true
	var bad: Array[String] = []
	for area: String in Encounters.AREAS:
		for f: Dictionary in Encounters.AREAS[area]["formations"]:
			if int(f.get("w", 0)) <= 0 or (f.get("enemies", []) as Array).is_empty():
				bad.append("%s: empty or weightless formation" % area)
			for k: String in f.get("enemies", []):
				var parts := k.split("@")
				if not EnemyFighter.KINDS.has(parts[0]) or (parts.size() > 1 and not EnemyFighter.TIERS.has(parts[1])):
					bad.append("%s: %s" % [area, k])
	check(bad.is_empty(), "every formation names known enemies and tiers (bad: %s)" % [bad])
	bad.clear()
	var sheets_ok := true
	for k: String in EnemyFighter.KINDS:
		var e: Dictionary = EnemyFighter.KINDS[k]
		sheets_ok = sheets_ok and PixelArt.sheet(e.get("sheet", k)).has("albedo")
		var money: Array = e.get("money", [])
		if money.size() != 2 or int(money[0]) > int(money[1]):
			bad.append("%s: money" % k)
		for d: Array in e.get("drops", []):
			if d.size() != 2 or not known_loot.has(d[0]) or float(d[1]) <= 0.0 or float(d[1]) > 1.0:
				bad.append("%s: drop %s" % [k, d])
		if e.get("unique", false) and not Quests.UNIQUE_QUESTS.has(k):
			bad.append("%s: Unique with no quest log entry" % k)
	check(sheets_ok, "every enemy file names a sprite sheet that exists")
	check(bad.is_empty(), "every enemy drops known loot, has a money range, and each Unique has a log entry (bad: %s)" % [bad])
	bad.clear()
	for id: String in GameState.MEMBERS:
		var m: Dictionary = GameState.MEMBERS[id]
		for slot: String in m["starting"]:
			var gid: String = m["starting"][slot]
			var g: Dictionary = Gear.GEAR.get(gid, {})
			if g.is_empty() or g["slot"] != slot or String(g.get("user", id)) != id:
				bad.append("%s: %s %s" % [id, slot, gid])
		for gift: String in m["gifts"]:
			if not GameState.GIFTS.has(gift):
				bad.append("%s: gift %s" % [id, gift])
		if not GameState.TACTICS.has(m["tactic"]) or not ["vigor", "battery"].has(m["art_resource"]):
			bad.append("%s: tactic or art resource" % id)
	check(bad.is_empty(), "every member starts with gear of the right slot and owner, known gifts and a known tactic (bad: %s)" % [bad])
	bad.clear()
	for place: String in ChatterData.PARTY:
		for ex: Array in ChatterData.PARTY[place]:
			for line: Array in ex:
				if line.size() != 2 or not GameState.MEMBERS.has(line[0]) or String(line[1]).strip_edges() == "":
					bad.append("%s: %s" % [place, line])
	for id: String in ChatterData.TOWNSFOLK:
		for line: String in ChatterData.TOWNSFOLK[id]:
			if line.strip_edges() == "":
				bad.append("empty mutter for %s" % id)
	check(bad.is_empty(), "every chatter line has a party speaker and words (bad: %s)" % [bad])
	bad.clear()
	for flag: String in TownScript.FELLOWSHIP:
		var sc: Dictionary = TownScript.FELLOWSHIP[flag]
		if not GameState.MEMBERS.has(sc["member"]) or not GameState.MEMBERS.has(sc["with"]) or sc["member"] == sc["with"] \
				or (sc["lines"] as Array).is_empty():
			bad.append(flag)
	check(bad.is_empty(), "every Fellowship scene is about two party members and has lines (bad: %s)" % [bad])
	bad.clear()
	for spec: String in GameState.SPECIALTIES:
		for sid: String in GameState.SPECIALTIES[spec]["skills"]:
			if not GameState.SKILLS.has(sid):
				bad.append("%s needs unknown skill %s" % [spec, sid])
	for rid: String in Gear.RECIPES:
		var lv := int(Gear.RECIPES[rid].get("level", 0))
		if GameState.specialty_of(String(Gear.RECIPES[rid]["craft"])) == "" or lv < 1 or lv > GameState.SKILL_MAX:
			bad.append("recipe %s" % rid)
	for id: String in GameState.MEMBERS:
		for sid: String in GameState.MEMBERS[id]["skills"]:
			var r := int(GameState.MEMBERS[id]["skills"][sid])
			if not GameState.SKILLS.has(sid) or r < 0 or r > GameState.SKILL_MAX:
				bad.append("%s: skill %s" % [id, sid])
	for sid: String in GameState.SKILLS:
		if not ["hp", "atk", "def", "faith", "speed", ""].has(GameState.SKILLS[sid]["stat"]):
			bad.append("skill %s raises an unknown stat" % sid)
	check(bad.is_empty(), "every specialty needs known skills, every recipe a known specialty and level, every member known skills (bad: %s)" % [bad])
	bad.clear()
	var tiles := {}
	const OPPOSITE := {"north": "south", "south": "north", "east": "west", "west": "east"}
	for id: String in WorldTerrain.REGIONS:
		var r: Dictionary = WorldTerrain.REGIONS[id]
		if not Encounters.AREAS.has(r["area"]) or not WorldTerrain.BUILDERS.has(r["builder"]):
			bad.append("%s: area or builder" % id)
		if (r["dressings"] as Array).size() != 5 or (r["dressings"] as Array).any(func(x: String) -> bool: return not WorldTerrain.DRESSINGS.has(x)):
			bad.append("%s: needs a known dressing for each of the 5 acts" % id)
		if tiles.has(r["tile"]):
			bad.append("%s: shares tile %s" % [id, r["tile"]])
		tiles[r["tile"]] = id
	for id: String in WorldTerrain.REGIONS:
		var r: Dictionary = WorldTerrain.REGIONS[id]
		for p: Dictionary in r["passes"]:
			var side: String = p.get("side", "")
			var beyond: String = tiles.get((r["tile"] as Vector2i) + WorldTerrain.side_dir(side), "")
			var at := float(p.get("at", 999.0))
			var width := float(p.get("width", 0.0))
			# A pass stays clear of the tile's corners, where two walls meet.
			if beyond == "" or absf(at) + width + WorldTerrain.SHOULDER > 50.0 or width < 3.0:
				bad.append("%s: pass %s" % [id, p])
				continue
			var back := 0
			for q: Dictionary in WorldTerrain.REGIONS[beyond]["passes"]:
				if q.get("side", "") == OPPOSITE.get(side, "") and is_equal_approx(float(q.get("at", 0.0)), at) \
						and is_equal_approx(float(q.get("width", 0.0)), width):
					back += 1
			if back != 1:
				bad.append("%s: pass %s has no matching pass in %s" % [id, side, beyond])
	check(bad.is_empty(), "every region names a known area, builder and a dressing per act, and each pass is listed on both sides (bad: %s)" % [bad])
	bad.clear()
	for id: String in Places.PLACES:
		var pl: Dictionary = Places.PLACES[id]
		var reg: Dictionary = WorldTerrain.REGIONS.get(pl["region"], {})
		# A story dungeon off the map (the Daystar, in the sky) has no
		# region: it needs its own data/dungeons/ file instead.
		var off_map: bool = pl["region"] == "" and pl["kind"] == "dungeon"
		if off_map:
			if pl["location"] != "dungeon" or _dungeon_of_place(id).is_empty():
				bad.append("%s: off the map with no dungeon file" % id)
		elif reg.is_empty() or WorldTerrain.tile_of(pl["map_pos"].x, pl["map_pos"].z) != reg["tile"]:
			bad.append("%s: not in its region" % id)
		if not ["town", "gates", "dungeon"].has(pl["location"]) or not ["town", "dungeon"].has(pl["kind"]) or float(pl["enter_radius"]) <= 0.0:
			bad.append("%s: location, kind or radius" % id)
		if pl["area"] != "" and not Encounters.AREAS.has(pl["area"]):
			bad.append("%s: area %s" % [id, pl["area"]])
		if pl["chatter"] != "" and not ChatterData.PARTY.has(pl["chatter"]):
			bad.append("%s: chatter %s" % [id, pl["chatter"]])
		if pl["quest"] != "" and not Quests.QUESTS.has(pl["quest"]):
			bad.append("%s: quest %s" % [id, pl["quest"]])
		if pl["shop"] != "" and Content.shop(pl["shop"]) == null:
			bad.append("%s: shop %s" % [id, pl["shop"]])
		if pl["npcs"] != "" and Content.npcs(pl["npcs"]).is_empty():
			bad.append("%s: townsfolk folder %s" % [id, pl["npcs"]])
		if pl["fellowship"] != "" and Content.fellowship(pl["fellowship"]).is_empty():
			bad.append("%s: Fellowship place %s" % [id, pl["fellowship"]])
	check(bad.is_empty(), "every town and dungeon stands in its region and names a known area, quest, shop, townsfolk and Fellowship place (bad: %s)" % [bad])
	_check_objective_target_links()
	_check_town_layout_links()
	_check_craft_links()
	_check_collectible_links()
	_check_dungeon_links()


func _test_scripts_load() -> void:
	print("[scripts]")
	for path: String in SCRIPTS:
		var s: Script = load(path)
		check(s != null and s.can_instantiate(), "loads " + path)


func _test_input_map() -> void:
	print("[input]")
	for a: String in ["move_left", "move_right", "move_up", "move_down", "attack", "backstep", "prayer_ring", "art_1", "art_2", "interact"]:
		check(InputMap.has_action(a) and InputMap.action_get_events(a).size() >= 2, "action " + a + " bound to keyboard and pad")
	check(InputMap.has_action("switch_mod") and InputMap.has_action("target_next"), "RT switch modifier and right-stick targeting exist")


func _test_pixel_art() -> void:
	print("[pixel art]")
	var rhys := PixelArt.sheet("rhys")
	var img: Image = rhys["image"]
	check(img.get_width() == PixelArt.CELL_W * 4 and img.get_height() == PixelArt.CELL_H * 4, "character sheet is 4x4 cells")
	var normal: ImageTexture = rhys["normal"]
	var nimg := normal.get_image()
	var bent := 0
	for y in range(0, nimg.get_height(), 2):
		for x in range(0, nimg.get_width(), 2):
			var c := nimg.get_pixel(x, y)
			if absf(c.r - 0.5) > 0.1 or absf(c.g - 0.5) > 0.1:
				bent += 1
	check(bent > 100, "normal map has shaped edges (%d bent samples)" % bent)
	check(PixelArt.CELL_W == 96 and PixelArt.CELL_H == 96, "character frames are 96 x 96")
	var pal := {}
	for c: Color in PixelArt.palette():
		pal[c.to_rgba32() | 0xFF] = true
	var off := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and not pal.has(c.to_rgba32() | 0xFF):
				off += 1
	check(PixelArt.palette().size() == 50 and pal.size() == 50 and off == 0, "sprites use only the 50-colour master palette (%d off)" % off)
	# Style guide: ten ramps of five steps, dark to light, Life and Sky first;
	# pure white is reserved and not in the palette.
	var ramps_ok: bool = PixelArt.RAMP_NAMES.size() == 10 and PixelArt.RAMP_STEPS == 5
	for r: String in PixelArt.RAMP_NAMES:
		var steps := PixelArt.ramp(r)
		for i in range(1, steps.size()):
			if steps[i].get_luminance() <= steps[i - 1].get_luminance():
				ramps_ok = false
	check(ramps_ok, "palette is ten ramps of five steps, each dark to light")
	check(PixelArt.ramp_color("life", 0).to_html(false) == "0f1a0e" and PixelArt.ramp_color("sky", 4).to_html(false) == "cfe6f5"
			and PixelArt.ramp_color("holy", 4).to_html(false) == "fffbea", "palette ramps match the style guide (Life, Sky, Holy)")
	check(not pal.has(Color.WHITE.to_rgba32()), "pure white stays reserved, outside the palette")
	for id: String in ["ilka", "gall", "drone", "spirit", "veil", "npc_elder", "npc_innkeeper", "npc_merchant",
			"npc_child", "npc_deserter", "npc_hannah", "npc_kneeler"]:
		var s := PixelArt.sheet(id)
		check(s.has("albedo") and s["albedo"] is Texture2D, "sheet " + id)


## Party palette swap per act (style guide, "Characters wear the journey"):
## the same frames recoloured, still on the master palette, cached per act;
## below the Gates (Act III) no Life or Sky colour is left on the sprite.
func _test_act_palette_swap() -> void:
	print("[act palette swap]")
	var pal := {}
	for c: Color in PixelArt.palette():
		pal[c.to_rgba32() | 0xFF] = true
	var living := {}
	for r: String in ["life", "sky"]:
		for c: Color in PixelArt.ramp(r):
			living[c.to_rgba32() | 0xFF] = true
	check(is_same(PixelArt.sheet_for_act("rhys", 0), PixelArt.sheet("rhys")), "act 0 (Prelude, Opening) is the base sheet")
	for id: String in ["rhys", "ilka", "tamsin", "pell"]:
		var base: Image = PixelArt.sheet(id)["image"]
		for act: int in [1, 2, 3, 4]:
			var s := PixelArt.sheet_for_act(id, act)
			var img: Image = s["image"]
			var off := 0
			var alive := 0
			var changed := 0
			for y in range(0, img.get_height(), 2):
				for x in range(0, img.get_width(), 2):
					var c := img.get_pixel(x, y)
					if c.a <= 0.5:
						continue
					var k := c.to_rgba32() | 0xFF
					if not pal.has(k):
						off += 1
					if living.has(k):
						alive += 1
					if not c.is_equal_approx(base.get_pixel(x, y)):
						changed += 1
			check(off == 0 and s["albedo"] is Texture2D and s["hframes"] == 4 and s["vframes"] == 4,
					"%s act %d swap stays on the palette (%d off)" % [id, act, off])
			if act >= 3:
				check(alive == 0 and changed > 200, "%s act %d has no Life or Sky and differs from base (%d changed)" % [id, act, changed])
			check(is_same(PixelArt.sheet_for_act(id, act), s), "%s act %d swap is cached" % [id, act])


## Style guide, "Characters wear the journey": the party's sprites take their
## act's palette swap. The slice opens Act III on the surface in the road's
## Act II dust, and turns scorched once the party has been down the Gates.
func _test_party_look() -> void:
	print("[party look per act]")
	const FieldWalker := preload("res://scripts/field/field_walker.gd")
	GameState.new_game()
	check(GameState.act == 3 and GameState.party_look() == 2, "the slice opens in Act III with the party in Act II dust")
	var w := FieldWalker.new()
	add_child(w)
	w.setup("ilka", false)
	check(w.is_in_group("party_walker"), "a party walker joins the party_walker group")
	var tex: Variant = w.sprite.material.get_shader_parameter("albedo_tex")
	check(tex == PixelArt.sheet_for_act("ilka", 2)["albedo"], "on the surface a walker wears the Act II sheet")
	GameState.flags["descended"] = true
	check(GameState.party_look() == 3, "after the descent the party wears Act III")
	w.refresh_look()
	tex = w.sprite.material.get_shader_parameter("albedo_tex")
	check(tex == PixelArt.sheet_for_act("ilka", 3)["albedo"], "refresh_look swaps the walker to the scorched Act III sheet")
	GameState.act = 0
	check(GameState.party_look() == 0, "the Opening wears the base colours")
	w.queue_free()
	GameState.new_game()


## Style guide, UI style, "Selection": gold leaf and a small flame cursor.
func _test_flame_cursor() -> void:
	print("[flame cursor]")
	const FlameCursor := preload("res://scripts/ui/flame_cursor.gd")
	var cur: Node = get_tree().get_first_node_in_group("flame_cursor")
	check(cur != null, "the game has one flame cursor")
	if cur == null:
		return
	var pal := {}
	for c: Color in PixelArt.palette():
		pal[c.to_rgba32() | 0xFF] = true
	var off := 0
	var lit := 0
	for f in 2:
		var img: Image = FlameCursor.paint(f)
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a <= 0.5:
					continue
				lit += 1
				if not pal.has(c.to_rgba32() | 0xFF):
					off += 1
	check(off == 0 and lit > 40, "the flame is painted from the palette (%d pixels, %d off)" % [lit, off])
	var layer := CanvasLayer.new()
	add_child(layer)
	var b := Button.new()
	b.text = "Items"
	b.position = Vector2(400, 300)
	b.size = Vector2(240, 48)
	layer.add_child(b)
	b.grab_focus()
	await get_tree().process_frame
	var flame: TextureRect = cur.flame
	var r := b.get_global_rect()
	check(flame.visible and flame.position.x + flame.size.x <= r.position.x and absf(flame.position.y + flame.size.y * 0.5 - r.get_center().y) <= 2.0,
		"the flame sits just left of the selected button (%s, button at %s)" % [flame.position, r.position])
	b.release_focus()
	await get_tree().process_frame
	check(not flame.visible, "the flame hides when nothing is selected")
	layer.queue_free()
	await get_tree().process_frame


## Style guide, Typography: EB Garamond for body text, Uncial Antiqua for
## titles and realm names, and every character the game writes has a glyph.
func _test_fonts() -> void:
	print("[fonts]")
	const UiT := preload("res://scripts/ui/ui_theme.gd")
	var body: Font = UiT.font("regular")
	var bold: Font = UiT.font("bold")
	var display: Font = UiT.font("display")
	check(body is FontVariation and (body as FontVariation).base_font.resource_path.ends_with("EBGaramond-VariableFont_wght.ttf"),
		"body text is EB Garamond")
	check(bold is FontVariation and int((bold as FontVariation).variation_opentype.get("wght", 0)) == UiT.WEIGHT_BOLD,
		"bold is EB Garamond at weight %d" % UiT.WEIGHT_BOLD)
	var italic := UiT.font("italic") as FontVariation
	check(italic != null and italic.base_font.resource_path.ends_with("EBGaramond-Italic-VariableFont_wght.ttf"),
		"italic is EB Garamond Italic")
	check(display.resource_path.ends_with("UncialAntiqua-Regular.ttf"), "titles use Uncial Antiqua")
	var t := UiT.title_label("The Gates of Hades", 72)
	check(t.get_theme_font("font") == display, "title labels use the display face")
	var l := UiT.label("Barley Loaf", 24)
	check(l.get_theme_font("font") == body and l.get_theme_font_size("font_size") >= 24,
		"body labels use EB Garamond, never under 24 px in the 1080p layout (%d)" % l.get_theme_font_size("font_size"))
	t.free()
	l.free()
	# Menus live on CanvasLayers, where the root Window's theme does not
	# reach: a bare Button and Label there must still get the game's look.
	var layer := CanvasLayer.new()
	add_child(layer)
	var b := Button.new()
	var bare := Label.new()
	layer.add_child(b)
	layer.add_child(bare)
	check(b.get_theme_font("font") == bold and b.get_theme_stylebox("focus") == UiT.frame("button_focus")
		and b.get_theme_stylebox("normal") == UiT.frame("button"),
		"a button on a CanvasLayer gets EB Garamond bold, the iron frame and the gold-leaf focus")
	check(bare.get_theme_font("font") == body, "a bare label on a CanvasLayer is set in EB Garamond")
	layer.free()
	# Every character in the game's string literals must have a body glyph,
	# so no menu shows an empty box.
	var re := RegEx.new()
	re.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var missing := {}
	var files := 0
	var dirs: Array[String] = ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"):
				continue
			files += 1
			var src := FileAccess.get_file_as_string(d.path_join(f))
			for m in re.search_all(src):
				var lit: String = m.get_string(1)
				for i in lit.length():
					var code := lit.unicode_at(i)
					if code >= 0x20 and code != 0x7F and not body.has_char(code):
						missing[String.chr(code)] = f
	check(files > 20 and missing.is_empty(), "EB Garamond has every character in %d scripts (missing: %s)" % [files, missing])
	for title: String in ["REQUIEM", "THE  TEN  KINGS", "Bethabara", "Valley of the Dry River", "The Gates of Hades",
			"Lydia's Stall", "Gifts & Arts", "Status  ·  Rhys Kade", "Use Barley Loaf on..."]:
		var ok := true
		for i in title.length():
			if not display.has_char(title.unicode_at(i)):
				ok = false
		check(ok, "Uncial Antiqua can set \"%s\"" % title)


func _test_ui_frames() -> void:
	print("[ui frames]")
	const UiT := preload("res://scripts/ui/ui_theme.gd")
	# Style guide, UI style: Ash 1 panels at 90 percent in black wrought-iron
	# frames with a thin Bronze 3 border; gold leaf only on the selection.
	var panel: Image = UiT.frame_image("panel")
	var mid := panel.get_width() / 2
	var edge: Color = panel.get_pixel(0, mid)
	var iron_lum := 0.0
	for x in range(1, 7):
		iron_lum += panel.get_pixel(x, mid).get_luminance() / 6.0
	var centre: Color = panel.get_pixel(mid, mid)
	check(UiT.frame("panel") is StyleBoxTexture, "panel frame is a painted nine-patch")
	check(edge.get_luminance() < 0.08 and iron_lum < 0.25, "panel has a dark wrought-iron border")
	var bronze_line := false
	for x in range(1, 16):
		var lc: Color = panel.get_pixel(x, mid)
		if maxf(absf(lc.r - UiT.BRONZE_3.r), maxf(absf(lc.g - UiT.BRONZE_3.g), absf(lc.b - UiT.BRONZE_3.b))) < 0.07:
			bronze_line = true
	check(bronze_line, "panel has a thin Bronze 3 inked border inside the iron")
	check(absf(centre.a - UiT.PANEL_ALPHA) < 0.02 and centre.get_luminance() < 0.1, "panel centre is dark Ash at 90 percent")
	var gold := func(img: Image) -> int:
		var count := 0
		for y in img.get_height():
			for x in img.get_width():
				var c: Color = img.get_pixel(x, y)
				for g: Color in [UiT.HOLY_3, UiT.HOLY_4, UiT.HOLY_5]:
					if maxf(absf(c.r - g.r), maxf(absf(c.g - g.g), absf(c.b - g.b))) < 0.025:
						count += 1
						break
		return count
	for k: String in ["panel", "plate", "slot", "button", "button_hot", "button_disabled", "parchment"]:
		check(gold.call(UiT.frame_image(k)) == 0, "no gold leaf on idle frame '%s'" % k)
	check(gold.call(UiT.frame_image("button_focus")) > 40, "focused button wears gold leaf")
	check(gold.call(UiT.frame_image("button_pressed")) > 40, "pressed button wears gold leaf")
	var th: Theme = UiT.theme()
	var normal: StyleBox = th.get_stylebox("normal", "Button")
	var focus: StyleBox = th.get_stylebox("focus", "Button")
	var hover: StyleBox = th.get_stylebox("hover", "Button")
	check(focus != normal and focus != hover and focus == UiT.frame("button_focus"), "theme focus style differs from normal and hover")
	check(normal == UiT.frame("button") and hover == UiT.frame("button_hot"), "theme idle and hover styles are iron")
	# Legibility: text colours against the panel centre composited over a
	# near-white scene (worst case for 90 percent opacity), WCAG >= 4.5.
	var over_black: Color = UiT.PANEL_FILL
	var over_light: Color = UiT.PANEL_FILL.lerp(UiT.HOLY_5, 1.0 - UiT.PANEL_ALPHA)
	for pair: Array in [["PARCHMENT", UiT.PARCHMENT], ["GOLD", UiT.GOLD], ["EMBER", UiT.EMBER], ["SKY", UiT.SKY]]:
		var col: Color = pair[1]
		check(UiT.contrast(col, over_light) >= 4.5, "%s text reads on a panel (%.1f:1)" % [pair[0], UiT.contrast(col, over_light)])
	check(UiT.contrast(UiT.DIM, over_black) >= 4.5, "DIM hint text reads on a panel (%.1f:1)" % UiT.contrast(UiT.DIM, over_black))
	for k: String in UiT.SPEAKERS:
		var sc: Color = UiT.SPEAKERS[k]
		check(UiT.contrast(sc, over_black) >= 4.5, "speaker colour for %s reads on a panel" % k)
	var page: Image = UiT.frame_image("parchment")
	var paper: Color = page.get_pixel(page.get_width() / 2, page.get_height() / 2)
	check(paper.get_luminance() > 0.6 and UiT.contrast(UiT.INK, paper) >= 4.5, "parchment reading surface takes dark ink (%.1f:1)" % UiT.contrast(UiT.INK, paper))
	# Every UI colour is a master-palette step (style guide palette table).
	var pal: Array[Color] = []
	for h: String in ["0F1A0E", "233B1C", "3E6B2C", "6E9E3E", "B5D36B", "1B2A44", "2F4C78", "4F7BB0", "86B2DB", "CFE6F5",
			"0E0D0F", "1F1C1F", "37322F", "5A524A", "8A7F72", "3B2E25", "6B5543", "9C8468", "C7B08E", "E8DCC0",
			"1E0708", "3E0E10", "6B1A17", "9A2A20", "C4492F", "3A1404", "7A2C06", "C2560D", "EE8A25", "FFD27A",
			"20170C", "4A361A", "7D5E2D", "B08A45", "DDBE7A", "1D1C06", "45420E", "7C7419", "B9AE2D", "EAE278",
			"08141C", "12303F", "1F5D70", "3FA3B5", "B8F1F5", "2A2410", "5E5226", "A8954F", "E6D9A0", "FFFBEA"]:
		pal.append(Color.html(h))
	var off: Array[String] = []
	var named := {"PARCHMENT": UiT.PARCHMENT, "GOLD": UiT.GOLD, "EMBER": UiT.EMBER, "BLOOD": UiT.BLOOD, "DIM": UiT.DIM, "SKY": UiT.SKY, "INK": UiT.INK, "GOLD_LEAF": UiT.GOLD_LEAF}
	for k: String in UiT.SPEAKERS:
		named[k] = UiT.SPEAKERS[k]
	for k: String in named:
		var c: Color = named[k]
		var hit := false
		for p: Color in pal:
			if c.is_equal_approx(p):
				hit = true
		if not hit:
			off.append(k)
	check(off.is_empty(), "UI colours are master-palette steps %s" % str(off))


func _test_items_and_saves() -> void:
	print("[items and saves]")
	GameState.new_game()
	check(GameState.item_count("bread") > 0, "new game starts with bread")
	GameState.party["rhys"]["hp"] = 50
	var n := GameState.item_count("bread")
	var msg := GameState.use_item("bread", "rhys")
	check(GameState.party["rhys"]["hp"] > 50 and GameState.item_count("bread") == n - 1, "bread heals and is used up (%s)" % msg)
	GameState.denarii = 77
	GameState.flags["prologue"] = true
	GameState.location = "world"
	GameState.world_pos = Vector3(3, 0, -4)
	check(GameState.harvest == 0 and GameState.affection_of("rhys", "ilka") == 20, "a new game starts at Harvest 0, Rhys and Ilka at 20")
	GameState.change_harvest(-35)
	GameState.change_affection("ilka", "rhys", 7)
	GameState.change_harvest(-500)
	check(GameState.harvest == -100, "Harvest stops at -100")
	GameState.harvest = -35
	GameState.act = 4
	check(GameState.save_game(), "save game writes")
	GameState.new_game()
	check(GameState.has_save() and GameState.load_game(), "save game loads")
	check(GameState.denarii == 77 and GameState.location == "world" and GameState.world_pos.is_equal_approx(Vector3(3, 0, -4)),
		"save restores money, place and map position")
	check(GameState.flags.get("prologue", false), "save restores story flags")
	check(GameState.harvest == -35 and GameState.affection_of("rhys", "ilka") == 27, "save restores Harvest and affection")
	check(GameState.act == 4, "save restores the act")
	GameState.act = 3
	GameState.recruit("tamsin")
	check(GameState.affection_of("tamsin", "rhys") == 10 and GameState.closest_to("rhys") == "ilka", "a recruit starts at 10; Ilka is closest to Rhys")
	check(GameState.dismiss("tamsin") and not GameState.party_order.has("tamsin"), "a recruit can leave the party")
	check(not GameState.dismiss("ilka"), "a lead cannot be dismissed")


func _test_camp_menu() -> void:
	print("[camp menu]")
	GameState.new_game()
	var menu := CampMenu.new()
	add_child(menu)
	menu.open()
	await get_tree().process_frame
	check(menu.is_open() and get_tree().paused, "camp menu opens and pauses")
	GameState.say([["Ilka", "A line for the log."]])
	await get_tree().create_timer(0.2).timeout
	check(GameState.dialogue_log.size() >= 1 and GameState.dialogue_log[-1][1] == "A line for the log.", "dialogue goes into the log")
	# The tightest screen is 16:9: the 1080-high layout, where the command panel
	# spans its anchors' share of the height less the frame's margins.
	var panel: PanelContainer = menu._cmd_panel
	var frame := panel.get_theme_stylebox("panel")
	var room: float = ProjectSettings.get_setting("display/window/size/viewport_height") * (panel.anchor_bottom - panel.anchor_top) \
		- frame.get_content_margin(SIDE_TOP) - frame.get_content_margin(SIDE_BOTTOM)
	var need := menu._commands.get_combined_minimum_size().y
	check(menu.find_child("CommandScroll", true, false) is ScrollContainer and need <= room,
		"every camp command fits its panel at 16:9 without scrolling (%.0f of %.0f)" % [need, room])
	for p: String in ["Items", "Skills", "Craft", "Quests", "Log", "Status", "Tactics", "Gifts & Arts", "Options", "Save"]:
		menu._show_page(p, false)
		await get_tree().process_frame
		check(menu._content.get_child_count() > 0, "camp menu page " + p)
	# Skills: a press spends SP on a rank and keeps focus on that skill.
	menu._status_member = 0
	menu._show_page("Skills", false)
	await get_tree().process_frame
	var hb_skill: Button = menu._content.find_child("skill_hammer_and_anvil", true, false)
	var sp0 := int(GameState.party["rhys"]["sp"])
	# The press rebuilds the page and frees this button, so note it was found first.
	var found_skill := hb_skill != null
	if hb_skill:
		hb_skill.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var focused := menu.get_viewport().gui_get_focus_owner()
	check(found_skill and GameState.skill_rank("rhys", "hammer_and_anvil") == 1 and int(GameState.party["rhys"]["sp"]) == sp0 - 10,
		"the Skills page raises a rank for SP (rank %d, SP %d -> %d)" % [GameState.skill_rank("rhys", "hammer_and_anvil"), sp0, int(GameState.party["rhys"]["sp"])])
	check(focused != null and String(focused.name) == "skill_hammer_and_anvil" and focused.is_inside_tree(),
		"the Skills page keeps focus on the skill just raised (%s)" % (String(focused.get_path()) if focused else "nothing focused"))
	var spec_box: Node = menu._content.find_child("Specialties", true, false)
	var spec_text := ""
	if spec_box:
		for l in spec_box.get_children():
			if l is Label:
				spec_text += (l as Label).text + "\n"
	check(spec_text.contains("Smithing   level 1") and spec_text.contains("Weaving   closed"), "the Skills page shows Rhys's open and closed specialties")
	menu._show_page("Status", false)
	await get_tree().process_frame
	var faces := menu.get_tree().get_nodes_in_group("portrait").filter(func(n: Node) -> bool: return menu.is_ancestor_of(n))
	check(faces.size() >= GameState.party_order.size() + 1, "the camp menu shows each member's face and a Status portrait (%d)" % faces.size())
	menu.close()
	await get_tree().process_frame
	check(not menu.is_open() and not get_tree().paused, "camp menu closes and resumes")
	menu.queue_free()
	# The debug room only with --debug.
	GameState.debug_mode = true
	var dbg := CampMenu.new()
	add_child(dbg)
	dbg.open()
	await get_tree().process_frame
	var names: Array = dbg._commands.get_children().map(func(b: Node) -> String: return (b as Button).text)
	check(names.has("Debug"), "the debug room is in the menu with --debug")
	dbg._show_page("Debug", false)
	await get_tree().process_frame
	var hb: Button = null
	for b in dbg.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Harvest"):
			hb = b
	var h0 := GameState.harvest
	if hb:
		hb.pressed.emit()
	check(hb != null and GameState.harvest == h0 + 20, "the debug room edits Harvest")
	var ab: Button = null
	for b in dbg.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Act:"):
			ab = b
	var act0 := GameState.act
	if ab:
		ab.pressed.emit()
	check(ab != null and GameState.act == (act0 + 1) % 5 and ab.text.contains(CampMenu.ACT_NAMES[GameState.act]),
		"the debug room steps through the acts (%s)" % (ab.text if ab else "no button"))
	GameState.act = act0
	dbg.close()
	dbg.queue_free()
	GameState.debug_mode = false
	await get_tree().process_frame


## Endings as data (story bible, "Branching and endings"): the ten named lead
## endings and the rescue tiers load from data/, pick() follows the matrix,
## and the debug room opens each ending's card and closes it on cancel.
func _test_endings() -> void:
	print("[endings]")
	const Endings := preload("res://scripts/data/endings.gd")
	const UiT := preload("res://scripts/ui/ui_theme.gd")
	var ids: Array = Endings.ENDINGS.keys()
	check(ids == ["every_tear", "not_one_lost", "the_gathered", "a_remnant", "through_fire", "the_second_death",
		"the_eleventh_hour", "one_hour_of_kings", "you_will_be_like_god", "in_his_image"],
		"the ten named lead endings load from their files in the matrix's order (%s)" % [ids])
	check(Endings.TIERS.keys() == ["a_remnant", "the_gathered", "not_one_lost"], "the three rescue tiers load in order (%s)" % [Endings.TIERS.keys()])
	var display: Font = UiT.font("display")
	var body: Font = UiT.font("regular")
	var bad: Array[String] = []
	var priorities := {}
	for id: String in Endings.ENDINGS:
		var e: Dictionary = Endings.ENDINGS[id]
		var ok: bool = String(e["name"]) != "" and String(e["summary"]).length() > 60 and String(e["how"]) != "" \
			and String(e["last_image"]) != "" and String(e["path"]) in ["way", "babylon", "serpent"] \
			and (String(e["source"]).contains("[S]") or String(e["source"]).contains("[G]")) \
			and int(e["harvest_min"]) <= int(e["harvest_max"]) and int(e["rescued_min"]) <= int(e["rescued_max"]) \
			and not priorities.has(int(e["priority"]))
		priorities[int(e["priority"])] = id
		for f: String in (e["requires"] as PackedStringArray) + (e["forbids"] as PackedStringArray):
			ok = ok and Endings.FLAGS.has(f)
		var title: String = e["name"]
		for i in title.length():
			ok = ok and display.has_char(title.unicode_at(i))
		var text: String = String(e["how"]) + String(e["summary"]) + String(e["card"]) + String(e["last_image"]) + String(e["path_name"]) + String(e["note"])
		for i in text.length():
			var code := text.unicode_at(i)
			ok = ok and (code < 0x20 or body.has_char(code))
		if not ok:
			bad.append(id)
	check(bad.is_empty(), "every ending has a name, conditions, a summary, a last image, a source tag and its own priority, reads only known flags, and the fonts can set it (bad: %s)" % [bad])
	check(String(Endings.ENDINGS["every_tear"]["card"]).contains("Revelation 21:4 (KJV)") and String(Endings.ENDINGS["not_one_lost"]["card"]).contains("John 18:9"),
		"the ending cards quote the KJV with their references")
	# pick() follows the matrix: first match by priority, then the [G] gap rules.
	var base := {"lead": "rhys", "harvest": 0, "rescued": 0, "flags": {}, "marked": []}
	var best: Dictionary = base.duplicate(true)
	best["harvest"] = 100
	best["rescued"] = 412
	best["flags"] = {"hidden_sets": true, "secret_fellowship": true}
	check(Endings.pick(best) == "every_tear", "a perfect run on the Way is Every Tear (%s)" % Endings.pick(best))
	var one_short: Dictionary = best.duplicate(true)
	(one_short["flags"] as Dictionary).erase("secret_fellowship")
	check(Endings.pick(one_short) == "not_one_lost", "one secret condition missing gives Not One Lost, not Every Tear (%s)" % Endings.pick(one_short))
	var harvest_short: Dictionary = best.duplicate(true)
	harvest_short["harvest"] = 99
	check(Endings.pick(harvest_short) == "not_one_lost", "Every Tear needs Harvest +100 exactly (%s)" % Endings.pick(harvest_short))
	var marked: Dictionary = best.duplicate(true)
	marked["marked"] = ["pell"]
	check(Endings.pick(marked) == "the_gathered" and Endings.rescue_tier(412, true) == "the_gathered",
		"a Marked companion keeps all 412 out of Not One Lost and Every Tear (%s)" % Endings.pick(marked))
	var mid: Dictionary = base.duplicate(true)
	mid["rescued"] = 250
	check(Endings.pick(mid) == "the_gathered" and Endings.pick(base) == "a_remnant", "200 to 411 rescued is The Gathered, fewer is A Remnant")
	var careless: Dictionary = mid.duplicate(true)
	careless["harvest"] = -30
	check(Endings.pick(careless) == "through_fire", "Harvest -1 to -59 on the Way is Through Fire (%s)" % Endings.pick(careless))
	var babylon: Dictionary = base.duplicate(true)
	babylon["harvest"] = -80
	babylon["flags"] = {"babylon_path": true}
	check(Endings.pick(babylon) == "one_hour_of_kings", "the Babylon path, captive refused, is One Hour of Kings (%s)" % Endings.pick(babylon))
	(babylon["flags"] as Dictionary)["captive_freed"] = true
	check(Endings.pick(babylon) == "the_eleventh_hour", "the Babylon path, captive freed, is The Eleventh Hour (%s)" % Endings.pick(babylon))
	var fell: Dictionary = best.duplicate(true)
	(fell["flags"] as Dictionary)["lead_marked"] = true
	check(Endings.pick(fell) == "the_second_death", "a lead who takes the Mark gets The Second Death, whatever else (%s)" % Endings.pick(fell))
	var serpent: Dictionary = base.duplicate(true)
	serpent["flags"] = {"eighth_realm": true}
	check(Endings.pick(serpent) == "in_his_image", "refusing the throne in the Eighth Realm is In His Image (%s)" % Endings.pick(serpent))
	(serpent["flags"] as Dictionary)["throne_taken"] = true
	check(Endings.pick(serpent) == "you_will_be_like_god", "sitting on the throne is You Will Be Like God (%s)" % Endings.pick(serpent))
	var far_gone: Dictionary = base.duplicate(true)
	far_gone["harvest"] = -90
	check(Endings.pick(far_gone) == "through_fire" and Endings.pick({}) == "a_remnant",
		"runs the matrix leaves out fall back by the [G] rules (Way at -90: %s; empty: %s)" % [Endings.pick(far_gone), Endings.pick({})])
	check(Endings.rescue_tier(12) == "a_remnant" and Endings.rescue_tier(300) == "the_gathered" and Endings.rescue_tier(412) == "not_one_lost",
		"the rescue tier follows the count")
	# The run's own state, and the companion cards.
	GameState.new_game()
	var st := GameState.ending_state()
	check(st["lead"] == "rhys" and st["rescued"] == 0 and st["harvest"] == 0 and (st["party"] as Array) == ["rhys", "ilka"]
		and Endings.pick(st) == "a_remnant", "a new game would end in A Remnant (%s)" % Endings.pick(st))
	var solo := Endings.companion_card("ilka", st)
	GameState.change_affection("rhys", "ilka", 60)
	var paired := Endings.companion_card("ilka", GameState.ending_state())
	GameState.flags["marked_ilka"] = true
	var st2 := GameState.ending_state()
	check(solo.contains("solo epilogue") and paired.contains("Rhys Kade") and paired.contains("wedding")
		and Endings.companion_card("ilka", st2).contains("Took the Mark") and (st2["marked"] as Array) == ["ilka"]
		and Endings.companion_card("rhys", st2).contains("solo epilogue"),
		"companion cards follow affection and the Mark (%s / %s)" % [solo, paired])
	GameState.flags["marked_rhys"] = true
	var st3 := GameState.ending_state()
	check((st3["marked"] as Array) == ["ilka"] and Endings.companion_card("rhys", st3).contains("The lead"),
		"the lead is never a Marked companion: their own Mark is the lead_marked flag (%s)" % [st3["marked"]])
	GameState.new_game()
	# The debug room: the ending line, the rescue editor and the viewer.
	GameState.debug_mode = true
	var menu := CampMenu.new()
	add_child(menu)
	menu.open()
	await get_tree().process_frame
	menu._show_page("Debug", false)
	await get_tree().process_frame
	var would: Label = menu.find_child("EndingWould", true, false)
	check(would != null and would.text.contains("A Remnant"), "the debug room names the ending this run would reach (%s)" % (would.text if would else "no line"))
	var rb: Button = null
	for b in menu.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Rescued:"):
			rb = b
	for i in 4:
		if rb:
			rb.pressed.emit()
	check(rb != null and GameState.swallowed_rescued == 200 and rb.text.contains("200") and would != null and would.text.contains("The Gathered"),
		"the debug room edits the rescue count and the ending line follows (%d, %s)" % [GameState.swallowed_rescued, would.text if would else ""])
	for i in 5:
		if rb:
			rb.pressed.emit()
	var top := GameState.swallowed_rescued
	if rb:
		rb.pressed.emit()
	check(top == 412 and GameState.swallowed_rescued == 0, "the rescue count stops at 412 and wraps to 0 (%d)" % top)
	var buttons := 0
	for id: String in Endings.ENDINGS:
		if menu.find_child("Ending_" + id, true, false) is Button:
			buttons += 1
	check(buttons == Endings.ENDINGS.size(), "the debug room has a button for every ending (%d)" % buttons)
	var eb: Button = menu.find_child("Ending_not_one_lost", true, false)
	if eb:
		eb.grab_focus()
		eb.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var viewer: Node = menu.get_node_or_null("EndingViewer")
	var vname: Label = viewer.find_child("EndingName", true, false) if viewer else null
	var close: Button = viewer.find_child("Close", true, false) if viewer else null
	var cards: Node = viewer.find_child("Companions", true, false) if viewer else null
	var paper: PanelContainer = viewer.find_child("Parchment", true, false) if viewer else null
	check(viewer != null and viewer.call("is_open") and vname != null and vname.text == "Not One Lost",
		"an ending button opens that ending's card (%s)" % (vname.text if vname else "no card"))
	check(paper != null and paper.get_theme_stylebox("panel") == UiT.frame("parchment") and vname != null
		and vname.get_theme_font("font") == display, "the card is a parchment reading surface with the name in the title face")
	check(cards != null and cards.get_child_count() == GameState.party_order.size(), "the card has a companion line for each party member")
	check(close != null and menu.get_viewport().gui_get_focus_owner() == close, "the card's Close button holds focus for the pad")
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	get_viewport().push_input(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not is_instance_valid(viewer) and menu.is_open() and menu.get_viewport().gui_get_focus_owner() == eb,
		"cancel closes the card, keeps the menu open and gives focus back to the ending's button")
	var v2 := menu.open_ending("in_his_image")
	await get_tree().process_frame
	menu.close()
	await get_tree().process_frame
	check(not is_instance_valid(v2), "closing the menu closes an open card")
	menu.queue_free()
	GameState.debug_mode = false
	GameState.new_game()
	await get_tree().process_frame


## Content scope, quality of life: hold to fast-forward, press to skip a
## scene (never a choice, never the effects after it), and quest toasts that
## never print over the camp menu.
func _test_dialogue_flow() -> void:
	print("[dialogue flow]")
	GameState.new_game()
	for a: String in ["fast_forward", "skip_scene"]:
		var keys := 0
		var pads := 0
		if InputMap.has_action(a):
			for ev: InputEvent in InputMap.action_get_events(a):
				if ev is InputEventKey:
					keys += 1
				elif ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					pads += 1
		check(keys >= 1 and pads >= 1 and GameState.BUTTONS.has(a), "action %s has a key and a pad binding and a button hint" % a)
	GameState.auto_advance = false

	# A press while a line types shows it whole, and it stays whole.
	GameState.say([["Ilka", "A line long enough that it is still typing when the press comes."]])
	await get_tree().process_frame
	var typing: bool = GameState._dlg_text.visible_ratio < 1.0
	_push_action("interact")
	await get_tree().process_frame
	await get_tree().process_frame
	check(typing and GameState.dialogue_active and GameState._dlg_text.visible_ratio == 1.0,
		"a press shows the whole line at once and it stays shown")
	_push_action("interact")
	await get_tree().process_frame
	check(not GameState.dialogue_active, "the next press closes the line")

	# Holding fast-forward plays a short exchange with no other input.
	var three := [["Ilka", "One."], ["Rhys", "Two, a little longer than one."], ["", "Three."]]
	var budget := 0.0
	for l: Array in three:
		budget += GameState.fast_forward_pause(String(l[1]).length())
	Input.action_press("fast_forward")
	var t0 := Time.get_ticks_msec()
	GameState.say(three)
	await get_tree().process_frame
	await get_tree().process_frame
	check(GameState.dialogue_active and GameState._dlg_text.visible_ratio == 1.0, "fast-forward shows each line whole at once")
	check(not GameState.dialogue_can_skip() and GameState._dlg_qol.visible and GameState._dlg_qol.text.contains("Hold to fast-forward")
		and not GameState._dlg_qol.text.contains("Skip"), "a 3-line exchange hints fast-forward but offers no Skip (%s)" % GameState._dlg_qol.text)
	var done := await wait_until(func() -> bool: return not GameState.dialogue_active, budget + 1.5)
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	Input.action_release("fast_forward")
	check(done and took < budget + 1.5 and took >= budget * 0.5,
		"holding fast-forward plays a 3-line exchange alone, a read pause per line (%.2f s, pauses %.2f s)" % [took, budget])
	check(GameState.dialogue_log.slice(-3) == three, "fast-forwarded lines are in the log")

	# Skip: a short exchange ignores it.
	GameState.say(three)
	await get_tree().process_frame
	_push_action("skip_scene")
	await get_tree().process_frame
	check(GameState.dialogue_active and not GameState._dlg_choices.visible and GameState._dlg_text.text == "One.",
		"skip does nothing in a 3-line exchange")
	await _end_dialogue()

	# Skip: a scene asks first; Keep watching (the default) brings the same line back.
	var scene := [["Ilka", "Scene line one."], ["Rhys", "Scene line two."], ["Ilka", "Scene line three."],
		["Rhys", "Scene line four."], ["", "Scene line five."]]
	var bread := GameState.item_count("bread")
	GameState.flags.erase("dialogue_test_after")
	GameState.flags.erase("dialogue_test_chain")
	_scene_then_effect(scene)
	await get_tree().process_frame
	check(GameState.dialogue_can_skip() and GameState._dlg_qol.text.contains("Skip"), "a 5-line scene offers Skip in its hints (%s)" % GameState._dlg_qol.text)
	_push_action("skip_scene")
	await get_tree().process_frame
	await get_tree().process_frame
	var opts := _choice_buttons()
	check(GameState._dlg_choices.visible and GameState._dlg_text.text == "Skip this scene?" and opts.size() == 2
		and opts[0].text == "Keep watching" and opts[1].text == "Skip", "skip asks first: Skip this scene? Keep watching / Skip")
	check(opts.size() == 2 and get_viewport().gui_get_focus_owner() == opts[0], "Keep watching has the focus")
	if opts.size() == 2:
		opts[0].pressed.emit()
	await get_tree().process_frame
	check(GameState.dialogue_active and not GameState._dlg_choices.visible and GameState._dlg_text.text == "Scene line one."
		and GameState._dlg_qol.visible, "Keep watching brings the same line back")
	_push_action("skip_scene")
	await get_tree().process_frame
	await get_tree().process_frame
	opts = _choice_buttons()
	if opts.size() == 2:
		opts[1].pressed.emit()
	var ended := await wait_until(func() -> bool: return not GameState.dialogue_active, 1.0)
	check(ended and GameState.dialogue_log.slice(-scene.size() - 1, -1) == scene, "Skip ends the scene and every line of it is in the log once")
	check(GameState.flags.get("dialogue_test_after", false) and GameState.item_count("bread") == bread + 1,
		"the flag and item after a skipped scene still come")
	check(GameState.flags.get("dialogue_test_chain", false) and GameState.dialogue_log.back() == ["Ilka", "Scene line six, chained on."],
		"a say() chained on in the same frame is skipped too, its line logged")

	# The skip stops at a choice, and fast-forward never answers one. A say()
	# that starts in the frame of a skip counts as chained on and is skipped
	# too, so this new scene starts a frame later.
	GameState.flags.erase("dialogue_test_pick")
	await get_tree().process_frame
	_scene_then_choice(scene)
	await get_tree().process_frame
	check(GameState.dialogue_active and GameState._dlg_text.text == "Scene line one.",
		"a scene started a frame after a skip plays from its first line (%s)" % GameState._dlg_text.text)
	_push_action("skip_scene")
	await get_tree().process_frame
	await get_tree().process_frame
	opts = _choice_buttons()
	check(opts.size() == 2 and opts[1].text == "Skip", "the skip prompt comes up before the scene's own choice")
	if opts.size() == 2:
		opts[1].pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	opts = _choice_buttons()
	check(GameState.dialogue_active and GameState._dlg_choices.visible and GameState._dlg_text.text == "Go on?" and opts.size() == 2,
		"the choice after a skipped scene still waits for the player")
	Input.action_press("fast_forward")
	await wait(0.8)
	check(not GameState.flags.has("dialogue_test_pick") and GameState._dlg_choices.visible, "fast-forward never picks a choice")
	Input.action_release("fast_forward")
	if opts.size() == 2:
		opts[1].pressed.emit()
	await get_tree().process_frame
	check(int(GameState.flags.get("dialogue_test_pick", 0)) == 2 and not GameState.dialogue_active, "the player's own pick goes through")
	GameState.flags.erase("dialogue_test_pick")
	GameState.flags.erase("dialogue_test_after")
	GameState.flags.erase("dialogue_test_chain")

	# Quest toasts wait while the camp menu is open (its party panel sits where
	# they print) and play out once it closes; two at once stack.
	for n: Node in get_tree().get_nodes_in_group("quest_toast"):
		n.queue_free()
	await get_tree().process_frame
	var menu := CampMenu.new()
	add_child(menu)
	menu.open()
	await get_tree().process_frame
	GameState.quest_start("lost_ewe")
	await get_tree().process_frame
	await get_tree().process_frame
	var panel_rect: Rect2 = (menu._party_box.get_parent() as Control).get_global_rect()
	var toasts := _live_toasts()
	var over := 0
	for c: Control in toasts:
		if c.is_visible_in_tree() and c.get_global_rect().intersects(panel_rect):
			over += 1
	var held: bool = toasts.size() == 1 and not (toasts[0].get_meta("tween") as Tween).is_running()
	check(toasts.size() == 1 and over == 0, "no quest toast prints over the camp menu's party panel (%d of %d)" % [over, toasts.size()])
	check(held, "a toast raised while the menu is open waits, its clock stopped")
	menu.close()
	await get_tree().process_frame
	await get_tree().process_frame
	toasts = _live_toasts()
	check(toasts.size() == 1 and toasts[0].is_visible_in_tree() and (toasts[0].get_meta("tween") as Tween).is_running(),
		"the waiting toast plays once the menu closes")
	GameState.quest_set("lost_ewe", 1)
	await get_tree().process_frame
	toasts = _live_toasts()
	check(toasts.size() == 2 and not toasts[0].get_global_rect().intersects(toasts[1].get_global_rect()),
		"two toasts at once stack instead of overlapping")
	for n: Node in get_tree().get_nodes_in_group("quest_toast"):
		n.queue_free()
	menu.queue_free()
	GameState.auto_advance = true
	GameState.new_game()
	await get_tree().process_frame


## The game script in the game (content scope, Phase 2): every sub-scene of
## chapters 00 to 10 is a data/scenes/ file made by tools/script_to_scenes.py,
## the scene runner plays them (LEAD, routes, conditions, choices and their
## effects, cards), and the lead is chosen on New Game, saved and loaded.
func _test_scenes() -> void:
	print("[scenes]")
	const Content := preload("res://scripts/data/content.gd")
	const SceneRunner := preload("res://scripts/story/scene_runner.gd")
	const TitleScene := preload("res://scenes/main.tscn")
	GameState.new_game()
	GameState.auto_advance = true
	var scenes := Content.scenes()
	var files := 0
	for fname in ResourceLoader.list_directory("res://data/scenes"):
		if not fname.ends_with("/"):
			files += 1
	var empty: Array[String] = []
	for sid: String in scenes:
		var sc: Dictionary = scenes[sid]
		if (sc.get("steps", []) as Array).is_empty() or String(sc.get("title", "")) == "" or String(sc.get("chapter", "")) == "":
			empty.append(sid)
	check(files > 0 and scenes.size() == files and empty.is_empty(),
		"every scene file loads, with a chapter, a title and steps (%d of %d; empty: %s)" % [scenes.size(), files, empty])
	var in_script := _script_scene_headings(0, 10)
	var made := 0
	for sid: String in scenes:
		var ch := String(scenes[sid]["chapter"]).to_int()
		if ch >= 0 and ch <= 10:
			made += 1
	check(in_script > 0 and made == in_script,
		"chapters 00 to 10 have one scene file per sub-scene heading (%d files, %d headings)" % [made, in_script])
	var ids: Array = scenes.keys()
	check(ids[0] == "00a" and ids.has("04c") and ids.has("06a_c") and ids.has("06c") and ids.has("07e2") and ids[-1] == "10d",
		"scenes load in story order, named after their headings (%s ... %s)" % [ids[0], ids[-1]])
	# Every step has a shape the runner knows, every condition a kind (or the
	# '?' of one it skips), every option a label, every arrow a target.
	var bad: Array[String] = []
	for sid: String in scenes:
		var sc: Dictionary = scenes[sid]
		_check_scene_steps(sid, sc["steps"], bad)
		var nxt := String(sc["next"])
		if nxt != "" and not (nxt.is_valid_int() or scenes.has(nxt)):
			bad.append("%s: next %s" % [sid, nxt])
	check(bad.is_empty(), "every scene step, condition, option and arrow is one the runner knows (bad: %s)" % [bad.slice(0, 6)])
	var routes_ok := true
	for sid: String in scenes:
		var r := String(scenes[sid]["route"])
		if (sid.begins_with("01") or sid.begins_with("06b_")) and r != "rhys":
			routes_ok = false
		if (sid.begins_with("02") or sid.begins_with("06a_")) and r != "ilka":
			routes_ok = false
	check(routes_ok and String(scenes["04c"]["route"]) == "" and String(scenes["06c"]["route"]) == "",
		"route-only chapters and parts keep their route (01 and 6B Rhys, 02 and 6A Ilka)")
	var first: Array = (scenes["02a"]["steps"] as Array)[1]["line"]
	check(first == ["Tobin", "Ilka. Ilka. Ilka. It's Sabbath. You said on Sabbath we could have the honey."],
		"a scene's line keeps the script's words, without stage directions or emphasis (%s)" % [first])

	# The lead.
	check(GameState.lead == "rhys" and GameState.lead_name() == "Rhys" and GameState.co_lead() == "ilka" and GameState.co_lead_name() == "Ilka",
		"a new game's lead is Rhys, co-lead Ilka")
	GameState.new_game_as("ilka")
	check(GameState.lead == "ilka" and GameState.leader_id == "ilka" and GameState.party_order[0] == "ilka"
		and GameState.lead_name() == "Ilka" and GameState.co_lead() == "rhys" and GameState.ending_state()["lead"] == "ilka",
		"a new game as Ilka: she leads, walks first, and the endings read her (%s)" % [GameState.party_order])
	GameState.set_lead("nobody")
	check(GameState.lead == "ilka", "only Rhys or Ilka can be the lead")
	check(GameState.save_game(), "a save with Ilka as the lead writes")
	GameState.new_game()
	check(GameState.load_game() and GameState.lead == "ilka", "the lead comes back from a save")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	old.erase("lead")
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old, "\t"))
	f.close()
	check(GameState.load_game() and GameState.lead == "rhys", "a save from before the lead choice loads as Rhys")

	# A crafted scene: LEAD, a route block each way, an unknown condition, a
	# card, a choice with a route-only option, effects, {If option 2}, a fight.
	GameState.new_game()
	var mini := {"id": "test", "title": "A crafted scene", "steps": [
		{"line": ["LEAD", "First line."], "emote": ""},
		{"direction": "She drops the bucket."},
		{"if": "route:ilka", "text": "Ilka route", "steps": [{"line": ["Ilka", "Only on her route."], "emote": ""}]},
		{"if": "route:rhys", "text": "Rhys route", "steps": [{"line": ["CO-LEAD", "Only on his route."], "emote": "!"}]},
		{"if": "?If the moon is hollow", "text": "If the moon is hollow", "steps": [{"line": ["Teo", "Never said."], "emote": ""}]},
		{"card": "\"And I saw a star fall from heaven unto the earth.\" · Revelation 9:1 (KJV)"},
		{"choice": {"prompt": "Pick one.", "options": [
			{"route": "ilka", "text": "Ilka only.", "effects": [{"harvest": -50}], "steps": [], "number": 1},
			{"text": "Help them.", "effects": [{"affection": ["amos", "lead", 3]}, {"affection": ["co_lead", "lead", 4]}, {"harvest": 2},
				{"flag": "scene_test_flag"}, {"harvest": 7, "if": "route:ilka"}], "steps": [{"line": ["Amos", "Good."], "emote": ""}], "number": 2},
		]}},
		{"if": "choice:2", "text": "If option 2", "steps": [{"line": ["LEAD", "Last line."], "emote": ""}]},
		{"battle": "Warder ×2", "name": "Warder ×2"},
		{"system": "A system message."},
	]}
	var aff0 := GameState.affection_of("rhys", "ilka")
	var runner := SceneRunner.new()
	var fights: Array = []
	runner.battle.connect(func(fight: String, _text: String, enemies: Array) -> void: fights.append("%s: %s" % [fight, ", ".join(PackedStringArray(enemies))]))
	await runner.play_scene(mini)
	var said: Array = runner.lines.map(func(l: Array) -> String: return "%s: %s" % [l[0], l[1]])
	check(said == ["Rhys: First line.", "Ilka: Only on his route.", "Amos: Good.", "Rhys: Last line.", ": A system message."],
		"a scene plays its lines in order, LEAD and CO-LEAD named, the Ilka block and an unknown condition skipped (%s)" % [said])
	var logged: Array = GameState.dialogue_log.slice(-5).map(func(l: Array) -> String: return String(l[1]))
	check(logged == ["First line.", "Only on his route.", "Good.", "Last line.", "A system message."],
		"the scene's lines go through the dialogue box and into the log (%s)" % [logged])
	check(runner.cards == ["~\"And I saw a star fall from heaven unto the earth.\"\nRevelation 9:1 (KJV)"],
		"a [CARD] shows as a story card, a quoted verse as a verse card (%s)" % [runner.cards])
	check(runner.choices == [2] and GameState.harvest == 2 and GameState.affection_of("amos", "rhys") == 3
		and GameState.affection_of("rhys", "ilka") == aff0 + 4 and GameState.flags.get("scene_test_flag", false),
		"on Rhys's route the choice offers its open option; its Harvest, affection and flag apply, not the Ilka-only ones (Harvest %d)" % GameState.harvest)
	check(runner.trace.has("direction: She drops the bucket.") and runner.trace.has("skip: {Ilka route}")
		and SceneRunner.last_trace == runner.trace, "stage directions and skipped blocks are kept for the debug room, not shown")
	check(fights == ["Warder ×2: warder, warder"], "a [BATTLE] is signalled with its formation when its enemies exist (%s)" % [fights])
	GameState.new_game_as("ilka")
	var runner2 := SceneRunner.new()
	await runner2.play_scene(mini)
	check(runner2.lines.size() >= 2 and runner2.lines[0] == ["Ilka", "First line."] and runner2.lines[1] == ["Ilka", "Only on her route."]
		and runner2.choices == [1] and GameState.harvest == -50 and not runner2.trace.has("line: Ilka: Last line."),
		"on Ilka's route LEAD is Ilka, her block plays, and her option is offered (%s)" % [runner2.choices])

	# Real scenes from the script, end to end.
	GameState.new_game()
	var r3 := SceneRunner.new()
	var played: bool = await r3.play("02a")
	check(played and r3.lines.size() >= 10 and r3.lines[0][0] == "Tobin" and not GameState.dialogue_active,
		"scene 02a (the Venn house) plays end to end (%d lines)" % r3.lines.size())
	var r4 := SceneRunner.new()
	await r4.play("04d")
	check(GameState.party.has("pell") and GameState.flags.get("joined_pell", false) and r4.trace.has("skip: {If Calder}")
		and r4.lines.has(["Pell", "CALDER! Calder, I can build something, I can build a rope..."]),
		"scene 04d's choice pulls Pell out: she joins, her block plays and Calder's is skipped")
	var r5 := SceneRunner.new()
	var none: bool = await r5.play("no_such_scene")
	check(not none, "an unknown scene id plays nothing")
	GameState.new_game()
	var r6 := SceneRunner.new()
	await r6.play("00l")
	check(GameState.lead == "rhys" and GameState.flags.get("message_promise", false) and r6.cards.size() == 2,
		"the Prelude's last scene: the first message and the first lead are taken, its two cards shown")

	# Long options wrap and share the row (the script's choices run long).
	GameState.auto_advance = false
	_choose_into_flag("Rhys looks into the shaft.", ["It's a natural formation. There's an explanation.", "I don't know what that is.", "Say nothing. Step back from the edge."])
	await get_tree().process_frame
	var opts := _choice_buttons()
	check(opts.size() == 3 and opts[0].autowrap_mode != TextServer.AUTOWRAP_OFF and opts[0].size_flags_horizontal == Control.SIZE_EXPAND_FILL,
		"long choice options wrap and share the dialogue box's row")
	if opts.size() == 3:
		opts[1].pressed.emit()
	await wait_until(func() -> bool: return GameState.flags.has("scene_test_pick"), 2.0)
	check(int(GameState.flags.get("scene_test_pick", 0)) == 2, "a wrapped option is picked like any other")
	GameState.auto_advance = true

	# The title's lead choice.
	var title = TitleScene.instantiate()
	add_child(title)
	await get_tree().process_frame
	title._new_game()
	await get_tree().process_frame
	var focus := get_viewport().gui_get_focus_owner()
	var picks: Array = title.find_children("Pick_*", "Button", true, false)
	check(title.lead_choice_open() and picks.size() == 2 and focus != null and String(focus.name) == "Pick_rhys"
		and (focus as Button).text == "Rhys Kade", "New Game asks whose story to follow, Rhys and Ilka side by side, Rhys focused")
	_push_action("ui_cancel")
	await get_tree().process_frame
	focus = get_viewport().gui_get_focus_owner()
	check(not title.lead_choice_open() and focus != null and (focus as Button).text == "New Game", "cancel goes back to the title menu")
	title.queue_free()
	await get_tree().process_frame

	# The debug room: the Lead toggle and the Play scene list.
	GameState.new_game()
	GameState.debug_mode = true
	var menu := CampMenu.new()
	add_child(menu)
	menu.open()
	await get_tree().process_frame
	menu._show_page("Debug", false)
	await get_tree().process_frame
	var lt: Button = menu.find_child("LeadToggle", true, false)
	if lt:
		lt.pressed.emit()
	check(lt != null and GameState.lead == "ilka" and lt.text.contains("Ilka"), "the debug room switches the lead (%s)" % (lt.text if lt else "no button"))
	var listed := menu.find_children("Scene_*", "Button", true, false)
	check(listed.size() == scenes.size() and menu.find_child("Scene_04c", true, false) != null,
		"the debug room lists every scene to play (%d)" % listed.size())
	var b02: Button = menu.find_child("Scene_02b", true, false)
	if b02:
		b02.pressed.emit()
	await get_tree().process_frame
	check(not menu.is_open() and menu._scene_runner != null, "a scene button closes the menu and plays the scene")
	await wait_until(func() -> bool: return menu._scene_runner == null, 10.0)
	check(menu._scene_runner == null and GameState.dialogue_log[-1][1] == "Shepherd's Count, tier 2, is open at the fold any day but the Sabbath.",
		"the debug room plays scene 02b to its last line (%s)" % [GameState.dialogue_log[-1]])
	menu.queue_free()
	GameState.debug_mode = false
	GameState.new_game()
	await get_tree().process_frame


## How many scenes the script's chapters from..to hold: every "## 4(c)"
## sub-scene heading, and every "# 6C" part that is a scene in itself.
func _script_scene_headings(from: int, to: int) -> int:
	var sub := RegEx.create_from_string("^## \\d+[A-Z]?\\([a-z]\\d?\\) ")
	var part := RegEx.create_from_string("^# \\d+[A-Z] · ")
	var n := 0
	var dirs: Array[String] = ["res://script"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		var da := DirAccess.open(d)
		if da == null:
			continue
		for sub_dir: String in da.get_directories():
			dirs.append(d.path_join(sub_dir))
		for fname: String in da.get_files():
			if not fname.ends_with(".md") or not fname.substr(0, 2).is_valid_int():
				continue
			var ch := fname.substr(0, 2).to_int()
			if ch < from or ch > to:
				continue
			var pending := false
			for l: String in FileAccess.get_file_as_string(d.path_join(fname)).split("\n"):
				var t := l.strip_edges()
				if sub.search(l) != null:
					n += 1
					pending = false
				elif part.search(l) != null:
					pending = true
				elif pending and t != "" and t != "---":
					if not t.begins_with("#"):
						n += 1
					pending = false
	return n


func _check_scene_steps(sid: String, steps: Array, bad: Array[String]) -> void:
	const KINDS := ["line", "direction", "card", "choice", "if", "battle", "item", "party", "codex", "system", "craft", "split", "regroup"]
	const EFFECTS := ["affection", "harvest", "resolve", "flag", "join", "recipe", "chapter", "lead"]
	for s: Variant in steps:
		var st: Dictionary = s
		var kind := ""
		for k: String in KINDS:
			if st.has(k):
				kind = k
				break
		if kind == "":
			bad.append("%s: step %s" % [sid, st.keys()])
		elif kind == "line" and ((st["line"] as Array).size() != 2 or String(st["line"][1]) == ""):
			bad.append("%s: line %s" % [sid, st["line"]])
		elif kind == "if":
			var cond := String(st["if"])
			if not (cond.begins_with("?") or cond.get_slice(":", 0) in ["route", "flag", "party", "choice"]):
				bad.append("%s: condition %s" % [sid, cond])
			_check_scene_steps(sid, st["steps"], bad)
		elif kind == "choice":
			var options: Array = st["choice"]["options"]
			if options.is_empty():
				bad.append("%s: a choice with no options" % sid)
			for o: Variant in options:
				var opt: Dictionary = o
				if String(opt.get("text", "")) == "":
					bad.append("%s: an option with no label" % sid)
				for e: Variant in opt.get("effects", []):
					var known := false
					for k: String in EFFECTS:
						if (e as Dictionary).has(k):
							known = true
					if not known:
						bad.append("%s: effect %s" % [sid, e])
				_check_scene_steps(sid, opt.get("steps", []), bad)


func _choose_into_flag(question: String, options: Array) -> void:
	var pick := await GameState.choose(question, options)
	GameState.flags["scene_test_pick"] = pick + 1


func _push_action(action: String) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		get_viewport().push_input(ev)


func _choice_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for c in GameState._dlg_choices.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append(c as Button)
	return out


func _live_toasts() -> Array[Control]:
	var out: Array[Control] = []
	for n in get_tree().get_nodes_in_group("quest_toast"):
		if not n.is_queued_for_deletion():
			out.append(n as Control)
	return out


## Lets a test line run out on its own (auto-advance) and waits for the box to close.
func _end_dialogue() -> void:
	GameState.auto_advance = true
	if GameState._dlg_waiting:
		GameState._dlg_waiting = false
		GameState.dialogue_finished.emit()
	await wait_until(func() -> bool: return not GameState.dialogue_active, 2.0)
	GameState.auto_advance = false


func _scene_then_effect(lines: Array) -> void:
	await GameState.say(lines)
	GameState.flags["dialogue_test_after"] = true
	GameState.add_item("bread")
	await GameState.say([["Ilka", "Scene line six, chained on."]])
	GameState.flags["dialogue_test_chain"] = true


func _scene_then_choice(lines: Array) -> void:
	await GameState.say(lines)
	var pick := await GameState.choose("Go on?", ["Yes", "No"])
	GameState.flags["dialogue_test_pick"] = pick + 1


func _test_town() -> void:
	print("[town]")
	GameState.new_game()
	GameState.flags["prologue"] = true
	var town = TownScene.instantiate()
	add_child(town)
	await wait(0.3)
	check(town.leader != null and town.followers.size() == 1, "party walks in Bethabara")
	check(town.people.size() >= 6, "townsfolk are out (%d)" % town.people.size())
	for id: String in ["miriam", "bram", "joss", "ezra"]:
		await town.talk(id)
		check(not town._busy, "talked to " + id)
	GameState.party["rhys"]["hp"] = 1
	var money := GameState.denarii
	await town.talk("hosea")
	check(GameState.party["rhys"]["hp"] == GameState.stats("rhys")["max_hp"], "resting at the inn restores HP to the full max, skills and gear included (%d of %d)"
		% [GameState.party["rhys"]["hp"], GameState.stats("rhys")["max_hp"]])
	check(GameState.denarii == money - TownScript.INN_COST, "the inn costs %d denarii" % TownScript.INN_COST)
	check(GameState.flags.get("fellowship_inn", false), "first night at the inn plays the Fellowship scene")
	_check_open_world_dressing(town, "Bethabara", 8, 20)
	_check_minimap(town, 6)
	check(get_tree().get_nodes_in_group("waystone").filter(func(n: Node) -> bool: return town.is_ancestor_of(n)).size() == 1, "Bethabara has a waystone")
	GameState.flags.erase("waystone_seen")
	town.leader.position = TownScript.WAYSTONE + Vector3(0, 0, 1.5)
	check(town._near_waystone(), "the party can stand at the town waystone")
	await town.waystone_travel()
	check(not town._busy and GameState.location == "town", "the town waystone only reads until the Gates' waystone is found")
	GameState.quest_start("expedition")
	check(GameState.current_objective() != "", "there is a current objective")
	var objs := get_tree().get_nodes_in_group("objective").filter(func(n: Node) -> bool: return town.is_ancestor_of(n))
	check(objs.size() == 1, "Bethabara shows the objective on screen")
	var chatter = town.get_node_or_null("Chatter")
	check(chatter != null, "Bethabara has field chatter")
	if chatter:
		var b: Label3D = chatter.bubble(town.leader, "Fig trees.")
		check(b.is_in_group("chatter_bubble") and b.get_parent() == town.leader, "a chatter bubble shows over the leader")
		chatter.bubble(town.leader, "Again.")
		await get_tree().process_frame
		check(town.leader.get_children().filter(func(n: Node) -> bool: return n.is_in_group("chatter_bubble") and not n.is_queued_for_deletion()).size() == 1,
			"a new bubble replaces the old one")
	GameState.quest_start("lost_ewe")
	var toasts := get_tree().get_nodes_in_group("quest_toast")
	check(toasts.size() >= 1 and (toasts[-1] as Control).anchor_right == 1.0, "the quest toast is centred on screen")
	town.queue_free()
	await get_tree().process_frame


## Bethabara is built from its layout file (data/town_layouts/bethabara.tres)
## and stands exactly as the old hand-placed town did: the same pieces,
## lights and collision, with the inn door, Lydia's counter, the north gate
## and the waystone where they always stood.
func _test_town_layout() -> void:
	print("[town layout]")
	const Content := preload("res://scripts/data/content.gd")
	const LayoutData := preload("res://scripts/data/res/town_layout_data.gd")
	var lay: Dictionary = TownScript.LAYOUT
	check(Places.PLACES.get("bethabara", {}).get("layout", "") == "bethabara" and not lay.is_empty() and lay == Content.town_layout("bethabara"),
		"Bethabara's place file names its layout file, and the town reads it")
	var counts := {}
	for k: String in ["sky", "grounds", "buildings", "props", "walls", "gates", "lamps", "trees", "grass", "clearings", "exits"]:
		counts[k] = (lay.get(k, []) as Array).size()
	check(counts == {"sky": 2, "grounds": 3, "buildings": 8, "props": 3, "walls": 5, "gates": 1, "lamps": 6, "trees": 34, "grass": 2, "clearings": 2, "exits": 1},
		"Bethabara's layout lists the old town's pieces (%s)" % [counts])
	var inn: Array = LayoutData.with_role(lay, "inn")
	var shop: Array = LayoutData.with_role(lay, "shop")
	check(inn.size() == 1 and String(inn[0].get("keeper", "")) == "hosea" and shop.size() == 1 and String(shop[0].get("keeper", "")) == "lydia",
		"the layout names Hosea's inn and Lydia's stall")
	var exits: Array = lay.get("exits", [])
	var exit_pos := Vector3.INF
	if exits.size() == 1:
		exit_pos = exits[0]["pos"]
	check(is_equal_approx(exit_pos.z, TownScript.EXIT_Z) and LayoutData.waystone(lay) == TownScript.WAYSTONE,
		"the layout's north gate exit and waystone match the town's EXIT_Z and WAYSTONE")

	GameState.new_game()
	GameState.flags["prologue"] = true
	var town = TownScene.instantiate()
	add_child(town)
	await wait(0.2)
	var missing: Array[String] = []
	for n: String in ["House0", "House1", "House2", "House3", "House4", "House5", "Inn", "Chapel", "Well", "Stall", "Waystone", "NorthGate", "Tree0", "Tree33"]:
		if town.get_node_or_null(n) == null:
			missing.append(n)
	check(missing.is_empty(), "every building, prop, gate and tree of the layout stands in the town under its name (missing: %s)" % [missing])
	# Where the old code put them: the inn's door faces the square (east),
	# Lydia's counter, the north gate's arch and the waystone.
	var spots := {"Inn/Door": Vector3(-11.42, 1.5, -2.0), "Stall/Counter": Vector3(-2.0, 0.5, -16.3),
		"NorthGate": Vector3(0, 0, -26), "Waystone": TownScript.WAYSTONE, "Chapel": Vector3(16, 0, -5), "Well": Vector3(0, 0, -2)}
	var off: Array[String] = []
	for path: String in spots:
		var node := town.get_node_or_null(path) as Node3D
		var want: Vector3 = spots[path]
		if node == null or node.global_position.distance_to(want) > 0.01:
			off.append(path)
	check(off.is_empty(), "the inn door, shop counter, north gate, waystone, chapel and well stand where they stood (off: %s)" % [off])
	var inn_node := town.get_node_or_null("Inn") as Node3D
	var chapel := town.get_node_or_null("Chapel") as Node3D
	check(inn_node != null and chapel != null and is_equal_approx(inn_node.rotation.y, PI * 0.5) and is_equal_approx(chapel.rotation.y, -PI * 0.5),
		"the inn and the chapel turn their doors toward the square")
	check(town.lights.size() == 14, "the town keeps its 14 flickering lamplights (%d)" % town.lights.size())
	# Every solid piece (Npcs are scripted bodies and left out): 7 houses with
	# the inn (footing and walls), the chapel (5 with its doorway), the well,
	# the stall's counter, the waystone, 5 wall runs, 2 gate towers, the
	# gate's arch (2), the block on the road outside and 8 yard trees.
	var bodies := 0
	var sum := Vector3.ZERO
	for b: Node in town.find_children("*", "StaticBody3D", true, false):
		if b.get_script() == null:
			bodies += 1
			sum += (b as Node3D).global_position
	check(bodies == 40 and sum.distance_to(Vector3(26.8, 74.1986, -183.3)) < 0.05,
		"the town collides exactly as before: %d solid pieces, positions summing to %s" % [bodies, sum])
	town.queue_free()
	await get_tree().process_frame


## Each town layout lays out a place that names it back; the keepers it names
## live in that town, each exit passes a gate of the layout and opens a known
## scene, and every piece is a kind the town builder knows.
func _check_town_layout_links() -> void:
	const Content := preload("res://scripts/data/content.gd")
	var bad: Array[String] = []
	for id: String in Places.PLACES:
		var named := String(Places.PLACES[id].get("layout", ""))
		if named != "" and Content.town_layout(named).is_empty():
			bad.append("%s: layout %s" % [id, named])
	var layouts := Content.town_layouts()
	var kinds := {"buildings": ["house", "inn", "chapel"], "props": ["well", "stall", "waystone", "fold", "junk", "targets", "loom"], "lamps": ["lamp_post"],
		"trees": ["olive", "oak", "cypress"], "sky": ["city", "beam"]}
	for id: String in layouts:
		var lay: Dictionary = layouts[id]
		var place := String(lay.get("place", ""))
		var pl: Dictionary = Places.PLACES.get(place, {})
		if pl.is_empty() or String(pl.get("layout", "")) != id:
			bad.append("%s: place %s" % [id, place])
			continue
		var folks := Content.npcs(String(pl.get("npcs", "")))
		for list: String in kinds:
			for e: Dictionary in lay.get(list, []):
				var kind := String(e.get("style" if list == "buildings" else "kind", ""))
				if not (kinds[list] as Array).has(kind):
					bad.append("%s: %s kind %s" % [id, list, kind])
				var keeper := String(e.get("keeper", ""))
				if keeper != "" and not folks.has(keeper):
					bad.append("%s: keeper %s" % [id, keeper])
		for e: Dictionary in lay.get("grounds", []) + lay.get("walls", []) + lay.get("gates", []):
			var mat := String(e.get("mat", ""))
			if mat != "" and not EnvBuilder.SURFACES.has(mat):
				bad.append("%s: material %s" % [id, mat])
		var gate_ids: Array[String] = []
		for g: Dictionary in lay.get("gates", []):
			gate_ids.append(String(g.get("id", "")))
		for ex: Dictionary in lay.get("exits", []):
			var to := String(ex.get("to", ""))
			if not gate_ids.has(String(ex.get("gate", ""))) or not (to == "world" or to == "town" or not Places.for_location(to).is_empty()):
				bad.append("%s: exit %s" % [id, ex.get("id", "")])
	check(bad.is_empty(), "every town layout lays out a place that names it, with known keepers, kinds, materials, gates and exits (bad: %s)" % [bad])


## Generic towns (content scope, Phase 2): the town scene builds whichever
## town GameState.town_id names, from its place, layout and townsfolk files.
## Harrowmere, Ilka's home (script 02), stands where the crater opens later:
## the map offers it in the Opening and Act I until it is swallowed, and the
## crater after. Its townsfolk speak their lines from their files, and
## Bethabara builds exactly as before.
func _test_harrowmere() -> void:
	print("[harrowmere]")
	GameState.auto_advance = true
	const Content := preload("res://scripts/data/content.gd")
	const LayoutData := preload("res://scripts/data/res/town_layout_data.gd")
	var hm: Dictionary = Places.PLACES.get("harrowmere", {})
	var hm_pos: Vector3 = hm.get("map_pos", Vector3.INF)
	var lay := Content.town_layout("harrowmere")
	check(hm.get("location", "") == "town" and hm.get("kind", "") == "town" and hm.get("layout", "") == "harrowmere"
		and hm.get("npcs", "") == "harrowmere" and hm.get("region", "") == "dry_river" and hm_pos.is_equal_approx(WorldScript.CRATER_POS)
		and not lay.is_empty() and lay.get("place", "") == "harrowmere",
		"Harrowmere's place file names its layout and townsfolk, and it stands where the crater opens")
	var none := {}
	var gone := {"harrowmere_swallowed": true}
	check(Places.is_open("harrowmere", 0, none) and Places.is_open("harrowmere", 1, none) and not Places.is_open("harrowmere", 1, gone)
		and not Places.is_open("harrowmere", 2, none) and not Places.is_open("harrowmere", 3, none),
		"Harrowmere can be entered in the Opening and Act I, until it is swallowed")
	check(not Places.is_open("gates", 0, none) and not Places.is_open("gates", 1, none) and Places.is_open("gates", 1, gone)
		and Places.is_open("gates", 3, none) and Places.is_open("bethabara", 0, none) and Places.is_open("bethabara", 3, none)
		and not Places.is_open("nowhere", 3, none),
		"the crater opens with the swallowing or from Act II on, and Bethabara is open in every act")
	var built: Array[String] = []
	for e: Dictionary in lay.get("buildings", []):
		built.append(String(e.get("id", "")))
	var props := {}
	for e: Dictionary in lay.get("props", []):
		props[String(e.get("kind", ""))] = true
	check(built.has("venn_house") and built.has("chapel") and built.has("inn") and built.has("healer") and built.has("weaver") and built.has("smithy")
		and props.has("well") and props.has("stall") and props.has("fold") and props.has("targets") and props.has("junk") and props.has("loom")
		and LayoutData.with_role(lay, "inn").size() == 1 and LayoutData.waystone(lay) == Vector3.INF,
		"Harrowmere's layout has the Venn house, chapel, inn, healer's, weaver's and smithy, the well, stalls, sheepfold and Sling Gallery")

	# Townsfolk and their lines (script 02, 2(b) and 2(c), word for word).
	var folk := Content.npcs("harrowmere")
	var said := Content.npc_talk("harrowmere")
	check(folk.keys() == ["widow", "joel", "joels_wife", "pell", "calder", "amos"] and said.keys() == folk.keys(),
		"Harrowmere's townsfolk load in spawn order (%s)" % [folk.keys()])
	var widow: Dictionary = said.get("widow", {})
	var w_talk: Array = widow.get("talk", [])
	var w_post: Array = widow.get("post", [])
	check(w_talk.size() == 3 and w_talk[0] == ["Widow at the Well", "Rope's longer every month, Ilka. My arms aren't."]
		and w_post == [["Widow at the Well", "Your mother drew my water every day for six years. I keep expecting her round the corner."]],
		"a townsperson's file keeps their lines and their repeat line word for word")
	var shaped := true
	for id: String in said:
		var d: Dictionary = said[id]
		var first: Array = d["talk"]
		var lines: Array = first + (d["post"] as Array)
		if first.is_empty():
			shaped = false
		for line: Variant in lines:
			if not (line is Array) or (line as Array).size() != 2 or not (line[0] is String) or not (line[1] is String):
				shaped = false
		var mate := String(d["shares"])
		if mate != "" and String((said.get(mate, {}) as Dictionary).get("shares", "")) != id:
			shaped = false
	check(shaped, "every Harrowmere townsperson has lines as [speaker, text] pairs, and partners name each other")
	check(Content.npc_talk("bethabara").size() == 7 and (Content.npc_talk("bethabara")["miriam"]["talk"] as Array).is_empty(),
		"Bethabara's townsfolk keep their hand-written lines in the town script")

	# The town the party is in is kept in saves.
	GameState.new_game()
	check(GameState.town_id == "bethabara", "a new game's town is Bethabara")
	GameState.town_id = "harrowmere"
	check(GameState.save_game(), "a save in Harrowmere writes")
	GameState.new_game()
	check(GameState.load_game() and GameState.town_id == "harrowmere", "the town the party is in comes back from a save")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	old.erase("town_id")
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old, "\t"))
	f.close()
	check(GameState.load_game() and GameState.town_id == "bethabara", "a save from before towns were kept loads in Bethabara")
	GameState.town_id = "harrowmere"
	check(GameState.waystone_arrival("bethabara") == "town" and GameState.town_id == "bethabara", "travel to Bethabara's waystone arrives in Bethabara")

	# Entering Harrowmere in the Opening: its layout, townsfolk and lines.
	GameState.new_game()
	GameState.act = 0
	GameState.town_id = "harrowmere"
	GameState.town_pos = hm.get("arrive", Vector3.ZERO)
	var town = TownScene.instantiate()
	add_child(town)
	await wait(0.3)
	check(town.town_id == "harrowmere" and not town.is_bethabara() and GameState.place_name == "Harrowmere" and GameState.location == "town"
		and TownScript.LAYOUT == lay and TownScript.PLACE.get("name", "") == "Harrowmere",
		"the town scene builds Harrowmere from its files when the party is there")
	var missing: Array[String] = []
	for n: String in ["VennHouse", "Chapel", "Inn", "Healer", "Weaver", "Smithy", "House0", "House1", "Well", "Stall0", "Stall1", "Fold", "Junk",
			"SlingGallery", "Loom", "NorthGate"]:
		if town.get_node_or_null(n) == null:
			missing.append(n)
	check(missing.is_empty(), "Harrowmere's buildings, well, stalls, sheepfold, junk heap, Sling Gallery and gate stand under their names (missing: %s)" % [missing])
	var fold: Node = town.get_node_or_null("Fold")
	var flock := fold.find_children("Sheep*", "", true, false).size() if fold != null else 0
	check(flock == 8, "the sheepfold holds its flock (%d)" % flock)
	check(town.people.keys() == folk.keys() and not town.people.has("hosea") and not town.people.has("lydia"),
		"Harrowmere's townsfolk are out, and none of Bethabara's (%s)" % [town.people.keys()])
	check(get_tree().get_nodes_in_group("waystone").filter(func(n: Node) -> bool: return town.is_ancestor_of(n)).is_empty()
		and town.waystone_at == Vector3.INF and not town._near_waystone() and is_equal_approx(town.exit_z, -25.0),
		"Harrowmere has no waystone and leaves by its north road")
	check(not GameState.flags.has("prologue") and not town._busy, "Bethabara's prologue does not play in Harrowmere")
	check(town.objective_target() == Vector3(0, 0, town.exit_z),
		"with the objective in Bethabara, Harrowmere's marker points at the way out (%s)" % [town.objective_target()])
	_check_open_world_dressing(town, "Harrowmere", 6, 20)
	_check_minimap(town, 7)
	await town.talk("widow")
	check(not town._busy and town.has_talked("widow") and GameState.dialogue_log[-1] == w_talk[-1],
		"talking to the widow at the well plays her lines from her file")
	check(town.data_lines("widow") == w_post, "after that she says her repeat line")
	await town.talk("widow")
	check(GameState.dialogue_log[-1] == w_post[-1], "and says it when the party talks to her again")
	var wife_line := ["Farmer Joel", "She told you, didn't she. She tells everyone before I can."]
	await town.talk("joels_wife")
	check(GameState.dialogue_log[-1] == wife_line, "talked to first, Joel's wife tells the news before he can")
	await town.talk("joel")
	check(GameState.dialogue_log[-1] == wife_line and not town.has_talked("joel"), "then Joel repeats the exchange his wife began")
	await town.talk("calder")
	check(GameState.dialogue_log[-1] == ["", "He doesn't finish it."] and not town._busy, "Calder answers with his harp and three words")
	town.queue_free()
	await get_tree().process_frame

	# Bethabara is untouched.
	GameState.new_game()
	GameState.flags["prologue"] = true
	var beth = TownScene.instantiate()
	add_child(beth)
	await wait(0.2)
	check(beth.is_bethabara() and TownScript.LAYOUT == Content.town_layout("bethabara") and TownScript.INN_COST == 10 and beth.people.has("hosea")
		and beth.get_node_or_null("Waystone") != null and is_equal_approx(beth.exit_z, TownScript.EXIT_Z) and beth.waystone_at == TownScript.WAYSTONE
		and is_equal_approx(beth.camera_max_z, 7.5),
		"after Harrowmere, a new game's town is Bethabara again, with its files, inn, townsfolk, waystone and camera")
	beth.queue_free()
	await get_tree().process_frame

	# The map: Harrowmere in the Opening and Act I, the crater once it is swallowed or from Act II.
	GameState.new_game()
	GameState.act = 0
	GameState.world_pos = WorldScript.CRATER_POS + Vector3(-12, 0, 12)
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	check(world.places.has("harrowmere") and world.places.has("bethabara") and not world.places.has("gates") and not world.terrain.crater
		and _live_named(world, "Harrowmere") == 1 and _live_named(world, "Crater") == 0,
		"in the Opening the map shows and offers Harrowmere, not the crater (%s)" % [world.places.keys()])
	world.leader.position = world._y(WorldScript.CRATER_POS + Vector3(-6, 0, 6))
	check(world._nearest_place() == "harrowmere" and is_equal_approx(world.height(WorldScript.CRATER_POS.x, WorldScript.CRATER_POS.z), 1.4)
		and world.terrain_at(world.leader.position) == "safe" and world.area_at(world.leader.position) == "valley",
		"Harrowmere stands on level ground, safe from random fights, and can be entered")
	GameState.act = 3
	await wait_until(func() -> bool: return world.terrain.act == 3 and not world.streamer.building(), 10.0)
	check(world.places.has("gates") and not world.places.has("harrowmere") and world.terrain.crater
		and _live_named(world, "Crater") == 1 and _live_named(world, "Harrowmere") == 0,
		"in the slice's Act III the map shows and offers the crater, not Harrowmere (%s)" % [world.places.keys()])
	GameState.act = 1
	await wait_until(func() -> bool: return world.terrain.act == 1 and not world.streamer.building(), 10.0)
	check(world.places.has("harrowmere") and not world.places.has("gates") and not world.terrain.crater,
		"in Act I, before the swallowing, Harrowmere still stands")
	GameState.flags["harrowmere_swallowed"] = true
	await wait_until(func() -> bool: return world.terrain.crater and not world.streamer.building(), 10.0)
	check(world.places.has("gates") and not world.places.has("harrowmere") and _live_named(world, "Crater") == 1 and _live_named(world, "Harrowmere") == 0,
		"once Harrowmere is swallowed the crater opens where it stood")
	world.queue_free()
	await get_tree().process_frame
	GameState.new_game()


## How many nodes of this name stand under a scene, not counting any freed.
func _live_named(root: Node, node_name: String) -> int:
	return root.find_children(node_name, "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


## The slice's recruits each get one Fellowship scene at the inn (script/side/37-slice-recruits.md).
func _test_recruit_fellowship() -> void:
	print("[recruit fellowship]")
	for member: String in ["pell", "tamsin"]:
		GameState.new_game()
		GameState.flags["prologue"] = true
		GameState.flags["fellowship_inn"] = true
		GameState.denarii = 100
		GameState.recruit(member)
		var flag := "fellowship_%s_1" % member
		var town = TownScene.instantiate()
		add_child(town)
		await wait(0.3)
		var before := GameState.affection_of(member, "rhys")
		await town.talk("hosea")
		check(not town._busy, "rested at the inn with %s" % member)
		check(GameState.flags.get(flag, false), "%s's inn scene plays on a later rest" % member)
		check(GameState.affection_of(member, "rhys") == before + 3, "%s's inn scene raises affection by 3 (%d -> %d)" % [member, before, GameState.affection_of(member, "rhys")])
		await town.talk("hosea")
		check(GameState.affection_of(member, "rhys") == before + 3, "%s's inn scene does not replay" % member)
		town.queue_free()
		await get_tree().process_frame
	GameState.new_game()
	GameState.flags["prologue"] = true
	GameState.flags["fellowship_inn"] = true
	var recruit_scenes := TownScript.FELLOWSHIP.keys().filter(func(f: String) -> bool:
		return GameState.RECRUITS.has(TownScript.FELLOWSHIP[f]["member"]))
	check(recruit_scenes == ["fellowship_pell_1", "fellowship_tamsin_1"], "there are two recruit inn scenes, Pell's first (%s)" % [recruit_scenes])
	var town2 = TownScene.instantiate()
	add_child(town2)
	await wait(0.3)
	check(town2._fellowship_scene() == "", "no recruit scene without a recruit in the party")
	town2.queue_free()
	await get_tree().process_frame


## The Act I side stories on the world map (data/quests/, played by
## scripts/data/side_stories.gd): they open only in their act, every point
## stands on walkable ground, and Mending Nets plays through to its reward.
func _test_side_stories_world(world: Node) -> void:
	const SideStories := preload("res://scripts/data/side_stories.gd")
	const Quests := preload("res://scripts/data/quests.gd")
	var act1 := ["mending_nets", "locust_season", "man_at_the_tombs"]
	for qid: String in act1:
		check(not GameState.quests.has(qid), "%s does not open in Act III" % qid)
	GameState.act = 1
	world.redress()
	await get_tree().process_frame
	for qid: String in act1:
		check(GameState.quest_active(qid, 0), "%s opens on the world map in Act I" % qid)
		for t: String in Quests.QUESTS[qid]["targets"]:
			var at: Variant = SideStories.point(t, "world")
			check(at is Vector3 and world.terrain.walkable(at.x, at.z), "%s's point %s is on walkable ground" % [qid, t])
	check(world.spots.has("story:mending_nets"), "Old Zebedee waits at Kinneret Landing")
	world.leader.position = world._y(world.spots["story:mending_nets"][1])
	check(world._spot_near() == "story:mending_nets", "the landing offers the side story's prompt")
	var money: int = GameState.denarii
	await world.use_spot("story:mending_nets")
	check(GameState.quest_active("mending_nets", 1), "talking to Zebedee moves Mending Nets on")
	for i in 3:
		await SideStories.play(GameState, "mending_nets")
	check(GameState.quest_done("mending_nets") and GameState.denarii == money + 40 and GameState.flags.get("fishing_open", false),
		"Mending Nets pays 40 denarii and opens fishing")
	var harvest: int = GameState.harvest
	SideStories.advance(GameState, "locust_season")
	SideStories.advance(GameState, "locust_season")
	check(GameState.quest_done("locust_season") and GameState.harvest == harvest + 3, "Locust Season raises Harvest by 3")
	check(SideStories.lines(GameState, [["LEAD", "x"]])[0][0] == GameState.party[GameState.leader_id]["name"], "LEAD lines are spoken by the leader")
	GameState.act = 3
	world.redress()
	await get_tree().process_frame
	check(not world.spots.has("story:man_at_the_tombs"), "Act I side stories leave the map outside Act I")


func _test_world_map() -> void:
	print("[world map]")
	GameState.new_game()
	GameState.world_pos = Vector3.ZERO
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var leader = world.leader
	check(leader != null and world.followers.size() == 1, "party walks the world map")
	check(absf(leader.position.y - world.height(leader.position.x, leader.position.z)) < 0.05, "leader stands on the terrain")
	var start_z: float = leader.position.z
	leader.scripted_dir = Vector3(0, 0, -1)
	await wait(0.8)
	leader.scripted_dir = Vector3.ZERO
	check(start_z - leader.position.z > 2.0, "leader walks across the map (%.2f)" % (start_z - leader.position.z))
	leader.position = WorldScript.TOWN_POS + Vector3(0, 0, -8)
	check(world._nearest_place() == "bethabara", "Bethabara can be entered from the map")
	leader.position = WorldScript.CRATER_POS + Vector3(-8, 0, 8)
	check(world._nearest_place() == "gates", "the crater can be entered from the map")
	check(Places.PLACES["bethabara"]["map_pos"] == WorldScript.TOWN_POS and Places.PLACES["gates"]["map_pos"] == WorldScript.CRATER_POS,
		"the place files stand where the valley draws Bethabara and the crater")
	_check_open_world_dressing(world, "valley", 30, 12)
	_check_minimap(world, 2)
	await _test_side_stories_world(world)
	world.queue_free()
	await get_tree().process_frame
	_test_clutter_density()
	_test_tree_limbs_stay_on_tree()


## The world map streams its regions (content scope, Phase 1): the valley is
## built at the start, the Lake and the Tombs only as the party nears their
## passes, far regions are freed, regions meet without a seam, and the act
## re-dresses the land in place.
func _test_world_streaming() -> void:
	print("[world streaming]")
	GameState.new_game()
	GameState.world_pos = Vector3.ZERO
	# The seam: every region's own shape leaves the shared ground alone near
	# its tile's edges, so neighbours meet whichever of them is built.
	var t3 := WorldTerrain.new(3)
	var seam_bad: Array[String] = []
	for id: String in WorldTerrain.REGIONS:
		var r: Dictionary = WorldTerrain.REGIONS[id]
		var c := WorldTerrain.tile_center(r["tile"])
		for k in 57:
			var a := -WorldTerrain.HALF + k * 2.5
			for q: Vector2 in [Vector2(a, -WorldTerrain.HALF + 0.5), Vector2(a, WorldTerrain.HALF - 0.5),
					Vector2(-WorldTerrain.HALF + 0.5, a), Vector2(WorldTerrain.HALF - 0.5, a), Vector2(a, 10.0 - WorldTerrain.HALF),
					Vector2(WorldTerrain.HALF - 10.0, a)]:
				var x := c.x + q.x
				var z := c.z + q.y
				if absf(WorldTerrain.shape(r["builder"], x, z, 1.0) - 1.0) > 0.01:
					seam_bad.append("%s (%.0f, %.0f)" % [id, x, z])
	check(seam_bad.is_empty(), "each region's own features fade out before its walls (bad: %s)" % [seam_bad.slice(0, 4)])
	var step_bad := 0
	for p: Array in t3.passes_of("dry_river"):
		var at: Vector3 = p[0]
		var side: String = p[2]
		var across := Vector3(0, 0, 1) if side in ["north", "south"] else Vector3(1, 0, 0)
		for k in 41:
			var q := at + across * (k - 20) * 1.0
			if absf(t3.height(q.x, q.z) - t3.height(q.x + across.x * 0.2, q.z + across.z * 0.2)) > 0.6:
				step_bad += 1
	check(step_bad == 0, "the ground runs on without a step through every pass (%d steps)" % step_bad)
	var north: Vector3 = t3.passes_of("dry_river")[0][0]
	check(t3.walkable(north.x, north.z) and t3.walkable(north.x, north.z - 20.0) and t3.walkable(north.x, north.z + 20.0),
		"the pass to the Lake is walkable from both sides")
	check(not t3.walkable(north.x + 30.0, north.z) and not t3.walkable(-40.0, -66.0) and t3.walkable(-40.0, -53.0),
		"the mountain wall stops the party away from the passes")
	check(t3.height(north.x + 30.0, north.z) > 30.0 and t3.height(north.x, north.z) < 6.0, "the wall stands high beside the low pass")
	check(not t3.walkable(12.0, -152.0) and t3.walkable(-24.0, -146.0), "the party walks the Lake's shore but not its water")
	var t0 := WorldTerrain.new(0)
	check(t0.passes.is_empty() and not t0.walkable(north.x, north.z) and t0.region_at(0.0, -140.0) == "",
		"before Act I the Lake and the Tombs are closed and the walls have no passes")
	check(t3.dressing_id("dry_river") == "living" and WorldTerrain.new(1).dressing_id("dry_river") == "dry"
		and t0.dressing_id("dry_river") == "full", "the valley wears the slice's look in Act III, the dry bed in Act I, the full river before")

	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var streamer: WorldStreamer = world.streamer
	check(streamer.loaded_ids() == ["dry_river"] and streamer.is_built("dry_river") and world.region == "dry_river",
		"the map starts with only the valley built (%s)" % [streamer.loaded_ids()])
	check(world.find_children("Stream", "MeshInstance3D", true, false).size() == 1 and world.get_tree().get_nodes_in_group("locusts").is_empty(),
		"the slice's valley has its stream and no locusts")
	var leader = world.leader
	streamer.stats = {"steps": 0, "frames": 0, "max_step_usec": 0, "max_step": ""}
	leader.position = world._y(north + Vector3(0, 0, 18))
	var lake_built: bool = await wait_until(func() -> bool: return streamer.is_built("lake"), 8.0)
	var frames: int = streamer.stats["frames"]
	print("  streamed the Lake: %d steps over %d frames, longest step %.1f ms (%s)" % [streamer.stats["steps"], frames,
		float(streamer.stats["max_step_usec"]) / 1000.0, streamer.stats["max_step"]])
	check(lake_built and frames >= 2, "nearing the north pass streams the Lake in over several frames (%d)" % frames)
	check(streamer.loaded_ids() == ["dry_river", "lake"], "the far Tombs stay unbuilt (%s)" % [streamer.loaded_ids()])
	leader.position = world._y(Vector3(-24, 0, -140))
	await wait(0.2)
	check(world.region == "lake" and world._title.text == "The Lake" and world.area_at(leader.position) == "lake_shore"
		and GameState.place_name == "The Lake", "crossing into the Lake names it and uses its encounter area")
	check(GameState.save_game() and GameState.save_summary().begins_with("The Lake"), "a save made by the Lake says so on its slot")
	leader.position = world._y(Vector3(-40, 0, -178))
	await wait(0.2)
	check(not streamer.regions.has("dry_river"), "walking on frees the valley behind (%s)" % [streamer.loaded_ids()])
	check(world.find_children("Lake", "MeshInstance3D", true, false).size() == 1 and world.find_children("Boat*", "Node3D", true, false).size() == 2,
		"the Lake has its water and the fishermen's boats")
	# Into the water: the party stops at the shore.
	leader.position = world._y(Vector3(-24, 0, -146))
	await get_tree().process_frame
	leader.position = world._y(Vector3(-10, 0, -150))
	await get_tree().process_frame
	await get_tree().process_frame
	check(Vector2(leader.position.x - 12.0, leader.position.z + 152.0).length() >= 26.9, "the party can't wade into the lake")
	# The Tombs, through the valley's east pass.
	var east: Vector3 = t3.passes_of("dry_river")[1][0]
	leader.position = world._y(east + Vector3(30, 0, 0))
	var tombs_built: bool = await wait_until(func() -> bool: return streamer.is_built("tombs") and world.region == "tombs", 8.0)
	check(tombs_built and world.area_at(leader.position) == "tombs" and world.find_children("Tomb*", "Node3D", true, false).size() >= 6,
		"east of the valley the Wilderness of Tombs streams in with its tombs")
	# The act re-dresses the land in place (the debug room's act picker).
	GameState.act = 1
	await wait_until(func() -> bool: return world.terrain.act == 1 and not streamer.building(), 10.0)
	var sky: ShaderMaterial = world._sky
	var dry: Dictionary = WorldTerrain.DRESSINGS["dry"]
	check(world.region == "tombs" and world.terrain.dressing_id("tombs") == "dry" and world.get_tree().get_nodes_in_group("locusts").size() > 0
		and (sky.get_shader_parameter("top_color") as Color).is_equal_approx(dry["sky_top"]),
		"Act I dresses the Tombs in smoke and locusts")
	GameState.act = 0
	await wait_until(func() -> bool: return world.terrain.act == 0 and not streamer.building(), 10.0)
	check(world.region == "dry_river" and leader.position.distance_to(world._y(WorldScript.START)) < 1.0 and streamer.loaded_ids() == ["dry_river"],
		"before the Tombs open, the party is set back at Bethabara's gate")
	var streams: Array = world.find_children("Stream", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
	var full_lamp: bool = leader.get_node("Lamp").visible
	check(streams.size() == 1 and not full_lamp, "the Prelude's valley has a full river and no party lamp")
	GameState.act = 1
	await wait_until(func() -> bool: return world.terrain.act == 1 and not streamer.building(), 10.0)
	streams = world.find_children("Stream", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(streams.is_empty() and leader.get_node("Lamp").visible, "in Act I the riverbed is dry and the party's lamp is lit")
	GameState.act = 3
	await wait_until(func() -> bool: return world.terrain.act == 3 and not streamer.building(), 10.0)
	world.queue_free()
	await get_tree().process_frame


## Waystone fast travel (content scope, Phase 1): the waystones are data
## (data/waystones/), each world one stands in its region on open ground and
## is raised by that region's builder, praying at one attunes it (kept in
## saves), and from an attuned waystone the party travels to the others that
## are open in this act.
func _test_waystones() -> void:
	print("[waystones]")
	const Waystones := preload("res://scripts/data/waystones.gd")
	for path: String in ["res://scripts/data/res/waystone_data.gd", "res://scripts/data/waystones.gd"]:
		var sc: Script = load(path)
		check(sc != null and sc.can_instantiate(), "loads " + path)
	var ws: Dictionary = Waystones.WAYSTONES
	check(ws.keys() == ["bethabara", "dry_river", "gates_camp", "lake", "tombs"], "waystones load from their files in travel order (%s)" % [ws.keys()])
	var beth: Dictionary = ws.get("bethabara", {})
	var camp: Dictionary = ws.get("gates_camp", {})
	var bpos: Vector3 = beth.get("position", Vector3.INF)
	var cpos: Vector3 = camp.get("position", Vector3.INF)
	check(beth.get("location", "") == "town" and bpos.is_equal_approx(TownScript.WAYSTONE)
		and Waystones.arrival("bethabara").is_equal_approx(TownScript.WAYSTONE + Vector3(0, 0, 2.5)),
		"Bethabara's waystone file stands where the town builds it, and the party arrives beside it")
	check(camp.get("location", "") == "gates" and cpos.is_equal_approx(GameState.WAYSTONE_POS)
		and Waystones.arrival("gates_camp").is_equal_approx(GameState.WAYSTONE_POS + Vector3(0, 0, 2.5)),
		"the Gates' waystone file stands where the field builds it")
	var t3 := WorldTerrain.new(3)
	var bad: Array[String] = []
	var world_ids: Array = Waystones.in_location("world").keys()
	for id: String in world_ids:
		var w: Dictionary = ws[id]
		var p: Vector3 = w["position"]
		var a: Vector3 = Waystones.arrival(id)
		var reg: Dictionary = WorldTerrain.REGIONS.get(w["region"], {})
		if reg.is_empty() or WorldTerrain.tile_of(p.x, p.z) != reg["tile"] or WorldTerrain.tile_of(a.x, a.z) != reg["tile"]:
			bad.append("%s: not in its region's tile" % id)
			continue
		if not t3.walkable(p.x, p.z) or not t3.walkable(a.x, a.z):
			bad.append("%s: not on walkable ground" % id)
		if absf(t3.height(a.x, a.z) - t3.height(p.x, p.z)) > 1.5:
			bad.append("%s: on a steep slope" % id)
		for pid: String in Places.PLACES:
			var mp: Vector3 = Places.PLACES[pid]["map_pos"]
			if Vector2(mp.x - p.x, mp.z - p.z).length() < float(Places.PLACES[pid]["enter_radius"]) + WorldScript.WAYSTONE_RADIUS + 1.0:
				bad.append("%s: inside %s's entrance" % [id, pid])
		for q: Array in t3.passes_of(w["region"]):
			var at: Vector3 = q[0]
			if Vector2(at.x - p.x, at.z - p.z).length() < 20.0:
				bad.append("%s: in the pass to %s" % [id, q[1]])
		for spot: Vector3 in [WorldScript.TAMSIN_CAMP, WorldScript.EWE_POS, WorldScript.PACK_POS, WorldScript.START]:
			if Vector2(spot.x - p.x, spot.z - p.z).length() < 8.0:
				bad.append("%s: on a quest spot or the start" % id)
	check(world_ids == ["dry_river", "lake", "tombs"] and bad.is_empty(),
		"each world waystone stands in its region's tile on walkable ground, clear of entrances, passes and quest spots (bad: %s)" % [bad])
	check(Waystones.in_region("lake").keys() == ["lake"] and Waystones.in_region("nowhere").is_empty() and Waystones.arrival("nowhere") == Vector3.INF,
		"waystones are found by region")

	# Attuning, and saves.
	GameState.new_game()
	check(GameState.waystones.is_empty() and not GameState.waystone_attuned("lake"), "a new game has no waystone attuned")
	check(GameState.attune_waystone("lake") and not GameState.attune_waystone("lake") and not GameState.attune_waystone("nowhere"),
		"a waystone attunes once, an unknown one never")
	GameState.attune_waystone("dry_river")
	check(GameState.save_game(), "a save with attuned waystones writes")
	GameState.new_game()
	check(GameState.load_game() and Array(GameState.waystones) == ["lake", "dry_river"], "attuned waystones come back from a save (%s)" % [GameState.waystones])
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	old.erase("waystones")
	var old_flags: Dictionary = old["flags"]
	old_flags["waystone_seen"] = true
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old, "\t"))
	f.close()
	check(GameState.load_game() and Array(GameState.waystones) == ["gates_camp"],
		"a save from before waystones loads, with the Gates' attuned once the party prayed there (%s)" % [GameState.waystones])

	# Where the party can travel.
	GameState.new_game()
	for id: String in ["bethabara", "dry_river", "lake", "tombs"]:
		GameState.attune_waystone(id)
	check(not GameState.waystone_open("gates_camp") and Array(GameState.waystone_destinations("dry_river")) == ["bethabara", "lake", "tombs"],
		"from the valley the other attuned waystones are offered, not the Gates' before the party goes down (%s)" % [GameState.waystone_destinations("dry_river")])
	GameState.flags["descended"] = true
	check(GameState.waystone_open("gates_camp") and not GameState.waystone_destinations("dry_river").has("gates_camp"),
		"once the party has gone down the Gates' camp is open, but only an attuned waystone is offered")
	GameState.attune_waystone("gates_camp")
	check(Array(GameState.waystone_destinations("lake")) == ["bethabara", "dry_river", "gates_camp", "tombs"],
		"from the Lake every other attuned waystone is offered, in order")
	GameState.act = 0
	check(Array(GameState.waystone_destinations("bethabara")) == ["dry_river", "gates_camp"] and not GameState.waystone_open("lake")
		and not GameState.waystone_open("tombs"), "before Act I only the valley is open: the Lake's and the Tombs' waystones are not offered (%s)"
		% [GameState.waystone_destinations("bethabara")])
	GameState.act = 3
	var picked: String = await GameState.waystone_menu("dry_river")
	var nowhere: String = await GameState.waystone_menu("nowhere")
	check(picked == "" and nowhere == "", "the Travel list's first choice stays put")
	check(GameState.waystone_arrival("bethabara") == "town" and GameState.town_pos.is_equal_approx(TownScript.WAYSTONE + Vector3(0, 0, 2.5)),
		"travel to Bethabara lands beside its waystone in town")
	check(GameState.waystone_arrival("gates_camp") == "gates" and GameState.leader_pos.is_equal_approx(GameState.WAYSTONE_POS + Vector3(0, 0, 2.5)),
		"travel to the Gates lands beside the camp's waystone, where Bethabara's Descend lands")
	var lake_at: Vector3 = Waystones.arrival("lake")
	check(GameState.waystone_arrival("lake") == "world" and GameState.world_pos.is_equal_approx(Vector3(lake_at.x, 0, lake_at.z)),
		"travel to the Lake's waystone lands beside it on the world map")
	check(GameState.waystone_arrival("nowhere") == "", "an unknown waystone goes nowhere")

	# Bethabara's and the Gates' waystones attune when used, and keep their lines.
	GameState.new_game()
	GameState.flags["prologue"] = true
	var town = TownScene.instantiate()
	add_child(town)
	await wait(0.3)
	town.leader.position = TownScript.WAYSTONE + Vector3(0, 0, 1.5)
	await town.waystone_travel()
	check(GameState.waystone_attuned("bethabara") and not town._busy and GameState.location == "town",
		"reading Bethabara's waystone attunes it, and it still only reads")
	GameState.attune_waystone("lake")
	await town.waystone_travel()
	check(not town._busy and GameState.location == "town", "with the Lake's waystone attuned, the town's offers Travel and the party can stay")
	check(town._waystone_has_travel() and Array(GameState.waystone_destinations("bethabara")) == ["lake"], "the town's Travel list holds the attuned waystones")
	GameState.waystones.erase("lake")
	check(not town._waystone_has_travel(), "with no other waystone attuned the town's offers only the return route")
	town.queue_free()
	await get_tree().process_frame
	GameState.new_game()
	GameState.flags["intro"] = true
	var field = FieldScene.instantiate()
	add_child(field)
	await wait(0.3)
	for e in field.enemies:
		e.queue_free()
	field.enemies.clear()
	GameState.attune_waystone("lake")
	await field._pray()
	check(GameState.waystone_attuned("gates_camp") and GameState.flags.get("waystone_seen", false) and GameState.location == "gates" and not field._busy,
		"praying at the Gates' waystone attunes it")
	GameState.boss_defeated = true
	await field._pray()
	check(GameState.location == "gates" and not field._busy, "after the Porter the Gates' waystone offers the return route and Travel, and the party can stay")
	GameState.boss_defeated = false
	field.queue_free()
	await get_tree().process_frame

	# On the world map: the valley's waystone is built with the valley, the
	# others as their regions stream in, and travel between them moves the party.
	GameState.new_game()
	GameState.world_pos = Vector3.ZERO
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var dpos: Vector3 = ws["dry_river"]["position"]
	var stone: Node3D = world.find_child("Waystone_dry_river", true, false)
	check(stone != null and stone.is_in_group("waystone") and absf(stone.global_position.y + 0.15 - world.height(dpos.x, dpos.z)) < 0.05
		and Vector2(stone.global_position.x - dpos.x, stone.global_position.z - dpos.z).length() < 0.01,
		"the valley builds its waystone on the ground where its file says")
	check(world.find_child("Waystone_lake", true, false) == null and world.find_child("Waystone_tombs", true, false) == null,
		"the Lake's and the Tombs' waystones wait for their regions to stream in")
	var valley = world.streamer.regions.get("dry_river")
	check(valley != null and not valley.clear(dpos) and not valley.clear(Waystones.arrival("dry_river")) and valley.clear_of_waystones(dpos + Vector3(12, 0, 0)),
		"the valley's scatter keeps clear of its waystone")
	var leader = world.leader
	leader.position = world._y(Waystones.arrival("dry_river"))
	await wait(0.4)
	check(world._waystone_near() == "dry_river" and String(world._prompt.text).ends_with("Pray at the waystone") and world._place_label.text == "The pilgrim road",
		"beside the valley's waystone the prompt says to pray at it (%s)" % world._prompt.text)
	await world.pray_at_waystone("dry_river")
	check(GameState.waystone_attuned("dry_river") and not world._busy and GameState.location == "world", "praying at the valley's waystone attunes it")
	var marks: Array = world._minimap_markers()
	check(marks.any(func(m: Array) -> bool: return (m[0] as Vector3).is_equal_approx(dpos) and (m[1] as Color).is_equal_approx(Color(0.65, 0.8, 1.0))),
		"the minimap marks the attuned waystone")
	GameState.attune_waystone("lake")
	GameState.attune_waystone("tombs")
	var stays: bool = await world.travel_to_waystone("lake")
	check(stays and world.region == "lake" and world.streamer.is_built("lake") and leader.position.distance_to(world._y(lake_at)) < 0.3
		and GameState.world_pos.is_equal_approx(Vector3(lake_at.x, 0, lake_at.z)) and GameState.place_name == "The Lake",
		"travel between world waystones moves the party across the map and builds the Lake around it")
	check(world.find_child("Waystone_lake", true, false) != null and world._waystone_near() == "lake", "the Lake's waystone stands there once its region streams in")
	var tombs_at: Vector3 = Waystones.arrival("tombs")
	stays = await world.travel_to_waystone("tombs")
	check(stays and world.region == "tombs" and world.find_child("Waystone_tombs", true, false) != null and world._waystone_near() == "tombs"
		and leader.position.distance_to(world._y(tombs_at)) < 0.3, "and on to the Tombs' waystone on the track")
	await world.pray_at_waystone("tombs")
	check(not world._busy and world.region == "tombs", "praying where other waystones are attuned offers Travel, and the party can stay")
	world.queue_free()
	await get_tree().process_frame
	GameState.new_game()


## [content links] for the hidden sets (data/collectibles/, data/coin_rewards/):
## every find is a coin or a jar in a known region, town or dungeon, on open
## ground the scatter leaves bare, clear of entrances, waystones, people and
## walls; each area in the build holds the content scope's count; Widow
## Hanna's rewards come at 5, 10, 20, 30, 40 and 50 coins and name known things.
func _check_collectible_links() -> void:
	const Collectibles := preload("res://scripts/data/collectibles.gd")
	const Content := preload("res://scripts/data/content.gd")
	var all: Dictionary = Collectibles.ALL
	var files := Array(ResourceLoader.list_directory("res://data/collectibles")).filter(func(f: String) -> bool: return not f.ends_with("/"))
	check(all.size() == files.size() and all.size() >= 18, "every hidden-set file loads under its own id (%d of %d)" % [all.size(), files.size()])
	var t3 := WorldTerrain.new(3)
	var bad: Array[String] = []
	for id: String in all:
		var c: Dictionary = all[id]
		var kind := String(c["kind"])
		var p: Vector3 = c["position"]
		if not Collectibles.KINDS.has(kind) or not Collectibles.HIDING.has(c["hidden_under"]) or (kind == "jar" and c["hidden_under"] != ""):
			bad.append("%s: kind or hiding" % id)
		if not Collectibles.PLAN.has(c["scope"]) or String(c["hint"]).strip_edges() == "":
			bad.append("%s: scope or hint" % id)
		match String(c["location"]):
			"world":
				var reg: Dictionary = WorldTerrain.REGIONS.get(c["region"], {})
				if reg.is_empty() or WorldTerrain.tile_of(p.x, p.z) != reg["tile"] or c["scope"] != c["region"] or c["place"] != "":
					bad.append("%s: not in its region's tile, or counted elsewhere" % id)
				else:
					_check_world_find(id, String(c["region"]), p, reg, t3, bad)
			"town", "gates":
				var pl: Dictionary = Places.PLACES.get(c["place"], {})
				if pl.is_empty() or pl["location"] != c["location"] or c["region"] != "":
					bad.append("%s: place %s" % [id, c["place"]])
				elif c["scope"] != ("realms" if pl["kind"] == "dungeon" else pl["region"]):
					bad.append("%s: counted toward %s" % [id, c["scope"]])
			_:
				bad.append("%s: location %s" % [id, c["location"]])
	check(bad.is_empty(), "each Lost Coin and Empty Jar lies in a known region, town or dungeon, on bare walkable ground clear of entrances, waystones and quest spots (bad: %s)" % [bad])
	# Bethabara's finds: inside the walls, out of the houses, clear of people,
	# trees, the well, the stall and the waystone.
	bad.clear()
	var lay: Dictionary = TownScript.LAYOUT
	for id: String in Collectibles.in_scene("town", "bethabara"):
		var p: Vector3 = all[id]["position"]
		if absf(p.x) > 24.0 or absf(p.z) > 24.0:
			bad.append("%s: outside the walls" % id)
		for b: Dictionary in lay.get("buildings", []):
			var size: Vector2 = Vector2(8, 16) if b.get("style", "") == "chapel" else b.get("size", Vector2(6, 6))
			if ["east", "west"].has(b.get("faces", "south")):
				size = Vector2(size.y, size.x)
			var at: Vector3 = b["pos"]
			if absf(p.x - at.x) < size.x * 0.5 + 0.4 and absf(p.z - at.z) < size.y * 0.5 + 0.4:
				bad.append("%s: inside a building at %s" % [id, at])
		var solid: Array = []
		for pr: Dictionary in lay.get("props", []):
			solid.append([pr["pos"], 3.0])
		for t: Dictionary in lay.get("trees", []):
			if t.get("collide", true):
				solid.append([t["pos"], 1.5])
		var people: Dictionary = Content.npcs("bethabara")
		for nid: String in people:
			solid.append([people[nid][2], 3.2])
		for s: Array in solid:
			var at: Vector3 = s[0]
			if Vector2(at.x - p.x, at.z - p.z).length() < float(s[1]):
				bad.append("%s: crowds %s" % [id, at])
	check(bad.is_empty(), "Bethabara's finds lie inside its walls, out of its houses and clear of its people, trees and props (bad: %s)" % [bad])
	# Two finds in one scene never share a spot, so each prompt is its own.
	bad.clear()
	var ids: Array = all.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = all[ids[i]]
			var b: Dictionary = all[ids[j]]
			var pa: Vector3 = a["position"]
			var pb: Vector3 = b["position"]
			if a["location"] == b["location"] and a["place"] == b["place"] and Vector2(pa.x - pb.x, pa.z - pb.z).length() < 2.5:
				bad.append("%s and %s" % [ids[i], ids[j]])
	check(bad.is_empty(), "no two finds lie within 2.5 m of each other (bad: %s)" % [bad])

	# The content scope's table: 50 coins and 24 jars in all, and each area in
	# the build holds its share (Harrowmere's four jars come with its town).
	var plan := [0, 0]
	for row: String in Collectibles.PLAN:
		plan[0] += int(Collectibles.PLAN[row][0])
		plan[1] += int(Collectibles.PLAN[row][1])
	check(plan[0] == 50 and plan[1] == 24 and Collectibles.SET_SIZE == {"coin": 50, "jar": 24},
		"the content scope's table hides 50 Lost Coins and 24 Empty Jars (%d, %d)" % [plan[0], plan[1]])
	bad.clear()
	var harrow := 0
	for id: String in all:
		if all[id]["place"] == "harrowmere" and all[id]["kind"] == "jar":
			harrow += 1
	for row: String in ["dry_river", "lake", "tombs"]:
		var want: Array = Collectibles.PLAN[row]
		var coins := Collectibles.placed("coin", row)
		var jars := Collectibles.placed("jar", row) - (harrow if row == "dry_river" else 0)
		var want_jars := int(want[1]) - (Collectibles.HARROWMERE_JARS if row == "dry_river" else 0)
		if coins != int(want[0]) or jars != want_jars:
			bad.append("%s: %d coins, %d jars" % [row, coins, jars])
	check(bad.is_empty() and harrow <= Collectibles.HARROWMERE_JARS,
		"the Dry River basin, the Lake and the Wilderness of Tombs hold the content scope's coins and jars (bad: %s)" % [bad])
	var gates_coins := 0
	for id: String in Collectibles.in_scene("gates", "gates"):
		gates_coins += 1 if all[id]["kind"] == "coin" else 0
	check(gates_coins >= 1 and gates_coins <= 2 and Collectibles.placed("coin", "realms") <= 10 and Collectibles.placed("jar", "realms") <= 1
		and Collectibles.placed("coin") <= 50 and Collectibles.placed("jar") <= 24,
		"the Gates hide one or two of the realms' ten coins, and no set holds more than the game's total (%d in the Gates)" % gates_coins)
	var buried := {}
	for id: String in all:
		buried[all[id]["hidden_under"]] = true
	check(buried.has("rubble") and buried.has("ash") and buried.has(""), "some coins lie in the open, some under rubble and some under ash")

	# Widow Hanna's rewards.
	var rw: Dictionary = Collectibles.REWARDS
	var steps: Array = rw.values().map(func(r: Dictionary) -> int: return int(r["coins"]))
	bad.clear()
	for rid: String in rw:
		var r: Dictionary = rw[rid]
		var item := String(r["item"])
		var known := GameState.ITEMS.has(item) or Gear.GEAR.has(item) or Gear.AMMO.has(item) or Gear.MATERIALS.has(item)
		if String(r["name"]).strip_edges() == "" or (item == "" and String(r["scene"]) == "") or (item != "" and (not known or int(r["count"]) < 1)):
			bad.append(rid)
	check(steps == [5, 10, 20, 30, 40, 50] and bad.is_empty() and rw.get("hanna_50", {}).get("scene", "") == "rejoice_with_me",
		"Widow Hanna rewards 5, 10, 20, 30 and 40 coins with known things and opens the feast at 50 (%s, bad: %s)" % [steps, bad])


## One world find's ground: walkable, a metre inside the ground its region's
## builder keeps bare (so no rock or tree grows over it), and clear of town
## entrances, waystones, quest spots and the start.
func _check_world_find(id: String, region_id: String, p: Vector3, reg: Dictionary, t3: WorldTerrain, bad: Array[String]) -> void:
	const Waystones := preload("res://scripts/data/waystones.gd")
	const HiddenFinds := preload("res://scripts/field/hidden_finds.gd")
	if not t3.walkable(p.x, p.z):
		bad.append("%s: not on walkable ground" % id)
	var builder: Node3D = WorldTerrain.BUILDERS[reg["builder"]].new()
	builder.call("setup", region_id, reg, t3.dressing_of(region_id), t3)
	if bool(builder.call("clear", p, -1.0)):
		bad.append("%s: where scatter may grow" % id)
	builder.free()
	for pid: String in Places.PLACES:
		var mp: Vector3 = Places.PLACES[pid]["map_pos"]
		if Vector2(mp.x - p.x, mp.z - p.z).length() < float(Places.PLACES[pid]["enter_radius"]) + HiddenFinds.PICK_RADIUS:
			bad.append("%s: inside %s's entrance" % [id, pid])
	for wid: String in Waystones.in_location("world"):
		var wp: Vector3 = Waystones.WAYSTONES[wid]["position"]
		if Vector2(wp.x - p.x, wp.z - p.z).length() < WorldScript.WAYSTONE_RADIUS + HiddenFinds.PICK_RADIUS + 0.5:
			bad.append("%s: at the %s waystone" % [id, wid])
	for spot: Vector3 in [WorldScript.TAMSIN_CAMP, WorldScript.EWE_POS, WorldScript.PACK_POS, WorldScript.START]:
		if Vector2(spot.x - p.x, spot.z - p.z).length() < 5.0:
			bad.append("%s: on a quest spot or the start" % id)


## Lost Coins and Empty Jars, tracked from the first hour (content scope,
## Phase 2): the sweep and walk actions, burial and the sweep, the glint's
## lamp-and-pace rule, picking up in each scene, saves old and new, the Book
## of Deeds and Widow Hanna's rewards.
func _test_collectibles() -> void:
	print("[collectibles]")
	const Collectibles := preload("res://scripts/data/collectibles.gd")
	const HiddenFinds := preload("res://scripts/field/hidden_finds.gd")
	const FieldWalker := preload("res://scripts/field/field_walker.gd")
	const InputSetupScript := preload("res://scripts/autoload/input_setup.gd")
	for path: String in ["res://scripts/data/res/collectible_data.gd", "res://scripts/data/res/coin_reward_data.gd",
			"res://scripts/data/collectibles.gd", "res://scripts/field/hidden_finds.gd"]:
		var sc: Script = load(path)
		check(sc != null and sc.can_instantiate(), "loads " + path)

	# The field actions: sweep (hold B / K) and the walk toggle (L3 / Shift).
	for a: String in ["sweep", "walk"]:
		var keys := 0
		var pads := 0
		if InputMap.has_action(a):
			for ev: InputEvent in InputMap.action_get_events(a):
				if ev is InputEventKey:
					keys += 1
				elif ev is InputEventJoypadButton:
					pads += 1
		check(keys >= 1 and pads >= 1 and GameState.BUTTONS.has(a), "action %s is bound to a key and a pad button, with a hint" % a)
	var clash: Array[String] = []
	for other: String in InputSetupScript.KEYS:
		var ks: Array = InputSetupScript.KEYS[other]
		if (other != "walk" and ks.has(KEY_SHIFT)) or (not ["sweep", "backstep"].has(other) and ks.has(KEY_K)):
			clash.append(other)
	for other: String in InputSetupScript.PADS:
		var bs: Array = InputSetupScript.PADS[other]
		if (other != "walk" and bs.has(JOY_BUTTON_LEFT_STICK)) or (not ["sweep", "backstep"].has(other) and bs.has(JOY_BUTTON_B)):
			clash.append(other)
	check(clash.is_empty(), "sweep shares B / K only with Backstep (battle only), and walk's L3 / Shift with nothing (clashes: %s)" % [clash])
	check(5.5 * FieldWalker.WALK_SCALE < HiddenFinds.SLOW_SPEED and 5.5 > HiddenFinds.SLOW_SPEED,
		"a walking leader is slow enough to see a glint, a running one is not")

	# GameState: burial, the sweep, picking up.
	GameState.new_game()
	check(GameState.collected.is_empty() and GameState.lost_coins() == 0 and GameState.empty_jars() == 0, "a new game has found nothing")
	check(not GameState.is_uncovered("coin_valley_ash") and not GameState.collect("coin_valley_ash") and GameState.is_uncovered("coin_valley_road"),
		"a coin under ash cannot be picked up before it is swept; one in the open can")
	check(GameState.sweep_find("coin_valley_ash") and not GameState.sweep_find("coin_valley_ash") and not GameState.sweep_find("coin_valley_road")
		and not GameState.sweep_find("nowhere"), "a sweep turns up a buried coin once; an open coin or an unknown id is never swept")
	var toasts0 := _live_toasts().size()
	check(GameState.collect("coin_valley_ash") and not GameState.collect("coin_valley_ash") and not GameState.collect("nowhere")
		and GameState.lost_coins() == 1 and GameState.has_found("coin_valley_ash"), "a swept coin is picked up once and counted")
	var toast_ok := false
	for t: Control in _live_toasts():
		if t is Label and (t as Label).text.begins_with("Lost Coin found   1 / 50"):
			toast_ok = true
	check(_live_toasts().size() > toasts0 and toast_ok, "picking up a coin shows a toast with the count")
	check(GameState.collect("jar_lake_nets") and GameState.empty_jars() == 1 and GameState.lost_coins() == 1, "an Empty Jar counts toward its own set")

	# Widow Hanna's rewards (the hook her scene in Ashgate will use).
	GameState.new_game()
	check(GameState.hanna_next_reward() == "hanna_05" and GameState.hanna_rewards_due().is_empty(), "before 5 coins Hanna owes nothing; her next reward is at 5")
	var coin_ids: Array[String] = []
	for k: String in Collectibles.ALL:
		if Collectibles.ALL[k]["kind"] == "coin":
			coin_ids.append(k)
	for i in 5:
		GameState.collected[coin_ids[i]] = "found"
	var due: Array[String] = GameState.hanna_rewards_due()
	check(GameState.lost_coins() == 5 and due.size() == 1 and due[0] == "hanna_05" and GameState.hanna_next_reward() == "hanna_10",
		"at 5 coins Hanna's first reward is due (%s)" % [GameState.hanna_rewards_due()])
	var oil := GameState.item_count("oil")
	check(GameState.give_hanna_reward("hanna_05") and not GameState.give_hanna_reward("hanna_05") and not GameState.give_hanna_reward("hanna_10")
		and GameState.item_count("oil") == oil + 3 and GameState.hanna_rewards_due().is_empty(),
		"Hanna gives a due reward once (three Lamp Oil), and nothing early")

	# Saves keep the finds; a save from before the hidden sets loads with none.
	GameState.new_game()
	GameState.sweep_find("coin_valley_wall")
	GameState.collect("coin_valley_road")
	GameState.collect("jar_bethabara_cellar")
	var kept: Dictionary = GameState.collected.duplicate()
	check(GameState.save_game(), "a save with finds writes")
	GameState.new_game()
	check(GameState.collected.is_empty() and GameState.load_game() and GameState.collected == kept and GameState.lost_coins() == 1
		and GameState.empty_jars() == 1 and GameState.is_uncovered("coin_valley_wall") and not GameState.has_found("coin_valley_wall"),
		"found and swept finds come back from a save (%s)" % [GameState.collected])
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	old.erase("collected")
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old, "\t"))
	f.close()
	check(GameState.load_game() and GameState.collected.is_empty() and GameState.lost_coins() == 0, "a save from before the hidden sets loads with nothing found")
	GameState._load_collected({"collected": {"coin_lake_pass": "found", "nowhere": "found", "jar_lake_nets": "lost", "coin_tombs_far": 3}})
	check(GameState.collected == {"coin_lake_pass": "found"}, "a save's unknown finds and states are dropped (%s)" % [GameState.collected])

	# On the world map: the glint, the sweep, picking up.
	GameState.new_game()
	GameState.act = 3
	var road_file: Vector3 = Collectibles.ALL["coin_valley_road"]["position"]
	GameState.world_pos = road_file + Vector3(0, 0, 4.0)
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var finds = world.finds
	check(finds != null and finds.nodes.has("coin_valley_road") and finds.nodes.has("coin_valley_ash") and finds.nodes.has("coin_lake_landing")
		and finds.nodes.has("jar_tombs_door") and not finds.nodes.has("coin_bethabara_yard"), "the world map lays out the finds of its open regions, and only those")
	var road: Node3D = finds.nodes.get("coin_valley_road")
	var road_at: Vector3 = road.position if road != null else Vector3.ZERO
	check(road != null and absf(road_at.y - world.height(road_at.x, road_at.z)) < 0.01 and road.get_node_or_null("Coin") != null
		and road.get_node_or_null("Glint") != null, "a coin lies on the ground with its glint ready")
	check(finds.lamp_lit(), "the party's lamp is lit in the valley in Act III")
	finds.set_process(false)
	var beside: Vector3 = road_at + Vector3(1.0, 0, 0)
	finds.refresh(beside, 0.0, true)
	var still_lit: bool = finds.glinting("coin_valley_road")
	finds.refresh(beside, 5.5 * FieldWalker.WALK_SCALE, true)
	var walk_lit: bool = finds.glinting("coin_valley_road")
	finds.refresh(beside, 5.5, true)
	var run_lit: bool = finds.glinting("coin_valley_road")
	finds.refresh(beside, 0.0, false)
	var dark_lit: bool = finds.glinting("coin_valley_road")
	finds.refresh(road_at + Vector3(GameState.glint_radius() + 2.0, 0, 0), 0.0, true)
	var far_lit: bool = finds.glinting("coin_valley_road")
	check(still_lit and walk_lit and not run_lit and not dark_lit and not far_lit,
		"a coin glints only with the lamp lit and the leader standing or walking near it (still %s, walk %s, run %s, dark %s, far %s)"
		% [still_lit, walk_lit, run_lit, dark_lit, far_lit])
	world._show_look(WorldTerrain.DRESSINGS["full"], true)
	check(not finds.lamp_lit(), "under the Prelude's full sun the party's lamp is out, so nothing glints")
	world._show_look(world.terrain.dressing_of(world.region), true)
	var ash: Node3D = finds.nodes.get("coin_valley_ash")
	var ash_at: Vector3 = ash.position if ash != null else Vector3.ZERO
	finds.refresh(ash_at, 0.0, true)
	check(ash != null and ash.get_node_or_null("Heap") != null and not (ash.get_node("Coin") as Node3D).visible and not finds.glinting("coin_valley_ash"),
		"a coin under ash shows only its heap, and no glint, until it is swept")
	# The real loop: standing beside the coin, it glints and offers itself.
	finds.set_process(true)
	world.leader.position = world._y(road_at + Vector3(0.8, 0, 0))
	var offered: bool = await wait_until(func() -> bool: return String(world._prompt.text).ends_with("Pick up the lost coin"), 1.5)
	check(offered and finds.glinting("coin_valley_road") and finds.offer == "pick:coin_valley_road",
		"standing still beside a coin by lamplight, it glints and the prompt offers it (%s)" % world._prompt.text)
	_push_action("interact")
	await wait_until(func() -> bool: return GameState.has_found("coin_valley_road"), 1.0)
	check(GameState.has_found("coin_valley_road") and GameState.lost_coins() == 1 and not finds.nodes.has("coin_valley_road"),
		"pressing A picks the coin up and it leaves the map")
	world.leader.position = world._y(ash_at + Vector3(1.0, 0, 0))
	var sweep_offered: bool = await wait_until(func() -> bool: return String(world._prompt.text).ends_with("Sweep the ash"), 1.5)
	check(sweep_offered and finds.offer == "sweep:coin_valley_ash", "beside a heap of ash the prompt says to sweep it (%s)" % world._prompt.text)
	var got: Array = finds.sweep()
	check(got.size() == 1 and String(got[0]) == "coin_valley_ash" and GameState.is_uncovered("coin_valley_ash") and ash.get_node_or_null("Heap") == null
		and (ash.get_node("Coin") as Node3D).visible and finds.seen.has("coin_valley_ash"), "the sweep turns up the coin under the ash (%s)" % [got])
	check(finds.sweep_at(ash_at).is_empty(), "sweeping again turns up nothing more")
	check(finds.pick("coin_valley_ash") and GameState.lost_coins() == 2 and not finds.pick("coin_valley_ash"), "the swept coin is picked up")
	# A swept coin left lying stays bare when the map is built again.
	GameState.sweep_find("coin_valley_wall")
	finds.build()
	var wall: Node3D = finds.nodes.get("coin_valley_wall")
	check(wall != null and wall.get_node_or_null("Heap") == null and (wall.get_node("Coin") as Node3D).visible and finds.seen.has("coin_valley_wall")
		and not finds.nodes.has("coin_valley_road") and not finds.nodes.has("coin_valley_ash"),
		"found coins stay gone and a swept one stays bare when the map is laid out again")
	# The walk toggle (L3 / Shift) slows the leader to a walk and back.
	await wait(0.35)
	_push_action("walk")
	await get_tree().process_frame
	var walking_on: bool = FieldWalker.walking
	Input.action_press("move_up")
	var slow: Vector3 = world.leader._leader_move()
	_push_action("walk")
	await get_tree().process_frame
	var fast: Vector3 = world.leader._leader_move()
	Input.action_release("move_up")
	check(walking_on and not FieldWalker.walking and absf(slow.length() - FieldWalker.WALK_SCALE) < 0.01 and absf(fast.length() - 1.0) < 0.01,
		"the walk toggle slows the leader to a walk and back (%.2f, %.2f)" % [slow.length(), fast.length()])
	FieldWalker.walking = false
	world.queue_free()
	await get_tree().process_frame
	# Before Act I only the valley is open: no finds in the Lake or the Tombs.
	GameState.act = 0
	GameState.world_pos = Vector3.ZERO
	world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	check(world.finds.nodes.has("coin_valley_wall") and not world.finds.nodes.has("coin_lake_landing") and not world.finds.nodes.has("jar_tombs_door"),
		"before Act I the Lake's and the Tombs' finds wait with their regions")
	world.queue_free()
	await get_tree().process_frame
	GameState.act = 3

	# In Bethabara: a jar to take, and the town's coins.
	GameState.flags["prologue"] = true
	GameState.collected["jar_bethabara_cellar"] = "found"
	var jar_file: Vector3 = Collectibles.ALL["jar_bethabara_cellar"]["position"]
	GameState.town_pos = jar_file + Vector3(0, 0, 1.0)
	var town = TownScene.instantiate()
	add_child(town)
	await wait(0.3)
	var tf = town.finds
	var in_town: Array = Collectibles.in_scene("town", "bethabara").keys()
	in_town.erase("jar_bethabara_cellar")
	check(tf != null and tf.place == "bethabara" and tf.nodes.has("jar_bethabara_door") and tf.nodes.has("coin_bethabara_yard")
		and tf.nodes.has("coin_bethabara_wall") and not tf.nodes.has("jar_bethabara_cellar") and tf.nodes.size() == in_town.size()
		and (tf.nodes["coin_bethabara_wall"] as Node3D).get_node_or_null("Heap") != null and tf.lamp_lit(),
		"Bethabara lays out its own finds (the jar already found stays gone), a buried coin under its heap, and the party's lamp is lit")
	GameState.collected.erase("jar_bethabara_cellar")
	tf.build()
	town.leader.position = jar_file + Vector3(0, 0, 0.9)
	var jar_offered: bool = await wait_until(func() -> bool: return String(town._prompt.text).ends_with("Take the empty jar"), 1.5)
	check(jar_offered, "beside a jar the town's prompt offers it (%s)" % town._prompt.text)
	_push_action("interact")
	await wait_until(func() -> bool: return GameState.has_found("jar_bethabara_cellar"), 1.0)
	check(GameState.empty_jars() == 1 and not tf.nodes.has("jar_bethabara_cellar"), "pressing A takes the jar")
	# The town's own prompt (a person, a door, the waystone) comes first.
	tf.set_process(false)
	var wall_at: Vector3 = (tf.nodes["coin_bethabara_wall"] as Node3D).position
	var own := Label.new()
	own.text = "(A)  Talk"
	tf.prompt_label = own
	tf._update_offer(wall_at)
	var kept_own: bool = tf.offer == "" and own.text == "(A)  Talk"
	own.text = ""
	tf._update_offer(wall_at)
	check(kept_own and tf.offer == "sweep:coin_bethabara_wall" and own.text.ends_with("Sweep the rubble"),
		"a find's prompt waits while the scene shows its own, and shows when the label is free (%s)" % own.text)
	tf.prompt_label = town._prompt
	own.free()
	town.queue_free()
	await get_tree().process_frame

	# In the Gates: a coin under ash by a brazier.
	GameState.flags["intro"] = true
	GameState.flags["banter_drones"] = true
	GameState.flags["banter_swallowed"] = true
	var gates_file: Vector3 = Collectibles.ALL["coin_gates_brazier"]["position"]
	GameState.leader_pos = gates_file + Vector3(0, 0, 2.0)
	var field = FieldScene.instantiate()
	add_child(field)
	await wait(0.3)
	var gf = field.finds
	var brazier_coin: Node3D = gf.nodes.get("coin_gates_brazier") if gf != null else null
	check(brazier_coin != null and brazier_coin.get_node_or_null("Heap") != null and gf.lamp_lit(), "the Gates lay out their coin under ash, and the lamp is lit below")
	field.leader.position = gates_file + Vector3(0.8, 0, 0)
	await wait(0.2)
	gf.sweep()
	check(GameState.is_uncovered("coin_gates_brazier") and gf.pick("coin_gates_brazier") and GameState.lost_coins() == 3, "the party sweeps the Gates' ash and takes the coin (%d coins)" % GameState.lost_coins())
	field.queue_free()
	await get_tree().process_frame

	# The Book of Deeds, under the quest log.
	var menu := CampMenu.new()
	add_child(menu)
	menu.open()
	menu._show_page("Quests", false)
	await get_tree().process_frame
	var bc := menu._content.find_child("DeedsCoins", true, false) as Button
	var bj := menu._content.find_child("DeedsJars", true, false) as Button
	var bh := menu._content.find_child("DeedsHanna", true, false) as Button
	check(bc != null and bj != null and bh != null and bc.text.ends_with("Lost Coins   3 / 50") and bj.text.ends_with("Empty Jars   1 / 24")
		and bh.text.contains("next reward at 5 coins"),
		"the Book of Deeds counts the Lost Coins and Empty Jars found and names Widow Hanna's next reward (%s; %s; %s)"
		% [bc.text if bc else "-", bj.text if bj else "-", bh.text if bh else "-"])
	if bc:
		bc.grab_focus()
		await get_tree().process_frame
	check(bc != null and menu._info.text.contains("Hold"), "a Book of Deeds row explains itself in the info box")
	menu.close()
	menu.queue_free()
	await get_tree().process_frame
	GameState.new_game()


## Act I Fellowship scenes (content scope Phase 2; script/fellowship/32-fellowship.md,
## the Act I section and the town, pair, lead and camp scenes marked Act I or
## open in any act) and camp rests at world map waystones.
## Fellowship places with no town or dungeon file yet: Phase 2 builds
## Ashgate, Kinneret Landing and the Daystar's wreck, and each one's place file
## names its Fellowship place then. Only these may stand without one.
const FELLOWSHIP_PENDING_PLACES := ["ashgate_inn", "kinneret_inn", "daystar_wreck"]
## Act I companions with no member file yet (story bible, "The recruitable
## cast"): their scenes wait until they join.
const FELLOWSHIP_PENDING_CAST := ["amos", "ys", "calder"]
const ACT1_FELLOWSHIP := ["fellowship_f01", "fellowship_f02", "fellowship_f03", "fellowship_f04", "fellowship_f05",
	"fellowship_f06", "fellowship_f07", "fellowship_f08", "fellowship_f09", "fellowship_f48", "fellowship_f49",
	"fellowship_f50", "fellowship_f51", "fellowship_f62", "fellowship_f63", "fellowship_f64", "fellowship_f65",
	"fellowship_f102", "fellowship_f103", "fellowship_f104", "fellowship_f111", "fellowship_f112", "fellowship_f113",
	"fellowship_f116", "fellowship_f117", "fellowship_f121", "fellowship_f122", "fellowship_f123", "fellowship_f125",
	"fellowship_f127", "fellowship_f128"]


func _test_fellowship_act1() -> void:
	print("[fellowship act I]")
	const Fellowship := preload("res://scripts/data/fellowship.gd")
	const Waystones := preload("res://scripts/data/waystones.gd")
	const UiT := preload("res://scripts/ui/ui_theme.gd")
	const Content := preload("res://scripts/data/content.gd")
	var fs: Script = load("res://scripts/data/fellowship.gd")
	check(fs != null and fs.can_instantiate(), "loads res://scripts/data/fellowship.gd")
	var all: Dictionary = Fellowship.SCENES
	var missing: Array[String] = []
	for id: String in ACT1_FELLOWSHIP:
		var r: Resource = load("res://data/fellowship/%s.tres" % id)
		if r == null or String(r.get("id")) != id or not all.has(id):
			missing.append(id)
	check(missing.is_empty() and ACT1_FELLOWSHIP.size() == 31 and all.size() >= 34,
		"the 31 Act I Fellowship scenes load from their files beside the inn's three (%d in all; missing: %s)" % [all.size(), missing])
	var act1: Array[String] = []
	var any_act: Array[String] = []
	for id: String in ACT1_FELLOWSHIP:
		var acts: Array = all.get(id, {}).get("acts", [])
		if acts.has(1):
			act1.append(id)
		elif acts.is_empty():
			any_act.append(id)
	check(act1.size() == 27 and Array(any_act) == ["fellowship_f122", "fellowship_f123", "fellowship_f125", "fellowship_f127"],
		"27 scenes are marked Act I in the script, and the Sabbath, Lost Coin and Empty Jar camp scenes open in any act (%d, %s)" % [act1.size(), any_act])
	check(Array(Fellowship.at("bethabara_inn")) == ["fellowship_inn", "fellowship_pell_1", "fellowship_tamsin_1"]
		and Content.fellowship("bethabara_inn").keys() == ["fellowship_inn", "fellowship_pell_1", "fellowship_tamsin_1"],
		"the inn keeps its three scenes, in order, and none of Act I's")

	# Links: places, pairs, lines, conditions and responses.
	var places: Array = [Fellowship.CAMP]
	for pid: String in Places.PLACES:
		if String(Places.PLACES[pid]["fellowship"]) != "":
			places.append(String(Places.PLACES[pid]["fellowship"]))
	var body: Font = UiT.font("regular")
	var bad: Array[String] = []
	for id: String in all:
		var sc: Dictionary = all[id]
		var place := String(sc["place"])
		if not places.has(place) and not FELLOWSHIP_PENDING_PLACES.has(place):
			bad.append("%s: place %s" % [id, place])
		var cast: Array = [String(sc["member"]), String(sc["with"])]
		cast.append_array(sc["needs"])
		for i in cast.size():
			var m := String(cast[i])
			if i == 1 and m == "":
				continue
			if not (GameState.MEMBERS.has(m) or FELLOWSHIP_PENDING_CAST.has(m) or m == "@lead" or m == "@co_lead"):
				bad.append("%s: who is %s" % [id, m])
		if sc["member"] == sc["with"]:
			bad.append("%s: a pair of one" % id)
		var route := String(sc["route"])
		var region := String(sc["region"])
		if not ["", "rhys", "ilka"].has(route) or (region != "" and not WorldTerrain.REGIONS.has(region)):
			bad.append("%s: route %s, region %s" % [id, route, region])
		var text: Array[String] = []
		var lines: Array = sc["lines"]
		if lines.is_empty():
			bad.append("%s: no lines" % id)
		for line: Array in lines:
			if line.size() < 2 or line.size() > 3 or String(line[1]).strip_edges() == "":
				bad.append("%s: line %s" % [id, line])
				continue
			text.append(String(line[1]))
			if line.size() == 3:
				var cond := String(line[2]).split(":")
				if cond.size() != 2 or not ((cond[0] == "route" and (cond[1] == "rhys" or cond[1] == "ilka"))
						or (cond[0] == "party" and (GameState.MEMBERS.has(cond[1]) or FELLOWSHIP_PENDING_CAST.has(cond[1])))):
					bad.append("%s: condition %s" % [id, line[2]])
		var choices: Array = sc["choices"]
		for c: Dictionary in choices:
			if String(c.get("text", "")).strip_edges() == "":
				bad.append("%s: an empty response" % id)
			text.append(String(c.get("text", "")))
			var reply: Array = c.get("reply", [])
			for line: Array in reply:
				if line.size() != 2 or String(line[1]).strip_edges() == "":
					bad.append("%s: reply %s" % [id, line])
				else:
					text.append(String(line[1]))
			var triples: Array = c.get("affection", [])
			for t: Array in triples:
				for k in 2:
					var w := String(t[k])
					if not (w.begins_with("@") or GameState.MEMBERS.has(w) or FELLOWSHIP_PENDING_CAST.has(w)):
						bad.append("%s: affection with %s" % [id, w])
		for s: String in text:
			for k in s.length():
				if not body.has_char(s.unicode_at(k)):
					bad.append("%s: no glyph for %s" % [id, s[k]])
	check(bad.is_empty(), "every Fellowship scene plays at a known or pending place, about known or pending members, with lines, conditions and responses that hold (bad: %s)" % [bad])

	# Which scene plays where.
	var st := {"party": ["rhys", "ilka"], "flags": {}, "act": 1, "lead": "rhys", "region": "dry_river"}
	check(Fellowship.pick("camp", st) == "fellowship_f111", "an Act I camp on Rhys's route plays Wrong way round (%s)" % Fellowship.pick("camp", st))
	st["lead"] = "ilka"
	check(Fellowship.pick("camp", st) == "fellowship_f117", "on Ilka's route it plays Lost (%s)" % Fellowship.pick("camp", st))
	st["act"] = 3
	check(Fellowship.pick("camp", st) == "", "Act I's camp scenes wait outside Act I")
	st["act"] = 1
	(st["party"] as Array).append("pell")
	check(Fellowship.pick("camp", st) == "fellowship_f64", "with Pell along, Big sister comes first (%s)" % Fellowship.pick("camp", st))
	(st["flags"] as Dictionary)["fellowship_f64"] = true
	check(Fellowship.pick("camp", st) == "fellowship_f65", "then Toy soldier (%s)" % Fellowship.pick("camp", st))
	(st["flags"] as Dictionary).merge({"fellowship_f65": true, "fellowship_f117": true, "harrowmere_swallowed": true})
	check(Fellowship.pick("camp", st) == "fellowship_f121", "Tobin's bed waits for Harrowmere's fall (%s)" % Fellowship.pick("camp", st))
	st["region"] = "lake"
	check(Fellowship.pick("camp", st) == "", "and plays only at a camp in the Dry River basin")
	check(Fellowship.pick("ashgate_inn", st) == "fellowship_f01" and Fellowship.pick("nowhere", st) == "",
		"a scene plays only at its own place: Elbows out at Ashgate's inn, once Ashgate is built")
	var rhys_st := {"party": ["rhys", "ilka"], "flags": {}, "act": 1, "lead": "rhys"}
	var ilka_st := {"party": ["rhys", "ilka"], "flags": {}, "act": 1, "lead": "ilka"}
	var f02: Array = Fellowship.lines("fellowship_f02", ilka_st)
	check(f02.size() == 6 and f02[2] == ["Ilka", "The Daystar floated."] and Fellowship.lines("fellowship_f02", rhys_st)[2][0] == "Rhys",
		"the LEAD's lines go to the lead the player chose")
	check(Fellowship.lines("fellowship_f03", rhys_st).size() == 6 and Fellowship.lines("fellowship_f03", ilka_st).size() == 8
		and Fellowship.lines("fellowship_f03", ilka_st)[6] == ["Ilka", "You're counting so you don't count the other thing."],
		"a {Ilka route} block plays only on Ilka's route")
	var f06_pell := {"party": ["rhys", "ilka", "pell"], "flags": {}, "act": 1, "lead": "rhys"}
	check(Fellowship.lines("fellowship_f06", f06_pell).size() == 8 and Fellowship.lines("fellowship_f06", rhys_st).size() == 6,
		"an {If Pell} block plays only with Pell in the party")
	check(Array(Fellowship.pair("fellowship_f128", ilka_st)) == ["ilka", "rhys"] and Array(Fellowship.pair("fellowship_f128", rhys_st)) == ["ilka", "rhys"],
		"\"Ilka and the LEAD\" on Ilka's route is Ilka and Rhys")
	var f01: Array = Fellowship.responses("fellowship_f01", rhys_st)
	check(f01.size() == 3 and f01[0]["label"] == "Rhys:  \"It's a hard habit to put down.\"" and f01[2]["speaker"] == "ilka"
		and f01[2]["reply"] == [["Rhys", "That's not how food works."]] and f01[0]["affection"] == [["rhys", "ilka", 3]],
		"responses keep who says them, the reply and the affection they give")
	var f08: Array = Fellowship.responses("fellowship_f08", ilka_st)
	check(f08[0]["speaker"] == "rhys" and f08[0]["affection"] == [["ys", "rhys", 2], ["ilka", "rhys", 2]],
		"the listening LEAD in Ilka and Ys's scene is Rhys on Ilka's route")

	# The inn's scenes still play in order, in any act.
	GameState.new_game()
	GameState.act = 1
	check(GameState.fellowship_scene("bethabara_inn") == "fellowship_inn", "the inn's first night comes first")
	GameState.flags["fellowship_inn"] = true
	GameState.recruit("pell")
	GameState.recruit("tamsin")
	check(GameState.fellowship_scene("bethabara_inn") == "fellowship_pell_1", "then Pell's")
	GameState.flags["fellowship_pell_1"] = true
	check(GameState.fellowship_scene("bethabara_inn") == "fellowship_tamsin_1", "then Tamsin's")

	# Playing a scene with a choice: the first response under auto_advance.
	GameState.new_game()
	GameState.act = 1
	var aff := GameState.affection_of("rhys", "ilka")
	var res := GameState.resolve
	await GameState.play_fellowship("fellowship_f117")
	var tail: Array = GameState.dialogue_log.slice(-2)
	check(GameState.flags.get("fellowship_f117", false) and GameState.affection_of("rhys", "ilka") == aff + 5 and GameState.resolve == res + 3,
		"Lost gives its first response: Rhys and Ilka +5, Resolve +3")
	check(tail == [["Ilka", "And you're our friend."], ["", "Fellowship  ·  Rhys and Ilka grow closer. Resolve +3."]],
		"the chosen line plays, then what it gave (%s)" % [tail])
	GameState.dialogue_log.clear()
	await GameState.play_fellowship("fellowship_f121")
	check(GameState.flags.get("item_tobins_blanket", false) and GameState.dialogue_log.back() == ["", "Fellowship  ·  Resolve +4."],
		"Ilka alone keeps Tobin's blanket (a flag until it is an item)")
	GameState.harvest = 0
	var f03_last: Dictionary = Fellowship.responses("fellowship_f03", rhys_st)[2]
	GameState.fellowship_effects(f03_last)
	check(GameState.harvest == -1, "a response can cost Harvest")

	# A camp rest at an attuned world map waystone.
	GameState.new_game()
	GameState.act = 1
	GameState.world_pos = Waystones.arrival("dry_river")
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	GameState.party["rhys"]["hp"] = 1
	await world.rest_at_waystone("dry_river")
	check(GameState.party["rhys"]["hp"] == 1 and not GameState.flags.has("fellowship_f111") and not world._busy,
		"an unattuned waystone offers no rest")
	GameState.attune_waystone("dry_river")
	check(world.waystone_options("dry_river") == ["Not now", "Rest here"], "an attuned waystone offers Rest here (%s)" % [world.waystone_options("dry_river")])
	aff = GameState.affection_of("rhys", "ilka")
	var prayer: float = GameState.prayer
	await world.rest_at_waystone("dry_river")
	check(GameState.party["rhys"]["hp"] == GameState.stats("rhys")["max_hp"] and GameState.party["ilka"]["vigor"] == GameState.party["ilka"]["max_vigor"]
		and GameState.prayer > prayer, "resting at the waystone restores HP and Vigor for free, like the inn")
	check(GameState.flags.get("fellowship_f111", false) and GameState.affection_of("rhys", "ilka") == aff + 4,
		"the camp plays Rhys's route scene once, with its affection (+4)")
	await get_tree().process_frame
	check(not world._busy and GameState.location == "world" and world.find_child("CampRest", true, false) == null,
		"after the rest the camp fire is out and the party can walk on")
	aff = GameState.affection_of("rhys", "ilka")
	var seen := GameState.flags.size()
	await world.rest_at_waystone("dry_river")
	check(GameState.affection_of("rhys", "ilka") == aff and GameState.flags.size() == seen
		and GameState.dialogue_log.back() == ["", "The party rests. HP and Vigor restored."],
		"a second rest plays no scene twice")
	GameState.attune_waystone("lake")
	check(world.waystone_options("dry_river") == ["Not now", "Rest here", "Travel"], "with another waystone attuned, Travel joins the list")
	await world.pray_at_waystone("dry_river")
	check(not world._busy and world.region == "dry_river", "praying at the waystone and choosing Not now keeps the party there")
	world.queue_free()
	await get_tree().process_frame
	GameState.new_game()


## Grass, trees and a cloud sky in an open-air prologue scene.
func _check_open_world_dressing(scene: Node, where: String, min_grass_chunks: int, min_trees: int) -> void:
	var grass: Array[Node] = []
	for m in scene.find_children("*", "MultiMeshInstance3D", true, false):
		if m.is_in_group("grass"):
			grass.append(m)
	var tufts := 0
	for g: MultiMeshInstance3D in grass:
		tufts += g.multimesh.instance_count
	check(grass.size() >= min_grass_chunks, "%s has grass in %d chunks (%d tufts)" % [where, grass.size(), tufts])
	check(grass.size() > 0 and (grass[0] as MultiMeshInstance3D).visibility_range_end > 0.0, "%s grass fades out with distance" % where)
	var leafy := 0
	for m: MultiMeshInstance3D in scene.find_children("*", "MultiMeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		if mat != null and not m.is_in_group("grass") and String(mat.shader.resource_path).ends_with("grass.gdshader"):
			leafy += 1
	check(leafy >= min_trees, "%s trees carry wind-swayed leaf cards (%d)" % [where, leafy])
	var envs := scene.find_children("*", "WorldEnvironment", true, false)
	var sky_ok := false
	if envs.size() > 0:
		var env: Environment = (envs[0] as WorldEnvironment).environment
		var sm: ShaderMaterial = null
		if env.sky != null:
			sm = env.sky.sky_material as ShaderMaterial
		sky_ok = sm != null and String(sm.shader.resource_path).ends_with("day_sky.gdshader")
	check(sky_ok, "%s has the painted day sky with clouds" % where)


## One minimap, with its markers, centred on the leader.
func _check_minimap(scene: Node, min_markers: int) -> void:
	var maps := get_tree().get_nodes_in_group("minimap").filter(func(n: Node) -> bool: return scene.is_ancestor_of(n))
	check(maps.size() == 1, "%s has a minimap" % scene.name)
	if maps.is_empty():
		return
	var mm = maps[0]
	check(mm.marker_count() >= min_markers, "the minimap marks places and people (%d)" % mm.marker_count())
	var centre: Vector2 = mm.to_map(scene.leader.global_position)
	var inner: Vector2 = mm._overlay.size * 0.5
	check(centre.distance_to(inner) < 1.5, "the minimap is centred on the leader")


## Portraits: every speaker with one gets a palette-snapped 128x160 bust,
## and the dialogue box shows it beside the text.
func _test_portraits() -> void:
	print("[portraits]")
	var pal := {}
	for c: Color in PixelArt.palette():
		pal[c.to_rgba32() | 0xFF] = true
	var ok := true
	var off_palette := 0
	for speaker: String in Portraits.SPEAKERS:
		var tex: Texture2D = Portraits.for_speaker(speaker)
		if tex == null or tex.get_width() != Portraits.W or tex.get_height() != Portraits.H:
			ok = false
			continue
		var img := tex.get_image()
		for y in range(0, Portraits.H, 7):
			for x in range(0, Portraits.W, 5):
				var c := img.get_pixel(x, y)
				if c.a > 0.5 and not pal.has(c.to_rgba32() | 0xFF):
					off_palette += 1
	check(ok, "every speaker has a 128x160 portrait")
	check(off_palette == 0, "portraits snap to the master palette (%d stray pixels)" % off_palette)
	var a: Image = Portraits.portrait("rhys").get_image()
	var b: Image = Portraits.portrait("ilka").get_image()
	check(a.get_data() != b.get_data(), "Rhys and Ilka have different faces")
	# Portraits wear the act like the sprites; everyone outside the party keeps
	# their base colours.
	var living := {}
	for r: String in ["life", "sky"]:
		for c: Color in PixelArt.ramp(r):
			living[c.to_rgba32() | 0xFF] = true
	for id: String in Portraits.PARTY:
		var base: Image = Portraits.portrait(id, 0).get_image()
		var burnt: Image = Portraits.portrait(id, 3).get_image()
		var alive := 0
		var stray_act := 0
		for y in Portraits.H:
			for x in Portraits.W:
				var c := burnt.get_pixel(x, y)
				if c.a <= 0.5:
					continue
				var k := c.to_rgba32() | 0xFF
				if living.has(k):
					alive += 1
				if not pal.has(k):
					stray_act += 1
		check(base.get_data() != burnt.get_data() and alive == 0 and stray_act == 0,
			"%s's Act III portrait is recoloured, on the palette, with no Life or Sky (%d living, %d stray)" % [id, alive, stray_act])
	check(is_same(Portraits.portrait("npc_elder", 3), Portraits.portrait("npc_elder", 0)), "townsfolk portraits keep their colours in every act")
	GameState.new_game()
	check(is_same(Portraits.portrait("rhys"), Portraits.portrait("rhys", GameState.party_look())), "a portrait follows the party's current look")
	GameState.flags["descended"] = true
	check(is_same(Portraits.face("ilka").atlas, Portraits.portrait("ilka", 3)), "after the descent the HUD face is the Act III portrait")
	GameState.new_game()
	check(Portraits.for_speaker("") == null and Portraits.for_speaker("???") == null, "narration and the unknown have no portrait")
	GameState._show_portrait("Ilka")
	check(GameState._dlg_portrait.visible, "the dialogue box shows Ilka's portrait")
	check(GameState._dlg_portrait.texture == Portraits.for_speaker("Ilka"), "it is Ilka's face")
	GameState._show_portrait("")
	check(not GameState._dlg_portrait.visible, "narration hides the portrait")
	var two := ChatterData.exchanges("world", ["rhys", "ilka"])
	var four := ChatterData.exchanges("world", ["rhys", "ilka", "tamsin", "pell"])
	check(not two.is_empty() and four.size() > two.size(), "chatter grows with the party (%d, then %d)" % [two.size(), four.size()])
	var stray := false
	for ex: Array in two:
		for line: Array in ex:
			stray = stray or not (line[0] in ["rhys", "ilka"])
	check(not stray, "chatter only uses members who are there")


func _test_clutter_density() -> void:
	var keep: String = Graphics.preset
	var pts := PackedVector3Array()
	for i in 2000:
		pts.append(Vector3(float(i % 40), 0.0, floorf(i / 40.0)))
	var counts := {}
	for p: String in ["ultra", "deck", "low"]:
		Graphics.preset = p
		var holder := Node3D.new()
		add_child(holder)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		counts[p] = EnvBuilder.grass(holder, pts, rng)
		holder.queue_free()
	Graphics.preset = keep
	check(counts["ultra"] == 2000, "Ultra draws every grass tuft (%d)" % counts["ultra"])
	check(counts["ultra"] > counts["deck"] and counts["deck"] > counts["low"] and counts["low"] > 200,
		"grass density follows the preset (ultra %d, deck %d, low %d)" % [counts["ultra"], counts["deck"], counts["low"]])


## Every part of a tree (trunk, limbs, leaves) stays beside that tree, even
## far from the world origin. Limbs once piled up at the origin, on the well.
func _test_tree_limbs_stay_on_tree() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var far := 0.0
	for kind: String in ["oak", "olive", "cypress"]:
		var at := Vector3(60.0, 0.0, -45.0)
		var tree: Node3D = EnvBuilder.tree(holder, at, 6.0, rng, kind, false)
		for n: Node in tree.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			far = maxf(far, Vector2(mi.global_position.x - at.x, mi.global_position.z - at.z).length())
	holder.queue_free()
	check(far < 6.0, "tree limbs and leaves stay on their tree (farthest part %.1f m out)" % far)


## Tobin's Trail, a side story played from its data file alone
## (scripts/data/side_stories.gd): it opens at the waystone, its mark in the
## porter's arch appears once the gates are held, and the trail stays open.
func _test_side_story_tobin(field: Node) -> void:
	const SideStories := preload("res://scripts/data/side_stories.gd")
	check(SideStories.is_story("tobins_trail") and SideStories.ids().has("tobins_trail"), "Tobin's Trail is a side story")
	check(GameState.quest_active("tobins_trail", 0), "Tobin's Trail opens at the waystone")
	check(SideStories.spots(GameState, "gates").is_empty(), "Tobin's second mark waits until the gates are held")
	GameState.flags["epilogue"] = true
	GameState.boss_defeated = true  # so walking to the arch starts no fight
	var spots := SideStories.spots(GameState, "gates")
	check(spots.has("tobins_trail") and SideStories.near(GameState, "gates", spots["tobins_trail"]["pos"]) == "tobins_trail",
		"Tobin's mark in the porter's arch can be found")
	field.leader.position = spots.get("tobins_trail", {}).get("pos", Vector3.ZERO)
	check(field._nearby_interaction() == "story:tobins_trail", "the Gates offer the mark as an interaction")
	await SideStories.play(GameState, "tobins_trail")
	check(GameState.quest_active("tobins_trail", 1) and SideStories.spots(GameState, "gates").is_empty(),
		"finding the mark moves the trail on, and it stays open for the realms below")
	field.leader.position = Vector3(0, 0, 30)
	GameState.flags.erase("epilogue")
	GameState.boss_defeated = false


func _test_field() -> void:
	print("[field]")
	GameState.new_game()
	GameState.flags["intro"] = true
	var field = FieldScene.instantiate()
	add_child(field)
	await wait(0.3)
	# Keep this test about walking: no enemy may start a battle mid-test.
	for e in field.enemies:
		e.queue_free()
	field.enemies.clear()
	var leader = field.leader
	check(leader != null, "leader spawned")
	check(field.followers.size() == 1, "one follower spawned")
	var start_z: float = leader.position.z
	leader.scripted_dir = Vector3(0, 0, -1)
	await wait(1.0)
	leader.scripted_dir = Vector3.ZERO
	check(start_z - leader.position.z > 3.0, "leader walked north (%.2f units)" % (start_z - leader.position.z))
	var gap: float = field.followers[0].position.distance_to(leader.position)
	check(gap > 0.5 and gap < 4.5, "follower trails the leader (%.2f units)" % gap)

	GameState.party["rhys"]["hp"] = 10
	var resolve_before := GameState.resolve
	await field._pray()
	check(GameState.party["rhys"]["hp"] == GameState.stats("rhys")["max_hp"], "waystone restores HP to the full max (%d of %d)"
		% [GameState.party["rhys"]["hp"], GameState.stats("rhys")["max_hp"]])
	check(GameState.resolve == resolve_before + 10, "waystone raises Resolve")
	GameState.boss_defeated = true
	await field._pray()
	check(GameState.location == "gates", "the return route is offered and the party can stay")
	GameState.boss_defeated = false

	GameState.resolve = 20
	await field._try_door()
	check(not GameState.door_open, "door stays shut at low Resolve")
	GameState.resolve = 60
	await field._try_door()
	check(GameState.door_open, "door opens when the party stands firm")
	_check_minimap(field, 3)
	await _test_side_story_tobin(field)
	field.queue_free()
	await get_tree().process_frame


## [content links] for the objective marker: every quest stage target names
## a known place, quest spot, region, townsperson or scene point, and a quest
## with targets has one for each stage.
func _check_objective_target_links() -> void:
	const Quests := preload("res://scripts/data/quests.gd")
	const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
	var bad: Array[String] = []
	for qid: String in Quests.QUESTS:
		var q: Dictionary = Quests.QUESTS[qid]
		var targets: Array = q.get("targets", [])
		if not targets.is_empty() and targets.size() != (q["stages"] as Array).size():
			bad.append("%s: %d targets for %d stages" % [qid, targets.size(), (q["stages"] as Array).size()])
		for t: String in targets:
			if not ObjectiveMarker.is_known(t) or (t != "" and ObjectiveMarker.location_of(t) == ""):
				bad.append("%s: %s" % [qid, t])
	for sid: String in ObjectiveMarker.SPOTS:
		if not ObjectiveMarker.LOCATIONS.has(ObjectiveMarker.SPOTS[sid]):
			bad.append("spot %s: scene %s" % [sid, ObjectiveMarker.SPOTS[sid]])
	check(bad.is_empty(), "every quest stage target names a known place, spot, region or townsperson (bad: %s)" % [bad])
	check(not ObjectiveMarker.is_known("place:nowhere") and not ObjectiveMarker.is_known("spot:nowhere") and not ObjectiveMarker.is_known("npc:bethabara/nobody")
		and not ObjectiveMarker.is_known("region:nowhere") and not ObjectiveMarker.is_known("pos:town:x,1") and ObjectiveMarker.is_known("pos:gates:-4.5,33"),
		"an unknown stage target fails the link check")


## Objective marker (Phase 1 roadmap): each quest stage names where it sends
## the party, and each scene turns that into a point: the place on the world
## map (or the pass toward it), the person or the north gate in town, the
## spot or the way out in the Gates. The minimap marks it with a gold
## diamond; on screen a diamond floats over it, or pins to the screen edge.
func _test_objective_marker() -> void:
	print("[objective marker]")
	const Quests := preload("res://scripts/data/quests.gd")
	const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
	const FieldScript := preload("res://scripts/field/field.gd")
	for qid: String in ["expedition", "the_seal"]:
		var targets: Array = Quests.QUESTS[qid].get("targets", [])
		check(targets.size() == (Quests.QUESTS[qid]["stages"] as Array).size() and not targets.has(""),
			"every stage of the Main quest %s says where it sends the party (%s)" % [qid, targets])
	GameState.new_game()
	check(GameState.objective_quest() == "expedition" and GameState.current_target() == "npc:bethabara/hosea",
		"a new game's objective points at Hosea's inn (%s)" % GameState.current_target())
	# The world map: the inn stage points at Bethabara, the crater stage at the crater.
	GameState.world_pos = Vector3.ZERO
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var t: Variant = world.objective_target()
	check(t is Vector3 and _om_flat(t).is_equal_approx(_om_flat(Places.PLACES["bethabara"]["map_pos"])),
		"on the world map, a townsperson's target points at their town (%s)" % [t])
	GameState.quest_set("expedition", 1)
	check(GameState.current_target() == "place:gates", "the expedition's second stage sends the party to the crater (%s)" % GameState.current_target())
	t = world.objective_target()
	check(t is Vector3 and _om_flat(t).is_equal_approx(_om_flat(Places.PLACES["gates"]["map_pos"])) and _om_flat(t).is_equal_approx(_om_flat(WorldScript.CRATER_POS)),
		"the world map resolves the crater stage to the crater's map position (%s)" % [t])
	check(t is Vector3 and absf(_om_v3(t).y - world.height(_om_v3(t).x, _om_v3(t).z)) < 0.05, "the target stands on the ground")
	check(world._minimap_markers().any(func(m: Array) -> bool: return m[2] == "objective" and _om_flat(m[0]).is_equal_approx(_om_flat(WorldScript.CRATER_POS))),
		"the world minimap marks the crater with the objective diamond")
	var map_spots: Dictionary = world.objective_spots()
	var spots_ok := true
	for sid: String in ObjectiveMarker.SPOTS:
		if (ObjectiveMarker.SPOTS[sid] == "world") != map_spots.has(sid):
			spots_ok = false
	check(spots_ok and map_spots.size() == 3, "the world map places every world quest spot (%s)" % [map_spots.keys()])
	var marker = _om_marker_in(world)
	check(marker != null, "the world map has an objective marker")
	if marker != null:
		await _om_frames(3)
		var vr: Rect2 = marker.get_viewport_rect()
		check(marker.visible and marker.state["visible"] and vr.has_point(marker.state["pos"]),
			"the marker shows on screen on the world map (%s)" % [marker.state])
		check(String(marker.distance_label.text).ends_with(" m") and float(marker.state["metres"]) > 10.0,
			"the marker gives the distance in metres (%s)" % marker.distance_label.text)
		var cam: Camera3D = world.camera
		var behind := cam.global_position + cam.global_transform.basis.z * 30.0 + Vector3(12, 0, 0)
		var pin: Dictionary = ObjectiveMarker.place_on_screen(cam, behind, marker.pin_area())
		check(cam.is_position_behind(behind) and pin["edge"] and marker.pin_area().grow(0.5).has_point(pin["pos"]) and vr.has_point(pin["pos"]),
			"a target behind the camera pins the marker inside the screen edge (%s)" % [pin])
		var ahead := cam.global_position - cam.global_transform.basis.z * 30.0
		var mid: Dictionary = ObjectiveMarker.place_on_screen(cam, ahead, marker.pin_area())
		check(not mid["edge"] and _om_v2(mid["pos"]).distance_to(vr.get_center()) < 4.0, "a target straight ahead floats in the middle of the screen (%s)" % [mid])
		GameState.dialogue_active = true
		await _om_frames(2)
		check(not marker.visible, "the marker hides during dialogue")
		GameState.dialogue_active = false
		world.menu.open()
		await _om_frames(2)
		check(not marker.visible, "the marker hides while the camp menu is open")
		world.menu.close()
		await _om_frames(2)
		check(marker.visible, "the marker comes back when the menu closes")
	world.queue_free()
	await get_tree().process_frame
	# From the Lake the crater lies behind the cliffs: the marker points at the pass home.
	GameState.world_pos = Vector3(-24, 0, -146)
	world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var pass_pt := Vector3.INF
	for ps: Array in world.terrain.passes_of(world.region):
		if ps[1] == "dry_river":
			pass_pt = ps[0]
	t = world.objective_target()
	check(world.region == "lake" and t is Vector3 and _om_flat(t).is_equal_approx(_om_flat(pass_pt)),
		"from the Lake, the crater stage points at the pass into the valley (%s, %s)" % [world.region, t])
	world.queue_free()
	await get_tree().process_frame
	# Town: the inn stage points at Hosea; a target beyond the walls at the north gate.
	GameState.new_game()
	GameState.flags["prologue"] = true
	var town = TownScene.instantiate()
	add_child(town)
	await wait(0.3)
	t = town.objective_target()
	check(t is Vector3 and _om_flat(t).distance_to(_om_flat(town.people["hosea"].global_position)) < 0.01, "in town, the inn stage points at Hosea (%s)" % [t])
	GameState.quest_set("expedition", 1)
	t = town.objective_target()
	check(t is Vector3 and _om_v3(t).is_equal_approx(Vector3(0, 0, TownScript.EXIT_Z)), "in town, a target outside resolves to the north gate (%s)" % [t])
	check(town._minimap_markers().any(func(m: Array) -> bool: return m[2] == "objective"), "the town minimap marks the way out")
	GameState.flags["waystone_seen"] = true
	t = town.objective_target()
	check(t is Vector3 and _om_v3(t).is_equal_approx(TownScript.WAYSTONE), "once the town waystone leads down, a target in the Gates points at it (%s)" % [t])
	GameState.flags.erase("waystone_seen")
	var tm = _om_marker_in(town)
	await _om_frames(3)
	check(tm != null and tm.visible, "the marker shows in town")
	GameState.quest_complete("expedition")
	await _om_frames(3)
	check(GameState.objective_quest() == "" and GameState.current_target() == "", "with no unfinished Main quest there is no target")
	check(town.objective_target() == null and tm != null and not tm.visible, "with no unfinished Main quest the marker is hidden")
	check(not town._minimap_markers().any(func(m: Array) -> bool: return m[2] == "objective"), "...and the minimap shows no objective")
	town.queue_free()
	await get_tree().process_frame
	# The Gates: the waystone, then the door, then the gates; the way out for a target above ground.
	GameState.new_game()
	for f: String in ["intro", "banter_drones", "banter_swallowed"]:
		GameState.flags[f] = true
	var field = FieldScene.instantiate()
	add_child(field)
	await wait(0.3)
	for e in field.enemies:
		e.queue_free()
	field.enemies.clear()
	check(GameState.current_target() == "spot:sealed_door", "in the Gates the objective is the sealed door (%s)" % GameState.current_target())
	var gate_spots: Dictionary = field.objective_spots()
	var gates_ok := true
	for sid: String in ObjectiveMarker.SPOTS:
		if (ObjectiveMarker.SPOTS[sid] == "gates") != gate_spots.has(sid):
			gates_ok = false
	check(gates_ok, "the Gates place every quest spot inside them (%s)" % [gate_spots.keys()])
	t = field.objective_target()
	check(t is Vector3 and _om_v3(t).is_equal_approx(GameState.WAYSTONE_POS), "the marker points at the waystone until the party has prayed there (%s)" % [t])
	GameState.flags["waystone_seen"] = true
	t = field.objective_target()
	check(t is Vector3 and _om_v3(t).is_equal_approx(Vector3(0, 0, FieldScript.DOOR_Z)), "...then at the sealed door (%s)" % [t])
	GameState.quest_set("the_seal", 1)
	t = field.objective_target()
	check(t is Vector3 and _om_v3(t).is_equal_approx(Vector3(0, 0, FieldScript.GATES_Z)), "holding the gates points at the gates (%s)" % [t])
	GameState.quest_set("the_seal", 2)
	t = field.objective_target()
	check(t is Vector3 and _om_v3(t).is_equal_approx(Vector3(0, 0, FieldScript.EXIT_Z)), "a target above ground points at the way out (%s)" % [t])
	field.leader.position = Vector3(0, 0, -10)
	field.leader.seed_trail(Vector3(0, 0, 1))
	field._place_camera(true)
	await _om_frames(3)
	var fm = _om_marker_in(field)
	check(fm != null, "the Gates have an objective marker")
	check(field.camera.is_position_behind(Vector3(0, ObjectiveMarker.LIFT, FieldScript.EXIT_Z)), "the way out is behind the field camera")
	if fm != null:
		var fr: Rect2 = fm.get_viewport_rect()
		check(fm.visible and fm.state["edge"] and fm.pin_area().grow(0.5).has_point(fm.state["pos"]) and _om_v2(fm.state["pos"]).y > fr.size.y * 0.5,
			"a target behind the camera pins the marker to the bottom of the screen (%s)" % [fm.state])
	check(field._minimap_markers().any(func(m: Array) -> bool: return m[2] == "objective"), "the Gates minimap marks the way out")
	GameState.boss_defeated = true
	t = field.objective_target()
	check(t is Vector3 and _om_v3(t).is_equal_approx(GameState.WAYSTONE_POS), "after the Porter, the way home is the waystone's return route (%s)" % [t])
	GameState.boss_defeated = false
	field.queue_free()
	await get_tree().process_frame


func _om_marker_in(scene: Node) -> Node:
	var found: Array = get_tree().get_nodes_in_group("objective_marker").filter(func(n: Node) -> bool: return scene.is_ancestor_of(n))
	if found.size() != 1:
		return null
	var n: Node = found[0]
	return n


func _om_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _om_flat(v: Variant) -> Vector2:
	if v is Vector3:
		var p: Vector3 = v
		return Vector2(p.x, p.z)
	return Vector2.INF


func _om_v3(v: Variant) -> Vector3:
	if v is Vector3:
		var out: Vector3 = v
		return out
	return Vector3.INF


func _om_v2(v: Variant) -> Vector2:
	if v is Vector2:
		var out: Vector2 = v
		return out
	return Vector2.INF


## The dungeon file that a place belongs to (Dungeons.DUNGEONS entry), or {}.
func _dungeon_of_place(place_id: String) -> Dictionary:
	for id: String in Dungeons.DUNGEONS:
		if String(Dungeons.DUNGEONS[id].get("place", "")) == place_id:
			return Dungeons.DUNGEONS[id]
	return {}


## [content links] for the dungeon kit (data/dungeons/): each file names a
## dungeon place, known enemies, sprites and members, palette colours, its
## materials, a bulkhead for every timer, and keeps everything it places on
## its floor grid.
func _check_dungeon_links() -> void:
	var bad: Array[String] = []
	for id: String in Dungeons.DUNGEONS:
		var d: Dictionary = Dungeons.DUNGEONS[id]
		var grid := Dungeons.cells(d)
		var mats: Dictionary = d.get("materials", {})
		var pl: Dictionary = Places.PLACES.get(String(d.get("place", "")), {})
		if pl.get("kind", "") != "dungeon" or pl.get("location", "") != "dungeon":
			bad.append("%s: place %s" % [id, d.get("place", "")])
		for key: String in mats:
			var m: Dictionary = mats[key]
			for f: String in ["a", "b", "mortar", "emit", "glow_color"]:
				if m.has(f) and not DungeonBuilder.is_color(m[f]):
					bad.append("%s: material %s.%s" % [id, key, f])
		for r: Dictionary in d.get("rooms", []):
			for f: String in ["floor", "wall"]:
				if r.has(f) and not mats.has(String(r[f])):
					bad.append("%s: room %s %s" % [id, r.get("id", "?"), f])
			var rect: Rect2 = r.get("rect", Rect2())
			if rect.size.x < 1.0 or rect.size.y < 1.0 or rect.position != rect.position.round() or rect.size != rect.size.round():
				bad.append("%s: room %s is off the metre grid" % [id, r.get("id", "?")])
		var spots: Array = [["entrance", d.get("entrance", Vector3.INF)], ["checkpoint", d.get("checkpoint", Vector3.INF)]]
		for g: Dictionary in d.get("enemies", []):
			spots.append(["group %s" % g.get("id", "?"), g.get("pos", Vector3.INF)])
			for p: Vector3 in g.get("patrol", []):
				spots.append(["group %s patrol" % g.get("id", "?"), p])
			if (g.get("enemies", []) as Array).is_empty():
				bad.append("%s: group %s fights no one" % [id, g.get("id", "?")])
			for k: String in g.get("enemies", []):
				var parts := k.split("@")
				if not EnemyFighter.KINDS.has(parts[0]) or (parts.size() > 1 and not EnemyFighter.TIERS.has(parts[1])):
					bad.append("%s: group %s enemy %s" % [id, g.get("id", "?"), k])
				elif g.get("boss", false) and not EnemyFighter.KINDS[parts[0]].get("boss", false):
					bad.append("%s: boss group %s fights %s, which is no boss" % [id, g.get("id", "?"), k])
			if not PixelArt.sheet(String(g.get("sprite", "drone"))).has("albedo"):
				bad.append("%s: group %s sprite" % [id, g.get("id", "?")])
			if g.get("boss", false) and not g.get("trigger", null) is Rect2:
				bad.append("%s: boss group %s has no trigger" % [id, g.get("id", "?")])
		var door_kinds := {}
		for door: Dictionary in d.get("doors", []):
			spots.append(["door %s" % door.get("id", "?"), door.get("pos", Vector3.INF)])
			door_kinds[String(door.get("id", ""))] = String(door.get("kind", ""))
			if not ["plain", "bulkhead", "resolve"].has(String(door.get("kind", ""))):
				bad.append("%s: door %s kind" % [id, door.get("id", "?")])
			if String(door.get("kind", "")) == "bulkhead" and float(door.get("timer", 0.0)) <= 0.0:
				bad.append("%s: bulkhead %s has no timer" % [id, door.get("id", "?")])
		for b: Dictionary in d.get("beats", []):
			if not b.get("rect", null) is Rect2:
				bad.append("%s: beat %s has no rect" % [id, b.get("id", "?")])
			var timer := String(b.get("start_timer", ""))
			if timer != "" and door_kinds.get(timer, "") != "bulkhead":
				bad.append("%s: beat %s starts %s, which is no bulkhead" % [id, b.get("id", "?"), timer])
		for it: Dictionary in d.get("interactables", []):
			spots.append(["%s %s" % [it.get("kind", "?"), it.get("id", "?")], it.get("pos", Vector3.INF)])
			if not ["console", "waystone", "exit"].has(String(it.get("kind", ""))):
				bad.append("%s: interactable %s kind" % [id, it.get("id", "?")])
		for hz: Dictionary in d.get("hazards", []):
			spots.append(["hazard %s" % hz.get("id", "?"), Dungeons.hazard_center(hz)])
			if float(hz.get("dps", 0.0)) <= 0.0:
				bad.append("%s: hazard %s does no harm" % [id, hz.get("id", "?")])
		for gl: Dictionary in d.get("goals", []):
			spots.append(["goal %s" % gl.get("until", "?"), gl.get("pos", Vector3.INF)])
		for gu: Dictionary in d.get("guests", []):
			spots.append(["guest %s" % gu.get("id", "?"), gu.get("stay_at", Vector3.INF)])
			if not PixelArt.sheet(String(gu.get("id", ""))).has("albedo"):
				bad.append("%s: guest %s sprite" % [id, gu.get("id", "?")])
		for m: String in d.get("party", []):
			if not GameState.MEMBERS.has(m):
				bad.append("%s: party member %s" % [id, m])
		for sp: Array in spots:
			var at: Vector3 = sp[1]
			if not at.is_finite() or not Dungeons.on_floor(grid, at):
				bad.append("%s: %s is off the floor" % [id, sp[0]])
		if not ["world", "town", "gates"].has(String(d.get("exit_to", ""))) or String(d.get("exit_flag", "")) == "":
			bad.append("%s: way out" % id)
	check(bad.is_empty(), "every dungeon names its place, known enemies, sprites and colours, a bulkhead for each timer, and keeps all it places on its floor (bad: %s)" % [bad])


## The dungeon kit (content scope, "Story dungeons"): the Daystar's file
## builds its rooms, walls, doors, hazards, lights, enemy groups, boss and
## guest in scenes/dungeon.tscn; fire hurts over time but never kills; the
## timed bulkhead holds, shuts and blocks; the boss's room starts its fight
## in the dungeon's arena; the won fight's lines open the pod deck; the
## escape pod leaves; and the dungeon's state survives a save.
func _test_dungeon_kit() -> void:
	print("[dungeon kit]")
	GameState.new_game()
	# The debug room walks each dungeon and starts its boss fight.
	GameState.debug_mode = true
	var dbg := CampMenu.new()
	add_child(dbg)
	dbg.open()
	await get_tree().process_frame
	dbg._show_page("Debug", false)
	await get_tree().process_frame
	var go_btn := dbg.find_child("Dungeon_daystar", true, false) as Button
	var boss_btn := dbg.find_child("DungeonBoss_daystar", true, false) as Button
	check(go_btn != null and go_btn.text.contains("Go to: the Daystar") and boss_btn != null and boss_btn.text.contains("Fight the fire-control drone"),
		"the debug room goes to the Daystar and starts the fire-control drone's fight")
	dbg.close()
	dbg.queue_free()
	GameState.debug_mode = false
	await get_tree().process_frame
	var d := Dungeons.get_dungeon("daystar")
	check(not d.is_empty() and Places.PLACES.get("daystar", {}).get("kind", "") == "dungeon", "the Daystar is a dungeon file with its place")
	check(GameState.enter_dungeon("daystar") and GameState.party_order.size() == 1 and GameState.party_order[0] == "rhys"
		and GameState.leader_id == "rhys", "the Daystar is walked by Rhys alone (%s)" % [GameState.party_order])
	var st0 := GameState.dungeon_state_of("daystar")
	st0["entered"] = true
	var scene = DungeonScene.instantiate()
	scene.auto_battle = false
	scene.auto_leave = false
	add_child(scene)
	await wait(0.3)
	check(scene.dungeon_id == "daystar" and GameState.location == "dungeon" and GameState.place_name == "The Daystar",
		"the dungeon scene builds the file GameState names")
	var floors: Node = scene.get_node_or_null("Floors")
	var walls: Node = scene.get_node_or_null("Walls")
	check(floors != null and floors.get_child_count() == (d["rooms"] as Array).size(), "every room and corridor has its floor")
	check(walls != null and walls.get_child_count() >= 20 and walls.get_child(0) is StaticBody3D,
		"walls rise around the rooms and block (%d)" % (walls.get_child_count() if walls else 0))
	check(scene.doors.has("aft_bulkhead") and scene.doors.has("pod_lift") and scene.hazards.size() == (d["hazards"] as Array).size()
		and scene.lights.size() == (d["lights"] as Array).size() and scene.get_node("Props").get_child_count() == (d["props"] as Array).size(),
		"doors, fire, lights and dressing are built (%d hazards, %d lights)" % [scene.hazards.size(), scene.lights.size()])
	check(scene.enemies.size() == 3 and scene.boss != null and scene.guests.size() == 1 and scene.followers.is_empty(),
		"three enemy groups patrol, the boss waits, and Dace walks along as a guest")
	check(scene.leader.position.distance_to(d["entrance"]) < 1.0, "the party enters on the bridge")
	await wait_until(func() -> bool: return scene.state["beats"].has("tutorial") and not scene.busy(), 3.0)
	check(scene.state["beats"].has("tutorial"), "the bridge plays its [SYSTEM] notes once")
	# Keep the rest about the kit: the patrols stay away from the leader.
	for e in scene.enemies:
		e.grace = 999.0
	await wait(0.4)

	# Fire hurts while the leader stands in it, over time, never below 1 HP.
	var cap: int = GameState.stats("rhys")["max_hp"]
	GameState.restore_party()
	scene.leader.position = Vector3(10, 0, 0)
	await wait(1.2)
	var hp_after: int = GameState.party["rhys"]["hp"]
	check(hp_after < cap - 1 and hp_after > 1, "fire burns the party over time (%d of %d)" % [hp_after, cap])
	GameState.party["rhys"]["hp"] = 3
	GameState.burn_party(0.5)
	GameState.burn_party(0.5)
	check(GameState.party["rhys"]["hp"] == 1, "fire never drops a member below 1 HP")
	scene.leader.position = Vector3(0, 0, 8)
	GameState.restore_party()
	await wait(0.6)
	var hp_safe: int = GameState.party["rhys"]["hp"]
	check(hp_safe == cap, "out of the fire, no burn")
	var vent: Dictionary = Dungeons.by_id(d["hazards"], "vent_1")
	var spread: Dictionary = Dungeons.by_id(d["hazards"], "duct_spread")
	check(Dungeons.hazard_lit(vent, 0.5) and not Dungeons.hazard_lit(vent, 2.0), "vents pulse: they burn, then gutter")
	check(is_equal_approx(Dungeons.hazard_radius(spread, 0.0), 0.5) and is_equal_approx(Dungeons.hazard_radius(spread, 300.0), 1.4),
		"a duct fire spreads up to its limit")
	scene.state["clock"] = 2.0
	scene._update_hazards()
	var low: float = scene.hazards["vent_1"].get_node("Flame0").scale.x
	scene.state["clock"] = 0.5
	scene._update_hazards()
	var high: float = scene.hazards["vent_1"].get_node("Flame0").scale.x
	check(low < 0.5 and high > 0.9, "a pulsing vent's flames gutter and flare (%.2f, %.2f)" % [low, high])

	# The bulkhead: the junction starts Ys's twenty seconds; then it shuts
	# for good, pushes the leader clear and blocks the corridor.
	scene.leader.position = Vector3(0, 0, 0)
	await wait_until(func() -> bool: return scene.door_state("aft_bulkhead") == "holding" and not scene.busy(), 3.0)
	check(scene.door_state("aft_bulkhead") == "holding" and scene.state["timers"].get("aft_bulkhead", 0.0) > 15.0,
		"the junction starts the bulkhead's timer")
	await wait(0.4)
	check(String(scene._timer_label.text).contains("shuts in"), "the HUD counts the bulkhead down (%s)" % scene._timer_label.text)
	var res0 := GameState.resolve
	await scene.apply_effect({"resolve": 3, "flag": "crewman_saved", "timer": -9.0})
	var left: float = scene.state["timers"]["aft_bulkhead"]
	check(left < 11.5 and left > 5.0 and GameState.resolve == res0 + 3 and GameState.flags.get("crewman_saved", false),
		"lifting the beam costs the timer nine seconds and raises Resolve (%.1f left)" % left)
	scene.leader.position = Vector3(0, 0, -30)
	scene.state["timers"]["aft_bulkhead"] = 0.2
	await wait(0.8)
	var shape: CollisionShape3D = scene.doors["aft_bulkhead"].get_node("Shape")
	check(scene.door_state("aft_bulkhead") == "shut" and not shape.disabled, "the bulkhead shuts when its time runs out")
	check(scene.leader.position.z > -29.5, "a shutting bulkhead pushes the leader out of the doorway (z %.2f)" % scene.leader.position.z)
	scene.leader.position = Vector3(0, 0, -27)
	scene.leader.scripted_dir = Vector3(0, 0, -1)
	await wait(1.0)
	scene.leader.scripted_dir = Vector3.ZERO
	check(scene.leader.position.z > -30.0, "the shut bulkhead blocks the corridor (z %.2f)" % scene.leader.position.z)
	check(scene.door_state("pod_lift") == "shut" and not scene.doors["pod_lift"].get_node("Shape").disabled, "the pod lift stays shut while the drone stands")

	# The medical station heals; the boss's room starts its fight.
	scene.leader.position = Vector3(-8, 0, -38.4)
	GameState.party["rhys"]["hp"] = 10
	var near: Dictionary = scene._nearby()
	check(near.get("it", {}).get("id", "") == "medical", "the medical station can be used")
	if not near.is_empty():
		await scene.use(near["it"])
	check(GameState.party["rhys"]["hp"] == cap, "the medical station restores HP")
	scene.leader.position = Vector3(0, 0, -44)
	await wait_until(func() -> bool: return scene.requested_battle != "", 3.0)
	scene.leader.position = Vector3(-8, 0, -38.4)
	var enc := Dungeons.encounter_id("daystar", "boss")
	check(scene.requested_battle == enc and GameState.current_encounter == enc and GameState.current_formation == ["fire_drone"],
		"walking into engineering starts the fire-control drone's fight (%s)" % scene.requested_battle)
	_check_minimap(scene, 6)

	# The dungeon's state survives a save made inside it.
	GameState.dungeon_pos = Vector3(-8, 0, -38.4)
	check(GameState.save_game(), "a save inside the dungeon writes")
	GameState.new_game()
	check(GameState.load_game() and GameState.location == "dungeon" and GameState.dungeon_id == "daystar"
		and String(GameState.dungeon_state_of("daystar")["doors"].get("aft_bulkhead", "")) == "shut"
		and GameState.dungeon_state_of("daystar")["beats"].has("bulkhead") and GameState.dungeon_pos.distance_to(Vector3(-8, 0, -38.4)) < 0.1,
		"a save keeps the dungeon, its doors, beats and the leader's place")
	scene.queue_free()
	await get_tree().process_frame

	# The boss: a sprayer in the Daystar's arena; three Breaks rupture its tanks.
	GameState.current_encounter = enc
	GameState.current_formation = ["fire_drone"]
	var battle = BattleScene.instantiate()
	battle.encounter = enc
	battle.auto_return = false
	battle.all_ai = true
	add_child(battle)
	await wait(0.3)
	var drone = battle.enemies[0] if not battle.enemies.is_empty() else null
	check(battle.enemies.size() == 1 and drone.ai == "sprayer" and drone.data.get("boss", false) and drone.display_name == "Fire-Control Drone",
		"the boss fight is the fire-control drone alone")
	if drone != null:
		var hp0: int = drone.hp
		for i in 3:
			drone.broken.emit(drone)
		check(drone.ruptured() and drone.hp < hp0, "the third Break ruptures its tanks (%d -> %d HP)" % [hp0, drone.hp])
	battle.queue_free()
	await get_tree().process_frame
	GameState.record_battle_result("victory")
	check(GameState.defeated.get(enc, false), "the won fight is recorded")

	# Back in the dungeon: the after-fight lines, Dace's choice, the lift open.
	scene = DungeonScene.instantiate()
	scene.auto_battle = false
	scene.auto_leave = false
	add_child(scene)
	await wait_until(func() -> bool: return GameState.flags.get("daystar_drone_down", false) and not scene.busy(), 8.0)
	check(scene.boss == null and GameState.flags.get("daystar_drone_down", false) and GameState.flags.get("dace_promise", false),
		"after the drone: the lever, and Dace's choice")
	await wait(0.4)
	check(scene.door_state("pod_lift") == "open", "the lift to the pod deck opens")
	var dace = scene.guests[0] if not scene.guests.is_empty() else null
	check(dace != null and dace.leader == null and dace.position.distance_to(d["guests"][0]["stay_at"]) < 0.5, "Dace stays at the lever")
	scene.leader.position = Vector3(-21.6, 0, -49)
	var pod: Dictionary = scene._nearby()
	check(pod.get("it", {}).get("id", "") == "pod", "the escape pod can be launched")
	if not pod.is_empty():
		await scene.use(pod["it"])
	check(scene.left_to == "world" and GameState.location == "world" and GameState.flags.get("daystar_fallen", false)
		and GameState.flags.get("ys_carried", false) and GameState.party_order.size() == 2 and GameState.dungeon_id == "",
		"the escape pod leaves: the Daystar falls, Ys comes along, the party is whole again")
	scene.queue_free()
	await get_tree().process_frame


func _test_gear_and_crafting() -> void:
	print("[gear and crafting]")
	GameState.new_game()
	var base: int = GameState.stats("rhys")["atk"]
	GameState.add_item("tempered_blade")
	check(GameState.equip("rhys", "weapon", "tempered_blade"), "Rhys equips a Fine phase-blade")
	check(GameState.stats("rhys")["atk"] == base + 7, "the blade adds Attack (%d -> %d)" % [base, GameState.stats("rhys")["atk"]])
	check(GameState.item_count("phase_blade") == 1, "the old blade goes back in the pack")
	GameState.add_item("olive_staff")
	check(not GameState.equip("rhys", "weapon", "olive_staff"), "Rhys can't wield Ilka's staff")
	var def0: int = GameState.stats("ilka")["def"]
	GameState.add_item("scale_coat")
	GameState.equip("ilka", "breastplate", "scale_coat")
	check(GameState.stats("ilka")["def"] == def0 + 7, "armor adds Defense")
	check(GameState.craft_block("barbed_arrows") == "Needs Smithing 1." and not GameState.craft("barbed_arrows"),
		"Smithing recipes wait until someone in the party has Smithing open")
	check(GameState.raise_skill("rhys", "hammer_and_anvil") and GameState.specialty_level("rhys", "smithing") == 1,
		"Rhys trains Hammer and Anvil and opens Smithing")
	check(not GameState.can_craft("barbed_arrows") and GameState.craft_block("barbed_arrows") == "Missing materials.", "no recipe without materials")
	GameState.add_item("reed_bundle")
	GameState.add_item("iron_scrap")
	check(GameState.craft("barbed_arrows") and GameState.item_count("barbed_arrow") == 20, "crafting makes 20 barbed arrows")
	check(GameState.item_count("reed_bundle") == 0 and GameState.item_count("iron_scrap") == 0, "crafting spends its materials")
	GameState.add_item("flint_stone", 2)
	GameState.party["ilka"]["ammo"] = "flint_stone"
	check(GameState.spend_ammo("ilka") == "flint_stone" and GameState.item_count("flint_stone") == 1, "a shot spends special ammo")
	GameState.spend_ammo("ilka")
	check(GameState.party["ilka"]["ammo"] == "river_stone", "an empty stack falls back to river stones")
	check(GameState.spend_ammo("ilka") == "river_stone", "river stones never run out")
	var bad := 0
	for gid: String in Gear.GEAR:
		if not Gear.SLOTS.has(Gear.GEAR[gid]["slot"]) or not Gear.TIERS.has(Gear.GEAR[gid]["tier"]):
			bad += 1
	check(bad == 0, "every gear entry has a valid slot and tier")
	var missing := 0
	for rid: String in Gear.RECIPES:
		for k: String in Gear.RECIPES[rid]["needs"]:
			if GameState.item_name(k) == k:
				missing += 1
		if GameState.item_name(String(Gear.RECIPES[rid]["makes"][0])) == String(Gear.RECIPES[rid]["makes"][0]):
			missing += 1
	check(missing == 0, "every recipe names real items")


## Skills, specialties and crafting (story bible, "Skills, specialties and
## arts"): SP from battle, ranks that raise stats, specialties that open at
## rank 1 of every skill and level with their average, recipes that need them.
func _test_skills() -> void:
	print("[skills and specialties]")
	GameState.new_game()
	check(GameState.party["rhys"]["skills"] == {"concord_tech": 2, "mineralogy": 1} and int(GameState.party["rhys"]["sp"]) == 20,
		"Rhys starts with the skills and SP in his file")
	check(GameState.specialty_level("rhys", "smithing") == 0 and GameState.specialty_level("ilka", "weaving") == 1
		and GameState.specialty_level("rhys", "engineering") == 0, "a specialty is closed until every one of its skills has a rank")
	check(GameState.party["rhys"]["hp"] == GameState.stats("rhys")["max_hp"] and GameState.stats("rhys")["max_hp"] == 326,
		"a new game starts at full HP, counting Rhys's Mineralogy rank (%d / %d)" % [GameState.party["rhys"]["hp"], GameState.stats("rhys")["max_hp"]])
	check(GameState.best_specialty("weaving") == [1, "ilka"] and GameState.best_specialty("smithing") == [0, ""], "the party's best crafter is found")
	check(GameState.skill_cost("rhys", "mineralogy") == 20 and GameState.skill_cost("rhys", "hammer_and_anvil") == 10, "rank n costs n times the skill's cost")
	var hp0: int = GameState.stats("rhys")["max_hp"]
	check(GameState.raise_skill("rhys", "mineralogy") and GameState.skill_rank("rhys", "mineralogy") == 2 and int(GameState.party["rhys"]["sp"]) == 0,
		"raising a rank spends its SP")
	check(GameState.stats("rhys")["max_hp"] == hp0 + 6, "a Mineralogy rank adds 6 max HP (%d -> %d)" % [hp0, GameState.stats("rhys")["max_hp"]])
	check(not GameState.raise_skill("rhys", "hammer_and_anvil") and GameState.skill_rank("rhys", "hammer_and_anvil") == 0, "no rank without the SP")
	GameState.award_exp(100)
	check(int(GameState.party["rhys"]["sp"]) == 10 and int(GameState.party["ilka"]["sp"]) == 30, "battle EXP brings SP (100 EXP, 10 SP)")
	GameState.party["rhys"]["skills"] = {"mineralogy": 3, "hammer_and_anvil": 2}
	check(GameState.specialty_level("rhys", "smithing") == 2, "a specialty's level is the average of its skills, rounded down")
	GameState.party["rhys"]["skills"]["hammer_and_anvil"] = GameState.SKILL_MAX
	check(GameState.skill_cost("rhys", "hammer_and_anvil") == -1 and not GameState.raise_skill("rhys", "hammer_and_anvil"), "rank 10 is the top")
	GameState.party["rhys"]["skills"] = {"mineralogy": 1, "hammer_and_anvil": 1}
	GameState.add_item("iron_scrap", 4)
	check(GameState.craft_block("iron_shot") == "Needs Smithing 2." and GameState.can_craft("flint_stones") == false
		and GameState.craft_block("flint_stones") == "Missing materials.", "a recipe above the party's level waits for training")
	GameState.party["rhys"]["skills"] = {"mineralogy": 2, "hammer_and_anvil": 2}
	check(GameState.craft("iron_shot") and GameState.item_count("iron_stone") == 20, "with Smithing 2 the iron shot can be made")
	GameState.recruit("pell")
	check(GameState.best_specialty("engineering") == [1, "pell"] and GameState.party["pell"]["hp"] == GameState.stats("pell")["max_hp"],
		"Pell joins at full HP with Engineering open")
	var atk_before: int = GameState.stats("pell")["atk"]
	GameState.party["pell"]["skills"]["tools_and_wiring"] = 4
	check(GameState.stats("pell")["atk"] == atk_before + 2, "each Tools and Wiring rank adds Attack")
	# Skills and SP survive a save.
	GameState.party["ilka"]["sp"] = 37
	GameState.party["ilka"]["skills"]["color_sense"] = 3
	check(GameState.save_game(), "saved with skills")
	GameState.new_game()
	check(GameState.load_game() and int(GameState.party["ilka"]["sp"]) == 37 and GameState.skill_rank("ilka", "color_sense") == 3
		and GameState.party["ilka"]["skills"]["color_sense"] is int and GameState.skill_rank("pell", "tools_and_wiring") == 4,
		"skill ranks and SP come back from a save as whole numbers")
	GameState.new_game()


## The Act I crafts (content scope, "Skills, specialties and recipes"):
## Cooking, Compounding, Writing, Husbandry and Fishing, with their skills,
## recipes, materials and items, and fishing end to end: the spots at the
## Lake and on the stream, the minigame, the catch, the count and saves.
func _test_act1_crafts() -> void:
	print("[act I crafts]")
	const Fishing := preload("res://scripts/data/fishing.gd")
	const FishingGame := preload("res://scripts/ui/fishing.gd")
	const Lake := preload("res://scripts/world/regions/lake.gd")
	# The files load, after the first slice's, in order.
	var new_skills := ["herb_lore", "healing_arts", "scripture", "languages", "animal_lore", "agriculture", "taste", "empathy",
		"stillness", "weather_sense", "knife_work", "mortar_and_pestle", "pen_and_ink", "shepherds_crook", "net_and_line"]
	var sk: Array = GameState.SKILLS.keys()
	check(sk.size() >= 21 and sk.slice(6, 21) == new_skills, "the fifteen craft skills load after the first six, in order (%s)" % [sk.slice(6)])
	var specs: Array = GameState.SPECIALTIES.keys()
	check(specs.slice(3, 8) == ["cooking", "compounding", "writing", "husbandry", "fishing"], "the five Act I specialties load in order (%s)" % [specs])
	var needs_ok: bool = GameState.SPECIALTIES.get("cooking", {}).get("skills", []) == ["taste", "knife_work", "agriculture"] \
		and GameState.SPECIALTIES.get("compounding", {}).get("skills", []) == ["herb_lore", "mortar_and_pestle", "healing_arts"] \
		and GameState.SPECIALTIES.get("writing", {}).get("skills", []) == ["scripture", "pen_and_ink", "languages"] \
		and GameState.SPECIALTIES.get("husbandry", {}).get("skills", []) == ["animal_lore", "shepherds_crook", "empathy"] \
		and GameState.SPECIALTIES.get("fishing", {}).get("skills", []) == ["net_and_line", "stillness", "weather_sense"]
	check(needs_ok, "each Act I specialty needs the content scope's three skills")
	var stats_ok := true
	for sid: String in new_skills:
		var s: Dictionary = GameState.SKILLS[sid]
		stats_ok = stats_ok and int(s["cost"]) == 10 and ["hp", "atk", "def", "faith", "speed"].has(String(s["stat"])) and float(s["per_rank"]) > 0.0
	check(stats_ok, "every craft skill costs 10 SP a rank and raises a stat")
	var per_craft := {}
	for rid: String in Gear.RECIPES:
		var c: String = Gear.RECIPES[rid]["craft"]
		per_craft[c] = int(per_craft.get(c, 0)) + 1
	check(int(per_craft.get("Cooking", 0)) == 9 and int(per_craft.get("Compounding", 0)) == 5 and int(per_craft.get("Writing", 0)) == 6
		and int(per_craft.get("Husbandry", 0)) == 3 and int(per_craft.get("Fishing", 0)) == 4, "the first recipes of each craft load (%s)" % [per_craft])
	check(GameState.ITEMS.get("fish_basket", {}) == {"name": "Fish and Loaves Basket", "desc": "Five loaves and two small fishes. Restores 300 HP to every living ally.",
		"price": 0, "hp": 300, "party": true} and GameState.ITEMS.get("honey_cake", {}).get("favorite", "") == "pell"
		and GameState.ITEMS.get("scroll_joshua", {}).get("resolve", 0) == 10 and GameState.ITEMS.get("scroll_psalm91", {}).get("prayer", 0) == 100,
		"a craft item's file keeps its effects: the whole party, a favourite, Resolve, Prayer")
	check(Gear.MATERIALS.get("lentils", {}) == {"name": "Red Lentils", "desc": "Dried lentils from the market, red as Esau's pottage (Gen 25:30). [S] reference", "price": 6}
		and not Gear.MATERIALS.get("musht", {}).has("price") and not Gear.MATERIALS.get("iron_scrap", {}).has("price"),
		"a material's file keeps its stall price, and the unsold ones have none")
	check(Fishing.FISH.keys() == ["musht", "sardine", "catfish", "barbel"]
		and Fishing.FISH.get("barbel", {}) == {"material": "barbel", "waters": ["lake", "stream"], "weight": 18, "level": 1},
		"the fishing pool loads from its files (%s)" % [Fishing.FISH.keys()])
	check(Gear.GEAR.get("shepherds_whistle", {}).get("slot", "") == "charm" and is_equal_approx(float(Gear.GEAR["shepherds_whistle"].get("encounter_rate", 1.0)), 0.85),
		"Husbandry's whistle is a charm that keeps encounters off")

	# Who starts with what, and a specialty opens when all its skills reach rank 1.
	GameState.new_game()
	check(GameState.specialty_level("ilka", "compounding") == 1 and GameState.specialty_level("ilka", "writing") == 1
		and GameState.specialty_level("ilka", "husbandry") == 1 and GameState.specialty_level("ilka", "weaving") == 1
		and GameState.best_specialty("cooking") == [0, ""] and GameState.best_specialty("fishing") == [0, ""],
		"Ilka starts with Compounding, Writing and Husbandry; no one starts with Cooking or Fishing")
	check(GameState.party["ilka"]["hp"] == GameState.stats("ilka")["max_hp"], "Ilka starts at full HP, counting her craft skills")
	var opens := true
	for spec: String in ["cooking", "compounding", "writing", "husbandry", "fishing"]:
		var list: Array = GameState.SPECIALTIES[spec]["skills"]
		for i in list.size():
			opens = opens and GameState.specialty_level("rhys", spec) == 0
			GameState.party["rhys"]["skills"][list[i]] = 1
		opens = opens and GameState.specialty_level("rhys", spec) == 1
	check(opens, "each Act I specialty opens for Rhys when the last of its skills reaches rank 1")
	var spd0: float = GameState.stats("rhys")["speed"]
	GameState.party["rhys"]["skills"]["stillness"] = 3
	check(is_equal_approx(GameState.stats("rhys")["speed"], spd0 + 0.1) and GameState.best_rank("stillness") == 3, "a Stillness rank raises Speed")

	# One recipe from each craft, and what it makes works.
	GameState.new_game()
	GameState.recruit("pell")
	for sid: String in ["taste", "knife_work", "agriculture", "net_and_line", "stillness", "weather_sense"]:
		GameState.party["rhys"]["skills"][sid] = 1
	GameState.add_item("lentils", 2)
	GameState.add_item("barley", 1)
	check(GameState.craft("lentil_stew") and GameState.item_count("lentil_stew") == 2 and GameState.item_count("lentils") == 0
		and GameState.item_count("barley") == 0, "Cooking: lentil stew from lentils and barley")
	GameState.party["rhys"]["hp"] = 50
	var msg := GameState.use_item("lentil_stew", "rhys")
	check(GameState.party["rhys"]["hp"] == 300 and GameState.item_count("lentil_stew") == 1, "lentil stew restores 250 HP (%s)" % msg)
	GameState.add_item("musht")
	check(GameState.craft("broiled_fish") and GameState.item_count("broiled_fish") == 1 and GameState.item_count("musht") == 0, "Cooking uses the fish the party catches")
	GameState.add_item("barley")
	GameState.add_item("honey")
	check(GameState.craft("honey_cakes") and GameState.item_count("honey_cake") == 3, "honey cakes from barley and honey")
	GameState.party["pell"]["hp"] = 10
	msg = GameState.use_item("honey_cake", "pell")
	check(GameState.party["pell"]["hp"] == GameState.stats("pell")["max_hp"] and msg.contains("favourite"), "honey cakes fully heal Pell, whose favourite they are (%s)" % msg)
	GameState.party["rhys"]["hp"] = 10
	GameState.use_item("honey_cake", "rhys")
	check(GameState.party["rhys"]["hp"] == 130, "and restore 120 HP to anyone else")
	GameState.add_item("figs", 2)
	check(GameState.craft_block("fig_cakes") == "Needs Cooking 2.", "fig cakes wait for Cooking 2")
	GameState.add_item("hyssop", 2)
	check(GameState.craft("hyssop_rinse") and GameState.item_count("hyssop_rinse") == 2, "Compounding: Ilka makes a hyssop rinse")
	GameState.party["ilka"]["vigor"] = 0
	msg = GameState.use_item("hyssop_rinse", "ilka")
	check(int(GameState.party["ilka"]["vigor"]) == 60, "the rinse restores 60 Vigor (%s)" % msg)
	GameState.add_item("wine")
	check(GameState.craft_block("oil_and_wine") == "Needs Compounding 2.", "oil and wine waits for Compounding 2")
	for sid: String in ["herb_lore", "mortar_and_pestle", "healing_arts"]:
		GameState.party["ilka"]["skills"][sid] = 2
	check(GameState.craft("oil_and_wine") and GameState.item_count("oil") == 1, "with Compounding 2 Ilka binds oil and wine")
	GameState.party["pell"]["hp"] = 0
	msg = GameState.use_item("oil_and_wine", "pell")
	check(GameState.party["pell"]["hp"] == int(GameState.stats("pell")["max_hp"] * 0.8), "oil and wine raises a fallen ally (%s)" % msg)
	GameState.add_item("jackal_hide")
	check(GameState.craft("parchment") and GameState.craft("lampblack_ink") and GameState.item_count("parchment") == 2
		and GameState.item_count("ink") == 4 and GameState.item_count("oil") == 0, "Writing: parchment from hide, ink from lamp oil")
	check(GameState.craft("scroll_psalm_91") and GameState.item_count("scroll_psalm91") == 1, "a scroll of Psalm 91")
	GameState.prayer = 50.0
	check(GameState.item_for_party("scroll_psalm91") and GameState.use_item("scroll_psalm91", "rhys") != "" and is_equal_approx(GameState.prayer, 150.0),
		"reading it fills a Petition of Prayer")
	check(GameState.craft("scroll_psalm_23"), "a scroll of Psalm 23")
	for mid: String in GameState.party_order:
		GameState.party[mid]["hp"] = 20
	msg = GameState.use_item("scroll_psalm23", "rhys")
	var all_healed := true
	for mid: String in GameState.party_order:
		all_healed = all_healed and GameState.party[mid]["hp"] == 170
	check(all_healed and GameState.item_count("scroll_psalm23") == 0, "Psalm 23 restores 150 HP to every living ally (%s)" % msg)
	for sid: String in ["scripture", "pen_and_ink", "languages"]:
		GameState.party["ilka"]["skills"][sid] = 2
	GameState.add_item("parchment")
	var r0: int = GameState.resolve
	check(GameState.craft("scroll_joshua") and GameState.use_item("scroll_joshua", "ilka") != "" and GameState.resolve == mini(100, r0 + 10),
		"with Writing 2, Joshua 1:9 raises Resolve")
	GameState.resolve = 100
	GameState.add_item("scroll_lamentations")
	check(GameState.use_item("scroll_lamentations", "ilka") == "" and GameState.item_count("scroll_lamentations") == 1,
		"a scroll that would do nothing is not spent")
	GameState.add_item("reed_bundle", 2)
	check(GameState.craft("shepherds_whistle") and GameState.equip("ilka", "charm", "shepherds_whistle")
		and is_equal_approx(GameState.party_effect("encounter_rate"), 0.85), "Husbandry: the shepherd's whistle, worn as a charm, keeps encounters off")
	var w0: float = GameState.fishing_window(false)
	check(GameState.craft("bread_bait") and GameState.item_count("bait") == 6, "Fishing: bait from a loaf")
	GameState.add_item("reed_bundle", 2)
	check(GameState.craft("reed_rod") and GameState.fishing_window(false) > w0 + 0.1, "a reed rod in the pack widens the bite window")
	var battle = BattleScene.instantiate()
	var heals: Array[String] = battle._heal_items()
	check(heals.size() >= 2 and heals[0] == "locusts_honey" and heals.has("bread") and heals.has("fig_cake") and not heals.has("fish_basket")
		and not heals.has("scroll_psalm23"), "in battle AI allies may eat the party's cooking, smallest first (%s)" % [heals])
	battle.free()

	# The rules of a cast.
	check(is_equal_approx(Fishing.window(0, 0, false, false), Fishing.BASE_WINDOW) and Fishing.window(2, 0, false, false) > Fishing.window(1, 0, false, false)
		and Fishing.window(0, 3, false, false) > Fishing.window(0, 0, false, false) and Fishing.window(0, 0, false, true) > Fishing.window(0, 0, false, false)
		and is_equal_approx(Fishing.window(10, 10, true, true), Fishing.MAX_WINDOW), "the bite window widens with Fishing, Stillness, a rod and bait, to a cap")
	check(Fishing.judge(0.5, 1.0, 0.4) == "early" and Fishing.judge(1.2, 1.0, 0.4) == "catch" and Fishing.judge(1.5, 1.0, 0.4) == "late",
		"a press before the bite is too soon, inside the window a catch, after it too late")
	var lake0: Array = Fishing.pool("lake", 0).map(func(e: Array) -> String: return String(e[0]))
	var stream0: Array = Fishing.pool("stream", 0).map(func(e: Array) -> String: return String(e[0]))
	var lake1: Array = Fishing.pool("lake", 1).map(func(e: Array) -> String: return String(e[0]))
	check(lake0 == ["musht", "sardine", "catfish"] and stream0 == ["musht", "catfish"] and lake1.has("barbel"),
		"the pool is the water's fish that the party's level reaches (%s, %s)" % [lake0, stream0])
	var shy0: float = float(Fishing.pool("lake", 1, 0)[-1][1])
	var shy5: float = float(Fishing.pool("lake", 1, 5)[-1][1])
	check(shy5 > shy0, "Stillness makes the shy fish bite more often")
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var picked := {}
	for i in 300:
		picked[Fishing.pick("lake", 0, 0, rng)] = true
	check(picked.has("musht") and picked.has("sardine") and picked.has("catfish") and not picked.has("barbel") and Fishing.pick("sea", 5, 0, rng) == "",
		"a bite draws only from that pool (%s)" % [picked.keys()])

	# The minigame: a press inside the bite window lands a fish.
	GameState.new_game()
	var game = FishingGame.new()
	game.water = "lake"
	game.spot_name = "The jetty"
	game.rng_seed = 11
	add_child(game)
	game.set_process(false)
	check(game.phase == "wait" and GameState.menu_open and not GameState.can_interact() and game.bite_at >= Fishing.WAIT_MIN
		and game.bite_at <= Fishing.WAIT_MAX and is_equal_approx(game.window, Fishing.BASE_WINDOW) and not game.bait,
		"a cast waits for a bite while the party holds still (bite at %.2f s, window %.2f s)" % [game.bite_at, game.window])
	game.advance(game.bite_at + game.window * 0.5)
	var cue: Label = game.find_child("Cue", true, false)
	check(game.phase == "bite" and cue != null and cue.visible, "the float goes under with a cue when the fish bites")
	game.hook()
	var landed: String = game.fish
	check(game.result == "catch" and lake0.has(landed) and GameState.item_count(Fishing.material_of(landed)) == 1
		and GameState.fish_caught == 1 and int(GameState.fish_log.get(landed, 0)) == 1,
		"a press inside the window lands a fish: its material goes in the pack and the count goes up (%s)" % landed)
	var closed := [false]
	game.finished.connect(func(_r: String, _f: String) -> void: closed[0] = true)
	game.advance(FishingGame.RESULT_HOLD + 0.1)
	check(closed[0] and not GameState.menu_open, "the result stays up a moment, then the panel closes and gives the party back")
	await get_tree().process_frame
	var early = FishingGame.new()
	early.rng_seed = 12
	add_child(early)
	early.set_process(false)
	early.advance(early.bite_at * 0.5)
	early.hook()
	check(early.result == "early" and early.fish == "" and GameState.fish_caught == 1, "a press before the bite frightens the fish off")
	early.close()
	var late = FishingGame.new()
	late.rng_seed = 13
	add_child(late)
	late.set_process(false)
	late.advance(late.bite_at + 0.01)
	var bit: bool = late.phase == "bite"
	late.advance(late.window + 0.05)
	check(bit and late.result == "late" and GameState.fish_caught == 1, "no press inside the window and the fish slips the hook")
	late.hook()
	check(not GameState.menu_open, "a press closes the result at once")
	GameState.add_item("bait", 1)
	GameState.add_item("cast_net", 1)
	var baited = FishingGame.new()
	baited.rng_seed = 14
	add_child(baited)
	baited.set_process(false)
	check(baited.bait and GameState.item_count("bait") == 0 and is_equal_approx(baited.window, Fishing.window(0, 0, false, true)),
		"bait goes on the hook (one is spent) and widens the window")
	baited.advance(baited.bite_at + 0.02)
	baited.hook()
	check(baited.result == "catch" and baited.count == 2 and GameState.fish_caught == 3, "the cast net brings up a second fish")
	baited.close()
	await get_tree().process_frame
	var log_total := 0
	for k: String in GameState.fish_log:
		log_total += int(GameState.fish_log[k])
	check(GameState.save_game(), "a save with fish landed writes")
	GameState.new_game()
	check(GameState.fish_caught == 0 and GameState.fish_log.is_empty(), "a new game has landed no fish")
	var back := 0
	var ints := true
	check(GameState.load_game(), "and the save loads")
	for k: String in GameState.fish_log:
		back += int(GameState.fish_log[k])
		ints = ints and GameState.fish_log[k] is int
	check(GameState.fish_caught == 3 and back == log_total and ints, "the fish landed come back from a save, toward 153")

	# On the world map: the stream's pool in the green valley, none once the river is dry.
	GameState.new_game()
	GameState.act = 3
	var pool_at := Vector3(WorldTerrain.river_x(20.0) - 3.6, 0, 20.0)
	GameState.world_pos = pool_at + Vector3(0, 0, 1.0)
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var valley = world.streamer.regions.get("dry_river")
	var pool_node: Node3D = world.find_child("Fishing_stream_pool", true, false)
	check(pool_node != null and pool_node.is_in_group("fishing_spot") and String(pool_node.get_meta("water", "")) == "stream"
		and Vector2(pool_node.global_position.x - pool_at.x, pool_node.global_position.z - pool_at.z).length() < 0.01,
		"the valley raises a fishing spot on the stream's bank")
	check(valley != null and not valley.clear(pool_at) and valley.clear_of_fishing(pool_at + Vector3(-12, 0, 0)),
		"the valley's scatter keeps clear of the fishing spot")
	world.leader.position = world._y(pool_at)
	await wait(0.3)
	check(world._fishing_near() == pool_node and String(world._prompt.text).ends_with("Cast a line") and world._place_label.text == "A pool in the stream",
		"beside the pool the prompt says to cast a line (%s)" % world._prompt.text)
	var marks: Array = world._minimap_markers()
	check(marks.any(func(m: Array) -> bool: return (m[0] as Vector3).distance_to(pool_node.global_position) < 0.01), "the minimap marks the fishing spot")
	var cast = world.start_fishing(pool_node)
	await get_tree().process_frame
	check(cast != null and cast.water == "stream" and world._busy and String(world._prompt.text) == "", "casting there starts the minigame and the prompt goes")
	cast.set_process(false)
	cast.advance(cast.bite_at + 0.02)
	cast.hook()
	check(cast.result == "catch" and stream0.has(cast.fish), "the stream gives its own fish (%s)" % cast.fish)
	cast.close()
	await get_tree().process_frame
	check(not world._busy and GameState.can_interact(), "the party is free once the panel closes")
	# The Lake: the jetty and the east shore.
	world.jump_to(Lake.FISH_JETTY + Vector3(0, 0, 0.5))
	await wait(0.3)
	var lake = world.streamer.regions.get("lake")
	var jetty: Node3D = world.find_child("Fishing_lake_jetty", true, false)
	var shore: Node3D = world.find_child("Fishing_lake_shore", true, false)
	var shore_ok: bool = shore != null and lake != null and world.terrain.walkable(shore.global_position.x, shore.global_position.z) \
		and world.height(shore.global_position.x, shore.global_position.z) >= float(lake.water_level())
	check(jetty != null and String(jetty.get_meta("water", "")) == "lake" and world.terrain.walkable(Lake.FISH_JETTY.x, Lake.FISH_JETTY.z) and shore_ok,
		"the Lake has spots on the jetty and on the east shore, on dry, walkable ground")
	check(world._fishing_near() == jetty and String(world._prompt.text).ends_with("Cast a line"), "on the jetty the party can cast")
	world.queue_free()
	await get_tree().process_frame
	GameState.act = 1
	GameState.world_pos = pool_at + Vector3(0, 0, 1.0)
	world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	valley = world.streamer.regions.get("dry_river")
	check(world.find_child("Fishing_stream_pool", true, false) == null and valley != null and valley.fishing_spots().is_empty(),
		"in Act I the river is dry and there is no fishing on it")
	world.queue_free()
	await get_tree().process_frame
	GameState.act = 3
	GameState.new_game()


## [content links] for the Act I crafts: each fish names a known material
## and water, each favourite food a party member, each recipe known
## ingredients and a known product, and each stall goods it can sell.
func _check_craft_links() -> void:
	const Fishing := preload("res://scripts/data/fishing.gd")
	const Content := preload("res://scripts/data/content.gd")
	var bad: Array[String] = []
	for fid: String in Fishing.FISH:
		var f: Dictionary = Fishing.FISH[fid]
		if not Gear.MATERIALS.has(String(f["material"])):
			bad.append("fish %s: material %s" % [fid, f["material"]])
		var waters: Array = f["waters"]
		if waters.is_empty() or waters.any(func(w: String) -> bool: return not ["lake", "stream"].has(w)):
			bad.append("fish %s: waters" % fid)
		if int(f["weight"]) <= 0 or int(f["level"]) < 0 or int(f["level"]) > GameState.SKILL_MAX:
			bad.append("fish %s: weight or level" % fid)
	for iid: String in GameState.ITEMS:
		var fav := String(GameState.ITEMS[iid].get("favorite", ""))
		if fav != "" and not GameState.MEMBERS.has(fav):
			bad.append("item %s: favourite of %s" % [iid, fav])
	var known := {}
	for table: Dictionary in [Gear.GEAR, Gear.AMMO, Gear.MATERIALS, GameState.ITEMS]:
		for k: String in table:
			known[k] = true
	for rid: String in Gear.RECIPES:
		var r: Dictionary = Gear.RECIPES[rid]
		for k: String in r["needs"]:
			if not known.has(k) or int(r["needs"][k]) <= 0:
				bad.append("recipe %s: needs %s" % [rid, k])
		if not known.has(String(r["makes"][0])) or int(r["makes"][1]) <= 0:
			bad.append("recipe %s: makes %s" % [rid, r["makes"]])
	for shop: Resource in Content.load_dir("res://data/shops"):
		for sid: String in shop.get("stock"):
			if GameState.shop_entry(sid).is_empty():
				bad.append("shop %s: %s is not for sale" % [shop.get("id"), sid])
	check(bad.is_empty(), "every fish names a known material and water, every favourite food a party member, every recipe known goods, every stall goods it sells (bad: %s)" % [bad])


func _test_quests_and_recruits() -> void:
	print("[quests and recruits]")
	GameState.new_game()
	check(GameState.quest_active("expedition", 0), "a new game starts the main quest")
	# The Lost Ewe: Bram asks, the ewe is by the stream, Bram rewards.
	var town = TownScene.instantiate()
	add_child(town)
	await wait(0.3)
	await town.talk("bram")
	check(GameState.quest_active("lost_ewe", 0), "Bram asks the party to find his ewe")
	await town.talk("pell")
	check(GameState.quest_active("pells_junk_run", 0), "Pell asks for iron scrap")
	GameState.add_item("iron_scrap", 3)
	await town.talk("pell")
	check(GameState.party.has("pell") and GameState.party_order.size() == 3, "Pell joins through her side quest")
	check(GameState.quest_done("pells_junk_run"), "Pell's Junk Run is complete")
	check(GameState.party["pell"]["level"] == GameState.party["rhys"]["level"], "a recruit joins at the party's level")
	check(GameState.party["pell"]["equip"].get("weapon", "") == "scrap_satchel", "Pell brings her own satchel")
	await town._inn_talk()
	check(GameState.quest_stage("expedition") == 1, "resting at the inn moves the main quest on")
	town.queue_free()
	await get_tree().process_frame
	GameState.world_pos = Vector3.ZERO
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	check(world.spots.has("ewe"), "the lost ewe waits by the stream")
	check(not world.spots.has("tamsin"), "Tamsin's camp is not there before the Porter falls")
	await world.use_spot("ewe")
	check(GameState.quest_active("lost_ewe", 1), "the ewe is carried home")
	world.queue_free()
	await get_tree().process_frame
	town = TownScene.instantiate()
	add_child(town)
	await wait(0.3)
	var money := GameState.denarii
	await town.talk("bram")
	check(GameState.quest_done("lost_ewe") and GameState.denarii == money + 60, "Bram rewards the party")
	check(GameState.item_count("olive_token") == 1, "...with an Olive-Leaf Token")
	town.queue_free()
	await get_tree().process_frame
	# Tamsin's Trail opens later, after the Porter.
	GameState.current_encounter = "boss_gall"
	GameState.boss_defeated = true
	GameState.quest_start("tamsins_trail")
	world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	check(world.spots.has("tamsin"), "after the Porter, a huntress camps in the north woods")
	await world.use_spot("tamsin")
	check(GameState.quest_active("tamsins_trail", 1), "Tamsin sends the party after the pack leader")
	world.queue_free()
	await get_tree().process_frame
	world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var pack: Array = world.enemies.filter(func(e) -> bool: return e.encounter == "quest_pack_leader")
	check(pack.size() == 1, "the pack leader prowls the eastern scrub")
	GameState.quest_set("tamsins_trail", 2)
	await world.use_spot("tamsin")
	check(GameState.party.has("tamsin") and GameState.party_order.size() == 4, "Tamsin joins through her side quest")
	world.queue_free()
	await get_tree().process_frame
	var menu := CampMenu.new()
	add_child(menu)
	menu.open()
	for page: String in ["Equip", "Craft", "Quests"]:
		menu._show_page(page, true)
		await get_tree().process_frame
		check(menu._content.get_child_count() > 1, "camp menu shows the %s page" % page)
	menu.close()
	menu.queue_free()
	await get_tree().process_frame


func _test_random_encounters() -> void:
	print("[random encounters]")
	GameState.new_game()
	GameState.encounters_enabled = true
	check(not GameState.walk_steps("valley", "open", 30.0), "no fight inside the grace steps")
	check(not GameState.walk_steps("valley", "safe", 500.0), "no fight in a safe zone")
	var fought := false
	for i in 400:
		if GameState.walk_steps("valley", "open", 1.0):
			fought = true
			break
	check(fought, "walking the valley starts a random encounter")
	check(GameState.current_formation.size() >= 2, "a formation of %d enemies" % GameState.current_formation.size())
	# Roads are half the rate of open country: count fights over the same distance.
	var counts := {}
	for t: String in ["road", "forest"]:
		GameState.grace_steps = 0.0
		var n := 0
		for i in 4000:
			if GameState.walk_steps("valley", t, 1.0):
				n += 1
		counts[t] = n
	check(counts["forest"] > counts["road"] * 1.6, "forests draw more fights than roads (%d vs %d)" % [counts["forest"], counts["road"]])
	GameState.encounters_enabled = false
	# A random battle spawns its formation and grants loot on victory.
	GameState.current_formation = ["jackal", "warder", "locust"]
	GameState.encounter_opening = "first_strike"
	var battle = BattleScene.instantiate()
	battle.encounter = "random"
	battle.auto_return = false
	battle.all_ai = true
	add_child(battle)
	await wait(0.2)
	check(battle.enemies.size() == 3, "the random formation fights (%d)" % battle.enemies.size())
	check(battle.enemies[0].hitstun > 1.0, "first strike leaves the enemies reeling")
	var money0 := GameState.denarii
	await wait_until(func() -> bool: return battle.is_running(), 3.0)
	check(battle.can_flee(), "a random encounter can be fled")
	for e in battle.enemies.duplicate():
		e.invuln = 0.0
		e.take_hit(battle.party[0], 200.0, 0.0, 0.0, 0.0)
	await wait_until(func() -> bool: return battle.phase == "victory", 3.0)
	check(battle.phase == "victory", "beating the formation wins")
	await wait(0.2)
	check(GameState.denarii > money0, "enemies drop money (%d)" % (GameState.denarii - money0))
	battle.queue_free()
	await get_tree().process_frame
	# Fleeing costs 5% of the purse.
	GameState.denarii = 200
	battle = BattleScene.instantiate()
	battle.encounter = "random"
	battle.auto_return = false
	add_child(battle)
	await wait_until(func() -> bool: return battle.is_running(), 3.0)
	battle.flee()
	check(battle.phase == "fled", "the party flees")
	battle.queue_free()
	await get_tree().process_frame
	GameState.denarii = 200
	check(GameState.pay_flee_cost() == 10 and GameState.denarii == 190, "fleeing drops 5%% of the money (%d)" % GameState.denarii)


func _test_enemy_classes() -> void:
	print("[enemy classes]")
	GameState.new_game()
	GameState.current_formation = ["warder@leader", "inquisitor", "jackal@veteran", "locust"]
	var battle = BattleScene.instantiate()
	battle.encounter = "random"
	battle.auto_return = false
	battle.all_ai = true
	add_child(battle)
	await wait(0.2)
	var leader = battle.enemies[0]
	check(leader.tier == "leader" and leader.display_name.ends_with("Leader"), "a Leader tier enemy (%s)" % leader.display_name)
	check(leader.max_hp == 520 and leader.ward_pips_max == 4, "Leaders have double HP and an extra Ward pip")
	check(battle.incoming_multiplier(battle.party[0]) > 1.1, "a standing Leader makes its allies hit harder")
	leader.apply_break()
	check(battle.incoming_multiplier(battle.party[0]) == 1.0, "Breaking the Leader ends its aura")
	var vet = battle.enemies[2]
	check(vet.display_name.begins_with("Veteran") and vet.max_hp == 165, "Veterans have +50% HP")
	var families := {}
	for k: String in ["drone", "spirit", "jackal", "warder", "locust", "inquisitor"]:
		families[EnemyFighter.KINDS[k]["family"]] = true
		check(PixelArt.sheet(EnemyFighter.KINDS[k].get("sheet", k)).has("albedo"), "%s has a sprite" % k)
	check(families.size() == 4, "four enemy families in the slice (%d)" % families.size())
	# The Marked can yield, and sparing them is mercy.
	var inq = battle.enemies[1]
	var res0 := GameState.resolve
	battle.phase = "fight"
	inq._yield()
	check(inq.spared and not battle.enemies.has(inq), "a beaten inquisitor yields and is spared")
	check(GameState.resolve == res0 + 1, "mercy raises Resolve")
	check(inq.roll_loot()["money"] >= 0, "loot rolls")
	battle.queue_free()
	await get_tree().process_frame


func _test_uniques() -> void:
	print("[uniques]")
	GameState.new_game()
	GameState.steps_total = 10000.0
	GameState.world_pos = Vector3.ZERO
	var world = WorldScene.instantiate()
	add_child(world)
	await wait(0.3)
	var tally: Array = world.enemies.filter(func(e) -> bool: return e.encounter == "u_tally")
	check(tally.size() == 1, "after 10,000 steps, Tally appears on the map")
	check(GameState.quests.has("u_tally"), "the Unique enters the optional quest log")
	check(not world.enemies.any(func(e) -> bool: return e.encounter == "u_waited"), "The One Who Waited stays hidden until the player idles")
	world.queue_free()
	await get_tree().process_frame
	GameState.current_encounter = "u_tally"
	GameState.current_formation = ["u_tally"]
	var battle = BattleScene.instantiate()
	battle.encounter = "u_tally"
	battle.auto_return = false
	battle.all_ai = true
	add_child(battle)
	await wait_until(func() -> bool: return battle.is_running(), 3.0)
	var u = battle.enemies[0]
	check(u.tier == "unique" and u.display_name == "Tally", "Tally fights as a Unique")
	check(not battle.can_flee(), "Uniques can't be fled")
	u.invuln = 0.0
	u.take_hit(battle.party[0], 500.0, 0.0, 0.0, 0.0)
	await wait_until(func() -> bool: return battle.phase == "victory", 3.0)
	await wait(0.2)
	check(GameState.item_count("pedometer_charm") == 1, "Tally drops the Pedometer Charm")
	GameState.record_battle_result("victory")
	check(GameState.uniques.get("u_tally", "") == "defeated", "the Unique is marked defeated")
	GameState.equip("rhys", "charm", "pedometer_charm")
	check(GameState.party_effect("encounter_rate") == 0.5, "the Pedometer Charm halves the encounter rate")
	battle.queue_free()
	await get_tree().process_frame
	# Again: the third retry of one boss brings it.
	GameState.new_game()
	GameState.flags["retries_boss_gall"] = 3
	battle = BattleScene.instantiate()
	battle.encounter = "boss_gall"
	battle.auto_return = false
	battle.all_ai = true
	add_child(battle)
	await wait(0.2)
	check(battle.enemies.any(func(e) -> bool: return e.get("kind") == "u_again"), "after three retries, Again joins the boss fight")
	battle.queue_free()
	await get_tree().process_frame


func _test_recruits_in_battle() -> void:
	print("[recruits in battle]")
	GameState.new_game()
	GameState.recruit("tamsin")
	GameState.recruit("pell")
	GameState.add_item("fire_arrow", 5)
	GameState.party["tamsin"]["ammo"] = "fire_arrow"
	var battle = BattleScene.instantiate()
	battle.encounter = "spirits_a"
	battle.auto_return = false
	battle.all_ai = true
	add_child(battle)
	await wait_until(func() -> bool: return battle.is_running(), 3.0)
	check(battle.party.size() == 4, "four members fight")
	var cards := get_tree().get_nodes_in_group("ally_card").filter(func(n: Node) -> bool: return battle.is_ancestor_of(n))
	check(cards.size() == 4, "the battle HUD has a face card for each member (%d)" % cards.size())
	var tamsin = battle.party_member("tamsin")
	var pell = battle.party_member("pell")
	check(tamsin.is_ranged() and pell.is_ranged(), "Tamsin and Pell fight from range")
	battle.phase = "test"
	tamsin.target = battle.enemies[0]
	tamsin.set_state("idle")
	tamsin.start_attack()
	check(tamsin.state == "shoot", "Tamsin draws her bow")
	for i in 12:
		tamsin._run_shoot()
		tamsin.ticks += 1
	check(GameState.item_count("fire_arrow") == 4, "a fire arrow is spent")
	var arrows: Array = battle.get_children().filter(func(c) -> bool: return c.get("style") == "arrow")
	check(arrows.size() >= 1 and arrows[0].effect == "burn", "the arrow flies, burning")
	var e = battle.enemies[0]
	e.ignite(tamsin, 3.0)
	var hp0: int = e.hp
	battle.phase = "fight"
	await wait(1.2)
	check(e.hp < hp0, "burning hurts over time")
	pell.target = battle.enemies[0]
	battle.phase = "test"
	pell.set_state("idle")
	pell.start_attack()
	for i in 12:
		pell._run_shoot()
		pell.ticks += 1
	var bombs: Array = battle.get_children().filter(func(c) -> bool: return c.get("style") == "bomb")
	check(bombs.size() >= 1 and bombs[0].effect == "blast", "Pell lobs a bomb")
	battle.queue_free()
	await get_tree().process_frame


func _new_battle(enc: String):
	GameState.new_game()
	var battle = BattleScene.instantiate()
	battle.encounter = enc
	battle.auto_return = false
	battle.all_ai = true
	add_child(battle)
	await wait(0.2)
	for f in battle.party:
		f.max_hp = 100000
		f.hp = 100000
	await wait_until(func() -> bool: return battle.is_running(), 3.0)
	return battle


func _test_core_combat() -> void:
	print("[core combat]")
	var battle = await _new_battle("drones_a")
	check(battle.is_running(), "battle leaves the intro")
	var rhys = battle.party_member("rhys")
	var ilka = battle.party_member("ilka")
	var drone = battle.opponents_of(0)[0]
	# Freeze the AI so the checks below are deterministic.
	battle.phase = "test"
	for f in battle.party:
		f.set_state("idle")

	# Prayer fills by enduring, not by attacking.
	var p0: float = battle.prayer
	drone.take_hit(rhys, 1.0)
	check(is_equal_approx(battle.prayer, p0), "dealing damage gives no Prayer")
	rhys.max_hp = 400
	rhys.hp = 400
	rhys.invuln = 0.0
	rhys.take_hit(drone, 1.0, 0.0, 0.0, 0.0)
	check(battle.prayer > p0, "taking damage fills Prayer (%.1f -> %.1f)" % [p0, battle.prayer])

	# Stand Firm: a counterable hit on backstep ticks 1-10.
	battle.phase = "fight"
	rhys.hitstun = 0.0
	rhys.invuln = 0.0
	rhys.vigor = 10.0
	rhys.start_backstep()
	battle.phase = "test"
	rhys.ticks = 4
	var pips_before: int = drone.ward_pips()
	var hp_before: int = rhys.hp
	var pr_before: float = battle.prayer
	var dealt: int = rhys.take_hit(drone, 1.0, 1.0, 0.2, 25.0, true)
	check(dealt == 0 and rhys.hp == hp_before, "Stand Firm takes no damage")
	check(rhys.invuln > 0.0, "Stand Firm grants invulnerability")
	check(drone.ward_pips() < pips_before or drone.is_broken(), "Stand Firm strikes off a Ward pip")
	check(rhys.vigor > 10.0, "Stand Firm restores Vigor / battery")
	check(battle.prayer >= pr_before + 8.0, "Stand Firm adds 8 Prayer")

	# Failed Stand: ticks 11-22.
	rhys.invuln = 0.0
	rhys.hitstun = 0.0
	rhys.set_state("idle")
	rhys.start_backstep()
	rhys.ticks = 15
	dealt = rhys.take_hit(drone, 1.0, 1.0, 0.2, 25.0, true)
	check(dealt > 0 and rhys.hitstun >= 0.7, "late backstep is a failed Stand (stagger)")
	# Unblockable hits ignore the backstep.
	rhys.invuln = 0.0
	rhys.set_state("idle")
	rhys.start_backstep()
	rhys.ticks = 4
	check(rhys.take_hit(drone, 1.0, 1.0, 0.2, 25.0, false) > 0, "purple (uncounterable) hits still land")

	# Ward and Break.
	var d2 = battle.opponents_of(0)[-1]
	d2.invuln = 0.0
	d2.damage_ward(d2.ward)
	check(d2.is_broken(), "emptying Ward Breaks an enemy")
	var crit_hit: int = d2.take_hit(rhys, 1.0, 0.0, 0.0, 0.0)
	check(crit_hit > 0, "Broken enemy still takes hits")
	var r: Dictionary = d2.compute_damage(rhys, 1.0)
	check(r["crit"], "hits on a Broken target are critical")

	# Arts spend the battery / Vigor.
	rhys.hitstun = 0.0
	rhys.invuln = 0.0
	rhys.set_state("idle")
	rhys.vigor = 80.0
	rhys.start_art(1)
	check(rhys.state == "art" and rhys.vigor < 80.0, "Arts spend Rhys's battery (%s)" % rhys.resource_name())

	# Gifts: channel, interrupt with 50% refund, Steadfast, Prayer ring pause.
	battle.prayer = 300.0
	ilka.hitstun = 0.0
	ilka.set_state("idle")
	rhys.hp = 100
	check(ilka.cast_gift("healing"), "Ilka starts praying Healing")
	check(is_equal_approx(battle.prayer, 200.0), "Healing costs one Petition")
	ilka.take_hit(drone, 0.1, 0.0, 0.0, 0.0)
	check(ilka.state != "pray" and is_equal_approx(battle.prayer, 250.0) or battle.prayer > 250.0, "a hit interrupts and refunds half")
	check(ilka.cooldown("healing") > 0.0, "interrupted gift goes on a short cooldown")
	battle.phase = "fight"
	check(rhys.cast_gift("wisdom"), "Rhys prays Wisdom")
	await wait_until(func() -> bool: return battle.wisdom_time > 0.0, 2.0)
	check(battle.wisdom_time > 0.0 and rhys.stand_window() == 16, "Wisdom widens the Stand Firm window to 16 ticks")
	battle.ring.open()
	check(battle.get_tree().paused, "Prayer ring with a 2-Petition gift pauses the battle")
	battle.ring.close()
	check(not battle.get_tree().paused, "closing the ring resumes")
	battle.queue_free()
	await get_tree().process_frame


func _test_party_ai() -> void:
	print("[party AI]")
	var battle = await _new_battle("spirits_a")
	var ilka = battle.party_member("ilka")
	battle.set_controlled(battle.party_member("rhys"))
	for e in battle.opponents_of(0):
		e._cd = 99.0
	# A telegraphed circle on Ilka: she must step out of it.
	ilka.set_state("idle")
	ilka.tactic = "attack_nearest"
	battle.telegraph_circle(ilka.position, 2.0, 1.5)
	var at: Vector3 = ilka.position
	await wait(0.6)
	check(ilka.position.distance_to(at) > 1.0, "AI ally steps out of a telegraphed area (%.2f m)" % ilka.position.distance_to(at))
	# Passive Vigor regeneration.
	ilka.vigor = 0.0
	await wait(1.0)
	check(ilka.vigor > 3.0, "Vigor regenerates in battle (%.1f after 1 s)" % ilka.vigor)
	# Same Target follows the leader's target.
	ilka.tactic = "same_target"
	var want = battle.opponents_of(0)[-1]
	battle.controlled.target = want
	ilka._ai_pick_target()
	check(ilka.target == want, "Same Target tactic follows the leader's target")
	# Enemy targeting prefers a kneeling caster.
	# Equal footing first: same distance, no threat, full HP.
	var e = battle.opponents_of(0)[0]
	battle.threat.clear()
	for f in battle.party:
		f.hp = f.max_hp
	var r = battle.party_member("rhys")
	r.position = e.position + Vector3(-3, 0, 0)
	ilka.position = e.position + Vector3(0, 0, 3)
	for o in battle.opponents_of(0):
		o.target = null
	ilka.state = "pray"
	check(battle.pick_target(e, 1.0) == ilka, "enemies go for a member kneeling in prayer")
	ilka.state = "idle"
	battle.queue_free()
	await get_tree().process_frame


func _test_boss_battle() -> void:
	print("[boss battle]")
	var result := {"value": ""}
	var battle = await _new_battle("boss_gall")
	battle.battle_finished.connect(func(r: String) -> void: result["value"] = r)
	var boss = battle.boss
	var rhys = battle.party_member("rhys")
	var ilka = battle.party_member("ilka")
	check(boss != null and boss.disguised, "the Porter starts in Radiance")
	var hp0: int = boss.hp
	var ward0: float = boss.ward
	boss.take_hit(rhys, 2.0, 0.0, 0.0, 100.0)
	var veiled_dmg: int = hp0 - boss.hp
	check(veiled_dmg > 0 and veiled_dmg <= 10, "Radiance absorbs damage (%d)" % veiled_dmg)
	check(is_equal_approx(boss.ward, ward0), "Radiance takes no Ward damage")

	battle.prayer = 300.0
	ilka.hitstun = 0.0
	ilka.set_state("idle")
	check(ilka.cast_gift("discernment"), "Ilka prays Discernment")
	await wait_until(func() -> bool: return not boss.disguised, 3.0)
	check(not boss.disguised and boss.exposed_time > 15.0, "Discernment exposes the Porter for 20 s")
	var hp1: int = boss.hp
	boss.invuln = 0.0
	boss.take_hit(rhys, 2.0, 0.0, 0.0, 0.0)
	var exposed_dmg: int = hp1 - boss.hp
	check(exposed_dmg > veiled_dmg * 4, "exposed Porter takes full damage (%d)" % exposed_dmg)
	boss.damage_ward(boss.ward)
	check(boss.is_broken() and boss.broken_time <= 2.5, "the king Breaks for 2.5 s")
	await wait_until(func() -> bool: return not boss.is_broken(), 4.0)
	check(boss.break_immune > 0.0 and boss.ward_pips() == 10, "after a Break he refills Ward and is immune for 6 s")

	while boss.phase == 1 and boss.hp > 0:
		boss.invuln = 0.0
		boss.take_hit(rhys, 8.0, 0.0, 0.0, 0.0)
	check(boss.phase == 2, "phase two at two-thirds HP")
	check(boss.disguised, "Radiance returns at the phase change")
	check(battle.opponents_of(0).size() >= 3, "rig drones join (%d enemies)" % battle.opponents_of(0).size())

	# Shut the Gates: hold them open by landing hits during the channel.
	boss.break_immune = 0.0
	boss.shut_timer = 0.0
	boss._cd = 0.0
	boss.hitstun = 0.0
	boss.set_state("idle")
	var channeled: bool = await wait_until(func() -> bool: return boss.state == "channel", 6.0)
	check(channeled, "the Porter channels Shut the Gates")
	check(battle.gate_pressure >= 0.0, "gate pressure meter shows")
	for i in 14:
		if boss.state != "channel":
			break
		boss.take_hit(rhys, 0.1, 0.0, 0.0, 0.0)
		await get_tree().physics_frame
	# The Porter counts the hits on his next think, which a hitstun can delay.
	await wait_until(func() -> bool: return boss.is_broken(), 1.0)
	check(boss.is_broken(), "holding the gates open Breaks him")

	while boss.phase == 2 and boss.hp > 0:
		boss.invuln = 0.0
		boss.take_hit(rhys, 8.0, 0.0, 0.0, 0.0)
	check(boss.phase == 3, "phase three at one-third HP")

	for e in battle.opponents_of(0):
		e.invuln = 0.0
		if "disguised" in e:
			e.damage_taken_mult = 1.0
		e.take_hit(rhys, 999.0)
	var done: bool = await wait_until(func() -> bool: return result["value"] != "", 6.0)
	check(done and result["value"] == "victory", "boss battle ends in victory")
	check(GameState.party["rhys"]["exp"] > 0 or GameState.party["rhys"]["level"] > 12, "victory awards EXP")
	battle.queue_free()
	await get_tree().process_frame


func _test_auto_battle() -> void:
	print("[auto battle]")
	GameState.new_game()
	Engine.time_scale = 3.0
	var battle = BattleScene.instantiate()
	battle.encounter = "spirits_a"
	battle.auto_return = false
	battle.all_ai = true
	var result := {"value": ""}
	battle.battle_finished.connect(func(r: String) -> void: result["value"] = r)
	add_child(battle)
	var done: bool = await wait_until(func() -> bool: return result["value"] != "", 45.0)
	Engine.time_scale = 1.0
	check(done, "AI-only battle against spirits finishes (%s)" % result["value"])
	battle.queue_free()
	await get_tree().process_frame


## The chunky pixel font (style guide, UI style, "Damage numbers", and
## Typography, "Numbers and HUD"): a bitmap FontFile built once, with a glyph
## for every character the HUD's number lines and the battle popups show,
## scaled by whole numbers only. The HUD's numbers, the Ward pips and the
## popups use it; names stay in EB Garamond.
func _test_pixel_font() -> void:
	print("[pixel font]")
	const PF := preload("res://scripts/ui/pixel_font.gd")
	var f: FontFile = PF.font()
	check(f != null and f == PF.font(), "the pixel font builds once and is cached")
	check(f.fixed_size == PF.SIZE and f.antialiasing == TextServer.FONT_ANTIALIASING_NONE
		and f.fixed_size_scale_mode == TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY and not f.allow_system_fallback,
		"the pixel font is a %d px bitmap font, unsmoothed, scaled by whole numbers only" % PF.SIZE)
	var no_advance := ""
	for ch: String in PF.GLYPHS:
		var adv: Vector2 = f.get_glyph_advance(0, PF.SIZE, ch.unicode_at(0))
		if adv.x <= 0.0:
			no_advance += ch
	check(PF.GLYPHS.size() > 70 and no_advance == "",
		"every one of the %d glyphs has an advance (none: %s)" % [PF.GLYPHS.size(), no_advance])
	# Every character the HUD's number lines and the battle popups can show.
	var shown := "0123456789 +-/!.()" + "HP Ward Vigor Battery PRAYER Petitions Wisdom PHASE BROKEN" \
		+ "BREAK STAND FIRM SPARED absorbed Interrupted Faltered down" + "◆◇"
	var missing := ""
	var off_scale := ""
	for i in shown.length():
		var ch: String = shown[i]
		var code: int = shown.unicode_at(i)
		var gl: Vector2 = f.get_glyph_size(0, Vector2i(PF.SIZE, 0), code)
		var ol: Vector2 = f.get_glyph_size(0, Vector2i(PF.SIZE, 1), code)
		if not PF.GLYPHS.has(ch) or gl.x <= 0.0 or ol.x <= 0.0:
			missing += ch
		# At three times the size every advance is exactly three times as
		# wide: the font's own glyph, scaled by a whole number.
		var want: float = (PF.glyph_width(ch) + PF.SPACING) * PF.HUD_SCALE
		if not is_equal_approx(f.get_char_size(code, PF.SIZE * PF.HUD_SCALE).x, want):
			off_scale += ch
	check(missing == "" and PF.covers(shown),
		"the pixel font has a glyph and an outline for every HUD and popup character (missing: %s)" % missing)
	check(off_scale == "", "pixel font glyphs scale by whole numbers (off: %s)" % off_scale)
	# A Label set in the font has a real size, in a palette colour.
	var layer := CanvasLayer.new()
	add_child(layer)
	var l: Label = PF.label("1234")
	layer.add_child(l)
	var ms: Vector2 = l.get_minimum_size()
	check(ms.x >= 4 * 6 * PF.HUD_SCALE and ms.y >= PF.CAP * PF.HUD_SCALE,
		"a Label in the pixel font has a size for \"1234\" (%s)" % ms)
	check(l.get_theme_font("font") == f and l.get_theme_font_size("font_size") == PF.SIZE * PF.HUD_SCALE
		and l.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		and PixelArt.palette().has(l.get_theme_color("font_color")),
		"pixel font labels draw at a whole-number size, nearest-filtered, in a palette colour")
	layer.free()

	# The battle HUD's numbers and the popups use it.
	var battle = await _new_battle("boss_gall")
	# A drone beside the Porter, for the Ward pips over common enemies.
	var drone = battle.spawn_enemy("drone", Vector3(7.5, 0, 2.5))
	drone.max_hp = 100000
	drone.hp = 100000
	await wait(0.3)
	var hud = battle.hud
	var nums: Array = [hud._main_hp_text, hud._main_vg_text, hud._prayer_text, hud._boss_pips]
	for row: Dictionary in hud._ally_rows:
		nums.append(row["num"])
	var in_font := true
	var uncovered := ""
	for nl: Label in nums:
		if nl.get_theme_font("font") != f:
			in_font = false
		if nl.text == "" or not PF.covers(nl.text):
			uncovered += "[%s]" % nl.text
	check(nums.size() > 4 and in_font, "the battle HUD's HP, Vigor, Prayer, Ward and allies' HP use the pixel font")
	check(uncovered == "", "the pixel font draws every character of the HUD's number lines (%s)" % uncovered)
	var name_font: Font = hud._main_name.get_theme_font("font")
	check(name_font != f, "names on the battle HUD stay in EB Garamond")
	var pips_ok: bool = not hud._pip_labels.is_empty()
	for e in hud._pip_labels:
		var pl: Label3D = hud._pip_labels[e]
		if pl.font != f or not PF.covers(pl.text):
			pips_ok = false
	check(pips_ok, "the Ward pips over enemies use the pixel font")
	battle.popup_number(battle.boss, "123!", PF.CRIT)
	battle.popup_number(battle.party_member("rhys"), "+45", PF.HEAL)
	battle.popup_number(battle.boss, "BREAK", Color(1.0, 0.82, 0.48))
	var pops := get_tree().get_nodes_in_group("damage_number")
	var pops_ok := pops.size() >= 3
	for n in pops:
		var p := n as Label3D
		if p == null or p.font != f or p.font_size % PF.SIZE != 0 or not PF.covers(p.text) \
				or p.texture_filter != BaseMaterial3D.TEXTURE_FILTER_NEAREST \
				or not PixelArt.palette().has(Color(p.modulate.r, p.modulate.g, p.modulate.b)):
			pops_ok = false
	check(pops_ok, "damage, heal and Break popups use the pixel font in palette colours (%d)" % pops.size())
	battle.queue_free()
	await get_tree().process_frame


## Balance probe: the AI party fights the Porter at normal strength. Reported,
## not required to win, so it tracks difficulty without making CI flaky.
func _test_boss_balance() -> void:
	print("[boss balance probe]")
	GameState.new_game()
	Engine.time_scale = 4.0
	var battle = BattleScene.instantiate()
	battle.encounter = "boss_gall"
	battle.auto_return = false
	battle.all_ai = true
	var result := {"value": ""}
	battle.battle_finished.connect(func(r: String) -> void: result["value"] = r)
	add_child(battle)
	var t0 := Time.get_ticks_msec()
	await wait_until(func() -> bool: return result["value"] != "", 75.0)
	Engine.time_scale = 1.0
	var boss = battle.boss
	print("  BALANCE: result=%s  game_time=%.0fs  boss_hp=%d/%d phase=%d  party_hp=%.0f%%" % [
		result["value"] if result["value"] != "" else "timeout",
		(Time.get_ticks_msec() - t0) / 1000.0 * 4.0,
		boss.hp if is_instance_valid(boss) else 0, boss.max_hp if is_instance_valid(boss) else 0,
		boss.phase if is_instance_valid(boss) else 0, battle.party_hp_ratio() * 100.0])
	print("  BALANCE: stats=", battle.stats, " exposed=", not boss.disguised if is_instance_valid(boss) else false)
	check(true, "boss balance probe ran")
	battle.queue_free()
	await get_tree().process_frame
