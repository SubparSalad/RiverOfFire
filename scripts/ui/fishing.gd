extends CanvasLayer
## The fishing minigame [G] (content scope, Fishing): one cast at a spot by
## the water. "I go a fishing" (John 21:3) [S].
##
## The float settles and bobs, nibbles once or twice, then a fish bites: the
## float goes under with a ring and a "!", and a press of interact (A / E)
## inside the bite window hooks it. A press before the bite frightens the
## fish off, and one after the window finds it gone. Cancel (B / K) reels in.
## The window and which fish bite come from the party's Fishing level, its
## best Stillness rank, a reed rod and bait (scripts/data/fishing.gd); one
## bait goes on the hook each cast while the pack holds any.
##
## The panel sits above the party so the land stays in view. Time moves
## through advance(), which _process calls each frame and tests call by hand.

signal finished(outcome: String, caught: String)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const PixelArt := preload("res://scripts/visual/pixel_art.gd")
const Fishing := preload("res://scripts/data/fishing.gd")

## How long the result stays up before the panel closes (a press closes it sooner).
const RESULT_HOLD := 1.8
## The pond picture's size, and where the float rests in it.
const POND := Vector2(560, 150)
const FLOAT_REST := Vector2(330, 62)

## Set before the node enters the tree.
var water := "lake"
var spot_name := ""
## 0 picks a random seed.
var rng_seed := 0

## wait (the float bobs), bite (the window is open), done (the result shows).
var phase := "wait"
var bite_at := 0.0
var window := 0.5
## Seconds after the cast when the float twitches before the real bite.
var nibbles: Array[float] = []
## catch, early, late or reeled; and the fish caught, how many came up.
var result := ""
var fish := ""
var count := 0
var bait := false

var _t := 0.0
var _hold := 0.0
var _closed := false
var _rng := RandomNumberGenerator.new()
var _nibble_next := 0
var _float: Control
var _line: Line2D
var _ring: Panel
var _cue: Label
var _status: Label
var _info: Label


func _ready() -> void:
	layer = 35
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	GameState.menu_open = true
	bait = GameState.item_count(Fishing.BAIT) > 0
	if bait:
		GameState.add_item(Fishing.BAIT, -1)
	window = GameState.fishing_window(bait)
	bite_at = _rng.randf_range(Fishing.WAIT_MIN, Fishing.WAIT_MAX)
	for k in _rng.randi_range(1, 2):
		nibbles.append(_rng.randf_range(0.6, bite_at - 0.4))
	nibbles.sort()
	_build()
	_status.text = "Waiting for a bite..."
	Sfx.play("tick", 0.7, -8.0)


func _process(delta: float) -> void:
	advance(delta)


## Moves the cast on by dt seconds.
func advance(dt: float) -> void:
	if _closed:
		return
	if phase == "done":
		_hold -= dt
		if _hold <= 0.0:
			close()
		return
	_t += dt
	while _nibble_next < nibbles.size() and _t >= nibbles[_nibble_next]:
		_nibble_next += 1
		Sfx.play("tick", 0.8, -6.0)
	if phase == "wait" and _t >= bite_at:
		phase = "bite"
		_cue.visible = true
		_ring.visible = true
		_status.text = "A bite!  %s  Hook it!" % GameState.btn("interact")
		Sfx.play("ring", 1.5, -6.0)
	elif phase == "bite" and _t > bite_at + window:
		_finish("late")
	_animate()


## The press: hooks the fish inside the window, scares it before, and
## closes the result early once it shows.
func hook() -> void:
	if _closed:
		return
	if phase == "done":
		close()
		return
	_finish(Fishing.judge(_t, bite_at, window))


## Reel in without a catch.
func reel_in() -> void:
	if _closed:
		return
	if phase == "done":
		close()
		return
	_finish("reeled")


func _finish(verdict: String) -> void:
	result = verdict
	phase = "done"
	_hold = RESULT_HOLD
	_cue.visible = false
	_ring.visible = false
	match verdict:
		"catch":
			var level := GameState.fishing_level() + (1 if bait else 0)
			fish = Fishing.pick(water, level, GameState.best_rank("stillness"), _rng)
			count = GameState.land_fish(fish)
			var fish_name := GameState.item_name(Fishing.material_of(fish))
			if count <= 0:
				_status.text = "Nothing bites in this water."
			elif count == 1:
				_status.text = "Caught a %s!" % fish_name
			else:
				_status.text = "Caught %d %s! The net came up full." % [count, fish_name]
			_status.add_theme_color_override("font_color", UiTheme.GOLD)
			Sfx.play("coin", 0.9)
		"early":
			_status.text = "Too soon. The fish took fright."
			Sfx.play("scrape", 0.8, -6.0)
		"late":
			_status.text = "Too late. It slipped the hook."
			Sfx.play("scrape", 0.8, -6.0)
		_:
			_status.text = "Reeled in."
	_info.text = _info_text()
	_animate()


