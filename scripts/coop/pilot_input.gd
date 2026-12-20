extends RefCounted
## One player's controls in a co-op battle [G] (design: content scope,
## "Co-op"; structure borrowed from classic action JRPGs where up to four
## pads each drive one party member).
##
## Godot's Input singleton answers for every device at once, so each player
## gets one of these instead. It reads only its own device:
##   ANY       player 1 when nobody else has joined: every device, exactly as
##             a single-player game reads Input (keyboard, any pad, actions
##             pushed by the tests).
##   KEYBOARD  the keyboard (and mouse buttons).
##   REMOTE    a player on another machine; the network layer fills it with
##             apply_remote().
##   0, 1, 2…  one joypad, by Godot's device id.
## Presses are kept in a queue (take_presses) rather than as "just pressed"
## flags, so a press and release that land between two frames are not lost.

const ANY := -1
const KEYBOARD := -2
const REMOTE := -3

## Battle actions a player can press. Movement is read as a vector.
const ACTIONS := [
	"attack", "backstep", "art_1", "art_2", "prayer_ring",
	"switch_prev", "switch_next", "switch_mod",
	"target_next", "target_prev", "target_nearest", "flee",
]
const MOVE := ["move_left", "move_right", "move_up", "move_down"]
const STICK_DEADZONE := 0.25

var device := ANY
var _held := {}
var _presses: Array[String] = []
var _remote_vector := Vector2.ZERO


func _init(dev: int = ANY) -> void:
	device = dev


func is_pad() -> bool:
	return device >= 0


## True when this event came from this player's device.
func accepts(event: InputEvent) -> bool:
	match device:
		ANY:
			return true
		REMOTE:
			return false
		KEYBOARD:
			return event is InputEventKey or event is InputEventMouseButton
		_:
			return (event is InputEventJoypadButton or event is InputEventJoypadMotion) \
				and event.device == device


## Called for every input event (by the Coop autoload). Axis actions are
## polled in poll() instead, because a stick sweeping from one side to the
## other never sends a "release" for the side it left.
func feed(event: InputEvent) -> void:
	if not accepts(event) or event is InputEventJoypadMotion:
		return
	if event is InputEventKey and event.is_echo():
		return
	for a: String in ACTIONS + MOVE:
		if not InputMap.has_action(a) or not event.is_action(a, true):
			continue
		var down := event.is_action_pressed(a, false, true)
		if down and not bool(_held.get(a, false)):
			_presses.append(a)
		_held[a] = down


## Called once a frame before the battle reads its players.
func poll() -> void:
	if device == REMOTE or device == KEYBOARD:
		return
	for a: String in InputSetup.AXES:
		if not (a in ACTIONS or a in MOVE):
			continue
		var down := false
		if device == ANY:
			down = Input.is_action_pressed(a)
		else:
			var axis: int = InputSetup.AXES[a][0]
			var sign_: float = InputSetup.AXES[a][1]
			down = Input.get_joy_axis(device, axis) * sign_ >= InputMap.action_get_deadzone(a)
		if down and not bool(_held.get(a, false)) and a in ACTIONS:
			_presses.append(a)
		_held[a] = down


## Presses since the last call, oldest first.
func take_presses() -> Array[String]:
	var out := _presses
	_presses = []
	return out


func clear() -> void:
	_presses.clear()


func pressed(action: String) -> bool:
	if device == ANY:
		return Input.is_action_pressed(action)
	return bool(_held.get(action, false))


## Movement, length 0..1.
func vector() -> Vector2:
	match device:
		ANY:
			return Input.get_vector("move_left", "move_right", "move_up", "move_down")
		REMOTE:
			return _remote_vector.limit_length(1.0)
	var v := Vector2(
		float(pressed("move_right")) - float(pressed("move_left")),
		float(pressed("move_down")) - float(pressed("move_up")))
	if device >= 0:
		var stick := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if stick.length() > STICK_DEADZONE:
			v += stick
	return v.limit_length(1.0)


## Names of the actions held now (for the network layer).
func held_actions() -> Array[String]:
	var out: Array[String] = []
	for a: String in ACTIONS:
		if pressed(a):
			out.append(a)
	return out


## A remote player's state as the network layer received it.
func apply_remote(move: Vector2, held: Array, presses: Array) -> void:
	_remote_vector = move
	_held.clear()
	for a in held:
		_held[String(a)] = true
	for a in presses:
		if String(a) in ACTIONS:
			_presses.append(String(a))
