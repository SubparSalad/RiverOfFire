# Arts and gifts

**Arts** are personal techniques paid from Vigor (Rhys's from his Concord Battery). **Gifts** are prayers paid from the party's shared Prayer meter, in Petitions of 100. The two economies never compete.

## Arts in the current build ✅

Each character has two Art slots (LB and RB). Each slot holds a **close** Art (target within 6 m) and a **far** Art (beyond 6 m).

### Rhys Kade · Concord techniques (Battery, max 80)

| Slot | Range | Art | Cost | Power | Ward | Notes |
|---|---|---|---|---|---|---|
| LB | Close and far | **Arc Lunge** | 10 | 2.0× | 50 | Dash strike; closes any gap |
| RB | Close | **Breaker** | 14 | 2.6× | 140 | The best Ward-breaker in the slice |
| RB | Far | **Phase Wave** | 11 | 1.6× | 40 | Projectile |

### Ilka Venn · Shepherd's arts (Vigor, max 100)

| Slot | Range | Art | Cost | Power | Ward | Notes |
|---|---|---|---|---|---|---|
| LB | Close | **Shepherd's Sweep** | 10 | 1.6× | 40 | Spin; hits everything around her |
| LB | Far | **Slingstorm** | 11 | 1.0× | 20 | A fan of sling stones |
| RB | Close | **Crook Crush** | 13 | 2.0× | 100 | Heavy staff blow |
| RB | Far | **Millstone** | 13 | 2.2× | 90 | Heavy sling stone; strong from safety |

Power multiplies a basic hit. Arts on a **Broken** enemy always crit and ignore DEF.

## Gifts in the current build ✅

| Gift | Who | Cost | Channel | Cooldown | Steadfast | Effect |
|---|---|---|---|---|---|---|
| **Healing** | Ilka | 1 | 0.8 s | 8 s | No | Heals one ally: FTH × 2 + 120 HP |
| **Laying on of Hands** | Ilka | 2 | 1.2 s | 20 s | No | Heals every ally within 8 m: FTH × 1.4 + 80 HP |
| **Discernment** | Ilka | 1 | 1.0 s | 15 s | No | Exposes a king's seraph disguise for 25 s |
| **Wisdom** | Rhys | 1 | 0.6 s | 20 s | **Yes** | Party Stand Firm window +6 ticks for 15 s |

**Steadfast** gifts can't be interrupted by hits. Other gifts are interrupted by any hit during the channel: half the Prayer is refunded and the gift goes on a 3 s cooldown.

Names come from 1 Corinthians 12:8–10 and Romans 12:6–8 **[S]**; their combat effects are the game's **[G]**.

---

## Planned gifts 🗺️

From the [combat spec's gift list](../design/combat-spec.md#gift-list-first-pass). Ys has no gifts (it is a machine; its techniques are Concord Protocols). Veyla starts with none and receives the word of knowledge late in Act III.

| Gift | Who | Cost | Channel | Cooldown | Effect |
|---|---|---|---|---|---|
| Healing | Ilka, Tamsin | 1 | 0.8 s | 8 s | Heal one ally |
| Laying on of Hands | Ilka | 2 | 1.2 s | 20 s | Heal within 8 m; removes Poison and Burn |
| Prophecy (Forewarning) | Ilka | Passive / 1 | 0.4 s | 30 s | Passive 40% chance to cancel Surprised; active: 30-tick early warnings on the next 3 attacks |
| Discernment | Ilka, later Rhys | 1 | 1.0 s | 15 s | Reveal weaknesses and Ward; expose a king |
| Faith (Shield) | Amos | 1 | 0.6 s | 12 s | Barrier of FTH × 3 HP for 10 s, Steadfast |
| Faith (Wall) | Amos | 3 | 1.5 s | 40 s | Whole party immune to damage for 4 s |
| Helps | Calder | 1 | 1.0 s | 12 s | Party +15% ATK and FTH for 20 s |
| Psalm of Rest | Calder | 2 | 2.0 s | 30 s | Stun unclean spirits within 10 m; party Vigor regen |
| Exhortation | Pell, Grael | 1 | 0.5 s | 15 s | Cure Doubt and Stun; boost one ally's Prayer gain |
| Mercy | Tamsin | 2 | 1.0 s | 25 s | Revive a fallen ally at 40% HP |
| Giving | Sable | 1 | 0.4 s | 10 s | Share one consumable with every ally at once |
| Wisdom | Rhys (Act II+), Hesper | 1 | 0.6 s | 20 s | Stand Firm window +6 ticks |
| Faith (Mountain) | Rhys (Act II+) | 3 | 1.5 s | 45 s | Remove every Ward pip from one non-king enemy |
| Leadership | Juno, Doran | 1 | 0.5 s | 20 s | AI obeys the next order instantly; +20% SPD |
| Word of knowledge | Veyla (late Act III) | 1 | 0.6 s | 20 s | Reveal weaknesses and next attack; −20% DEF and RES |

Casting out spirits is never a gift. It happens only in story scenes **[S]** Mark 16:17, Acts 16:18.

## Planned Arts 🗺️

- **8 to 12 Arts per character**, about 130 in all. Four come with each recruit, four from levels and scrolls, and two to four are secret (from Vows and the floors of Adullam).
- **Proficiency**: each Art counts uses to 999. At 50 / 150 / 300 / 600 uses it gains +10% power and −5% cost per tier, shown as a roman numeral on the slot.
- **Linked Arts** (skill *Cord of Three*, Eccl 4:12): double-press during the last 20 ticks of an Art to chain a second at +15% power, skipping aftercast. A late skill allows a third link at +25%.
- **Duet Arts** (affection 70+): joint attacks from the Command ring, such as Amos throwing Ilka up on his shield while she slings.
- **Rhys's Battery** stops recharging at Concord outlets once the Mark arrives in Act II. Salvaged cells (engineering) and the black market keep it alive; after his turning point he gains Vigor Arts and gifts.

### Basic attacks by weapon 🗺️

| Weapon | Who | Hit 1 / 2 / 3 | Reach | Ward per hit |
|---|---|---|---|---|
| Phase-blade longsword | Rhys | 100 / 100 / 150 | 2.2 m | 20 |
| Staff + sling | Ilka | 90 / 90 / 130 (sling 80) | 2.6 m / 14 m | 15 |
| Mace + tower shield | Amos | 120 / 120 / 180 | 1.8 m | 30 |
| Drones + beams | Ys | 60×2 / 60×2 / 140 | 12 m | 12 |
| Twin knives | Sable | 70×2 / 70×2 / 120 | 1.6 m | 10 |
| Twin sickles | Veyla | 80×2 / 80×2 / 140 | 2.0 m | 15 |
| Railgun | Juno | 160 / 160 / 240 | 18 m | 35 |
| Longbow | Tamsin | 90 / 90 / 160 | 20 m | 15 |
| Gravity fields | Hesper | 70 / 70 / 200 (area) | 10 m | 25 |
| Broken chains | Grael | 90 / 90 / 170 | 3.5 m | 25 |
| Spear | Doran | 110 / 110 / 170 | 3.0 m | 20 |
| Salvage bombs | Pell | 100 (area) / 100 / 160 | 9 m | 20 |
| Harp + sling | Calder | 70 / 70 / 110 | 12 m | 10 |

Rhys and Ilka's chains in the current build match the first two rows (Ilka's chain uses the 100 / 100 / 150 base in the slice).
