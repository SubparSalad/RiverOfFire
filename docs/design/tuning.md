# Combat tuning: how our numbers compare

This note records why the combat numbers are what they are. Use the smoke
test's `BALANCE:` line before and after any change, and update this file in
the same PR.

## What we compared against

We compared genre archetypes, not named games, so this file stays free of
other games' trademarks.

| Archetype | Mechanic | What it teaches |
|---|---|---|
| Modern action JRPG | A technique gauge refills on its own, more slowly while you keep attacking; a team strike or perfect dodge refills it in a burst | Resources should reward breathing room and reward the defensive/team tool with a big refill |
| Classic action JRPG, modern remaster | Break gauge on bosses; a counter on a perfectly timed dodge; special moves cost MP with no cooldown | A boss should open up when you work its gauge, and a perfect dodge should pay back |
| Modern isometric action RPG | Some classes build their resource with basic attacks, others regenerate it over time; a dodge on a short cooldown | Two resource styles feel different: "generator" (hit to fill) and "regenerator" (wait to fill) |
| Boss-focused action games | Telegraphed boss moves, punish windows of 2 to 4 seconds, healing items behind a shared timer or a drinking animation | Read the tell, then punish; healing must cost tempo |

## What we chose

### Vigor (Ilka, the Shepherd): a regenerator, like a modern action JRPG's technique gauge

| Value | Setting | Effect |
|---|---|---|
| Base regen | 5.0 per s (`REGEN_VIGOR`) | |
| Idle or moving | x1.5 = 7.5 per s | A full 100 pool in about 13 s of not swinging |
| Attacking, casting an Art | x0.5 = 2.5 per s | Spamming drains you; spacing refills you |
| Landed basic hit | +2 (`HIT_GAIN`) | A small reward for staying in |
| Stand Firm (perfect backstep) | +35% of max, +45% when below 30% HP | The big refill, like a modern action JRPG's team strike |

An Art costs 10 to 14, so one Art equals about 1.5 to 2 s of rest. This is
close to the modern action JRPG rhythm of 3 to 4 techniques per chain, then a short breath.

### Battery (Rhys, the Concord Ensign): a generator, like an isometric action RPG's rage resource

| Value | Setting | Effect |
|---|---|---|
| Base regen | 1.5 per s (`REGEN_BATTERY`) | A trickle so he is never fully locked out |
| Idle or moving | x1.5 = 2.25 per s | |
| Attacking | x0.5 = 0.75 per s | |
| Landed basic hit | +6 (`BATTERY_HIT_GAIN`) | Two hits fund an Art; the basic combo is the engine |
| Stand Firm | Same as Vigor | |

The two styles make the two members play differently: Rhys wants to be in
the boss's face, Ilka wants to step out and pray.

### Cooldowns

| Thing | Ours | Comparable | Reason |
|---|---|---|---|
| Arts | No cooldown, resource only | Classic and modern action JRPGs | The resource is the limiter; cooldowns on top feel like double taxation |
| Gift: Healing | 8 s, plus Prayer cost | Isometric action RPG core heals, 8 to 12 s | Usable in every punish window but not spammable |
| Gift: Laying on of Hands | 20 s | Action JRPG big heals; action RPG ultimates 20 to 50 s | The big heal is a decision |
| Gift: Discernment | 15 s | | Reveals a disguised foe; once per wave in practice |
| Gift: Wisdom | 20 s | | Party buff; once per boss phase window |
| Shared item timer (AI) | 6 s | Boss-focused action games' item lock and drinking animation | Healing items cost tempo, so the AI cannot chain potions |
| Sling (ranged basic) | 0.5 s | Action RPG basic skills, no cooldown but an animation | Matches a basic attack cadence |
| Backstep / Stand Firm | Animation lock (22 ticks), 10-tick perfect window (1/6 s) | Modern action JRPG perfect evade around 0.2 s; the classic perfect-dodge counter | Generous enough on a pad at 60 fps, strict enough to feel earned |

### The Porter (first boss)

| Value | Setting | Comparable |
|---|---|---|
| Wind-up of each big move | 0.73 to 1.03 s (44 to 62 ticks) | Boss-focused action game telegraphs, 0.6 to 1.2 s |
| Time between moves | 1.8 to 2.8 s, then 1.4 to 2.2 s, then 1.0 to 1.6 s as phases advance | Escalation per phase, as in action JRPG bosses |
| Radiance broken | 25 s exposed after Discernment | The classic Break gauge; a modern team-strike setup |
| Fight length | About 4 to 5 minutes for the AI-only probe | A first story boss in a modern action JRPG runs 3 to 6 minutes |

## How to change a number

1. Run the smoke test and note the `BALANCE:` line.
2. Change the number and this table together. Combat constants live in the
   scripts under `scripts/battle/`; a king's numbers live in his file under
   `data/bosses/` (the Porter: `data/bosses/gall.tres`).
3. Run it again. A first-boss change should keep the AI-only probe winning
   with 30% to 70% party HP left. Below that it is too hard for a player who
   is learning; above that the boss teaches nothing.

## Roster: how enemy and boss numbers scale with level

The slice's enemies were tuned by hand around level 12. Every roster enemy
(`data/enemies/`, Bestiary group) starts from one of eight archetypes at
level 12 and grows like the party's own stat (combat spec, "Growth curves"),
so a fight takes about as many hits at any level. `Bestiary.scale()` holds
the same curve.

| Archetype | HP | ATK | DEF | Ward pips | EXP | Modelled on |
|---|---|---|---|---|---|---|
| Swarm | 70 | 26 | 1 | 1 | 16 | the slice's locust |
| Skirmisher | 110 | 30 | 2 | 1 | 22 | jackal |
| Spirit | 140 | 38 | 3 | 1 | 35 | unclean spirit |
| Shooter | 170 | 34 | 6 | 2 | 40 | rig drone |
| Caster | 200 | 36 | 6 | 2 | 50 | inquisitor |
| Brute | 260 | 40 | 10 | 3 | 45 | warder |
| Heavy (elite) | 360 | 44 | 14 | 4 | 70 | |
| Captain | 420 | 44 | 12 | 5 | 95 | combat spec: Captains have 4 to 6 pips |

| Number | Growth from level 12 to level L |
|---|---|
| HP, ATK, DEF | party stat at L divided by party stat at 12 |
| EXP | (L / 12) ^ 2.3, the exponent of the EXP curve |
| Money | L / 12 |
| Ward pips, speed | do not grow |

Bosses start from the Porter (1800 HP, 34 ATK, 600 EXP at level 14, which is
1607 HP at level 12) and multiply HP by kind: mid-boss 0.5, king 1.0, raid
giant 2.2, unwinnable 5.0. Ward: mid-boss 6 pips, king 10, giant 12.
