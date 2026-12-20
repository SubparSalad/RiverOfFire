extends RefCounted
## Chatter: short lines the party trade while walking, and townsfolk who
## talk as you pass, shown in bubbles over their heads (classic JRPG field banter).
## All lines are [G], written in each speaker's voice from the story bible's
## cast table. Scripture quoted here is KJV with the reference beside it.
##
## An exchange is an Array of [member id, line]; it plays only when every
## member in it is in the party.

const Content := preload("res://scripts/data/content.gd")

## place -> exchanges, from res://data/chatter/<place>.tres (ChatterData).
static var PARTY: Dictionary = Content.chatter()

## Townsfolk mutter these as the party passes close: id -> lines, from the
## mutters field of each townsperson's file in res://data/npcs/<town>/.
static var TOWNSFOLK: Dictionary = Content.mutters()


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
