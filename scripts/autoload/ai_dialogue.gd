extends Node
## Optional AI-written dialogue for NPCs and party banter, from the Claude API.
##
## Off by default. The player turns it on in the camp menu (Options) and gives
## an Anthropic API key there, or sets ANTHROPIC_API_KEY before starting the
## game. Every call has authored lines to fall back on: when the feature is
## off, the network is down, the request is slow, or the reply does not fit
## the rules below, the authored lines play instead and the game never waits
## more than a few seconds.
##
## The model only writes words. It cannot change game state: quests, items and
## story flags stay in the authored scripts.
##
## A note for the Steam release: a key typed into a shipped game sits in the
## player's settings file. For a public build, route these calls through a
## small server you control instead of shipping or asking for a key.

const API_URL := "https://api.anthropic.com/v1/messages"
const MODEL := "claude-opus-5-5"
const API_VERSION := "2026-10-21"
const TIMEOUT := 20.0
const MAX_LINES := 5
const MAX_CHARS := 240

## The rules the writing follows: the story bible's world, tone and voices.
const SYSTEM := """You write short in-game dialogue for "Requiem: The Ten Kings", a real-time action JRPG in the classic PS1-era tradition with a dark gothic look.

WORLD
- Centuries from now the Concord, a dazzling merchant federation of orbital cities (capital: Aurelion), rules the stars. The game reads it as Babylon the Great (Rev 17-18). Earth, called the Cradle, was abandoned and quarantined. Its survivors live in poor, literate, stubborn walled towns with medieval technology and hand-copied scripture. They call their faith the Way.
- Ten kings came down from the sky as blazing seraphs, promising to heal the land. They are men and women of the Concord hiding behind projected light. A true angel refuses worship (Rev 22:8-9); these seraphs demand it. Some towns kneel to them; others "test the spirits" (1 John 4:1).
- The town of Harrowmere, a town of the Way on the edge of the Dry River, was swallowed alive into the earth (Num 16:31-33): 412 living people taken down. The kings are herding them deeper as an offering. The party goes down through seven realms named in scripture to bring the living back. The dead cannot be brought back: the chasm cannot be crossed (Luke 16:26), and nobody ever pretends otherwise.
- Realm one is the Gates of Hades (Matt 16:18), bronze-black gates the height of a mountain under the Dry River, with a Concord drilling rig welded across them. Its king is Taddeus Gall, the Porter, warden of the Concord prisons, who fights from a crane rig and tries to force the gates shut. Locked doors here open when the party stands firm (Resolve), never by force. Enemies here: Concord warders, rig drones, and unclean spirits that wander "through waterless places" (Matt 12:43).
- Bethabara is a small town of the Way on the Dry River, a day's walk from the crater where Harrowmere was. Refugees from Harrowmere's outlying farms shelter there.

RULES OF THE SETTING
- The party's powers are gifts from God and prayer (healing, discernment, wisdom), never spells. Sorcery belongs to the enemy.
- Casting out spirits happens only "in the name of Jesus", in story scenes, never as a casual boast.
- No Dante: no circles of sin, no frozen lake, no Virgil. Satan does not rule hell. No pitchforks or horned devils. Nobody escapes hell; demons are not redeemed.
- The party never fights the souls of the dead.
- Scripture may be quoted briefly and accurately (a phrase or one verse). Do not invent verses.
- Small warmth in a huge dark: kindness, bread shared, jokes between friends. Grief is real and unsentimental.

VOICES
- Rhys Kade: Concord ensign who fell to the Cradle when the starship Daystar crashed. Polite, dry, understated; trusts authority too easily; believes in the Concord the way others believe in God and is slowly leaving it. Not yet a believer. Ilka calls him out when he is wrong. Uses Concord terms (rig, projector, ensign, fleet).
- Ilka Venn: 18, shepherd's daughter from Harrowmere; her little brother Tobin is among the swallowed. Quick, funny, blunt, quotes scripture from memory. Loyal to the bone and turns grief into anger at what God allows, but she does not doubt that God exists. Her gifts: healing, discernment, prophecy.
- Townsfolk of the Way speak plainly, with country turns of phrase. No modern slang.

FORMAT
- Return JSON matching the schema: a list of lines, each with a speaker and the spoken text.
- 2 to 4 lines unless told otherwise. Each line under 200 characters, one or two sentences.
- Use only the speakers you are given. Narration, if any, uses the empty speaker "".
- No stage directions in the text, no emoji, no markdown."""

const SCHEMA := {
	"type": "object",
	"properties": {
		"lines": {
			"type": "array",
			"items": {
				"type": "object",
				"properties": {
					"speaker": {"type": "string"},
					"text": {"type": "string"},
				},
				"required": ["speaker", "text"],
				"additionalProperties": false,
			},
		},
	},
	"required": ["lines"],
	"additionalProperties": false,
}

## What each NPC said last time, so they do not repeat themselves.
var _memory := {}
var last_error := ""


func is_enabled() -> bool:
	return bool(GameState.settings.get("ai_dialogue", false)) and api_key() != ""


func api_key() -> String:
	return String(GameState.settings.get("api_key", "")).strip_edges()


