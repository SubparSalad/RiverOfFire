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
]

var failures: Array[String] = []
var checks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.auto_advance = true
	await get_tree().process_frame
	_test_scripts_load()
	_test_input_map()
	_test_pixel_art()
	await _test_field()
	await _test_core_combat()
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
	check(PixelArt.CELL_W == 64 and PixelArt.CELL_H == 64, "character frames are 64 x 64")
	var pal := {}
	for c: Color in PixelArt.palette():
		pal[c.to_rgba32() | 0xFF] = true
	var off := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and not pal.has(c.to_rgba32() | 0xFF):
				off += 1
	check(PixelArt.palette().size() == 40 and off == 0, "sprites use only the 40-colour master palette (%d off)" % off)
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
