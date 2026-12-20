# Party tactics

The members you are not controlling are driven by an AI that follows one **tactic** each, like the strategy menus of classic action JRPGs. Set tactics in the camp menu under **Tactics**.

## The seven tactics ✅

| Tactic | What the ally does | Best for |
|---|---|---|
| **Attack with all your might** | Closes on the strongest foe and spends Arts freely | Short fights; Rhys when you control Ilka |
| **Attack the nearest enemy** | Fights whoever is closest; Arts when they will land | General use (Rhys's default) |
| **Attack the leader's target** | Focuses every blow on the enemy you are fighting | Breaking one enemy fast, bosses with adds |
| **Protect the leader** | Stays near you and strikes whatever threatens you | When you are playing the fragile member |
| **Stay back and support** | Keeps distance, heals early, slings from range | Ilka (her default) and every boss fight |
| **Save Vigor and Battery** | Basic attacks only; Arts only to finish a Break | Long dungeon runs between waystones |
| **Stay out of harm's way** | Avoids enemies; prays gifts and keeps everyone alive | Keeping a healer alive when things go badly |

## What every ally does on any tactic ✅

- **Steps out of telegraphed ground** before the hit lands.
- **Flanks** instead of stacking on the same spot as you.
- **Spends Arts when the target is open**: recovering, staggered or Broken.
- **Turns on the Porter when he hauls on the gates**, whatever else they were doing.
- **Leaves a veiled king to his servants** until Discernment exposes him.
- **Stands Firm more often when low on Vigor.**
- **Won't kneel to pray inside a winding-up enemy's reach.**
- **Leaves you the last Petition**, except to save a life or to unveil a king.
- **Feeds a badly hurt ally bread or balm** from the pack when no gift is ready.

## How enemies choose targets ✅

Knowing this lets you control the fight:

- Enemies score each party member by **distance**, **who hurt them most** (threat fades by half every 4 s), **wounds**, and **who is kneeling in prayer**.
- They **spread out** across the party rather than all chasing one member.
- **Spirits take turns**: no more than two winding up on the same member.
- **Drones kite**, back off when hurt, and lead a moving target.

So: a caster who kneels in the open draws aggression. Pray after a Stand Firm, or while the attacker is Broken.

## Recommended setups ✅

| Situation | You control | Ally tactic |
|---|---|---|
| Normal fights | Rhys | Ilka: Stay back and support |
| The Porter | Rhys | Ilka: Stay back and support |
| You want to practise Ilka | Ilka | Rhys: Attack the leader's target |
| Low on items, far from the waystone | Either | Save Vigor and Battery |
| A fight is going badly | Either | Ilka: Stay out of harm's way |

---

## Planned: the full tactics system 🗺️

From the [combat spec](../design/combat-spec.md#party-ai-formations-and-called-to-aid).

### Extra settings per ally
- **Allowed gifts** and **Allowed Arts** (checkboxes), and **Link Arts** on or off.
- **Heal threshold** (default: heal an ally under 40% HP).
- **Item use**: none, healing only, or any.
- **Allow big gifts** (2 and 3 Petitions).

### Extra tactics
Hunt the Strong (Captains first), Break Them (fewest Ward pips, Crushing Arts first), Spread Out (5 m apart, against area attacks), Protect the Weak (Covers the lowest-HP ally), Heal Only (Ilka, Tamsin and Calder).

### Quick orders (L3)
One button cycles four party-wide overrides: **All Attack**, **Spread Out**, **Protect Me** (allies stay within 6 m and Cover you), **Hold Back** (only heal or dodge).

### Formations
Chosen from the Command ring; each places the party and sets what the Hymn Gauge tiers give.

| Formation | Layout | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|---|
| Phalanx | Tight wedge | +10% EXP | +10% DEF | +15% DEF, +10% ATK |
| Watchmen | Square, facing out | +10% EXP | Can't be Surprised | +10% AVD |
| Shepherd's Fold | Healers in the middle | +10% drops | +20% healing | Prayer gain +20% |
| Wolves | Spread wide | +10% EXP | +20% Ward damage | Breaks last +1 s |
| Gleaners | Loose line | +20% currency | +20% drops | 30% chance items aren't used up |
| Pilgrims | Column | +10% EXP | Flee time halved | +15% SPD |

### Swap and Called to Aid
- **Swap** a benched member in from the Command ring (enters in 2 s, 15 s cooldown).
- **Called to Aid**: the four benched members sit on the D-pad and each strikes once when called.

### Affection in battle
- **Cover** (affection 60+): dash in and take a partner's hit at 50% damage, +10 Prayer.
- **Zeal** (80+): when your partner falls, +40% ATK for 20 s against whoever downed them.
- **Calling the name** (Sheol): partners with 60+ cure each other's Forgetting.
