extends Resource
## One Fellowship scene (story bible, "Fellowship"), saved as a resource file
## in res://data/fellowship/. A scene plays once, at its place, when both of
## its members are in the party; if several are waiting, the lowest order
## plays first. Its lines are kept word for word in the game script (the
## source tag names the scene there). Act I scenes (F-01 onward in
## script/fellowship/32-fellowship.md) add conditions and a choice of
## responses; scripts/data/fellowship.gd reads them, and
## GameState.play_fellowship() plays them.

## The story flag set when it has played ("fellowship_inn"). Saves keep it,
## so it never changes. Must match the file name.
@export var id := ""
## Where it plays: "bethabara_inn" (a rest at Hosea's inn), "camp" (a rest
## at an attuned world map waystone), or another town's inn or a dungeon
## ("ashgate_inn", "kinneret_inn", "daystar_wreck"), which plays it once
## that place is built.
@export var place := "bethabara_inn"
## The pair it is about. Both must be in the party. Either may be "@lead"
## (the lead the player chose) or "@co_lead" (the other one); a "@lead" in a
## scene that names the lead plays as the co-lead. partner is "" when only
## one party member is in the scene (Ilka alone, or the lead and a townsperson).
@export var member := ""
@export var partner := ""
## Affection gained between the pair, and Resolve for the party, when it
## plays. A scene with choices keeps these at 0 and gives what the choice gives.
@export var affection := 3
@export var resolve := 0
## What is happening, for the optional AI dialogue (AIDialogue.banter_lines).
@export_multiline var situation := ""
## The authored lines: [speaker, line]; "" is narration, "@lead" and
## "@co_lead" are named at play time. A third entry makes the line
## conditional: "route:ilka" (the lead is Ilka) or "party:pell" (Pell is in
## the party), as the script's {Ilka route} and {If Pell} blocks.
@export var lines: Array = []
## Play order when several scenes wait (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"

## When it may play. Left empty, the scene waits only for its pair, as the
## inn scenes always have.
## The story acts it plays in (GameState.act); empty is any act.
@export var acts: Array = []
## "rhys" or "ilka" for a scene on one lead's route; "" on either.
@export var route := ""
## More members who must be in the party (a whole-party scene).
@export var needs: Array = []
## Story flags that must be set first: the chapter scene it follows, or the
## system that opens it (a Sabbath camp, the first Lost Coin).
@export var requires: Array = []
## A camp scene's world map region (data/regions/): it plays only at that
## region's waystone. "" is any camp.
@export var region := ""

## The responses, picked by chooser (a member id or "@lead"). Each is
## {text, say (true when it is a spoken line), speaker (who says or does it),
## reply ([speaker, line] after it), affection ([a, b, amount] triples:
## "@member" and "@partner" are the scene's pair, "@chooser" the one who
## picked, "@all" every member), resolve, harvest, flags (story flags set,
## for what the build cannot give yet: an item, a planted secret)}.
@export var chooser := "@lead"
@export var choices: Array = []


func to_dict() -> Dictionary:
	return {
		"place": place, "member": member, "with": partner, "affection": affection, "resolve": resolve,
		"situation": situation, "lines": lines.duplicate(true),
		"acts": acts.duplicate(), "route": route, "needs": needs.duplicate(), "requires": requires.duplicate(),
		"region": region, "chooser": chooser, "choices": choices.duplicate(true),
	}
