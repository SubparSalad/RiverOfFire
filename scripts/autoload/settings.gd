extends Node
## Every player setting in one place: video, GPU effects, audio, controls,
## gameplay and accessibility. Values live in `values` under "section/key"
## names and persist to user://settings.cfg (one ConfigFile section per
## part), beside GameState's [settings] section (AI dialogue and API key).
##
## Read a value with Settings.get_value("gameplay/text_speed"); change one with
## Settings.set_value(key, value), which applies it at once, emits `changed`
## and marks the file to be saved (Settings.save() writes it; the options
## screen saves when it closes). Systems that only need a number read it
## through the small helpers at the bottom (damage_taken_mult(), text_cps(),
## shake_scale() and so on), so the rules live here and not in every caller.

signal changed(key: String, value: Variant)

const PATH := "user://settings.cfg"

## Choices for the option rows. Each list is [value, label].
const WINDOW_MODES := [["windowed", "Windowed"], ["borderless", "Borderless fullscreen"], ["fullscreen", "Exclusive fullscreen"]]
const RESOLUTIONS := ["1280x720", "1280x800", "1366x768", "1600x900", "1920x1080", "1920x1200", "2560x1440", "2560x1600", "3840x2160"]
const VSYNC := [["off", "Off"], ["on", "On"], ["adaptive", "Adaptive"], ["mailbox", "Triple buffered"]]
const FPS_CAPS := [0, 30, 40, 60, 90, 120, 144, 165, 240]
const UPSCALERS := [["bilinear", "Bilinear"], ["fsr", "FSR 1.0"], ["fsr2", "FSR 2.2"]]
const MSAA := [[0, "Off"], [2, "2x"], [4, "4x"], [8, "8x"]]
const SCREEN_AA := [["off", "Off"], ["fxaa", "FXAA"], ["smaa", "SMAA"]]
const SHADOWS := [["off", "Off"], ["low", "Low"], ["medium", "Medium"], ["high", "High"], ["ultra", "Ultra"]]
const DIFFICULTIES := [["story", "Story"], ["normal", "Normal"], ["hard", "Hard"]]
const TEXT_SPEEDS := [["slow", "Slow"], ["normal", "Normal"], ["fast", "Fast"], ["instant", "Instant"]]
const STAND_WINDOWS := [[0.75, "Strict"], [1.0, "Normal"], [1.5, "Generous"], [2.0, "Very generous"]]
const ENCOUNTER_RATES := [[0.5, "Fewer"], [1.0, "Normal"], [1.5, "More"]]
const PROMPTS := [["auto", "Follow the last device"], ["xbox", "Xbox"], ["playstation", "PlayStation"], ["deck", "Steam Deck"], ["keyboard", "Keyboard"]]
const COLORBLIND := [["off", "Off"], ["protanopia", "Protanopia"], ["deuteranopia", "Deuteranopia"], ["tritanopia", "Tritanopia"]]
const TEXT_SCALES := [[1.0, "Normal"], [1.15, "Large"], [1.3, "Larger"]]
const PS1_LINES := [[240, "240 lines"], [360, "360 lines"], [480, "480 lines"]]

## Audio buses the game mixes into. Master holds the others.
const BUSES := ["Master", "Music", "SFX", "Ambience", "Voice", "UI"]

