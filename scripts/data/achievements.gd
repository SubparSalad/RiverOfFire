extends RefCounted
## Achievements (camp menu, Codex page, Deeds tab), from data/achievements/.
## They belong to the player, not to one save: earned ids are kept in
## user://achievements.cfg, beside the settings. GameState calls check()
## once a second and shows a toast for each one earned.

const Content := preload("res://scripts/data/content.gd")
const Unlocks := preload("res://scripts/data/unlocks.gd")

static var ACHIEVEMENTS: Dictionary = Content.table("achievements")
## Where earned achievements are kept. Tests point it at a scratch file.
static var path := "user://achievements.cfg"
static var _earned := {}
static var _loaded_from := ""


static func earned() -> Dictionary:
	if _loaded_from != path:
		_loaded_from = path
		_earned = {}
		var cfg := ConfigFile.new()
		if cfg.load(path) == OK and cfg.has_section("earned"):
			for id: String in cfg.get_section_keys("earned"):
				_earned[id] = cfg.get_value("earned", id)
	return _earned


static func has(id: String) -> bool:
	return earned().has(id)


## Earns every achievement whose rule now holds and returns their ids.
static func check(gs: Object) -> Array[String]:
	var got: Array[String] = []
	var e := earned()
	for id: String in ACHIEVEMENTS:
		if not e.has(id) and Unlocks.met(String(ACHIEVEMENTS[id]["unlock"]), gs):
			e[id] = Time.get_datetime_string_from_system()
			got.append(id)
	if not got.is_empty():
		_save()
	return got


## Forgets every earned achievement (the debug room and tests).
static func reset() -> void:
	_earned = {}
	_loaded_from = path
	_save()


static func _save() -> void:
	var cfg := ConfigFile.new()
	for id: String in _earned:
		cfg.set_value("earned", id, _earned[id])
	cfg.save(path)
