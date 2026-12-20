extends Resource
## A realm king's fight numbers (combat spec, "Bosses"), saved as a resource
## file in res://data/bosses/. docs/design/tuning.md compares them with other
## games of the genre. Moves, barks and AI stay in the king's script; this
## file holds what a tuning pass changes. Times are seconds unless they say
## ticks (60 a second).

## The king's id ("gall"). Must match the file name.
@export var id := ""
@export var name := ""
@export var title := ""
@export var hp := 1800
@export var atk := 34
@export var defense := 6
@export var speed := 1.9
## Ward pips before a Break.
@export var pips := 10
@export var experience := 600
## Share of knockback he shrugs off (0 to 1).
@export var poise := 0.85

@export_group("Radiance")
## How long the seraph disguise stays broken after Discernment exposes him.
@export var expose_time := 25.0

@export_group("Pace")
## Time between moves, (min, max), one per phase.
@export var beat := PackedVector2Array([Vector2(1.8, 2.8), Vector2(1.4, 2.2), Vector2(1.0, 1.6)])
## Wind-up of the hook in ticks, (min, max); the chain winds up 80% as long.
## The red flash still comes exactly 12 ticks before the hit.
@export var windup := Vector2i(44, 62)
## Phase 3 moves and winds up this much faster.
@export var phase3_haste := 1.2

@export_group("Shut the Gates")
## Time to the first haul, and between hauls, one per phase.
@export var shut_first := 10.0
@export var shut_interval := PackedFloat32Array([24.0, 20.0, 16.0])
## How long he hauls on the rig before the gates slam.
@export var shut_channel := 4.5
## Hits that hold the gates open during a haul, one per phase.
@export var shut_hits := PackedInt32Array([6, 7, 8])
## A new phase brings the next haul at least this close.
@export var shut_phase_cap := 6.0
## The slam on the whole party when the gates shut (cannot be countered).
@export var slam_power := 2.6
@export var slam_knockback := 3.0
@export var slam_stun := 0.6
@export var slam_ward := 80.0

@export_group("Hook Swing")
## He weighs the hook when the target is this close, aimed at whoever stands near.
@export var hook_notice := 5.5
@export var hook_reach := 4.6
## Width of the sweep in degrees.
@export var hook_arc := 170.0
@export var hook_power := 1.3
@export var hook_knockback := 5.0
@export var hook_stun := 0.45
@export var hook_ward := 35.0
@export var hook_cooldown := 1.5

@export_group("Chain Hook")
@export var chain_power := 1.0
@export var chain_stun := 0.5
@export var chain_ward := 50.0
@export var chain_speed := 24.0
## He only chains members at least this far away.
@export var chain_min_range := 4.0
## Cooldown, one per phase.
@export var chain_cooldown := PackedFloat32Array([5.0, 5.0, 3.5])

@export_group("")
## Story source tag (CLAUDE.md rule 1).
@export var source := "[G]"
