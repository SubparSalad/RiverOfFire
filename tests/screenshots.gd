extends Node
## Renders a few frames of the slice to PNG so the look can be reviewed
## without opening the editor. Needs a real renderer (not --headless):
##   godot --path . res://tests/screenshots.tscn -- --out=/tmp/shots --prefix=hd
## CI runs it under Xvfb with Mesa's software Vulkan driver.

const FieldScene := preload("res://scenes/field.tscn")
const BattleScene := preload("res://scenes/battle.tscn")
const TitleScene := preload("res://scenes/main.tscn")
const TownScene := preload("res://scenes/town.tscn")
const WorldScene := preload("res://scenes/world_map.tscn")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const TownScript := preload("res://scripts/town/town.gd")
const Portraits := preload("res://scripts/visual/portraits.gd")

var out_dir := "user://screenshots"
var prefix := "shot"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--prefix="):
			prefix = a.substr(9)
	DirAccess.make_dir_recursive_absolute(out_dir)
	GameState.auto_advance = true
	GameState.encounters_enabled = false

	_sprite_sheets()
	_cast_sprites()
	_cast_portraits()

	var title = TitleScene.instantiate()
	add_child(title)
	await _settle(2.5)
	await _shot("title")
	title.queue_free()
	await get_tree().process_frame

	GameState.new_game()
	GameState.flags["prologue"] = true
	var town = TownScene.instantiate()
	add_child(town)
	await _settle(2.5)
	await _shot("town_square")
	town.leader.position = Vector3(-6.5, 0, -1.0)
	town.leader.seed_trail(Vector3(0, 0, 1))
	town._place_camera(true)
	await _settle(1.2)
	await _shot("town_inn")
	town.leader.position = Vector3(1.5, 0, 3.5)
	town.leader.seed_trail(Vector3(0, 0, 1))
	town._place_camera(true)
	await _settle(1.0)
	await _shot("town_well")
	town.menu.open()
	await _settle(0.4)
	await _shot("camp_menu")
	town.menu._show_page("Status", false)
	await _settle(0.3)
	await _shot("camp_status")
	GameState.recruit("pell")
	GameState.add_item("tempered_blade")
	GameState.add_item("scale_coat")
	GameState.add_item("reed_bundle", 2)
	GameState.add_item("iron_scrap", 3)
	GameState.quest_start("lost_ewe")
	town.menu._refresh_party()
	town.menu._show_page("Equip", false)
	await _settle(0.3)
	await _shot("camp_equip")
	town.menu._show_page("Quests", false)
	await _settle(0.3)
	await _shot("camp_quests")
	# Rhys trains Hammer and Anvil, which opens Smithing beside Ilka's
	# Weaving and Pell's Engineering.
	GameState.raise_skill("rhys", "hammer_and_anvil")
	town.menu._status_member = 0
	town.menu._show_page("Skills", false)
	await _settle(0.3)
	await _shot("camp_skills")
	town.menu._show_page("Craft", false)
	await _settle(0.3)
	await _shot("camp_craft")
	town.menu._show_page("Debug", false)
	await _settle(0.3)
	await _shot("camp_debug")
	# The debug room's ending viewer: The Gathered's card, past Tobin's 300.
	GameState.swallowed_rescued = 312
	GameState.change_affection("rhys", "ilka", 60)
	town.menu.open_ending("the_gathered")
	await _settle(0.4)
	await _shot("debug_ending")
	GameState.swallowed_rescued = 0
	GameState.change_affection("rhys", "ilka", -60)
	town.menu.close()
	# Hold the dialogue box open (auto_advance would close it at once).
	GameState.auto_advance = false
	GameState.say([["Elder Miriam", "You're going down after them. I can see it on you, child."]])
	await _settle(0.8)
	await _shot("town_dialogue")
	GameState._dlg_waiting = false
	GameState.dialogue_finished.emit()
	await get_tree().process_frame
	GameState.say([["Ilka", "...You have my mother's name."]])
	await _settle(0.8)
	await _shot("town_dialogue_ilka")
	GameState._dlg_waiting = false
	GameState.dialogue_finished.emit()
	await get_tree().process_frame
	# A scene long enough to skip (the arrival in Bethabara): the fast-forward
	# and Skip hints sit under the line, the continue button at the right.
	GameState.say([
		["Ilka", "Bethabara. Smell that? Bread and fig trees. Half of Harrowmere's farm folk are sleeping in its barns."],
		["Rhys", "It's green. I didn't think anything on the Cradle was still green."],
		["Ilka", "The locusts didn't touch it. \"Not any green thing.\" ...It's the last place before the crater. Everyone who's run from the dark has run here."],
		["Rhys", "Then someone here has seen the crater up close. We ask before we climb down into it."],
	])
	await _settle(0.8)
	await _shot("dialogue_hints")
	GameState.auto_advance = true
	GameState._dlg_waiting = false
	GameState.dialogue_finished.emit()
	await _settle(0.4)
	GameState.auto_advance = true
	var chat = town.get_node("Chatter")
	chat.bubble(town.leader, "Fig trees. I'd forgotten what they smell like.", Color(1.0, 0.75, 0.55))
	chat.bubble(town.followers[0], "Like something that isn't burning.", Color(0.6, 0.8, 1.0))
	await _settle(0.5)
	await _shot("town_chatter")
	town.leader.position = TownScript.WAYSTONE + Vector3(-1.2, 0, 2.2)
	town.leader.seed_trail(Vector3(0, 0, 1))
	town._place_camera(true)
	await _settle(1.0)
	await _shot("town_waystone")
	# The same spot after the first descent: the party wears Act III (scorched,
	# no Life or Sky), against town_waystone's Act II road dust.
	GameState.flags["descended"] = true
	get_tree().call_group("party_walker", "refresh_look")
	await _settle(0.3)
	await _shot("town_party_scorched")
	# The menu after the descent: faces and the Status bust wear Act III too,
	# and the flame cursor marks the selected page.
	town.menu.open()
	town.menu._show_page("Status", false)
	await _settle(0.4)
	await _shot("camp_status_scorched")
	town.menu.close()
	await _settle(0.2)
	GameState.flags.erase("descended")
	town.queue_free()
	await get_tree().process_frame

	GameState.world_pos = Vector3(-30, 0, 18)
	var world = WorldScene.instantiate()
	add_child(world)
	await _settle(2.5)
	await _shot("world_town")
	world.leader.position = Vector3(25, 0, -24)
	world.leader.seed_trail(Vector3(0, 0, 1))
	world._place_camera(true)
	await _settle(1.5)
	await _shot("world_crater")
	# The objective marker on the expedition's crater stage: a gold diamond
	# floating over the crater with the distance, then pinned to the screen
	# edge from Bethabara's gate, where the crater is out of view.
	var expedition_stage: int = GameState.quests["expedition"]["stage"]
	GameState.quests["expedition"]["stage"] = 1
	world.leader.position = Vector3(22, 0, -20)
	world.leader.seed_trail(Vector3(0, 0, 1))
	world._place_camera(true)
	await _settle(1.2)
	await _shot("world_objective")
	world.leader.position = Vector3(-30, 0, 18)
	world.leader.seed_trail(Vector3(0, 0, 1))
	world._place_camera(true)
	await _settle(1.0)
	await _shot("world_objective_edge")
	GameState.quests["expedition"]["stage"] = expedition_stage
	world.queue_free()
	await get_tree().process_frame
	# After the Porter: Tamsin's camp in the north woods.
	GameState.boss_defeated = true
	GameState.quest_start("tamsins_trail")
	GameState.world_pos = Vector3(-10, 0, -34)
	world = WorldScene.instantiate()
	add_child(world)
	await _settle(2.0)
	await _shot("world_camp")
	world.queue_free()
	await get_tree().process_frame

	# The streamed regions beyond the valley's passes, and the act looks.
	for shot: Array in [["world_lake", Vector3(-22, 0, -138), 3], ["world_tombs", Vector3(120, 0, -4), 3],
			["world_dry", Vector3(-30, 0, 18), 1], ["world_prelude", Vector3(-4, 0, -2), 0]]:
		GameState.act = shot[2]
		GameState.world_pos = shot[1]
		world = WorldScene.instantiate()
		add_child(world)
		await _settle(2.5)
		await _shot(shot[0])
		world.queue_free()
		await get_tree().process_frame
	GameState.act = 3

	# Waystone fast travel: the party beside the valley's waystone on the
	# pilgrim road, attuned (pale blue on the minimap), with its prompt.
	const Waystones := preload("res://scripts/data/waystones.gd")
	GameState.attune_waystone("dry_river")
	GameState.world_pos = Waystones.arrival("dry_river")
	world = WorldScene.instantiate()
	add_child(world)
	await _settle(2.5)
	await _shot("world_waystone")
	world.queue_free()
	await get_tree().process_frame

	# A random encounter with the new enemy classes and all four members.
	GameState.new_game()
	GameState.recruit("pell")
	GameState.recruit("tamsin")
	GameState.current_formation = ["warder@leader", "jackal", "inquisitor", "locust"]
	GameState.encounter_opening = "normal"
	var rb = BattleScene.instantiate()
	rb.encounter = "random"
	rb.auto_return = false
	rb.all_ai = true
	add_child(rb)
	await _settle(4.0)
	await _shot("battle_random")
	var Fx := preload("res://scripts/visual/fx.gd")
	rb.add_child(Fx.holy_light(rb.party[1].position))
	rb.add_child(Fx.explosion(rb.enemies[0].position, 2.5) if rb.enemies.size() > 0 else Node3D.new())
	rb.add_child(Fx.tech_burst(rb.party[0].position))
	await _settle(0.25)
	await _shot("battle_effects")
	# Damage and heal numbers in the chunky pixel font: a hit, a critical, a
	# Break, a wound on the party and a heal.
	const PF := preload("res://scripts/ui/pixel_font.gd")
	var foes: Array = rb.enemies.filter(func(e) -> bool: return is_instance_valid(e))
	var hits := [["128", PF.HIT], ["342!", PF.CRIT], ["BREAK", PF.CRIT]]
	for i in mini(foes.size(), hits.size()):
		rb.popup_number(foes[i], hits[i][0], hits[i][1])
	rb.popup_number(rb.party[0], "37", PF.HURT)
	rb.popup_number(rb.party[1], "+64", PF.HEAL)
	await _settle(0.2)
	await _shot("battle_numbers")
	rb.queue_free()
	await get_tree().process_frame

	GameState.new_game()
	GameState.flags["intro"] = true
	var field = FieldScene.instantiate()
	add_child(field)
	for e in field.enemies:
		e.grace = 999.0
	await _settle(3.0)
	await _shot("field_start")
	# Stand near the gates without triggering the boss scene.
	GameState.boss_defeated = true
	GameState.flags["epilogue"] = true
	field.door.position.y = -3.6
	field.leader.position = Vector3(0, 0, -40)
	field.leader.seed_trail(Vector3(0, 0, 1))
	field._place_camera(true)
	await _settle(1.5)
	await _shot("field_gates")
	field.queue_free()
	await get_tree().process_frame

	GameState.new_game()
	var battle = BattleScene.instantiate()
	battle.encounter = "boss_gall"
	battle.auto_return = false
	add_child(battle)
	await _settle(2.5)
	await _shot("boss_veiled")
	battle.boss.expose_disguise(battle.party_member("ilka"))
	await _settle(1.5)
	await _shot("boss_exposed")
	battle.prayer = 300.0
	battle.ring.open()
	await RenderingServer.frame_post_draw
	await _shot("prayer_ring")
	battle.ring.close()
	get_tree().quit(0)


