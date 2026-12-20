extends Resource
## One enemy kind (a Common enemy or a Unique), saved as a resource file in
## res://data/enemies/. Content.enemies() builds EnemyFighter.KINDS from them.
## Tiers (Veteran, Leader) are rules, not files: a formation names
## "warder@leader" and enemy_fighter.gd scales the base kind.

## Kind id used in formations, saves and quests. Must match the file name.
@export var id := ""
@export var name := ""
## concord, spirit, marked or beast (content scope, "Enemy classes").
@export var family := "concord"
## shooter, lunger, brute, caster or sprayer (see enemy_fighter.gd).
@export var ai := "lunger"
## Sprite sheet from PixelArt, or "" to use the id.
@export var sheet := ""
@export var hp := 100
@export var atk := 30
@export var defense := 0
@export var speed := 3.0
## Experience given when beaten.
@export var experience := 20
## Ward pips before a Break.
@export var pips := 1
## How high the sprite floats (0 stands on the ground).
@export var hover := 0.0
## Lungers only: lunge speed and wind-up ticks; 0 keeps the defaults.
@export var lunge_speed := 0.0
@export var windup := 0
## Drawn as a walking humanoid instead of a floating sprite.
@export var humanoid := false
## A named Unique (content scope, "Uniques"): its own tier, a bark at the
## start and at the end of the fight.
@export var unique := false
@export var tint := Color.WHITE
@export var start_line := ""
@export var end_line := ""
## A dungeon's boss (content scope, "Story dungeons"): its name is announced
## when the fight starts, and it never yields.
@export var boss := false
## A sprayer's telegraphed moves and their numbers (enemy_fighter.gd,
## _sprayer): {"foam": {"windup" ticks, "reach", "arc" degrees, "power",
## "ward", "burn" seconds the puddle lasts, "burn_power" per half second,
## "radius", "cooldown": [min, max]}, "stomp": {"windup", "reach", "power",
## "ward", "knockback"}, "rupture_breaks": the Break that ruptures its tanks,
## "rupture_damage": share of max HP the rupture costs it}.
@export var moves: Dictionary = {}
## Denarii dropped: [min, max].
@export var money: Array = [0, 0]
## Drops: [[material, item or gear id, chance 0..1], ...].
@export var drops: Array = []
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


## The dictionary shape enemy_fighter.gd has always read. Optional keys are
## left out when unset, so code that asks with get(key, default) keeps its default.
func to_dict() -> Dictionary:
	var d := {
		"name": name, "family": family, "ai": ai, "hp": hp, "atk": atk, "def": defense, "speed": speed,
		"exp": experience, "pips": pips, "hover": hover, "money": money.duplicate(true), "drops": drops.duplicate(true),
	}
	if sheet != "":
		d["sheet"] = sheet
	if lunge_speed > 0.0:
		d["lunge_speed"] = lunge_speed
	if windup > 0:
		d["windup"] = windup
	if humanoid:
		d["humanoid"] = true
	if unique:
		d["unique"] = true
	if tint != Color.WHITE:
		d["tint"] = tint
	if start_line != "":
		d["start"] = start_line
	if end_line != "":
		d["end"] = end_line
	if boss:
		d["boss"] = true
	if not moves.is_empty():
		d["moves"] = moves.duplicate(true)
	return d
