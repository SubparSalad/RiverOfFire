extends Resource
## One skit: a short, optional party conversation the player chooses to
## watch (classic action JRPG "party chat"), saved as a resource file in
## res://data/skits/. When a skit's conditions hold, a prompt shows at the
## bottom left of the field; pressing the Skit button plays it as talking
## busts over the scene. Each plays once, and the flag "skit_<id>" records it.
## Lines are kept word for word in the game script (script/side/38-skits.md).
##
## The same resource, saved in res://data/cutaways/, is a cutaway: an
## optional "Meanwhile..." scene with other characters somewhere else (the
## classic JRPG's active-time event). It is offered the same way, opens on a
## card naming where it happens, plays over a painted backdrop instead of the
## scene, and its speakers need not be in the party. Seen flag
## "cutaway_<id>"; lines in script/side/39-cutaways.md.

## Must match the file name. The seen flag is "skit_" + id.
@export var id := ""
## The title shown on the prompt and over the busts.
@export var title := ""
## Where it can be offered: "town", "world" or "gates" (a scene's chatter
## place), or "" for anywhere.
@export var place := ""
## Party member ids who must all be in the party. Its speakers are drawn
## from them.
@export var members: Array = []
## Story flags that must all be set (GameState.flags, or one of the
## Skits.STATE names such as "boss_defeated" and "quest_done:<id>").
@export var requires: Array = []
## Story flags that must all be unset: the skit is no longer offered once
## any is set (it has been missed).
@export var forbids: Array = []
## The lines: [speaker name, line] or [speaker name, line, emote], where
## emote is "!", "?", "...", "sweat", "heart", "note" or "anger". Speakers
## use display names ("Rhys"); "" is narration.
@export var lines: Array = []
## Cutaways only: the card's line under "Meanwhile..." ("On the crane line").
@export var location := ""
## Cutaways only: the backdrop's light: "green" (the surface, the Life and
## Sky ramps), "dusk" (the surface at night), "below" (the realms: ember on
## ash) or "concord" (cold steel and gold).
@export var backdrop := "dusk"
## Offer order when several wait (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {
		"title": title, "place": place, "members": members.duplicate(), "requires": requires.duplicate(),
		"forbids": forbids.duplicate(), "lines": lines.duplicate(true), "order": order, "source": source,
		"location": location, "backdrop": backdrop,
	}