## Every sprite sheet on one dark sheet at 2x, nearest-neighbour.
func _sprite_sheets() -> void:
	var ids := ["rhys", "ilka", "tamsin", "pell", "warder", "inquisitor", "jackal", "locust", "ewe", "gall", "drone", "spirit", "npc_elder", "npc_innkeeper", "npc_merchant",
		"npc_child", "npc_deserter", "npc_hannah", "npc_kneeler"]
	var imgs: Array[Image] = []
	var w := 0
	var h := 0
	for id: String in ids:
		var img: Image = PixelArt.sheet(id)["image"]
		img = img.duplicate() as Image
		img.convert(Image.FORMAT_RGBA8)
		imgs.append(img)
		w = maxi(w, img.get_width())
		h += img.get_height() + 8
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.09, 0.08, 0.1))
	var y := 0
	for img in imgs:
		out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(0, y))
		y += img.get_height() + 8
	out.resize(w * 2, h * 2, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s_sprites.png" % [out_dir, prefix]
	out.save_png(path)
	var small: Image = out.duplicate()
	small.resize(960, int(960.0 * out.get_height() / out.get_width()), Image.INTERPOLATE_NEAREST)
	small.save_jpg(path.replace(".png", "_preview.jpg"), 0.8)
	print("screenshot sprites -> %s" % path)


## The cast (PixelArt.CAST) on one sheet at 2x: for each, facing the camera,
## facing away, sideways and the strike frame; three characters to a row.
func _cast_sprites() -> void:
	var ids: Array = PixelArt.CAST.keys()
	var per_row := 3
	var cw := PixelArt.CELL_W
	var ch := PixelArt.CELL_H
	var rows := (ids.size() + per_row - 1) / per_row
	var out := Image.create(cw * 4 * per_row, ch * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.09, 0.08, 0.1))
	var frames: Array[Rect2i] = [Rect2i(0, 0, cw, ch), Rect2i(0, ch, cw, ch), Rect2i(0, ch * 2, cw, ch), Rect2i(cw, ch * 3, cw, ch)]
	for i in ids.size():
		var img: Image = PixelArt.sheet(ids[i])["image"]
		img = img.duplicate() as Image
		img.convert(Image.FORMAT_RGBA8)
		var at := Vector2i((i % per_row) * cw * 4, (i / per_row) * ch)
		for f in frames.size():
			out.blend_rect(img, frames[f], at + Vector2i(f * cw, 0))
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s_cast_sprites.png" % [out_dir, prefix]
	out.save_png(path)
	var small: Image = out.duplicate()
	small.resize(960, int(960.0 * out.get_height() / out.get_width()), Image.INTERPOLATE_NEAREST)
	small.save_jpg(path.replace(".png", "_preview.jpg"), 0.8)
	print("screenshot cast sprites -> %s" % path)


