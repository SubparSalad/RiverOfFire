# Strategy guide

How the battle system works, how to play it well, and a full plan for every boss in the current build. Numbers are from the current main build (0.4.0 plus the Unreleased changes) unless marked 🗺️ (planned, from the [combat spec](../design/combat-spec.md)).

## The core loop ✅

1. **Close in** and hit (A). The third hit of the chain does 1.5× damage.
2. **Stand Firm** every red flash (B). It costs nothing, refills Vigor and Prayer, and strips a Ward pip.
3. **Strip Ward pips** until the enemy **Breaks**.
4. **Dump Arts** into the Broken enemy: every hit crits and ignores defence.
5. **Spend Prayer** on gifts when the fight needs them, not before.

The game rewards endurance, not aggression: Prayer fills only when the party takes hits, stands firm, Breaks enemies or stays on its feet.

---

## Stand Firm

✅ Playable

The single most important skill in the game.

| Fact | Value |
|---|---|
| Warning | A **red flash** and a metallic scrape, **12 ticks** (0.2 s) before the hit lands |
| Backstep length | 22 ticks |
| Success window | The hit must land on ticks **1 to 10** of your backstep (**1 to 16** under Wisdom) |
| Too late | Ticks 11 to 22: a **failed Stand**. You take the hit and stagger for 0.8 s |
| Purple flash | Cannot be countered. Move out of the way instead |

**On success** you take no damage, are invulnerable for 0.5 s, blink behind the attacker and strike off **one Ward pip**, regain **35% of max Vigor or Battery** (**45%** if you are under 30% HP), and gain **+8 Prayer**.

### How to time it

