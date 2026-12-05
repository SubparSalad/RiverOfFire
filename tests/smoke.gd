extends Node
## Headless smoke test for the vertical slice. Run with:
##   godot --headless --path . res://tests/smoke.tscn
## Exits 0 when every check passes, 1 otherwise. CI also fails on any
## "SCRIPT ERROR" in the log, so runtime errors are caught even when a check
## still passes.

const FieldScene := preload("res://scenes/field.tscn")
const BattleScene := preload("res://scenes/battle.tscn")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")

const SCRIPTS := [
	"res://scripts/main.gd",
	"res://scripts/autoload/game_state.gd",
	"res://scripts/autoload/input_setup.gd",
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
]

var failures: Array[String] = []
var checks := 0


func _ready() -> void:
	GameState.auto_advance = true
	await get_tree().process_frame
	_test_scripts_load()
	_test_input_map()
	_test_pixel_art()
	await _test_field()
	await _test_boss_battle()
	await _test_auto_battle()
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

func _test_scripts_load() -> void:
	print("[scripts]")
	for path: String in SCRIPTS:
		var s: Script = load(path)
		check(s != null and s.can_instantiate(), "loads " + path)


func _test_input_map() -> void:
	print("[input]")
	for a: String in ["move_left", "move_right", "move_up", "move_down", "attack", "gift_1", "gift_2", "dodge", "switch_member", "interact"]:
		check(InputMap.has_action(a) and InputMap.action_get_events(a).size() >= 2, "action " + a + " bound to keyboard and pad")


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
	for id: String in ["ilka", "gall", "drone", "spirit", "veil"]:
		var s := PixelArt.sheet(id)
		check(s.has("albedo") and s["albedo"] is Texture2D, "sheet " + id)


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
	check(GameState.party["rhys"]["hp"] == GameState.party["rhys"]["max_hp"], "waystone restores HP")
	check(GameState.resolve == resolve_before + 10, "waystone raises Resolve")

	GameState.resolve = 20
	await field._try_door()
	check(not GameState.door_open, "door stays shut at low Resolve")
	GameState.resolve = 60
	await field._try_door()
	check(GameState.door_open, "door opens when the party stands firm")
	field.queue_free()
	await get_tree().process_frame


func _test_boss_battle() -> void:
	print("[boss battle]")
	GameState.new_game()
	var battle = BattleScene.instantiate()
	battle.encounter = "boss_gall"
	battle.auto_return = false
	battle.all_ai = true
	var result := {"value": ""}
	battle.battle_finished.connect(func(r: String) -> void: result["value"] = r)
	add_child(battle)
	await wait(0.2)
	# Make the party sturdy so the test is about mechanics, not luck.
	for f in battle.party:
		f.max_hp = 100000
		f.hp = 100000
	var boss = battle.boss
	var rhys = battle._party_by_id("rhys")
	var ilka = battle._party_by_id("ilka")
	check(boss != null and boss.disguised, "the Porter starts behind the seraph veil")
	await wait_until(func() -> bool: return battle.is_running(), 3.0)
	check(battle.is_running(), "battle leaves the intro")

	var hp0: int = boss.hp
	boss.take_hit(rhys, 2.0)
	var veiled_dmg: int = hp0 - boss.hp
	check(veiled_dmg > 0 and veiled_dmg <= 8, "veil absorbs damage (%d)" % veiled_dmg)

	battle.prayer = 100.0
	ilka.target = boss
	ilka._try_gift(2)
	await wait_until(func() -> bool: return not boss.disguised, 2.0)
	check(not boss.disguised, "Discernment exposes the Porter")
	check(battle.prayer <= 60.0, "Discernment spent Prayer")
	var hp1: int = boss.hp
	boss.take_hit(rhys, 2.0)
	var exposed_dmg: int = hp1 - boss.hp
	check(exposed_dmg > veiled_dmg * 4, "exposed Porter takes full damage (%d)" % exposed_dmg)

	while boss.hp > boss.max_hp / 2:
		boss.invuln = 0.0
		boss.take_hit(rhys, 6.0)
	check(boss.phase == 2, "phase two below half HP")
	check(boss.disguised, "the projector reboots the veil")
	check(battle.opponents_of(0).size() >= 3, "rig drones join (%d enemies)" % battle.opponents_of(0).size())

	# Shut the Gates: hold them open by landing hits during the channel.
	boss.shut_timer = 0.0
	boss._cd = 0.0
	boss.set_state("idle")
	var channeled: bool = await wait_until(func() -> bool: return boss.state == "channel", 6.0)
	check(channeled, "the Porter channels Shut the Gates")
	check(battle.gate_pressure >= 0.0, "gate pressure meter shows")
	for i in 12:
		if boss.state != "channel":
			break
		boss.take_hit(rhys, 0.1, 0.0, 0.0)
		await get_tree().physics_frame
	await wait_until(func() -> bool: return boss.state == "broken", 1.0)
	check(boss.state == "broken", "enough hits hold the gates open and break him")

	battle.prayer = 100.0
	ilka._try_gift(2)
	await wait_until(func() -> bool: return not boss.disguised, 2.0)
	check(not boss.disguised, "Discernment works again in phase two")

	battle.prayer = 100.0
	rhys._try_gift(1)
	await wait(0.5)
	check(battle.party_shield > 0.0, "Shield of Faith raises the party shield")
	for f in battle.party:
		f.hp = 1000
	ilka._try_gift(1)
	await wait(0.5)
	check(rhys.hp > 1000 or ilka.hp > 1000, "Healing restores HP")

	for e in battle.opponents_of(0):
		e.invuln = 0.0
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
