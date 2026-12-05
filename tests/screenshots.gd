extends Node
## Renders a few frames of the slice to PNG so the look can be reviewed
## without opening the editor. Needs a real renderer (not --headless):
##   godot --path . res://tests/screenshots.tscn -- --out=/tmp/shots --prefix=hd
## CI runs it under Xvfb with Mesa's software Vulkan driver.

const FieldScene := preload("res://scenes/field.tscn")
const BattleScene := preload("res://scenes/battle.tscn")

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
