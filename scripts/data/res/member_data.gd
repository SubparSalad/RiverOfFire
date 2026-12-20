extends Resource
## One party member (a lead or a companion), saved as a resource file in
## res://data/party/. GameState builds a member's starting stats from it.
## Level-up growth, Arts and AI tactics live in code; this file holds who
## they are and what they start with.

## Member id used everywhere ("rhys"). Must match the file name.
@export var id := ""
@export var name := ""
@export var title := ""
## In the party from a new game. Members who are not founding are recruits,
## met in the story (content scope, "Recruitment").
@export var founding := false
@export var hp := 200
@export var atk := 20
@export var defense := 8
@export var faith := 12
@export var speed := 6.0
## Size of the Arts pool: Vigor, or Battery for Rhys.
@export var vigor := 90
## Gifts of the Spirit known from the start (1 Cor 12:8-10) [S].
@export var gifts: Array = []
## "vigor" or "battery".
@export var art_resource := "vigor"
## Default AI tactic (combat spec, "AI tactics").
@export var tactic := "stay_back_support"
## Level and Ward pips on joining.
@export var level := 12
@export var ward_pips := 3
## Skill ranks they start with: skill id from data/skills/ -> rank (0 to 10).
@export var skills: Dictionary = {}
## Unspent SP on joining (story bible, "Layer 1: Skills").
@export var sp := 20
## Starting equipment: slot -> gear id from data/gear/.
@export var starting: Dictionary = {}
## File order (lower first): the party order of a new game.
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {
		"name": name, "title": title, "founding": founding, "hp": hp, "atk": atk, "def": defense,
		"faith": faith, "speed": speed, "vigor": vigor, "gifts": gifts.duplicate(), "art_resource": art_resource,
		"tactic": tactic, "level": level, "ward_pips": ward_pips, "starting": starting.duplicate(),
		"skills": skills.duplicate(), "sp": sp,
	}
