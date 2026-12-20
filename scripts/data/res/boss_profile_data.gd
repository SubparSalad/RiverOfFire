extends Resource
## One boss of the full game (content scope, "Dungeons and bosses" and "Raid
## enemies"; story bible, "The Ten Horns"), saved as a resource file in
## res://data/boss_roster/. Content.boss_roster() reads them all.
##
## This is the design sheet an act thread builds a fight from: numbers,
## phases, moves with their telegraphs, the fight's rule, drops and the
## bestiary page. A boss with a script of its own (the Porter) keeps its
## tuning in data/bosses/<tuning>.tres, and its profile here must agree with
## it (the smoke test checks). Times are seconds unless they say ticks (60 a
## second). Numbers follow docs/design/tuning.md, "Roster".

## Boss id. Must match the file name.
@export var id := ""
@export var name := ""
## Seraph title for kings, or a short epithet.
@export var title := ""
## king, uprooted, mid, raid, optional, final, superboss, fallen or unwinnable.
@export var kind := "mid"
## opening, I, II, III, IV or optional.
@export var act := ""
## The dungeon or region it is fought in, as the content scope names it.
@export var place := ""
## The data/places id, when that place exists as a file yet ("" otherwise).
@export var place_id := ""
## concord, spirit, marked or beast (combat spec, "Enemy factions").
@export var family := "concord"
@export var level := 1
@export var hp := 1800
@export var atk := 34
@export var defense := 6
@export var speed := 1.9
## Ward pips before a Break (kings 8 to 12).
@export var pips := 10
@export var experience := 600
## Share of knockback it shrugs off (0 to 1).
@export var poise := 0.85
## Fights in a seraph disguise until Discernment exposes it (combat spec,
## "Discernment and the kings' disguises").
@export var radiance := false
## How the fight ends: defeat, survive, escape, spare or lose (scripted loss).
@export var win := "defeat"
## For win = survive or escape: how long the party must last.
@export var survive_time := 0.0
## The data/bosses/<id>.tres file a scripted fight reads its numbers from.
@export var tuning := ""
## The fight's one rule, in a sentence.
@export_multiline var gimmick := ""
## Phases: [{"at": share of HP left when it starts (1.0 first), "note": what
## changes, "adds": [enemy ids that join]}, ...].
@export var phases: Array = []
## Moves: [{"id", "name", "kind" (melee, sweep, lunge, projectile, beam,
## area, grab, channel, summon, buff, heal, steal), "power" (x ATK), "ward",
## "windup" (ticks), "counter" (Stand Firm works; grabs never), "phase"
## (first phase it is used in, from 1), "note"}, ...].
@export var moves: Array = []
## Enemy ids that fight beside it.
@export var adds: Array = []
@export var weak: Array = []
@export var resist: Array = []
@export var inflicts: Array = []
## Denarii dropped: [min, max].
@export var money: Array = [0, 0]
## Drops: [[material, item or gear id, chance 0..1], ...]. Story rewards that
## are not items yet (an ultimate weapon) are named in reward instead.
@export var drops: Array = []
## What beating it gives that is not loot yet: a weapon to be made, a key, a
## recipe, a flag.
@export var reward := ""
@export var start_line := ""
@export var end_line := ""
@export_multiline var lore := ""
## File order (lower first).
@export var order := 0
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "title": title, "kind": kind, "act": act, "place": place, "place_id": place_id,
		"family": family, "level": level, "hp": hp, "atk": atk, "def": defense, "speed": speed, "pips": pips,
		"exp": experience, "poise": poise, "radiance": radiance, "win": win, "survive_time": survive_time,
		"tuning": tuning, "gimmick": gimmick, "phases": phases.duplicate(true), "moves": moves.duplicate(true),
		"adds": adds.duplicate(), "weak": weak.duplicate(), "resist": resist.duplicate(),
		"inflicts": inflicts.duplicate(), "money": money.duplicate(), "drops": drops.duplicate(true),
		"reward": reward, "start": start_line, "end": end_line, "lore": lore, "source": source,
	}
