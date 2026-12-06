# Combat tuning: how our numbers compare

This note records why the combat numbers are what they are. Use the smoke
test's `BALANCE:` line before and after any change, and update this file in
the same PR.

## What we compared against

| Game | Mechanic | What it teaches |
|---|---|---|
| Tales of Arise | AG (Arte Gauge) refills on its own, more slowly while you keep attacking; a Boost Attack or Boost Strike refills it in a burst | Resources should reward breathing room and reward the defensive/team tool with a big refill |
| Star Ocean: The Second Story R | Break gauge on bosses; Just Counter on a timed dodge; Arts cost MP with no cooldown | A boss should open up when you work its gauge, and a perfect dodge should pay back |
| Diablo IV | Barbarian Fury and Druid Spirit are built by basic attacks; Sorcerer Mana and Rogue Energy regenerate over time; Evade on a short cooldown | Two resource styles feel different: "generator" (hit to fill) and "regenerator" (wait to fill) |
| Monster Hunter / Souls-likes | Telegraphed boss moves, punish windows of 2 to 4 seconds, healing items behind a shared timer | Read the tell, then punish; healing must cost tempo |

## What we chose

### Vigor (Ilka, the Shepherd): a regenerator, like Arise's AG

| Value | Setting | Effect |
|---|---|---|
| Base regen | 5.0 per s (`REGEN_VIGOR`) | |
| Idle or moving | x1.5 = 7.5 per s | A full 100 pool in about 13 s of not swinging |
| Attacking, casting an Art | x0.5 = 2.5 per s | Spamming drains you; spacing refills you |
| Landed basic hit | +2 (`HIT_GAIN`) | A small reward for staying in |
| Stand Firm (perfect backstep) | +35% of max, +45% when below 30% HP | The big refill, like Arise's boost attack |

An Art costs 10 to 14, so one Art equals about 1.5 to 2 s of rest. This is
close to Arise's rhythm of 3 to 4 artes per chain, then a short breath.

### Battery (Rhys, the Concord Ensign): a generator, like Diablo IV's Fury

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
| Arts | No cooldown, resource only | SO2R, Arise | The resource is the limiter; cooldowns on top feel like double taxation |
| Gift: Healing | 8 s, plus Prayer cost | D4 core heal skills 8 to 12 s | Usable in every punish window but not spammable |
| Gift: Laying on of Hands | 20 s | Arise Cure-type artes, D4 ultimates 20 to 50 s | The big heal is a decision |
| Gift: Discernment | 15 s | | Reveals a disguised foe; once per wave in practice |
| Gift: Wisdom | 20 s | | Party buff; once per boss phase window |
| Shared item timer (AI) | 6 s | Souls-like item lock, MH drinking animation | Healing items cost tempo, so the AI cannot chain potions |
| Sling (ranged basic) | 0.5 s | D4 basic skills, no cooldown but an animation | Matches a basic attack cadence |
| Backstep / Stand Firm | Animation lock (22 ticks), 10-tick perfect window (1/6 s) | Arise perfect evade around 0.2 s; SO2R Just Counter | Generous enough on a pad at 60 fps, strict enough to feel earned |

### The Porter (first boss)

| Value | Setting | Comparable |
|---|---|---|
| Wind-up of each big move | 0.73 to 1.03 s (44 to 62 ticks) | Souls-like boss telegraphs, 0.6 to 1.2 s |
| Time between moves | 1.8 to 2.8 s, then 1.4 to 2.2 s, then 1.0 to 1.6 s as phases advance | Escalation per phase, as in Arise and SO2R bosses |
| Break (Ward) window | 25 s exposed after a Break | SO2R Break; Arise "Boost Strike" setup |
| Fight length | About 4 to 5 minutes for the AI-only probe | A first story boss in Arise runs 3 to 6 minutes |

## How to change a number

1. Run the smoke test and note the `BALANCE:` line.
2. Change the constant and this table together.
3. Run it again. A first-boss change should keep the AI-only probe winning
   with 30% to 70% party HP left. Below that it is too hard for a player who
   is learning; above that the boss teaches nothing.
