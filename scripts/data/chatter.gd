extends RefCounted
## Chatter: short lines the party trade while walking, and townsfolk who
## talk as you pass, shown in bubbles over their heads (classic JRPG field banter).
## All lines are [G], written in each speaker's voice from the story bible's
## cast table. Scripture quoted here is KJV with the reference beside it.
##
## An exchange is an Array of [member id, line]; it plays only when every
## member in it is in the party.

const PARTY := {
	"town": [
		[["ilka", "Fig trees. I'd forgotten what they smell like."], ["rhys", "Like something that isn't burning."]],
		[["rhys", "Everyone here keeps feeding us."], ["ilka", "That's what towns of the Way do, Rhys. Eat the bread."]],
		[["pell", "Can I take the well apart? Just to look. I'll put it back."], ["ilka", "No."]],
		[["pell", "Why do people kneel to lights? Lights don't even have knees."]],
		[["tamsin", "Too many walls. Too few ways out."]],
		[["tamsin", "Your Concord built that crater rig, Ensign."], ["rhys", "...I know."]],
	],
	"world": [
		[["ilka", "Stay off the riverbed. Things wait in dry places."], ["rhys", "Is that scripture or shepherding?"], ["ilka", "Both. Matthew twelve, forty-three."]],
		[["rhys", "The grass out here moves like a sea."], ["ilka", "You've never seen a sea that wasn't out a window."]],
		[["ilka", "Ninety and nine on the hills. You always go after the one."]],
		[["rhys", "My boots were built for ship decks."], ["ilka", "Then walk like the deck's moving. It helps."]],
		[["pell", "If I find a drone that still flies, I'm keeping it."], ["rhys", "If you find a drone that still flies, we're running."]],
		[["pell", "Question. Do jackals have names? The big ones should."]],
		[["tamsin", "Jackal sign. Fresh. Walk softer."]],
		[["tamsin", "Wind's from the crater. Smell it."], ["ilka", "Iron and smoke."], ["tamsin", "And something old."]],
	],
	"gates": [
		[["ilka", "\"Yea, though I walk through the valley of the shadow of death...\" (Ps 23:4)"], ["rhys", "\"...I will fear no evil.\" Keep going."]],
		[["rhys", "That hum again. A generator, somewhere ahead."]],
		[["ilka", "Tobin? ...No. Just the stone settling."]],
		[["pell", "It's hot. Why is it hot? Rocks shouldn't be hot."], ["rhys", "These ones are."]],
		[["tamsin", "Nothing lives down here that wants us to."]],
		[["rhys", "Stay where I can see you."], ["ilka", "Says the man in the shiny coat."]],
	],
}

## Townsfolk mutter these as the party passes close.
const TOWNSFOLK := {
	"miriam": ["Mind the steps, child.", "The waystones. Don't forget the waystones."],
	"hosea": ["Soup's on!", "Hayloft's full again..."],
	"lydia": ["Bread! Balm! Lamp oil!", "Purple cloth, finest on the river."],
	"bram": ["Ninety-nine... ninety-nine...", "Mam'll be home soon."],
	"joss": ["...shouldn't have welded it.", "Keep your voice down."],
	"ezra": ["Holy, holy...", "It's still shining."],
	"pell": ["Scrap. Need scrap.", "This bit goes... there."],
}


## The exchanges for a place that the current party can play.
static func exchanges(place: String, party: Array) -> Array:
	var out: Array = []
	for ex: Array in PARTY.get(place, []):
		var ok := true
		for line: Array in ex:
			if not party.has(line[0]):
				ok = false
				break
		if ok:
			out.append(ex)
	return out
