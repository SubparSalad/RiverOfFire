extends Node
## Local and online co-op players [G] (classic action JRPG structure: up to
## four players, each driving one party member in battle; outside battle
## player 1 walks the party alone).
##
## Player 1 always exists. While alone, player 1 reads every device, as a
## single-player game does. When another player joins, player 1 keeps the
## device they used last and the newcomer takes theirs; online players take a
## slot with the REMOTE device and the network layer (Net) feeds their input.
##
## Joining: while join_open is true (the battle sets it during a fight, the
## co-op lobby while it is shown), pressing Start (or F6 on the keyboard) on
## a device no player holds adds a player. Leaving goes through leave().

signal changed

const PilotInput := preload("res://scripts/coop/pilot_input.gd")
const MAX_PLAYERS := 4
## Player colours from the master palette (style guide): Bronze 5, Concord 4,
## Blood 5, Sulfur 4. No Life or Sky ramp, so they hold below the Gates.
const COLORS := ["DDBE7A", "3FA3B5", "C4492F", "B9AE2D"]

## Each player: {input: PilotInput, member: String (preferred party member,
## "" for any), peer: int (0 for this machine), name: String}.
var players: Array[Dictionary] = []
## Whether a Start press on a free device adds a player now.
var join_open := false
## The device player 1 used last, so they keep it when someone joins.
var last_device := PilotInput.KEYBOARD


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset()


## Back to one player reading every device.
func reset() -> void:
	players.clear()
	players.append(_make(PilotInput.ANY, 0, "Player 1"))
	changed.emit()


func _make(device: int, peer: int, pname: String) -> Dictionary:
	return {"input": PilotInput.new(device), "member": "", "peer": peer, "name": pname}


func count() -> int:
	return players.size()


func is_coop() -> bool:
	return players.size() > 1


static func color(player: int) -> Color:
	return Color.html(COLORS[clampi(player, 0, COLORS.size() - 1)])


func input(player: int):
	if player < 0 or player >= players.size():
		return null
	return players[player]["input"]


func device_of(player: int) -> int:
	var inp = input(player)
	return inp.device if inp else PilotInput.ANY


## The player holding a device, or -1. Player 1 in ANY mode holds the device
## they last used.
func player_with_device(device: int) -> int:
	for i in players.size():
		var d: int = players[i]["input"].device
		if d == device or (d == PilotInput.ANY and device == last_device):
			return i
	return -1


func device_name(device: int) -> String:
	match device:
		PilotInput.ANY:
			return "Any"
		PilotInput.KEYBOARD:
			return "Keyboard"
		PilotInput.REMOTE:
			return "Online"
	var n := Input.get_joy_name(device)
	return "Pad %d" % (device + 1) if n == "" else "Pad %d (%s)" % [device + 1, n]


## Adds a local player on a device. Returns the new player's index, or -1 if
## the device is taken or four players are in.
func join(device: int, pname: String = "") -> int:
	if players.size() >= MAX_PLAYERS or device == PilotInput.ANY:
		return -1
	if device != PilotInput.REMOTE and player_with_device(device) >= 0:
		return -1
	_pin_player_one(device)
	var i := players.size()
	players.append(_make(device, 0, pname if pname != "" else "Player %d" % (i + 1)))
	changed.emit()
	return i


## Adds a player on another machine (peer id from the network layer).
func join_remote(peer: int, pname: String = "") -> int:
	if players.size() >= MAX_PLAYERS:
		return -1
	_pin_player_one(PilotInput.REMOTE)
	var i := players.size()
	players.append(_make(PilotInput.REMOTE, peer, pname if pname != "" else "Player %d" % (i + 1)))
	changed.emit()
	return i


func player_for_peer(peer: int) -> int:
	for i in players.size():
		if players[i]["peer"] == peer:
			return i
	return -1


## Removes a player (never player 1). The rest move up a place.
func leave(player: int) -> void:
	if player <= 0 or player >= players.size():
		return
	players.remove_at(player)
	for i in range(1, players.size()):
		if players[i]["name"].begins_with("Player "):
			players[i]["name"] = "Player %d" % (i + 1)
	if players.size() == 1:
		players[0]["input"].device = PilotInput.ANY
	changed.emit()


func set_member(player: int, id: String) -> void:
	if player >= 0 and player < players.size():
		players[player]["member"] = id
		changed.emit()


## Player 1 stops reading every device once someone else joins: they keep the
## one they used last, or the keyboard if the newcomer took that.
func _pin_player_one(newcomer: int) -> void:
	var p1 = players[0]["input"]
	if p1.device != PilotInput.ANY:
		return
	var keep := last_device
	if keep == newcomer or keep == PilotInput.ANY:
		keep = PilotInput.KEYBOARD
		if newcomer == PilotInput.KEYBOARD:
			for pad: int in Input.get_connected_joypads():
				keep = pad
				break
	p1.device = keep


func _input(event: InputEvent) -> void:
	var dev := _device_of_event(event)
	# A Start press on a device nobody holds is a join, not a battle input.
	if join_open and dev != PilotInput.ANY and event.is_action_pressed("coop_join") \
			and player_with_device(dev) < 0 and players.size() < MAX_PLAYERS:
		join(dev)
		get_viewport().set_input_as_handled()
		return
	if dev != PilotInput.ANY and _is_real_press(event):
		last_device = dev
	for p: Dictionary in players:
		p["input"].feed(event)


func _process(_delta: float) -> void:
	for p: Dictionary in players:
		p["input"].poll()


static func _device_of_event(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton:
		return PilotInput.KEYBOARD
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device
	return PilotInput.ANY


static func _is_real_press(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return absf(event.axis_value) > 0.5
	return event.is_pressed()