- Press B **the moment you see the flash**. The flash leads the hit by 12 ticks and your window is 10 ticks wide, so an instant reaction lands it. Waiting to "see the swing" is too late.
- Listen for the scrape. With the sound on you can Stand Firm attacks you can't see.
- **Wisdom** (Rhys's gift) widens the window by 6 ticks for 15 s. Cast it before a boss's attack string.
- Stand Firm is the main way to refill **Rhys's Battery**, so play Rhys aggressively around red flashes.

---

## Ward and Break ✅

| Fact | Value |
|---|---|
| Ward per pip | 100 points |
| Party pips | 3 each |
| Regeneration | After **5 s** without Ward damage, one pip every **2 s** |
| Break length | **4.0 s** for normal enemies, **2.5 s** for kings (then 6 s immune), **1.5 s** if *you* are Broken |
| While Broken | Every party hit is a **critical that ignores DEF** |
| Prayer on Break | **+10** |

**Ward damage per hit**

| Source | Ward damage |
|---|---|
| Rhys basic hit | 20 |
| Ilka basic hit / sling | 15 |
| Stand Firm riposte | 1 full pip (100) |
| Rhys: Breaker (close, slot 2) | 140 |
| Ilka: Crook Crush (close, slot 2) | 100 |
| Ilka: Millstone (far, slot 2) | 90 |
| Rhys: Arc Lunge (slot 1) | 50 |
| Rhys: Phase Wave (far, slot 2) | 40 |
| Ilka: Shepherd's Sweep (close, slot 1) | 40 |
| Ilka: Slingstorm (far, slot 1) | 20 |

**Tips**
- **Focus one enemy.** Ward regenerates after 5 s, so spreading damage across a group means nothing Breaks.
- **Breaker and Crook Crush are your Ward tools.** Save Battery and Vigor for them, and use the cheap Arts for damage on a Broken target.
- Keep the pressure on: any Ward hit resets the 5 s regeneration timer.

---

## Vigor, Battery and Arts ✅

| Resource | Who | Max | Regenerates |
|---|---|---|---|
| Resource | Style | Standing or moving | Attacking or using an Art | Per landed basic hit |
|---|---|---|---|---|
| **Battery** (Rhys, max 80) | Generator: hit to fill | 2.25/s | 0.75/s | **+6** |
| **Vigor** (Ilka, max 100) | Regenerator: breathe to fill | **7.5/s** | 2.5/s | +2 |

Both refill **35%** (or **45%** under 30% HP) on a Stand Firm. Lamp Oil restores 40. Nothing regenerates while kneeling in prayer.

**What this means:** Rhys fuels his Arts by staying in the enemy's face; two landed hits pay for most of an Art. Ilka refills by stepping out: about 13 s of not swinging fills her whole pool. The reasoning, with comparisons to other action games, is in [`docs/design/tuning.md`](../design/tuning.md).

**Close or far.** Each Art slot holds a close Art and a far Art; the game picks by distance to your target (6 m). Rhys's slot 1 is Arc Lunge both ways: a gap-closer you can use from anywhere.

**Cancel windows.** Hits 1 and 2 of the basic chain can cancel into an Art or a backstep. Chain *hit, hit, Art* for the fastest damage, or *hit, backstep* when you see a flash mid-combo.

---

## The Prayer economy ✅

| Fact | Value |
|---|---|
| Meter | 0 to 300, in three **Petitions** of 100 |
| Carries between battles | Yes, in full |
| Resolve multiplier | Gains × (0.75 + Resolve / 200): ×1.05 at Resolve 60, ×1.25 at 100 |

**What fills it** (before the Resolve multiplier)

| Event | Prayer |
|---|---|
| A party member loses HP | +1 per 2% of their max HP lost |
| Stand Firm | +8 |
| Breaking an enemy | +10 |
| Every 5 s with nobody down | +10 |
| Praying at a waystone (outside battle) | +40 |

Dealing damage and killing enemies give **no** Prayer.

**Casting.** Open the Prayer ring (X). If you hold a 2-Petition gift the battle **pauses**; otherwise time slows to **10%**. The caster kneels and channels. A hit during the channel **interrupts** it, refunds half, and puts that gift on a 3 s cooldown, unless the gift is **Steadfast** (only Wisdom, for now).

**Tips**
- **Bank Prayer between fights.** It carries over, so a trash fight that ends with 180 Prayer sets you up for the next one. Pray at the waystone (+40) before the boss.
- **Cast from safety.** Channels get interrupted. Cast after a Stand Firm, while the enemy is Broken, or from range.
- **Healing gifts scale with Faith.** Ilka's Healing heals FTH × 2 + 120 (about 184 at level 12); Laying on of Hands heals everyone within 8 m for FTH × 1.4 + 80 (about 124 each).
- The AI leaves the last Petition for you, except to save a life or to unveil a king.

---

## Resolve ✅

Resolve (0 to 100, starts at 60) is the party's steadiness under pressure.

| What changes it | Amount |
|---|---|
| Fellowship scene at Hosea's inn (first night) | +5 |
| Praying at the waystone | +10 each time |
| Losing a battle and waking at the waystone | −10 |

It multiplies Prayer gain and opens **Resolve doors** (the bulkhead needs 50). If you keep losing, Resolve falls, Prayer fills slower and the door won't open: pray at the waystone to recover.

---

## Beating the Porter

✅ Playable

**Taddeus Gall, the Porter** · 1800 HP · ATK 34 · DEF 6 · 10 Ward pips · 600 EXP

### His tools

| Move | Flash | What it does | Counter |
|---|---|---|---|
| **Radiance** | n/a | The seraph disguise. He takes **10%** damage and **no Ward damage** | Discernment exposes him for **25 s**. Radiance returns at each phase change |
| **Hook Swing** | Red | A close sweep. He uses it on bunched-up targets within 5.5 m | Stand Firm, or spread out |
| **Chain Hook** | Red | A thrown chain. He targets whoever is kneeling in prayer or hanging back slinging | Stand Firm; don't kneel inside his reach |
| **Shut the Gates** | Purple | He hauls on the rig for 4.5 s. Land **6 / 7 / 8 hits** (by phase) on him first or the gates slam on the whole party | Everyone hits him. Fast basic hits count the same as Arts |

Shut the Gates comes every **24 / 20 / 16 s** by phase. His windups vary (0.73 to 1.03 s), but the red flash always comes exactly 12 ticks before the hit.

### Phases

| Phase | Starts at | Changes |
|---|---|---|
| 1 | 1800 HP | Gall alone. 1.8 to 2.8 s between moves |
| 2 | 1200 HP (⅔) | Radiance returns. **Rig drones** join. 1.4 to 2.2 s between moves |
| 3 | 600 HP (⅓) | Radiance returns. Faster (1.0 to 1.6 s between moves). An **unclean spirit** joins |

### The plan

**Before the fight:** pray at the waystone (full health, Prayer +40). Enter with at least 100 Prayer, a Myrrh and a Balm. Set Ilka to **Stay back and support**.

**Phase 1**
1. Control **Rhys**. Under Radiance your hits barely scratch him and his Ward can't be touched, so don't waste Battery. Stand Firm his hooks instead: each one builds Prayer (+8) and Vigor, which is what you need for Discernment.
2. As soon as there is a Petition, Ilka casts **Discernment** (the AI does this automatically when allowed). "RADIANCE BROKEN" means 25 s of full damage.
3. While exposed: Breaker into his Ward, basic chains, Stand Firm every red flash. With 10 pips a Break takes work; when it comes, unload Arc Lunge and basic chains for 2.5 s of guaranteed crits.
4. When he grabs the rig, **drop everything and hit him**. Rhys's basic chain is the fastest way to count hits.

**Phase 2**
1. Recast Discernment immediately. Keep one Petition spare for it from late phase 1.
2. Drones kite and shoot from range. Ignore them unless they're on Ilka; their red flashes can also be Stood Firm for Prayer.
3. Cast **Wisdom** (Rhys) before you commit to a long exposed window: +6 ticks on every Stand Firm for 15 s.

**Phase 3**
1. Discernment again. He attacks almost twice as often now, so Stand Firm opportunities (and Prayer) come fast.
2. The unclean spirit hits hard (ATK 38) but has only 140 HP and 1 pip. Kill it with one chain if it reaches Ilka.
3. Shut the Gates needs 8 hits every 16 s. Stay close to him so you are never late.

**If you lose:** Retry restarts the fight with the state you entered with. Waking at the waystone costs 10 Resolve, but restores the party.

---

## Planned systems that will change strategy 🗺️

These are designed in the [combat spec](../design/combat-spec.md) but not yet in the build.

| System | What it adds |
|---|---|
| **Hymn Gauge** | Three tiers filled by kills, crits and Breaks; bonuses set by your formation; music layers come in as it fills. Drops to 0 when you are Broken, Downed, fail a Stand or are Surprised |
| **Ambush by touching from behind** | Touch a field enemy from behind: they start stunned 3 s. Get touched from behind: you start stunned 2 s. (In the build today, random encounters instead open as an **Ambush** or a **First strike** one time in eight each: see the [bestiary](bestiary.md#random-encounters-)) |
| **Linked Arts** | Double-press an Art slot to chain a second Art, skipping aftercast, at +15% power |
| **Arts proficiency** | +10% power and −5% cost at 50 / 150 / 300 / 600 uses |
| **Called to Aid** | Benched companions strike once from the D-pad |
| **Cover and Zeal** | Allies with affection 60+ take hits for each other; 80+ get +40% ATK when their partner falls |
| **Status effects** | Burn, Poison, Torment, Doubt, Forgetting, Silence, Zeal |
| **Difficulty** | Pilgrim (Stand Firm 1–14), Faithful (1–10), Martyr (1–8) |
| **Fleeing, full rules** | 4 s minus SPD bonus without being hit; impossible against kings. (In the build today you hold Back / L for one second to flee a random encounter, at a cost of 5% of your denarii) |