const DEFAULTS := {
	"video/window_mode": "windowed",
	"video/resolution": "1600x900",
	"video/vsync": "on",
	"video/fps_cap": 0,
	"video/render_scale": 1.0,
	"video/upscaler": "bilinear",
	"video/sharpness": 0.2,
	"video/brightness": 1.0,
	"video/contrast": 1.0,
	"video/ps1_mode": false,
	"video/ps1_lines": 240,
	"video/ps1_dither": true,
	"video/ps1_color_bits": 5,
	"video/ps1_jitter": true,

	# GPU effects. "graphics/preset" picks a whole set; any other graphics key
	# the player changes is an override on top of it (see Graphics.want()).
	"graphics/preset": "",
	"graphics/overrides": {},

	"audio/master": 0.9,
	"audio/music": 0.8,
	"audio/sfx": 0.8,
	"audio/ambience": 0.8,
	"audio/voice": 1.0,
	"audio/ui": 0.7,
	"audio/mute_unfocused": false,
	"audio/mono": false,

	"controls/prompts": "auto",
	"controls/vibration": 1.0,
	"controls/deadzone": 0.25,
	"controls/hold_toggle": false,
	# action -> {"keys": [physical keycodes], "pads": [buttons]}; only actions
	# the player rebinds are here (see InputSetup).
	"controls/bindings": {},

	"gameplay/difficulty": "normal",
	"gameplay/text_speed": "normal",
	"gameplay/auto_dialogue": false,
	"gameplay/stand_window": 1.0,
	"gameplay/encounter_rate": 1.0,
	"gameplay/damage_numbers": true,
	"gameplay/objective_marker": true,
	"gameplay/party_chatter": true,
	"gameplay/minimap": true,

	"access/text_scale": 1.0,
	"access/textbox_opacity": 0.92,
	"access/screen_shake": 1.0,
	"access/flashes": 1.0,
	"access/colorblind": "off",
	"access/colorblind_strength": 1.0,
	"access/high_contrast": false,
	"access/attack_cue": true,
}

var values := {}
var _dirty := false


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k: String in DEFAULTS:
		values[k] = _copy(DEFAULTS[k])
	if OS.get_environment("SteamDeck") == "1":
		values["video/window_mode"] = "fullscreen"
		values["video/resolution"] = "1280x800"
	load_file()
	_ensure_buses()


func _ready() -> void:
	apply_all.call_deferred()


static func _copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant, apply_now: bool = true) -> void:
	values[key] = _copy(value)
	_dirty = true
	if apply_now:
		apply_key(key)
	changed.emit(key, value)


## Puts every key of one section (or every key, with "") back to its default.
func reset(section: String = "") -> void:
	for k: String in DEFAULTS:
		if section == "" or k.begins_with(section + "/"):
			set_value(k, _copy(DEFAULTS[k]), false)
	apply_all()


func is_dirty() -> bool:
	return _dirty


func load_file() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for k: String in DEFAULTS:
		var parts := k.split("/")
		if cfg.has_section_key(parts[0], parts[1]):
			var v: Variant = cfg.get_value(parts[0], parts[1])
			if typeof(v) == typeof(DEFAULTS[k]) or (DEFAULTS[k] is float and v is int) or (DEFAULTS[k] is int and v is float):
				values[k] = float(v) if DEFAULTS[k] is float else (int(v) if DEFAULTS[k] is int else v)
	# Settings from before the options screen ([settings] preset, retro and
	# sfx_volume) carry over once.
	if not cfg.has_section_key("graphics", "preset") and cfg.has_section_key("settings", "preset"):
		values["graphics/preset"] = String(cfg.get_value("settings", "preset", ""))
	if not cfg.has_section_key("video", "ps1_mode") and cfg.has_section_key("settings", "retro"):
		values["video/ps1_mode"] = bool(cfg.get_value("settings", "retro", false))
	if not cfg.has_section_key("audio", "sfx") and cfg.has_section_key("settings", "sfx_volume"):
		values["audio/sfx"] = float(cfg.get_value("settings", "sfx_volume", 0.8))


## Writes every section but keeps the sections other code owns (GameState's
## [settings]) as they are in the file.
func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for k: String in values:
		var parts := k.split("/")
		cfg.set_value(parts[0], parts[1], values[k])
	cfg.save(PATH)
	_dirty = false


# --- applying ---------------------------------------------------------------------

func apply_all() -> void:
	_apply_window()
	_apply_audio()
	Graphics.apply()
	InputSetup.apply_bindings()


func apply_key(key: String) -> void:
	var section := key.get_slice("/", 0)
	match section:
		"video":
			if key in ["video/window_mode", "video/resolution"]:
				_apply_window()
			elif key == "video/vsync" or key == "video/fps_cap":
				_apply_window()
			else:
				Graphics.apply()
		"graphics":
			Graphics.apply()
		"audio":
			_apply_audio()
		"controls":
			InputSetup.apply_bindings()
		"access":
			Graphics.apply()