func close() -> void:
	if _closed:
		return
	_closed = true
	GameState.menu_open = false
	finished.emit(result, fish)
	queue_free()


## Freed without closing (the scene changed under it): give the input back.
func _exit_tree() -> void:
	if not _closed:
		_closed = true
		GameState.menu_open = false


func _unhandled_input(event: InputEvent) -> void:
	if _closed:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		hook()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		reel_in()


# --- the picture ----------------------------------------------------------------------

func _build() -> void:
	var panel := PanelContainer.new()
	panel.name = "FishingPanel"
	panel.anchor_left = 0.31
	panel.anchor_right = 0.69
	panel.anchor_top = 0.08
	panel.anchor_bottom = 0.08
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var title := UiTheme.title_label("Fishing  ·  %s" % spot_name if spot_name != "" else "Fishing", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	# The pond (the surface ramps: these spots are all above the Gates).
	var pond := ColorRect.new()
	pond.name = "Pond"
	pond.custom_minimum_size = POND
	pond.color = PixelArt.ramp_color("sky", 1)
	pond.clip_contents = true
	vb.add_child(pond)
	for k in 4:
		var glint := ColorRect.new()
		glint.color = PixelArt.ramp_color("sky", 2 + k % 2)
		glint.size = Vector2(60 + k * 22, 3)
		glint.position = Vector2(30 + k * 128, 24 + (k * 37) % 100)
		pond.add_child(glint)
	_ring = Panel.new()
	_ring.name = "Ring"
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0, 0, 0, 0)
	rs.border_color = PixelArt.ramp_color("sky", 4)
	rs.set_border_width_all(3)
	rs.set_corner_radius_all(40)
	_ring.add_theme_stylebox_override("panel", rs)
	_ring.size = Vector2(80, 26)
	_ring.position = FLOAT_REST + Vector2(-40 + 7, 18)
	_ring.visible = false
	pond.add_child(_ring)
	_line = Line2D.new()
	_line.width = 2.0
	_line.default_color = UiTheme.BONE_4
	pond.add_child(_line)
	_float = Control.new()
	_float.name = "Float"
	_float.size = Vector2(14, 26)
	pond.add_child(_float)
	var top := ColorRect.new()
	top.color = UiTheme.BLOOD_5
	top.size = Vector2(14, 12)
	_float.add_child(top)
	var bottom := ColorRect.new()
	bottom.color = UiTheme.BONE_5
	bottom.position = Vector2(0, 12)
	bottom.size = Vector2(14, 10)
	_float.add_child(bottom)
	var stem := ColorRect.new()
	stem.color = UiTheme.ASH_2
	stem.position = Vector2(6, -8)
	stem.size = Vector2(2, 8)
	_float.add_child(stem)
	_cue = UiTheme.title_label("!", 48, UiTheme.EMBER_5)
	_cue.name = "Cue"
	_cue.position = FLOAT_REST + Vector2(-8, -62)
	_cue.visible = false
	pond.add_child(_cue)
	_status = UiTheme.label("", 30, UiTheme.PARCHMENT, "bold")
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_status)
	_info = UiTheme.label(_info_text(), 24, UiTheme.DIM)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_info)
	var hint := UiTheme.label("%s  Hook     %s  Reel in" % [GameState.btn("interact"), GameState.btn("cancel")], 24, UiTheme.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)
	_animate()


## Bait on the hook, the reed rod, and the fish landed toward 153.
func _info_text() -> String:
	var parts: Array[String] = []
	parts.append("Bait on the hook" if bait else "No bait")
	if GameState.item_count(Fishing.ROD) > 0:
		parts.append(GameState.item_name(Fishing.ROD))
	if GameState.fishing_level() > 0:
		parts.append("Fishing %d" % GameState.fishing_level())
	parts.append("Landed %d of %d" % [GameState.fish_caught, Fishing.TARGET])
	return "   ·   ".join(parts)


## The float bobs while it waits, twitches at a nibble, sinks at the bite
## and lies still once the cast is over.
func _animate() -> void:
	var y := sin(_t * 3.2) * 2.5
	for n: float in nibbles:
		if _t >= n and _t < n + 0.18:
			y += 6.0
	if phase == "bite":
		y = 14.0 + sin(_t * 18.0) * 2.0
	elif phase == "done":
		y = 0.0
	_float.position = FLOAT_REST + Vector2(0, y)
	_float.modulate.a = 0.55 if phase == "bite" else 1.0
	_line.points = PackedVector2Array([Vector2(POND.x - 4, 0), _float.position + Vector2(7, -8)])
