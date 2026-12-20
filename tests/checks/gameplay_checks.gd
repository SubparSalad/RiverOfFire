extends RefCounted
## Headless checks for the gameplay and accessibility settings (Settings
## autoload): difficulty on hits both ways, the Stand Firm window, text speed
## and auto dialogue, the dialogue box's opacity, contrast and text size,
## screen shake and flashes, damage numbers, the objective marker, the minimap
## and party chatter. Every setting changed here goes back to its default.

const Combatant := preload("res://scripts/battle/combatant.gd")
const PartyFighter := preload("res://scripts/battle/party_fighter.gd")
const Battle := preload("res://scripts/battle/battle.gd")
const BattleHud := preload("res://scripts/ui/battle_hud.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
const Chatter := preload("res://scripts/ui/chatter.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

const KEYS := ["gameplay/difficulty", "gameplay/stand_window", "gameplay/text_speed",
	"gameplay/auto_dialogue", "gameplay/encounter_rate", "gameplay/damage_numbers",
	"gameplay/objective_marker", "gameplay/minimap", "gameplay/party_chatter",
	"access/screen_shake", "access/flashes", "access/textbox_opacity",
	"access/high_contrast", "access/text_scale", "access/attack_cue"]


static func run(t: Node) -> void:
	print("[gameplay settings]")
	var before := {}
	for k: String in KEYS:
		before[k] = Settings.get_value(k)
	for k: String in KEYS:
		Settings.set_value(k, Settings.DEFAULTS[k])
	_difficulty(t)
	_stand_window(t)
	_encounters(t)
	_battle_feedback(t)
	await _dialogue(t)
	_dialogue_box(t)
	await _field_hud(t)
	for k: String in KEYS:
		Settings.set_value(k, before[k])


## A battle stand-in with only what take_hit() calls.
static func _stub_battle() -> Object:
	var s := GDScript.new()
	s.source_code = "extends RefCounted\nvar wisdom_time := 0.0\n" \
		+ "func incoming_multiplier(_v) -> float:\n\treturn 1.0\n" \
		+ "func on_damage(_a, _v, _d, _c = false) -> void:\n\tpass\n" \
		+ "func on_break(_w) -> void:\n\tpass\n"
	s.reload()
	return s.new()


static func _fighter(team: int, b: Object) -> Node:
	var f: Node = Combatant.new()
	f.team = team
	f.battle = b
	f.max_hp = 99999
	f.hp = 99999
	f.atk = 60
	f.defense = 5
	f.takes_ward = false
	return f


## One seeded hit; returns [HP damage dealt, the expected damage at mult].
static func _hit(victim: Node, attacker: Node, mult: float) -> Array:
	victim.hp = victim.max_hp
	seed(4242)
	var r: Dictionary = victim.compute_damage(attacker, 1.0)
	var raw: float = r["damage"]
	var expected := clampi(int(round(raw * mult)), 1, 9999)
	seed(4242)
	var dmg: int = victim.take_hit(attacker, 1.0, 0.0, 0.0, 0.0, false)
	return [dmg, expected]


static func _difficulty(t: Node) -> void:
	var b := _stub_battle()
	var hero := _fighter(0, b)
	var foe := _fighter(1, b)
	for d: Array in [["normal", 1.0, 1.0], ["story", 0.5, 1.25], ["hard", 1.35, 0.85]]:
		Settings.set_value("gameplay/difficulty", d[0])
		var took := _hit(hero, foe, d[1])
		t.check(took[0] == took[1], "%s: the party takes x%.2f (%d, expected %d)" % [d[0], d[1], took[0], took[1]])
		var gave := _hit(foe, hero, d[2])
		t.check(gave[0] == gave[1], "%s: the party deals x%.2f (%d, expected %d)" % [d[0], d[2], gave[0], gave[1]])
	Settings.set_value("gameplay/difficulty", "story")
	var other := _fighter(1, b)
	t.check(is_equal_approx(foe.difficulty_mult(other), 1.0), "difficulty leaves enemy-on-enemy hits alone")
	Settings.set_value("gameplay/difficulty", "normal")
	t.check(is_equal_approx(hero.difficulty_mult(foe), 1.0) and is_equal_approx(foe.difficulty_mult(hero), 1.0),
		"Normal difficulty is exactly 1.0 both ways")
	hero.free()
	foe.free()
	other.free()


static func _stand_window(t: Node) -> void:
	var pf: Node = PartyFighter.new()
	var want := {0.75: 8, 1.0: 10, 1.5: 15, 2.0: 20}
	for m: float in want:
		Settings.set_value("gameplay/stand_window", m)
		t.check(pf.stand_window() == want[m], "Stand Firm window x%.2f is %d ticks (%d)" % [m, want[m], pf.stand_window()])
	Settings.set_value("gameplay/stand_window", 0.01)
	t.check(pf.stand_window() == 1, "the Stand Firm window never falls under one tick")
	Settings.set_value("gameplay/stand_window", 1.0)
	pf.free()


static func _encounters(t: Node) -> void:
	var saved := [GameState.encounters_enabled, GameState.grace_steps, GameState.danger, GameState.danger_threshold,
		GameState.steps_total, GameState.idle_time]
	GameState.encounters_enabled = true
	var danger_after := func(rate: float) -> float:
		Settings.set_value("gameplay/encounter_rate", rate)
		GameState.grace_steps = 0.0
		GameState.danger = 0.0
		GameState.danger_threshold = 1.0e9
		GameState.walk_steps("", "open", 10.0)
		return GameState.danger
	var normal: float = danger_after.call(1.0)
	var fewer: float = danger_after.call(0.5)
	t.check(normal > 0.0 and is_equal_approx(fewer, normal * 0.5), "the encounter rate setting scales the danger walked (%.2f vs %.2f)" % [fewer, normal])
	Settings.set_value("gameplay/encounter_rate", 1.0)
	GameState.encounters_enabled = saved[0]
	GameState.grace_steps = saved[1]
	GameState.danger = saved[2]
	GameState.danger_threshold = saved[3]
	GameState.steps_total = saved[4]
	GameState.idle_time = saved[5]


static func _battle_feedback(t: Node) -> void:
	var battle: Node = Battle.new()
	Settings.set_value("access/screen_shake", 0.0)
	battle.shake(0.8, 0.6)
	t.check(battle._shake == 0.0, "screen shake off makes shake() a no-op")
	Settings.set_value("access/screen_shake", 0.5)
	battle.shake(0.8, 0.6)
	t.check(is_equal_approx(battle._shake, 0.4), "screen shake at half halves the shake")
	Settings.set_value("access/screen_shake", 1.0)

	t.check(Battle.is_number_popup("123") and Battle.is_number_popup("+30") and Battle.is_number_popup("45!")
		and Battle.is_number_popup("12  absorbed") and not Battle.is_number_popup("BREAK")
		and not Battle.is_number_popup("STAND FIRM"), "damage and heal popups are told from words")
	Settings.set_value("gameplay/damage_numbers", false)
	var who := Node3D.new()
	battle.popup_number(who, "123", Color.WHITE)
	battle.popup_number(who, "+30", Color.WHITE)
	t.check(battle.get_child_count() == 0, "damage numbers off spawns no number popup")
	Settings.set_value("gameplay/damage_numbers", true)
	who.free()
	battle.free()

	var hud: Node = BattleHud.new()
	hud._flash = ColorRect.new()
	hud._flash.color = Color(0, 0, 0, 0)
	Settings.set_value("access/flashes", 0.0)
	hud.flash(Color.WHITE, 0.4)
	t.check(hud._flash.color.a == 0.0, "flashes off: no full-screen flash")
	Settings.set_value("access/flashes", 0.5)
	hud.flash(Color.WHITE, 0.4)
	t.check(is_equal_approx(hud._flash.color.a, 0.35), "flashes at half: the screen flash is half as strong")
	Settings.set_value("access/flashes", 1.0)
	hud._flash.free()
	hud.free()


static func _dialogue(t: Node) -> void:
	# Normal speed is the old feel: 0.018 s a character, 0.2 to 1.6 s.
	t.check(absf(GameState.dialogue_type_time(40) - 40 * 0.018) < 0.01, "Normal text speed keeps the old typewriter pace")
	t.check(is_equal_approx(GameState.dialogue_type_time(2), 0.2) and is_equal_approx(GameState.dialogue_type_time(500), 1.6),
		"Normal text speed keeps the 0.2 to 1.6 s bounds")
	Settings.set_value("gameplay/text_speed", "slow")
	var slow: float = GameState.dialogue_type_time(40)
	Settings.set_value("gameplay/text_speed", "fast")
	var fast: float = GameState.dialogue_type_time(40)
	Settings.set_value("gameplay/text_speed", "instant")
	t.check(slow > 0.72 and fast < 0.72 and GameState.dialogue_type_time(40) == 0.0, "text speed: slow is slower, fast faster, instant none")
	t.check(is_equal_approx(GameState.auto_dialogue_pause(10), 1.4), "auto dialogue waits 1 s + 0.04 s a character")

	while GameState.dialogue_active:
		await t.get_tree().process_frame
	var was_auto: bool = GameState.auto_advance
	GameState.auto_advance = true
	GameState.say([["", "A line shown whole at once."]])
	t.check(GameState._dlg_text.visible_ratio == 1.0 and GameState._dlg_tween == null, "Instant text speed shows a line whole")
	await t.get_tree().create_timer(0.15).timeout
	Settings.set_value("gameplay/text_speed", "normal")
	GameState.say([["", "A line typed out letter by letter."]])
	t.check(GameState._dlg_text.visible_ratio < 1.0 and GameState._dlg_tween != null, "Normal text speed types a line out")
	await t.get_tree().create_timer(0.15).timeout
	GameState.auto_advance = was_auto

	# Auto dialogue moves a fully shown line on by itself after its pause.
	GameState.auto_advance = false
	Settings.set_value("gameplay/text_speed", "instant")
	Settings.set_value("gameplay/auto_dialogue", true)
	GameState.say([["", "Onward."]])
	t.check(GameState.dialogue_active, "auto dialogue does not close a line at once")
	await t.get_tree().create_timer(GameState.auto_dialogue_pause(7) + 0.4).timeout
	t.check(not GameState.dialogue_active, "auto dialogue moves on after the read pause")
	if GameState.dialogue_active:
		GameState._dlg_waiting = false
		GameState.dialogue_finished.emit()
		await t.get_tree().process_frame
	Settings.set_value("gameplay/auto_dialogue", false)
	Settings.set_value("gameplay/text_speed", "normal")
	GameState.auto_advance = was_auto


static func _dialogue_box(t: Node) -> void:
	var panel: PanelContainer = GameState._dlg_panel
	Settings.set_value("access/textbox_opacity", 0.45)
	t.check(is_equal_approx(panel.self_modulate.a, 0.5), "textbox opacity fades the box (%.2f)" % panel.self_modulate.a)
	t.check(GameState._dlg_text.modulate.a == 1.0 and GameState._dlg_text.self_modulate.a == 1.0, "textbox opacity leaves the text whole")
	Settings.set_value("access/high_contrast", true)
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	t.check(sb != null and sb.bg_color.v < 0.05 and is_equal_approx(sb.bg_color.a, 0.45), "high contrast: a near-black box at the chosen opacity")
	t.check(GameState._dlg_text.get_theme_color("font_outline_color") == Color.BLACK
		and GameState._dlg_text.get_theme_constant("outline_size") >= 8, "high contrast: text outlined in black")
	t.check(GameState._dialogue_text_color(true) == UiTheme.PARCHMENT, "high contrast: narration in pure parchment")
	Settings.set_value("access/high_contrast", false)
	Settings.set_value("access/textbox_opacity", Settings.DEFAULTS["access/textbox_opacity"])
	t.check(panel.get_theme_stylebox("panel") is StyleBoxTexture, "high contrast off: the iron frame is back")
	var base := GameState._dlg_text.get_theme_font_size("font_size")
	var base_name := GameState._dlg_speaker.get_theme_font_size("font_size")
	Settings.set_value("access/text_scale", 1.3)
	var big := GameState._dlg_text.get_theme_font_size("font_size")
	var big_name := GameState._dlg_speaker.get_theme_font_size("font_size")
	t.check(big > base and big_name > base_name, "text scale enlarges the dialogue text and name (%d to %d)" % [base, big])
	Settings.set_value("access/text_scale", 1.0)
	t.check(GameState._dlg_text.get_theme_font_size("font_size") == base, "text scale back to Normal restores the size")


static func _field_hud(t: Node) -> void:
	# Minimap: the setting is its visibility, live.
	var leader := Node3D.new()
	var mm: Control = Minimap.new()
	mm.setup(leader, 60.0)
	t.check(mm.visible, "the minimap shows by default")
	Settings.set_value("gameplay/minimap", false)
	t.check(not mm.visible, "the minimap setting hides it at once")
	Settings.set_value("gameplay/minimap", true)
	t.check(mm.visible, "the minimap setting shows it again")
	mm.free()
	leader.free()

	# Objective marker: a scene with a target straight ahead of its camera.
	var s := GDScript.new()
	s.source_code = "extends Node3D\nvar camera: Camera3D\nfunc objective_target() -> Variant:\n\treturn Vector3(0, 0, -12)\n"
	s.reload()
	var scene: Node3D = s.new()
	var cam := Camera3D.new()
	scene.add_child(cam)
	scene.camera = cam
	t.add_child(scene)
	var layer := CanvasLayer.new()
	t.add_child(layer)
	var marker: Control = ObjectiveMarker.new()
	layer.add_child(marker)
	marker.setup(scene, null)
	if not GameState.dialogue_active and not GameState.menu_open and not GameState.is_transitioning():
		marker.refresh()
		t.check(bool(marker.state["visible"]), "the objective marker shows with the setting on")
		Settings.set_value("gameplay/objective_marker", false)
		marker.refresh()
		t.check(not bool(marker.state["visible"]), "the objective marker setting hides it")
		Settings.set_value("gameplay/objective_marker", true)
	layer.queue_free()
	scene.queue_free()

	# Party chatter: with the setting off its clock never runs down.
	var was_auto: bool = GameState.auto_advance
	GameState.auto_advance = false
	var ch: Node = Chatter.new()
	var lead := Node3D.new()
	ch.setup("nowhere", lead, Callable())
	Settings.set_value("gameplay/party_chatter", false)
	ch._wait = 0.5
	ch._process(1.0)
	t.check(is_equal_approx(ch._wait, 0.5) and not ch._playing, "party chatter off: no banter starts")
	Settings.set_value("gameplay/party_chatter", true)
	# Banter waits while a menu or a conversation is up: let those settle.
	for i in 120:
		if not ch._quiet():
			break
		await t.get_tree().process_frame
	ch._wait = 5.0
	ch._process(1.0)
	t.check(ch._wait < 5.0, "party chatter on: the banter clock runs")
	GameState.auto_advance = was_auto
	ch.free()
	lead.free()
	await t.get_tree().process_frame