func _apply_window() -> void:
	Engine.max_fps = int(get_value("video/fps_cap"))
	var vs := DisplayServer.VSYNC_ENABLED
	match String(get_value("video/vsync")):
		"off":
			vs = DisplayServer.VSYNC_DISABLED
		"adaptive":
			vs = DisplayServer.VSYNC_ADAPTIVE
		"mailbox":
			vs = DisplayServer.VSYNC_MAILBOX
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(vs)
	match String(get_value("video/window_mode")):
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var size := resolution()
			var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			size = Vector2i(mini(size.x, screen.size.x), mini(size.y, screen.size.y))
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


func resolution() -> Vector2i:
	var parts := String(get_value("video/resolution")).split("x")
	if parts.size() != 2:
		return Vector2i(1600, 900)
	return Vector2i(maxi(int(parts[0]), 640), maxi(int(parts[1]), 360))


func _ensure_buses() -> void:
	for b: String in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")


func bus_key(bus: String) -> String:
	return "audio/" + bus.to_lower()


func _apply_audio() -> void:
	_ensure_buses()
	for b: String in BUSES:
		var i := AudioServer.get_bus_index(b)
		var v := float(get_value(bus_key(b)))
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)
	# Mono: the Master bus folds left and right together.
	var m := AudioServer.get_bus_index("Master")
	var has_mono := -1
	for e in AudioServer.get_bus_effect_count(m):
		if AudioServer.get_bus_effect(m, e) is AudioEffectStereoEnhance:
			has_mono = e
	if bool(get_value("audio/mono")) and has_mono == -1:
		var fx := AudioEffectStereoEnhance.new()
		fx.pan_pullout = 0.0
		AudioServer.add_bus_effect(m, fx)
	elif not bool(get_value("audio/mono")) and has_mono != -1:
		AudioServer.remove_bus_effect(m, has_mono)


func _notification(what: int) -> void:
	if not bool(values.get("audio/mute_unfocused", false)):
		if what == NOTIFICATION_APPLICATION_FOCUS_IN:
			AudioServer.set_bus_mute(0, float(get_value("audio/master")) <= 0.001)
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, float(get_value("audio/master")) <= 0.001)


# --- what the game reads ------------------------------------------------------------

## Difficulty [G]: Story halves the damage the party takes and adds a quarter
## to the damage it deals; Hard is the reverse in smaller steps. Normal is the
## tuned game (docs/design/tuning.md), so the balance probe is unchanged.
func damage_taken_mult() -> float:
	return {"story": 0.5, "hard": 1.35}.get(String(get_value("gameplay/difficulty")), 1.0)


func damage_dealt_mult() -> float:
	return {"story": 1.25, "hard": 0.85}.get(String(get_value("gameplay/difficulty")), 1.0)


## The Stand Firm (timed backstep) window, as a multiple of the tuned 10 ticks.
func stand_window_mult() -> float:
	return float(get_value("gameplay/stand_window"))


## Typewriter speed in characters per second; 0 shows a line whole.
func text_cps() -> float:
	return {"slow": 30.0, "normal": 55.0, "fast": 110.0, "instant": 0.0}.get(String(get_value("gameplay/text_speed")), 55.0)


func encounter_rate() -> float:
	return float(get_value("gameplay/encounter_rate"))


func shake_scale() -> float:
	return float(get_value("access/screen_shake"))


## How strong full-screen flashes are (1 = as designed, 0 = none).
func flash_scale() -> float:
	return float(get_value("access/flashes"))


func text_scale() -> float:
	return float(get_value("access/text_scale"))


## The button glyph set hints use: "xbox", "playstation", "deck" or
## "keyboard". "auto" follows the last device used.
func prompt_style(using_pad: bool) -> String:
	var p := String(get_value("controls/prompts"))
	if p == "auto":
		if not using_pad:
			return "keyboard"
		return "deck" if OS.get_environment("SteamDeck") == "1" else "xbox"
	return p