## Lines for an NPC conversation. `persona` describes who they are and what
## they know; `authored` is the fallback and a guide to the facts to keep.
func npc_lines(npc_id: String, persona: String, authored: Array) -> Array:
	var speaker := _main_speaker(authored)
	var speakers := [speaker, "Rhys", "Ilka", ""]
	var prompt := "The player talks to an NPC in %s.\n\nNPC: %s\n\n%s\n\n" % [_place(), persona, _state()]
	prompt += "Facts this conversation must keep (the authored version, for reference):\n%s\n\n" % _lines_text(authored)
	var said: Array = _memory.get(npc_id, [])
	if not said.is_empty():
		prompt += "Earlier, this NPC already said:\n%s\nSay something new this time, in the same spirit.\n\n" % "\n".join(said)
	prompt += "Write what %s says now (the first line must be theirs). Rhys or Ilka may answer in one line. Speakers allowed: %s." % [speaker, ", ".join(_quoted(speakers))]
	var lines := await _request(prompt, speakers)
	if lines.is_empty():
		return authored
	var mem: Array = _memory.get(npc_id, [])
	for l: Array in lines:
		if l[0] == speaker:
			mem.append(l[1])
	_memory[npc_id] = mem.slice(maxi(0, mem.size() - 6))
	return lines


## Party banter between Rhys and Ilka for a moment in the story.
func banter_lines(scene_id: String, situation: String, authored: Array) -> Array:
	var speakers := ["Rhys", "Ilka", ""]
	var prompt := "Rhys and Ilka talk while exploring %s.\n\nThe moment: %s\n\n%s\n\n" % [_place(), situation, _state()]
	prompt += "The authored version (keep its facts, you may change the words):\n%s\n\n" % _lines_text(authored)
	prompt += "Write 3 or 4 lines. Speakers allowed: \"Rhys\", \"Ilka\"."
	var lines := await _request(prompt, speakers)
	return authored if lines.is_empty() else lines


## A one-line check for the Options page.
func test_connection() -> String:
	if api_key() == "":
		return "No API key set."
	var lines := await _request("Ilka greets Rhys in the morning. One line. Speakers allowed: \"Ilka\".", ["Ilka"])
	return "Connected: \"%s\"" % lines[0][1] if not lines.is_empty() else "Failed: %s" % last_error


func _request(prompt: String, speakers: Array) -> Array:
	last_error = ""
	var body := {
		"model": MODEL,
		"max_tokens": 2000,
		"system": [{"type": "text", "text": SYSTEM, "cache_control": {"type": "ephemeral"}}],
		"messages": [{"role": "user", "content": prompt}],
		"output_config": {"effort": "low", "format": {"type": "json_schema", "schema": SCHEMA}},
		# If a safety classifier declines, the API retries on a fallback model.
		"fallbacks": "default",
	}
	var headers := PackedStringArray([
		"content-type: application/json",
		"x-api-key: " + api_key(),
		"anthropic-version: " + API_VERSION,
		"anthropic-beta: server-side-fallback-2026-07-01",
	])
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)
	var err := http.request(API_URL, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		last_error = "could not start the request (%d)" % err
		return []
	var res: Array = await http.request_completed
	http.queue_free()
	var result: int = res[0]
	var code: int = res[1]
	var raw: PackedByteArray = res[3]
	if result != HTTPRequest.RESULT_SUCCESS:
		last_error = "network error (%d)" % result
		return []
	var data: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if code != 200 or not data is Dictionary:
		last_error = "HTTP %d" % code
		if data is Dictionary and data.has("error"):
			last_error += ": " + str(data["error"].get("message", ""))
		push_warning("AIDialogue: " + last_error)
		return []
	if data.get("stop_reason", "") in ["refusal", "max_tokens"]:
		last_error = "stopped: " + str(data.get("stop_reason"))
		return []
	var text := ""
	for block: Dictionary in data.get("content", []):
		if block.get("type", "") == "text":
			text += String(block.get("text", ""))
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary or not parsed.get("lines") is Array:
		last_error = "reply was not valid JSON"
		return []
	return _validate(parsed["lines"], speakers)


## Keeps the reply inside the rules: known speakers, short lines, a few lines.
func _validate(raw: Array, speakers: Array) -> Array:
	var out: Array = []
	for item: Variant in raw:
		if not item is Dictionary:
			continue
		var sp := String(item.get("speaker", "")).strip_edges()
		var tx := String(item.get("text", "")).strip_edges()
		if tx == "" or not speakers.has(sp):
			last_error = "unexpected speaker '%s'" % sp
			return []
		if tx.length() > MAX_CHARS:
			tx = tx.substr(0, MAX_CHARS).rstrip(" ,;") + "..."
		out.append([sp, tx])
	if out.is_empty():
		last_error = "empty reply"
	return out.slice(0, MAX_LINES)


func _main_speaker(authored: Array) -> String:
	for l: Array in authored:
		if l[0] != "" and l[0] != "Rhys" and l[0] != "Ilka":
			return l[0]
	return "Ilka"


func _place() -> String:
	match GameState.location:
		"town":
			return "Bethabara, a green walled town of the Way on the Dry River, late on a golden afternoon"
		"world":
			return "the green valley of the Dry River, its stream running low between grassy banks"
	return "the cavern before the Gates of Hades, deep under the Dry River"


func _state() -> String:
	var s := "Current state: Resolve %d/100. Swallowed rescued so far: %d of 412." % [GameState.resolve, GameState.swallowed_rescued]
	if GameState.boss_defeated:
		s += " The party has beaten Taddeus Gall, the Porter, and held the Gates of Hades open; twelve of the swallowed came back alive."
	elif GameState.flags.get("met_porter", false):
		s += " The party has seen the Porter's seraph disguise but not beaten him yet."
	else:
		s += " The party has not yet gone down to the Gates."
	return s


static func _lines_text(lines: Array) -> String:
	var out: Array[String] = []
	for l: Array in lines:
		out.append("%s: %s" % [l[0] if l[0] != "" else "(narration)", l[1]])
	return "\n".join(out)


static func _quoted(a: Array) -> Array:
	var out: Array = []
	for s: String in a:
		out.append("\"%s\"" % s)
	return out
