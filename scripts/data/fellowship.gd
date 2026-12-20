extends RefCounted
## Fellowship scenes [G] (story bible, "Fellowship"; "they continued
## stedfastly ... in fellowship", Acts 2:42 [S]): data/fellowship/, id ->
## FellowshipData.to_dict(), in play order, and the rules for which scene
## plays where. Everything here reads the run from a dictionary
## (GameState.fellowship_state(): party, flags, act, lead, region), so it
## never touches GameState itself; GameState.play_fellowship() plays the
## scene, at Hosea's inn (scripts/town/town.gd) or at a camp rest by a world
## map waystone (scripts/world/world_map.gd).

const Content := preload("res://scripts/data/content.gd")

## The place of a scene that plays at a rest by an attuned world map waystone.
const CAMP := "camp"

static var SCENES: Dictionary = Content.table("fellowship")


## The other lead.
static func co_lead(lead: String) -> String:
	return "ilka" if lead == "rhys" else "rhys"


## Who a name in a scene is: "@lead" is the run's lead, "@co_lead" the
## other lead, anything else a member id. A scene whose pair already names
## the lead ("Ilka and the LEAD", on Ilka's route) gives "@lead" to the
## co-lead instead, so the other lead speaks.
static func who(id: String, token: String, state: Dictionary) -> String:
	var sc: Dictionary = SCENES.get(id, {})
	var lead := String(state.get("lead", "rhys"))
	var co := co_lead(lead)
	var named: Array = [String(sc.get("member", "")), String(sc.get("with", ""))]
	if token == "@lead":
		return co if named.has(lead) else lead
	if token == "@co_lead":
		return lead if named.has(co) else co
	return token


## The pair a scene is about, as member ids: [member, partner]. The partner
## is "" in a scene with one party member.
static func pair(id: String, state: Dictionary) -> Array[String]:
	var sc: Dictionary = SCENES.get(id, {})
	var a := who(id, String(sc.get("member", "")), state)
	var b := String(sc.get("with", ""))
	if b != "":
		b = who(id, b, state)
	var out: Array[String] = [a, b]
	return out


## True when a scene can play at this place now: not seen yet, its pair and
## the members it needs in the party, and its act, route, story flags and
## camp region all holding. A scene that sets none of these waits only for
## its pair, as the inn scenes always have.
static func can_play(id: String, place: String, state: Dictionary) -> bool:
	var sc: Dictionary = SCENES.get(id, {})
	if sc.is_empty() or String(sc.get("place", "")) != place:
		return false
	var flags: Dictionary = state.get("flags", {})
	if flags.get(id, false):
		return false
	var party: Array = state.get("party", [])
	var p := pair(id, state)
	if not party.has(p[0]) or (p[1] != "" and not party.has(p[1])):
		return false
	var needs: Array = sc.get("needs", [])
	for m: String in needs:
		if not party.has(m):
			return false
	var acts: Array = sc.get("acts", [])
	if not acts.is_empty() and not acts.has(int(state.get("act", 0))):
		return false
	var route := String(sc.get("route", ""))
	if route != "" and route != String(state.get("lead", "")):
		return false
	var requires: Array = sc.get("requires", [])
	for f: String in requires:
		if not flags.get(f, false):
			return false
	var region := String(sc.get("region", ""))
	return region == "" or region == String(state.get("region", ""))


## The first scene that can play at a place now (lowest order first), or "".
static func pick(place: String, state: Dictionary) -> String:
	for id: String in SCENES:
		if can_play(id, place, state):
			return id
	return ""


## Every scene at a place, in play order.
static func at(place: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in SCENES:
		if String(SCENES[id]["place"]) == place:
			out.append(id)
	return out


## A member's name in the dialogue box ("ys" -> "Ys").
static func speaker_name(member: String) -> String:
	return member.capitalize()


## A speaker as the dialogue box shows them: "@lead" and "@co_lead" become
## the lead's name; a name stays as it is.
static func named(id: String, speaker: String, state: Dictionary) -> String:
	if speaker.begins_with("@"):
		return speaker_name(who(id, speaker, state))
	return speaker


## Does a line's condition hold: "route:ilka" (the lead is Ilka) or
## "party:pell" (Pell is in the party)?
static func holds(cond: String, state: Dictionary) -> bool:
	var parts := cond.split(":")
	if parts.size() != 2:
		return false
	if parts[0] == "route":
		return String(state.get("lead", "")) == parts[1]
	if parts[0] == "party":
		var party: Array = state.get("party", [])
		return party.has(parts[1])
	return false


## A scene's lines for this run, each [speaker, text]: lines whose condition
## does not hold are left out, and the lead is named.
static func lines(id: String, state: Dictionary) -> Array:
	var sc: Dictionary = SCENES.get(id, {})
	var out: Array = []
	var all: Array = sc.get("lines", [])
	for line: Array in all:
		if line.size() > 2 and not holds(String(line[2]), state):
			continue
		out.append([named(id, String(line[0]), state), String(line[1])])
	return out


## A scene's responses for this run, each {label (the button), said (the
## chosen line as [speaker, text], or [] for an action), reply, speaker (the
## member who picked), affection ([a, b, amount] with member ids, "@all" for
## every member), resolve, harvest, flags}.
static func responses(id: String, state: Dictionary) -> Array:
	var sc: Dictionary = SCENES.get(id, {})
	var p := pair(id, state)
	var out: Array = []
	var choices: Array = sc.get("choices", [])
	for c: Dictionary in choices:
		var by := who(id, String(c.get("speaker", sc.get("chooser", "@lead"))), state)
		var text := String(c.get("text", ""))
		var spoken := bool(c.get("say", false))
		var by_name := speaker_name(by)
		var said: Array = []
		var label := text
		if spoken:
			said.append([by_name, text])
			label = "%s:  \"%s\"" % [by_name, text]
		var reply: Array = []
		var reply_lines: Array = c.get("reply", [])
		for line: Array in reply_lines:
			reply.append([named(id, String(line[0]), state), String(line[1])])
		var aff: Array = []
		var triples: Array = c.get("affection", [])
		for t: Array in triples:
			aff.append([_slot(String(t[0]), id, by, p, state), _slot(String(t[1]), id, by, p, state), int(t[2])])
		var set_flags: Array = c.get("flags", [])
		out.append({
			"label": label, "said": said, "reply": reply, "speaker": by, "affection": aff,
			"resolve": int(c.get("resolve", 0)), "harvest": int(c.get("harvest", 0)), "flags": set_flags.duplicate(),
		})
	return out


static func _slot(token: String, id: String, by: String, p: Array[String], state: Dictionary) -> String:
	if token == "@member":
		return p[0]
	if token == "@partner":
		return p[1]
	if token == "@chooser":
		return by
	return who(id, token, state)


## The closing line after a response, as the inn's first scene ends: who
## grew closer, and the Resolve it gave. "" when it gave neither.
static func closing_line(applied: Array, resolve: int) -> String:
	var ups: Array = []
	for t: Array in applied:
		if int(t[2]) > 0:
			ups.append(t)
	var parts := PackedStringArray()
	if ups.size() > 2:
		parts.append("The party grows closer.")
	else:
		for t: Array in ups:
			parts.append("%s and %s grow closer." % [speaker_name(String(t[0])), speaker_name(String(t[1]))])
	if resolve > 0:
		parts.append("Resolve +%d." % resolve)
	elif resolve < 0:
		parts.append("Resolve %d." % resolve)
	if parts.is_empty():
		return ""
	return "Fellowship  ·  " + " ".join(parts)
