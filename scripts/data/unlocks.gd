extends RefCounted
## Unlock conditions shared by the codex and achievements: a short text
## rule checked against the run (GameState, passed in as `gs`). Several rules
## joined by commas must all hold; an empty rule always holds.
##
##   flag:<name>        a story flag is set (GameState.flags)
##   quest:<id>         the quest has started
##   quest_done:<id>    the quest is finished
##   member:<id>        the companion is in the party
##   defeated:<id>      a scripted fight (ENCOUNTERS) or a Unique was won
##   beaten:<kind>      an enemy kind has been beaten (flags.beaten_<kind>)
##   boss               the Porter is beaten
##   uniques:<n>        at least n Uniques beaten
##   rescued:<n>        at least n of the Swallowed rescued
##   denarii:<n>        at least n denarii on hand
##   fights:<n>         at least n random fights won, all areas together
##   steps:<n>          at least n metres walked
##   act:<n>            the story has reached act n

const KINDS := ["flag", "quest", "quest_done", "member", "defeated", "beaten", "boss",
	"uniques", "rescued", "denarii", "fights", "steps", "act"]


static func met(rule: String, gs: Object) -> bool:
	for part: String in rule.split(",", false):
		if not _one(part.strip_edges(), gs):
			return false
	return true


## True when every part of the rule names a known kind (the smoke test's
## content links run this on every file).
static func valid(rule: String) -> bool:
	for part: String in rule.split(",", false):
		var kind := part.strip_edges().get_slice(":", 0)
		if not KINDS.has(kind):
			return false
		if kind != "boss" and part.strip_edges().get_slice(":", 1) == "":
			return false
	return true


static func _one(part: String, gs: Object) -> bool:
	var kind := part.get_slice(":", 0)
	var arg := part.get_slice(":", 1)
	match kind:
		"flag":
			return bool(gs.flags.get(arg, false))
		"quest":
			return gs.quests.has(arg)
		"quest_done":
			return gs.quest_done(arg)
		"member":
			return gs.party.has(arg)
		"defeated":
			return bool(gs.defeated.get(arg, false)) or gs.uniques.get(arg, "") == "defeated"
		"beaten":
			return bool(gs.flags.get("beaten_" + arg, false))
		"boss":
			return gs.boss_defeated
		"uniques":
			var u := 0
			for k: String in gs.uniques:
				if gs.uniques[k] == "defeated":
					u += 1
			return u >= int(arg)
		"rescued":
			return int(gs.swallowed_rescued) >= int(arg)
		"denarii":
			return int(gs.denarii) >= int(arg)
		"fights":
			var n := 0
			for a: String in gs.area_fights:
				n += int(gs.area_fights[a])
			return n >= int(arg)
		"steps":
			return float(gs.steps_total) >= float(arg)
		"act":
			return int(gs.act) >= int(arg)
	return false