## Every cast portrait (companions, Tobin, the villains) in a grid at 2x.
func _cast_portraits() -> void:
	var ids: Array = PixelArt.CAST.keys()
	var cols := 7
	var rows := (ids.size() + cols - 1) / cols
	var out := Image.create(Portraits.W * cols, Portraits.H * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.09, 0.08, 0.1))
	for i in ids.size():
		var img: Image = Portraits.portrait(ids[i]).get_image()
		img.convert(Image.FORMAT_RGBA8)
		out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % cols) * Portraits.W, (i / cols) * Portraits.H))
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s_cast_portraits.png" % [out_dir, prefix]
	out.save_png(path)
	var small: Image = out.duplicate()
	small.resize(960, int(960.0 * out.get_height() / out.get_width()), Image.INTERPOLATE_NEAREST)
	small.save_jpg(path.replace(".png", "_preview.jpg"), 0.8)
	print("screenshot cast portraits -> %s" % path)


func _settle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s_%s.png" % [out_dir, prefix, name]
	var err := img.save_png(path)
	# Small JPEG preview alongside, for quick review in CI logs.
	var small: Image = img.duplicate()
	small.resize(960, int(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	small.save_jpg(path.replace(".png", "_preview.jpg"), 0.72)
	print("screenshot %s -> %s (%s)" % [name, path, error_string(err)])
