extends Control
## The skit prompt: while a skit is on offer (scripts/data/skits.gd) a small
## plate at the bottom left says so, with the button that plays it, the way
## party chat is offered in classic action JRPGs. It never shows during
## dialogue, menus, scene changes or while the scene is busy, and it never
## plays a skit by itself.

const Skits := preload("res://scripts/data/skits.gd")
const SkitPlayer := preload("res://scripts/ui/skit_player.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")

## The scene's chatter place: "town", "world" or "gates".
var place := "town"
## Returns true while the scene is busy (its own events, fights, exits).
var busy_fn := Callable()
## The skit on offer now ("" when none).
var offered := ""
## True while a skit plays.
var playing := false

var _check := 0.0
var _plate: PanelContainer
var _text: Label


func setup(where: String, busy: Callable = Callable()) -> void:
	place = where
	busy_fn = busy
	name = "SkitPrompt"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = PanelContainer.new()
	_plate.add_theme_stylebox_override("panel", UiTheme.frame("plate"))
	_plate.anchor_left = 0.0
	_plate.anchor_top = 1.0
	_plate.anchor_bottom = 1.0
	_plate.offset_left = 36
	_plate.offset_top = -214
	_plate.offset_bottom = -166
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate.visible = false
	add_child(_plate)
	_text = UiTheme.label("", 26, UiTheme.PARCHMENT, "bold")
	_text.name = "SkitPromptText"
	_plate.add_child(_text)


func _blocked() -> bool:
	if playing or not GameState.can_interact():
		return true
	return busy_fn.is_valid() and bool(busy_fn.call())


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.4
		refresh()
	if _plate.visible:
		_plate.modulate.a = 0.82 + 0.18 * sin(Time.get_ticks_msec() / 260.0)


## Looks again for a skit on offer and updates the plate.
func refresh() -> void:
	var was := offered
	offered = "" if _blocked() else Skits.available(GameState, place)
	_plate.visible = offered != ""
	if offered != "":
		_text.text = "◆  %s: %s     %s" % ["Meanwhile" if Skits.is_cutaway(offered) else "Skit", Skits.entry(offered)["title"], GameState.btn("skit")]
		if was != offered:
			Sfx.play("tick", 1.6, -12.0)


func _unhandled_input(event: InputEvent) -> void:
	if offered == "" or _blocked() or not event.is_action_pressed("skit"):
		return
	get_viewport().set_input_as_handled()
	play_offered()


## Plays the skit on offer, if any. Await it.
func play_offered() -> void:
	if offered == "" or playing:
		return
	var id := offered
	playing = true
	_plate.visible = false
	await SkitPlayer.play(self, id)
	playing = false
	offered = ""
	refresh()
