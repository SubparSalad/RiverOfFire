extends RefCounted
## The camp menu's Co-op page [G] (also opened from the title screen): who is
## playing, on which device, which member each would like to fight as, and
## Leave. While it is shown, Start on a free controller (F6 on the keyboard)
## joins, as it does in a fight.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")


## Fills content with the page. Call again (rebuild) when Coop changes.
static func build(content: Control) -> void:
	content.add_child(UiTheme.label(
		"Up to four players fight together, each driving one party member. "
		+ "Player 1 walks the party between battles.", 26, UiTheme.DIM))
	var hint := UiTheme.label(
		"Press Start on another controller (F6 on the keyboard) to join, here or during a fight.",
		26, UiTheme.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)
	for i in Coop.count():
		content.add_child(_player_row(i))


static func _player_row(i: int) -> Control:
	var p: Dictionary = Coop.players[i]
	var row := HBoxContainer.new()
	row.name = "CoopPlayer%d" % (i + 1)
	row.add_theme_constant_override("separation", 18)
	var dev: int = Coop.device_of(i)
	var tag := UiTheme.label("P%d  ◆  %s" % [i + 1, Coop.device_name(dev)], 30, Coop.color(i))
	tag.custom_minimum_size = Vector2(360, 0)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tag)
	var pick := UiTheme.button(_member_text(i), 30)
	pick.name = "Member"
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.pressed.connect(func() -> void:
		var choices: Array = [""]
		choices.append_array(GameState.party_order)
		var cur: String = p["member"]
		var next: String = choices[(choices.find(cur) + 1) % choices.size()]
		Coop.set_member(i, next)
		Sfx.play("tick"))
	row.add_child(pick)
	if i > 0:
		var leave := UiTheme.button("Leave", 30)
		leave.name = "Leave"
		leave.pressed.connect(func() -> void:
			Coop.leave(i)
			Sfx.play("scrape", 1.2, -8.0))
		row.add_child(leave)
	return row


static func _member_text(i: int) -> String:
	var id: String = Coop.players[i]["member"]
	if i == 0 and id == "":
		return "Fights as:  the leader"
	if id == "" or not GameState.party.has(id):
		return "Fights as:  first free member"
	return "Fights as:  %s" % GameState.party[id]["name"]
