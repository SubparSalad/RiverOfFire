# Requiem: The Ten Kings — Combat Design Spec

Dec 5, 2026 · @d

Combat in Requiem keeps the real-time arena battles of the classic PS1-era action JRPG: four fighters on a small 3D field, you drive one, AI drives three, and a pause ring holds everything else. It adds the features modern remasters of the genre brought in: a Break gauge, a perfect-dodge counter, a tiered bonus gauge, benched allies who strike from the D-pad, and back attacks. Magic becomes Gifts paid from a shared Prayer meter, gear goes into the six Armor of God slots, and the Mark and the Seal change who and what you fight. The look and sound follow dark gothic action RPGs: dark, torchlit, heavy.

## Overview and pillars

Every rule in this spec serves one of five pillars. When a tuning call is unclear, pick the option that serves the higher pillar.

1. **Hands on the sword.** The player is always moving and hitting in real time. Menus pause, but nothing important requires them.
2. **A party, not a hero.** Three AI allies must play well on their own, and the bench still fights through **Called to Aid**.
3. **Endurance pays.** Taking hits for each other, standing firm and refusing to flee fill the Prayer meter. Faith in this game is never a spell list (story bible: "prayer is not a vending machine").
4. **Readable at PS1 resolution.** Every enemy attack has a telegraph you can see at 240 lines on a Steam Deck, and every reward has a sound.
5. **The dark is heavy.** Hits land with weight, light is scarce, and victory feels like survival, not triumph.

### Requiem's names for the genre's systems

| Genre system | Requiem | Why |
| --- | --- | --- |
| Spells | Gifts | The party prays; Sorcery belongs to the enemy |
| MP | Vigor (VG) | Personal stamina for Arts; Sorcery drains it |
| Special moves | Arts | Sword and sling techniques |
| Combo chaining | Linked Arts | Double-press to chain two Arts |
| Break gauge / shields | Break / Ward pips | Empty the shields to open the enemy up |
| Perfect-dodge counter | Stand Firm | "Having done all, to stand" (Eph 6:13) |
| Tiered bonus gauge | Hymn Gauge | Three tiers, bonuses set by formation |
| Benched-ally strikes | Called to Aid | Benched companions on the D-pad |
| Back attack / first strike | Surprised / Ambush | Tied to Shoes of Readiness |
| Equipment slots | Armor of God (6 slots) | Story bible |
| Leader and raid enemies | Captains and Hosts | Elite enemies that lead a group |

## Battle flow

Enemies are visible on the field (as modern remasters of the genre do, not hidden random encounters), and touching one starts a battle on a small arena cut from the local terrain. A battle ends in Victory, Defeat (with Retry), or Flee.

&#91;embedded content: battle flow · 3 starts, 3 endings\]

Retry restarts the same battle from its opening state; Defeat can also return to the last waystone or the title screen.

### Encounters on the field

- **Enemy symbols.** Each field enemy is one sprite standing for a group of 1 to 6. Symbols wander on a patrol path and chase the party inside a 7 m sight cone (90 degrees) or 3 m in any direction.
- **Ambush (party advantage).** The party touches a symbol from behind (contact angle more than 120 degrees from the symbol's facing). All enemies start **Stunned for 3.0 s** and the party gets a free +1 Hymn sphere.
- **Surprised (enemy advantage).** A symbol touches the party from behind (more than 120 degrees from the leader's facing). All party members start **Stunned for 2.0 s**, start facing away from the enemies, and the Hymn Gauge drops to 0. Prevented by Shoes of Readiness with the *Ready* trait on any active member, or by Ilka's passive *Forewarning* gift (40% chance; it shows a vision flash before the transition).
- **Normal.** Any other contact. Both sides start in formation 10 m apart.
- **Rout.** With the *Bodyguard*-style trait *Rebuke* (late skill), symbols whose level is 10 or more below the party average die on contact. The party gets full EXP and drops, with no battle.
- **Captain symbols** glow faintly red and carry a banner. **Hosts** (optional elites, the R Raid enemies) are shown as a slow-moving black mist on the map and never chase.

### Transition (0.9 s)

1. Freeze the field for 6 frames and play the contact sting (a low bowed-string swell).
2. Candle-out wipe: the screen darkens from the edges inward like a lamp guttering (0.5 s), with Ambush or Surprised text burned in at the center if it applies.
3. Load the arena (preloaded per area, so this is a scene swap, not a disk load). Fade in over 0.3 s with the party already in formation.

### The arena

- A circle of **26 m diameter**, a slice of the local field (crypt floor, ash plain, chasm bridge). Its edge is a wall of fog and dark that blocks movement.
- Up to **4 party members and 8 enemies** on the field at once. Encounters with more enemies bring them in as reinforcements when a slot frees.
- Formations place the party 10 m from the enemy group's center (see Party AI).
- Hazards are per realm and come from the story bible: Gehenna's heat (standing still for 3 s builds a Burn stack), Sheol's forgetting (one Art slot greys out for 15 s every 45 s), Tartarus's darkness (sight radius 8 m outside the lamp).

### Fleeing

- **Flee** is in the Command ring. Every party member runs for the nearest edge; a character who has fled cannot be controlled, so control passes to the next one (the genre's usual rule).
- Escape takes **4.0 s minus 0.02 s per point of SPD** (minimum 1.5 s) of not being hit. A hit resets that character's timer. When all living members have escaped, the battle ends with no rewards.
- Bosses, kings and scripted fights cannot be fled.

### Victory

- Victory when every enemy is down. Characters cheer for 1.5 s (one line of bark each, skippable with A).
- Rewards screen: EXP, currency (Concord credits before the Mark, barter goods after, per the story bible economy), item drops, Art proficiency gains, Hymn tier bonuses.
- **Prayer carries over at 50%** of its value at battle end, rounded down to the nearest 10. The Hymn Gauge carries over fully.
- Downed allies revive at 1 HP after battle (the genre's classic rule). Vigor is not restored.

### Defeat and Retry

- Defeat when all four active members are down, or a scripted fail condition is met (for example, the Gates of Hades close on the party).
- The defeat screen offers **Retry** (restart the battle with the state it began with, as in R), **Return to the last waystone**, or **Quit to title**.
- Unwinnable fights (Halvard in Act I, Leviathan's timer fight) end in a scripted cutscene, never a game over.

## Controls

The game is built controller-first: every action is reachable from a standard pad with no mouse, and the Steam Deck uses the same layout plus optional back grips. Labels below are Xbox / Steam Deck, with PlayStation in brackets. The layout follows the genre's modern standard (attack on a face button, Arts on the shoulders, benched allies on the D-pad, a hold-to-switch modifier) so players of classic action JRPGs are at home.

### Battle mapping

| Input | Action | Notes |
| --- | --- | --- |
| Left stick | Move | Full analog; walk under 50% tilt |
| A \[Cross\] | Attack | Runs to the target and starts the basic combo; hold to auto-repeat |
| B \[Circle\] | Backstep / Stand Firm | Backstep 3 m; timed against a red flash it becomes Stand Firm |
| X \[Square\] | Prayer ring | Opens the Gifts ring and pauses (Petition 2+ gifts), or slows time to 10% (Petition 1 only) |
| Y \[Triangle\] | Command ring | Items, Duet Arts, Tactics, Formation, Swap, Flee; pauses |
| LB \[L1\] | Art slot 1 | Close Art if target within 6 m, far Art if farther; double-press for Linked Art |
| RB \[R1\] | Art slot 2 | Same as slot 1 |
| LT \[L2\] hold | Shortcut layer | LT + A/B/X/Y fires 4 shortcuts (gifts or items) set in the menu |
| RT \[R2\] hold | Switch character | RT + LB / RB cycles the controlled member; RT + D-pad picks one directly |
| D-pad | Called to Aid | Up / Right / Down / Left call the 4 benched companions |
| Right stick flick | Change target | Left / right picks the next enemy in that direction |
| R3 | Target nearest | Also cancels a manual lock |
| L3 | Party order | Toggles the quick order: All Attack, Spread Out, Protect Me, Hold Back |
| Menu \[Options\] | Pause menu | Full pause with status, settings, retry |
| View \[Touchpad\] | Battle info | Shows enemy names, Ward pips, weaknesses that have been discovered |

### Field mapping

| Input | Action |
| --- | --- |
| Left stick | Move (run by default; toggle walk with L3) |
| A \[Cross\] | Talk, examine, open |
| B \[Circle\] | Cancel; hold to sweep (the hidden-coin field action) |
| X \[Square\] | Field gift (for example Discernment shows hidden spirits) |
| Y \[Triangle\] | Main menu |
| LB / RB | Cycle field gift; rotate camera 45 degrees where allowed |
| Menu | Pause and quick save at waystones |

### Steam Deck

- Uses the gamepad layout above with no changes. Ship an official Steam Input config based on the gamepad template, so it works out of the box.
- Back grips: **L4** = switch to previous member, **R4** = switch to next, **L5** = Prayer ring, **R5** = Command ring. These copy existing bindings, so nothing requires them.
- Right trackpad drives the target cursor in Manual mode; gyro is off by default.
- Show button glyphs from the active device: Xbox, PlayStation, and Deck glyphs. Never show keyboard keys when a pad was the last input.
- Text is at least 9 px tall at 800p, and every ring menu fits within a 1280 by 800 safe area. The virtual keyboard opens for naming the save.
- Suspend and resume must work mid-battle: battles are deterministic from a saved state, so Retry and resume share the same snapshot.

### Keyboard and mouse (fallback)

WASD move, J attack, K backstep, U and I for Art slots, Space Prayer ring, Tab Command ring, Shift + key shortcuts, 1 to 4 Called to Aid, Q and E switch character, mouse click targets. Every binding is remappable on every device.

### Control modes

As in the classic action JRPGs, chosen in Settings and changeable at any time:

- **Active (default).** Free movement, auto-target nearest, camera follows the controlled character.
- **Semi-Active.** Free movement, but you lock targets yourself.
- **Manual.** You pick a target and the character runs to it; camera roams the arena. For players who want to direct the battle like a tactics game.

### Accessibility

Stand Firm window can be widened (Assist: +6 frames). Hold-to-repeat for Attack. Every timed prompt can be set to toggle instead of hold. Colorblind telegraph mode swaps the red flash for a white ring and an audio cue.

## Core combat

The core loop is: close in, chain basic hits into Arts, strip the enemy's Ward pips until it Breaks, then dump damage while it is stunned. Stand Firm (a perfectly timed backstep) is the skill check that rewards reading telegraphs. All timings are in frames at a fixed **60 Hz** simulation tick.

### Stats

| Stat | Meaning |
| --- | --- |
| HP | Health. At 0 the character is Down |
| VG (Vigor) | Pays for Arts. At 0 the character is also Down (the classic "MP death" rule); enemy Sorcery and some unclean spirits drain it |
| ATK | Physical power |
| DEF | Physical defense |
| FTH (Faith) | Power of gifts and healing |
| RES (Resistance) | Defense against Sorcery and Vigor drain |
| HIT / AVD | Accuracy and evasion |
| SPD | Move speed, escape time, Stand Firm recovery |
| Ward | Number of Ward pips (party base 3, enemies 1 to 12) |
| Resolve | Story stat, 0 to 100; changes Prayer gain (see Prayer) |

### Movement

- Run speed **6.0 m/s** at SPD 50, +0.04 m/s per SPD point above 50. Walk is 40% of run.
- Turning is instant on the controlled character (8-direction sprites, analog movement).
- Characters cannot jump. Arts with leaps ignore collision with other combatants during the leap.

### Basic attack

- Pressing A with a target farther than the weapon's reach makes the character **run to the target and strike** (the classic genre behavior). Pressing again during the swing queues the next hit (input buffer: 10 frames).
- Each weapon class has a **3-hit chain**; the third hit has 1.5x power and knockback 1.5 m. Hit 1 and 2 can be cancelled into an Art or a Backstep on frames marked *cancel* in the move data.
- Ranged characters (Ilka's sling, Ys, Tamsin, Juno) have a **far basic attack** used when the target is past 6 m. Melee characters use a short gap-closer instead.

| Weapon | Users | Hit 1 / 2 / 3 power | Reach | Ward damage per hit |
| --- | --- | --- | --- | --- |
| Phase-blade longsword | Rhys | 100 / 100 / 150 | 2.2 m | 20 |
| Staff + sling | Ilka | 90 / 90 / 130 (sling 80 at range) | 2.6 m / 14 m | 15 |
| Mace + tower shield | Amos | 120 / 120 / 180 | 1.8 m | 30 |
| Drones + beams | Ys | 60 x 2 / 60 x 2 / 140 | 12 m | 12 |
| Twin knives | Sable | 70 x 2 / 70 x 2 / 120 | 1.6 m | 10 |
| Twin sickles | Veyla | 80 x 2 / 80 x 2 / 140 | 2.0 m | 15 |
| Railgun | Juno | 160 / 160 / 240 (slow) | 18 m | 35 |
| Longbow | Tamsin | 90 / 90 / 160 | 20 m | 15 |
| Gravity fields | Hesper | 70 / 70 / 200 (area) | 10 m | 25 |
| Broken chains | Grael | 90 / 90 / 170 | 3.5 m | 25 |
| Spear | Doran | 110 / 110 / 170 | 3.0 m | 20 |
| Salvage bombs | Pell | 100 (area) / 100 / 160 | 9 m | 20 |
| Harp + sling | Calder | 70 / 70 / 110 | 12 m | 10 |

### Arts (killer moves)

- Each character equips **2 Art slots** (LB, RB). Each slot holds a **close Art** and a **far Art**; the one that fires depends on the target's distance (6 m threshold).
- Arts cost Vigor, play a fixed animation, and have an **aftercast** (recovery frames) during which the user is open.
- **Proficiency.** Each Art counts uses up to 999. At 50 / 150 / 300 / 600 uses it gains +10% power and -5% Vigor cost per tier (max +40% / -20%). Show the tier as a small roman numeral on the slot.
- **Linked Arts.** From mid-Act I (skill *Cord of Three*, Eccl 4:12), each slot can hold a second Art. Pressing the slot button again during the first Art's link window (the last 20 frames before its aftercast) skips the aftercast and fires the second Art. Both Vigor costs apply; the second Art gets **+15% power**. A late skill allows a third link (power +25%). AI allies link only when *Link Arts* is allowed in their tactics.
- The Arts list is per-character content, outside this spec. Rhys's Concord techniques run on a separate battery (next section).

### Concord Battery (Rhys's tech skills)

Rhys starts the game with Concord combat techniques, not gifts, and they run on a **Concord Battery** instead of Vigor. The battery is the Concord's power in his hands: it works well, and it runs out once the Concord stops serving him.

- **Charge 0 to 100**, shown as a small cyan cell under Rhys's Vigor orb.
- Tech skills sit in the same LB and RB slots as Arts, with the same close and far variants, proficiency and Linked Arts rules. They cost **15 to 40 Charge** each.
- Charge does **not** regenerate in battle. A successful Stand Firm restores **10 Charge** as well as its Vigor.
- At 0 Charge, tech skills grey out. Unlike Vigor, an empty battery does **not** Down Rhys.
- **Recharging.** Before the Mark, Concord charge stations and inns refill it for free. After the Mark (Act II), Concord outlets refuse the unmarked, so Charge comes only from **salvaged cells** (an item that restores 30 Charge, crafted with engineering by Pell, Ys or Hesper) and Sable's black market.
- After his Act II turning point, Rhys gains Vigor Arts and gifts. The player chooses what goes in each slot, and the shrinking battery becomes the mechanical side of his arc of leaving Babylon.

### Ward and Break

- Every combatant has **Ward pips** (shown as small iron shields over the enemy's HP bar). Each pip holds **100 Ward points**. Hits deal Ward damage separately from HP damage.
- At 0 pips the target is **Broken**: stunned for **4.0 s** (Captains and kings **2.5 s**, then immune to Break for 6 s). While Broken, every hit from the party is a **guaranteed critical that ignores DEF**, and defeated Broken enemies drop **+2 Hymn spheres**.
- Ward regenerates: after **5.0 s** with no Ward damage taken, it refills one pip every **2.0 s**. After a Break ends, all pips refill at once.
- **Captains** buff nearby allies (+20% ATK within 10 m) until broken. Breaking a Captain also removes **one pip from every enemy within 8 m** (the R chain-break). A late key item (*The Trumpet of Jericho*) makes every Break do this.
- **Party Break.** Party members have Ward too (base 3 pips, more from the Shield of Faith). If the controlled character is Broken, they are stunned for **1.5 s** and the Hymn Gauge drops to 0 (the R rule).
- Ward damage multipliers: basic attacks 1.0x, Arts that are tagged *Crushing* 2.0x, gifts 0.5x, Stand Firm removes exactly one pip.

### Stand Firm

- Every enemy attack that can be countered flashes **red for 12 frames before its hitbox goes active**, with a short metallic ring. Unblockable grabs flash purple and cannot be countered.
- Press B: the character backsteps over **22 frames**. If an enemy hitbox would connect during **frames 1 to 10**, it is a Stand Firm. If it connects during frames 11 to 22, it is a **failed Stand**: normal damage, a 0.8 s stagger, and the Hymn Gauge drops to 0. A backstep with no hit is just a backstep.
- On success: no damage; 30 frames of invulnerability; the character blinks behind the attacker and strikes once (Ward damage: one full pip); restores **20% of max Vigor (30% if HP is under 30%)**; adds **+8 Prayer**.
- **Counter-cancel.** Pressing an Art or shortcut in the first 8 frames after a successful Stand replaces the riposte with that Art at no aftercast.
- Assist setting widens the window to frames 1 to 16.

### Guarding and evasion

There is no general Guard button, true to the genre. Amos's tower shield gives him a passive frontal block (40% chance to block a frontal physical hit for 0 damage). Evasion is a stat roll (see Formulas), and the backstep itself has no invulnerability unless it is a Stand Firm.

### Status effects

| Status | Effect | Duration | Cure |
| --- | --- | --- | --- |
| Stun | Cannot act | 1.5 to 4 s | Time |
| Burn | 2% max HP per s; stacks to 3 | 10 s | Healing gift, item |
| Poison | 1% max HP per s, heals halved | 30 s | Item, after battle |
| Torment (locust sting) | Every 6 s, frozen for 2 s in pain | 30 s | Immune if Sealed (Rev 9:4) |
| Doubt | Gifts cost +1 Petition | 20 s | Gift of Faith, Resolve 75+ is immune |
| Forgetting (Sheol) | One Art slot disabled | 15 s | Ally with affection 60+ calls their name: cured instantly |
| Silence | Cannot pray (no gifts) | 15 s | Item |
| Zeal | +40% ATK, ignores AI tactics | 20 s | Time (see Party AI) |

## Prayer, gifts and the Hymn Gauge

Gifts replace the genre's spells. They are paid from one **Prayer meter shared by the whole party**, which fills only by enduring: taking hits, covering allies, standing firm and staying in the fight. Gifts cannot be spammed, because the meter fills slowly and every gift has its own cooldown. Arts (sword techniques) stay on personal Vigor, so the two economies never compete.

### The Prayer meter

- Range **0 to 300**, drawn as three segments called **Petitions** (100 each) on a thin gold bar under the party portraits.
- Gifts cost **1, 2 or 3 Petitions**. The meter is spent from the top; a gift cannot be cast without the full cost.
- Gain is multiplied by the average Resolve of the active party: **x (0.75 + Resolve / 200)**, so 0.75 at Resolve 0 and 1.25 at Resolve 100. This is the only way Resolve touches combat.

| Event | Prayer gained |
| --- | --- |
| A party member loses HP | +1 per 2% of that member's max HP lost |
| Stand Firm succeeds | +8 |
| An ally Covers another (takes the hit for them) | +10 |
| An enemy is Broken | +4 |
| Every 5 s with all four members standing | +2 |
| A member is revived | +5 |
| Fleeing starts | resets to 0 |

Prayer does **not** rise from dealing damage or defeating enemies. Endurance, not aggression, fills it (story bible: "fills as the party endures, takes hits for each other, and keeps fighting").

### Casting a gift

- Open the **Prayer ring** (X) or fire a shortcut (LT + face button). Pick the gift and target.
- The character **kneels and prays** for the gift's channel time (0.4 to 2.0 s). A hit during the channel interrupts it, refunds 50% of the Prayer spent and starts a 3 s cooldown, unless the gift is tagged *Steadfast*.
- **Pause rule.** Opening the ring with only 1 Petition gifts available slows the battle to 10%. Gifts costing 2 or 3 Petitions fully pause the battle while the ring is open, and a 3 Petition gift plays a 1.5 s close-up (skippable in Settings).
- Each gift has a **personal cooldown** of 8 to 40 s after it resolves.
- AI allies cast gifts only from the list the player allows in Tactics, and only when the meter has at least 1 Petition left over after the cost (players get the last Petition).

### Gift list (first pass)

Names come from 1 Corinthians 12:8-10 and Romans 12:6-8. Ys has no gifts: it is a machine and its techniques are Concord Protocols paid from Vigor. Veyla's old powers were cast out, so she starts with no gifts and reads enemies through her Arts. Late in her arc (Act III) she receives the word of knowledge.

| Gift | Who | Cost | Channel | Cooldown | Effect |
| --- | --- | --- | --- | --- | --- |
| Healing | Ilka, Tamsin | 1 | 0.8 s | 8 s | Heal one ally: FTH x 2.0 + 120 HP |
| Healing (laying on of hands) | Ilka | 2 | 1.2 s | 20 s | Heal all allies within 8 m: FTH x 1.4 + 80 HP, removes Poison and Burn |
| Prophecy (Forewarning) | Ilka | Passive / 1 | 0.4 s | 30 s | Passive: 40% chance to cancel Surprised. Active: next 3 enemy attacks on the party show a 30 frame early warning |
| Discernment of spirits | Ilka, later Rhys | 1 | 1.0 s | 15 s | Reveals weaknesses and Ward of all enemies; exposes a king's seraph disguise (see Party AI and kings) |
| Faith (Shield) | Amos | 1 | 0.6 s | 12 s | One ally gains a barrier: FTH x 3.0 HP for 10 s, Steadfast |
| Faith (Wall) | Amos | 3 | 1.5 s | 40 s | Whole party immune to damage for 4 s; Amos cannot move during it |
| Helps | Calder | 1 | 1.0 s | 12 s | Song: party +15% ATK and +15% FTH for 20 s |
| Psalm of Rest | Calder | 2 | 2.0 s | 30 s | Unclean spirits within 10 m are Stunned 3 s; party gains Vigor regeneration 1% per s for 20 s |
| Exhortation | Pell, Grael | 1 | 0.5 s | 15 s | Cures Doubt and Stun on one ally; that ally gains +10 Resolve-equivalent Prayer multiplier for the battle |
| Mercy | Tamsin | 2 | 1.0 s | 25 s | Revive a Down ally at 40% HP |
| Giving | Sable | 1 | 0.4 s | 10 s | Share one consumable to every ally at once, no item cooldown |
| Wisdom | Rhys (Act II+), Hesper | 1 | 0.6 s | 20 s | Party Stand Firm window +6 frames for 15 s |
| Faith (Mountain) | Rhys (Act II+) | 3 | 1.5 s | 45 s | Removes all Ward pips from one non-king enemy |
| Leadership | Juno, Doran | 1 | 0.5 s | 20 s | All AI allies obey the next order instantly and gain +20% SPD for 15 s |

**Word of knowledge (Veyla, late Act III).** Cost 1, channel 0.6 s, cooldown 20 s. Reveals every enemy's weaknesses and its next attack, and lowers the target's DEF and RES by 20% for 15 s. She knows how the enemy thinks; now that knowledge serves the party.

Casting out spirits is never a gift and never appears in this list. It happens only in story scenes (story bible).

### Discernment and the kings' disguises

- A king in seraph disguise has **Radiance**: it takes 10% damage and 0 Ward damage from everything.
- A Discernment gift landing on the king **exposes** the disguise: the projector-rig sparks, the seraph image tears away to show the human and the machine, and Radiance drops for **20 s**. During exposure the king has normal defenses and Ward.
- Radiance returns after 20 s or at each phase change. The fight design is about creating openings for the person holding Discernment (the AI prioritises casting it when *Discern kings* is set).
- If no one in the active party has Discernment, a scripted line from a benched ally tells the player to bring them in. Ilka is always on the roster, and the Swap command (see Party AI) brings her in, so the fight is never locked.

### Hymn Gauge

- Three tiers, filled by **Hymn spheres** (10 per tier). Spheres come from: defeating an enemy (+1), a critical hit (+0.25), a Break (+1), defeating a Broken enemy (+2 more), an Ambush (+1).
- The gauge carries between battles. It drops to 0 when the controlled character is Broken, Downed, fails a Stand Firm, or the party is Surprised.
- The bonus at each tier depends on the formation (see Party AI). Tier music layers come in as it fills (see Presentation).

## Party AI, formations and Called to Aid

The three allies you are not controlling run on a **utility AI** steered by one tactic per character, a list of allowed gifts and Arts, and two thresholds, as in the classic strategy menus. Affection between pairs adds Cover and Zeal, which makes relationships visible in battle. Benched companions join through Called to Aid on the D-pad.

### Tactics (per character)

| Tactic | Behavior |
| --- | --- |
| Attack Nearest | Default for melee. Picks the closest enemy, re-targets when it dies |
| Attack Leader's Target | Follows the controlled character's target |
| Hunt the Strong | Targets the enemy with the most current HP; Captains first |
| Break Them | Targets the enemy with the fewest Ward pips left; uses Crushing Arts first |
| Spread Out | Keeps 5 m from other allies; good against area attacks |
| Stay Back and Support | Stays 8 to 12 m behind the leader; heals and buffs first |
| Protect the Weak | Stays near the ally with the lowest HP percentage; Covers them |
| Save Vigor | Never uses Arts; basic attacks only |
| Heal Only | Only gifts and items, never attacks (Ilka, Tamsin, Calder only) |
| Avoid Enemies | Keeps away from all enemies; used to keep a character alive |

Each character also has: **Allowed gifts** (checkboxes), **Allowed Arts** and *Link Arts* on or off, **Heal threshold** (default: heal an ally under 40% HP), and **Item use** (none, healing only, any).

### AI scoring (for the programmer)

Every **0.25 s** (staggered per ally so they don't all decide on the same frame) each AI ally scores candidate actions and takes the best. Score = base weight from the tactic x context multipliers. Suggested starting weights:

| Action | Base | Multipliers |
| --- | --- | --- |
| Heal ally | 0 if no ally under threshold, else 100 | x2 if ally under 20%; x0 if gift not allowed or on cooldown |
| Revive ally | 120 if any ally Down | x0 without Mercy or a revive item |
| Cover ally | 90 if a telegraphed hit targets a partner with affection 60+ | x0 if more than 10 m away |
| Art on target | 60 | x1.5 if target Broken; x0 under Save Vigor or if Vigor under 25% |
| Basic attack | 40 | x1.3 if target Broken |
| Discernment on king | 150 when Radiance is up | x0 if not allowed |
| Reposition | 30 | x3 when inside a telegraphed area |
| Stand Firm | 50% success chance for AI (70% on Easy, 35% on Hard) | AI never fails into a Hymn reset; it just takes the hit |

AI allies never open the Prayer ring for gifts costing more than 1 Petition unless *Allow big gifts* is on.

### Quick orders (L3)

One button cycles four party-wide overrides that last until changed: **All Attack** (everyone uses Attack Leader's Target), **Spread Out**, **Protect Me** (allies stay within 6 m of you and Cover you), **Hold Back** (allies stop attacking and only heal or dodge). A small icon next to the portraits shows the current order.

### Affection in battle

The story bible says high-friendship pairs cover each other. Affection is per pair, 0 to 100.

- **Cover (affection 60+).** When a telegraphed hit targets your partner and you are within 10 m, you dash in and take it at **50% damage**, gaining +10 Prayer. 20 s cooldown per character. Works for the player too: hold B as the red flash appears near a partner.
- **Zeal (affection 80+).** When your partner is Downed, you gain Zeal: +40% ATK for 20 s, and you ignore your tactic to attack whoever Downed them. Once per battle per pair.
- **Calling the name.** In Sheol, a partner with affection 60+ can cure Forgetting by calling out (story bible). The AI does this automatically.

### Formations

Chosen in the Command ring before or during battle. Each places the party and sets what the Hymn Gauge tiers give.

| Formation | Layout | Tier 1 | Tier 2 | Tier 3 |
| --- | --- | --- | --- | --- |
| Phalanx | Tight wedge, leader at the tip | +10% EXP | +10% DEF | +15% DEF, +10% ATK |
| Watchmen | Square, each facing out | +10% EXP | Surprised cannot happen | +10% AVD |
| Shepherd's Fold | Healers in the middle | +10% drops | +20% healing | Prayer gain +20% |
| Wolves | Spread wide | +10% EXP | +20% Ward damage | Breaks last +1 s |
| Gleaners | Loose line | +20% currency | +20% drops | Items have 30% chance not to be used up |
| Pilgrims | Column behind the leader | +10% EXP | Flee time halved | +15% SPD |

Six formations ship at launch. More come in later updates, some unlocked through Fellowship scenes.

### Swapping the active party

A **Swap** command in the Command ring exchanges one active member for a benched one. The newcomer enters at the arena edge after 2 s; 15 s cooldown; not allowed while Surprised. This keeps fights like the kings' (which need Discernment) from locking out a player who left Ilka on the bench.

### Called to Aid

- The party roster holds up to 8. The **4 benched** members are assigned to D-pad Up, Right, Down and Left in the Party menu.
- Pressing a direction makes that companion run in, perform one action, and leave (about 2 s on screen). They cannot be hit.
- Each companion has **one Aid action** (more unlock with level) and a **cooldown of 45 to 90 s**. Defeating an enemy cuts all Aid cooldowns by 3 s; a Break cuts them by 2 s. Only **one Aid at a time**.
- Aid damage uses the **highest ATK or FTH in the active party** (so weak benched characters stay useful) and caps at 9999.
- Aid hits keep the controlled character's combo going, so they can extend a Break or bridge a Linked Art, as in R.
- A companion who took the Mark is gone from the roster and cannot be Called. A companion with Resolve under 25 shows a cracked icon and has a +50% cooldown.

Example Aid actions: Amos *Shield Wall* (blocks all hits on the controlled character for 3 s), Ys *Cutting Beam* (line, 6 Ward hits), Pell *Decoy Drone* (enemies target it for 5 s), Calder *Psalm* (cure Doubt and Stun party-wide), Grael *Chain Sweep* (pull all enemies within 8 m together), Tamsin *Rain of Arrows* (area, 4 s).

## Armor of God, the Mark and the Seal

Equipment uses the six Armor of God slots from Ephesians 6:13-17, each with one clear combat job, so a player can tell what a slot does from its name. The Mark and the Seal change who the party fights and which statuses can touch them; combat itself never forces anyone to take the Mark.

### The six slots

| Slot | Item type | Main stats | Combat job |
| --- | --- | --- | --- |
| Sword of the Spirit | Weapon | ATK, HIT, Ward damage | Sets the basic chain and which Arts can be equipped |
| Breastplate of Righteousness | Body armor | DEF, HP | Physical survival |
| Helmet of Salvation | Headgear | RES, VG | Resists Sorcery and Vigor drain; some helmets block Doubt |
| Shield of Faith | Shield, buckler or charm | Ward pips (+1 to +3), block | "Extinguish the flaming darts" (Eph 6:16): chance to negate projectiles (10% to 35%) |
| Belt of Truth | Belt | Crit rate, status resistance | Truth against deceit: resists Doubt and Forgetting; top belts reveal enemy weaknesses on sight |
| Shoes of Readiness | Footwear | SPD, AVD | Readiness: the *Ready* trait prevents being Surprised; top shoes add +2 frames to the Stand Firm window |

Every character can equip every slot, but item types are limited by class (Amos uses tower shields, Sable uses bucklers, Ys uses frame plating). Ys's slots are relabelled as machine parts in its menu only (Frame, Core, Sensor, Barrier, Bus, Treads), as a small story note: it carries the armor without the meaning.

### Abilities learned from gear

Each piece of gear can teach one **ability** **[G]** (`data/abilities/`, one file each; the gear file's `teaches` names it). The loot loop gains a second reason to wear a piece: what it teaches, not only its numbers.

- **Lent while worn.** A member wearing the piece can use its ability at once.
- **AP.** Every victory gives each party member AP toward each ability their worn gear teaches: 1 AP for an ordinary battle, 3 for a boss or a Unique. Costs run from 6 to 20 AP.
- **Learned for good.** At the cost, the member learns the ability and keeps it after taking the gear off. The victory screen names it ("Rhys learned Second Wind!"). AP and learned abilities are kept in saves.
- **One each.** An ability counts once, however many worn pieces teach it, and learning it does not stack with wearing it.
- **Passive only for now.** The eight in the build are small, always-on effects read by `GameState.stats()` and the party fighter:

| Ability | Effect | AP | Source |
| --- | --- | --- | --- |
| Girded Loins | Max HP +10% | 8 | [G] after Eph 6:14 [S] |
| Morning Watch | +20 Vigor at the start of a battle | 6 | [G] after Ps 5:3 [S] |
| Watchful | Stand Firm window +2 ticks | 10 | [G] after 1 Cor 16:13 [S] |
| Renewed Strength | Vigor regen +25% | 12 | [G] after Isa 40:31 [S] |
| Without Ceasing | Prayer gain +10% | 12 | [G] after 1 Thess 5:17 [S] |
| Second Wind | Heal 5% max HP on landing a Break | 10 | [G] after Judg 15:19 [S] |
| Through a Troop | Damage +15% against a Broken target | 14 | [G] after Ps 18:29 [S] |
| Stedfast | +1 Ward pip | 20 | [G] after 1 Cor 15:58 [S] |

### Bond seals (set bonuses)

The story bible says set bonuses come from Fellowship scenes, not drops. Each pair Fellowship milestone (affection 40, 70, 90) unlocks one **bond seal** on one of the six slots. A bond seal is active when **both characters of that pair are in the active party** at the same time.

- Affection 40: +5% to that slot's main stat for both.
- Affection 70: the pair's **Duet Art** unlocks. It is picked from the Command ring (which pauses), costs Vigor from both, and fires a joint attack (example: Ilka slings while Amos throws her up on his shield).
- Affection 90: **Full Armor** for that pair: when either falls under 25% HP, both get a 3 s Faith barrier, once per battle.

### The Mark in combat

- **The Marked** are an enemy type from Act II on: Concord citizens and soldiers carrying the Mark's light in the hand or forehead. They **Rally** each other: each Marked enemy gives others within 10 m +5% ATK (max +25%). Breaking one cancels its Rally for the rest of the fight.
- **Fallen companions.** Juno or Hesper, if they took the Mark, return as Act IV bosses with their party Arts, gear and AI tactic, plus Rally. Their battle barks reference the player's choices.
- The Mark choice happens only in story scenes. No battle mechanic can make a character take it, and Resolve never changes in battle.
- **Cassius Vend** (Act II king) uses the Mark economy: each of his hits raises the price of one party consumable for the rest of the act. This is a fight-specific script, not a general rule.

### The Seal

- From the Act II sealing scene, all party members are **Sealed**: immune to **Torment** (locust sting) and to any effect tagged *harms the unsealed* (Rev 9:4).
- Before then, Act I locusts can Torment the party, which teaches the status early so the Seal feels like relief.
- Lucan Rusk's fight (the Abyss) uses this: his own locusts Torment him because he has no seal, which opens his Ward mid-fight.

### Enemy factions

The story bible's rule: the party never fights souls of the dead. Enemies are one of four factions, each with a combat identity.

| Faction | Examples | Identity |
| --- | --- | --- |
| Unclean spirits | Wanderers of waterless places, the frog-spirits of Megiddo | Cast Sorcery, drain Vigor, low Ward, weak to Psalm of Rest |
| Concord machines | Rig drones, warders, the Image of the Beast | High Ward, armored, weak to Crushing Arts and Ys's beams |
| Concord soldiers and the Marked | Marines, inquisitors, oracle-house guards | Rally, Captains common, use cover and ranged attacks |
| Abyssal beasts | The locusts (Rev 9:7-10), Leviathan | Fast, Torment, big telegraphs |

## Formulas and tuning numbers

All numbers here are first-pass values for the prototype, meant to be tuned in play. Keep them in data files (Godot Resources), never hard-coded, so they can be changed without a rebuild. Round damage to whole numbers after all multipliers; the damage cap is **9999** until the late skill *Beyond Measure* raises it to 99999.

### Physical damage

```latex
\mathrm{dmg} = \mathrm{ATK} \cdot \frac{P}{100} \cdot \frac{100}{100 + \mathrm{DEF}_{eff}} \cdot E \cdot C \cdot V \cdot M
```

- P = move power (basic hit 100, Arts 150 to 600), plus proficiency bonus.
- DEF\_eff = target DEF, or 0 if the target is Broken.
- E = element multiplier: weak 1.5, normal 1.0, resist 0.5, immune 0, absorb -1 (heals).
- C = critical: 1.5 on a crit, else 1.0. Base crit 5% + Belt of Truth bonus; 100% on a Broken target.
- V = variance, uniform random 0.95 to 1.05.
- M = every other multiplier, applied as one product: formation tier, Zeal (1.4), Linked Art (1.15 or 1.25), Captain buff on enemies (1.2), Rally, Radiance (0.1).

### Gift damage and healing

```latex
\mathrm{gift} = \mathrm{FTH} \cdot \frac{P}{100} \cdot \frac{100}{100 + \mathrm{RES}} \cdot E \cdot V \cdot M
```

```latex
\mathrm{heal} = \mathrm{FTH} \cdot k + b
```

Heals ignore RES and never crit. k and b are per gift (see the gift table). Overheal is wasted.

### Hit chance

```latex
p_{hit} = \mathrm{clamp}\left(0.90 + \frac{\mathrm{HIT} - \mathrm{AVD}}{400},\ 0.50,\ 0.99\right)
```

Gifts and Aid actions always hit. Attacks on a Broken or Stunned target always hit.

### Ward damage

```latex
W = w_{move} \cdot m_{type} \cdot \left(1 + \frac{\mathrm{ATK}}{1000}\right)
```

w\_move is the per-hit Ward value (basic hits 10 to 35 from the weapon table; Arts 40 to 150). m\_type is 1.0 for basic, 2.0 for Crushing Arts, 0.5 for gifts. One pip = 100 Ward points. Stand Firm removes one pip directly.

### Vigor

- Art cost: 8 to 40 Vigor at level 1, scaling with Art tier, reduced by proficiency (up to -20%).
- Regeneration: **none in battle** by default (the classic rule). Sources: Stand Firm (20% or 30%), Psalm of Rest, items.
- Sorcery drain: enemy Sorcery deals Vigor damage = power x 100 / (100 + RES) instead of, or as well as, HP damage. Vigor at 0 means Down.

### Growth curves (levels 1 to 99)

```latex
\mathrm{EXP}_{next}(L) = \mathrm{round}\left(24 \cdot L^{2.3}\right)
```

```latex
\mathrm{Stat}(L) = \mathrm{base} + \mathrm{growth} \cdot (L - 1) + \mathrm{late} \cdot \max(0,\ L - 50)^{1.2}
```

| Stat | Base (Rhys) | Growth per level | Late bonus |
| --- | --- | --- | --- |
| HP | 220 | 38 | 4 |
| VG | 40 | 4.5 | 0.5 |
| ATK | 24 | 5.2 | 0.6 |
| DEF | 18 | 3.6 | 0.4 |
| FTH | 10 (Act I), 30 after Act II | 4.0 | 0.5 |
| RES | 14 | 3.0 | 0.4 |
| HIT | 40 | 2.0 | 0 |
| AVD | 30 | 1.6 | 0 |
| SPD | 50 | 0.3 | 0 |

Other characters scale these by role: Tank (Amos) HP x1.3, DEF x1.4, SPD x0.8. Support (Ilka, Calder) FTH x1.5, ATK x0.7. Ranged (Ys, Tamsin, Juno) HIT x1.3, DEF x0.8. Rogue (Sable, Veyla) SPD x1.2, AVD x1.4, HP x0.85.

### Encounter tuning

| Target | Value |
| --- | --- |
| Normal battle length | 25 to 45 s at even level |
| Captain battle | 60 to 90 s |
| King (boss) battle | 4 to 8 min, 3 phases |
| Normal enemy HP | about 6 to 10 basic hits from the controlled character |
| Normal enemy Ward | 1 to 3 pips (Break in about 4 to 6 s of focused attacks) |
| Captain Ward | 4 to 6 pips |
| King Ward | 8 to 12 pips; Breaks every 30 to 45 s with good play |
| Damage taken | A normal enemy's hit costs about 6% to 10% of max HP at even level; a king's big telegraphed attack 35% to 50% |
| Prayer in a normal battle | about 60 to 120 (gifts are mostly a boss and Captain resource) |
| Prayer in a king battle | about 400 to 600 over the fight (4 to 6 Petitions) |
| EXP per normal battle | enough that 12 to 15 battles is one level at the area's target level |

### Difficulty

| Setting | Enemy HP | Enemy damage | Stand Firm window | AI Stand Firm |
| --- | --- | --- | --- | --- |
| Pilgrim (easy) | 0.75 | 0.70 | frames 1 to 14 | 70% |
| Faithful (normal) | 1.00 | 1.00 | frames 1 to 10 | 50% |
| Martyr (hard) | 1.40 | 1.35 | frames 1 to 8 | 35% |

## Presentation: camera, art, sound and UI

Battles should look like a PS1-era game lit and colored like a modern remaster of a dark gothic action RPG: low-resolution, low-poly arenas under a single warm light source in deep darkness, with heavy, physical sound and sparse, mournful music. This is a direction for an original look, not a copy of any other game's assets, layouts or music.

### Camera

- Fixed three-quarter view, about **50 degrees down**, like the classic action JRPGs and the isometric feel of gothic action RPGs. It frames the controlled character slightly below center and zooms between 14 m and 22 m wide to keep every combatant on screen.
- Camera never rotates in battle (keeps 8-direction sprites readable). Shake on big hits: 0.3% to 0.6% of screen height, 0.15 s.
- **Hit-stop:** 3 frames on basic hits, 5 on Arts, 8 on a Break, 12 on a Stand Firm. Time briefly slows to 30% for 0.25 s on Break.

### Art direction for battle

- **Light is the palette.** Each arena has one main warm light (torch, brazier, furnace glow, the party's lamp) and falls to near-black at the edges. Characters carry a small lamp light so they never vanish. Gehenna is lit from below in orange; Tartarus has only the lamp.
- **Color.** Desaturated browns, iron greys and bone, with rare saturated accents: blood red for danger and the red Stand Firm flash, burnished gold for the party's gifts and Prayer, sick violet for Sorcery. The kings' seraph disguises are the only clean, bright white in the game, which makes them read as wrong.
- **PS1 rendering.** The PS1 feel (vertex snapping, nearest-neighbor textures, light dithering, color banding) is a set of stylistic shaders on a modern renderer, not a low resolution. Each one is a toggle and scales with resolution, so the game looks the same at 800p and at 4K (see Graphics presets).
- **Sprites.** Characters and most enemies are 8-direction sprites pre-rendered from 3D models (the method many late-1990s games used), rendered at four times their on-screen size at 1080p so they stay sharp at 4K. Bosses and kings are low-poly 3D.
- **Gifts look different from Sorcery.** Gifts are quiet and warm: a kneeling pose, a column of gold dust, a soft bell. Sorcery is loud and wrong: violet smoke, sigils, distorted voices. This makes the story's "gifts are not spells" visible.
- **Gore** is limited to blood sprays and dark stains (Teen-rating level); no dismemberment.

### Graphics presets

The look comes from art direction (palette, color grading, light placement, fog color, sprite art), and that is identical in every preset. Presets change only resolution and effect quality, so Ultra on a strong PC and the Steam Deck preset show the same picture at different sharpness.

| Setting | Ultra (PC) | High (PC) | Steam Deck | Low (older PCs) |
| --- | --- | --- | --- | --- |
| Resolution | Native, up to 4K; optional 1.5x supersampling | Native | 1280 x 800 native | Native |
| 3D render scale | 1.0 (or 1.5) | 0.85 with FSR 2 | 0.75 with FSR 2 (quality) | 0.6 with FSR 2 |
| Frame rate | Uncapped, 120+ | 60+ | 60, or 40 at 40 Hz to save battery | 30 to 60 |
| Anti-aliasing | MSAA 4x (no TAA, keeps edges crisp) | MSAA 2x | FSR 2 only | FSR 2 only |
| Shadows | 4096 atlas, soft, high | 2048, soft | 2048, hard | 1024, hard |
| Volumetric fog | Full resolution | Full | Half resolution | Off (flat fog) |
| Lighting | Baked lightmaps + dynamic torch lights, SSAO and SSIL | SSAO, SSIL | SSAO at half resolution, SSIL off | Off |
| Glow and grading | On | On | On | On |

- Godot's Forward+ renderer (Vulkan) runs on both PC and the Deck, so one shader set serves every preset. FSR 2 is built into Godot 4.2 and later as a 3D scaling mode.
- UI, text and sprites always draw at native resolution, unaffected by the 3D render scale.
- Detect the Deck on first launch (Steam sets a SteamDeck environment variable there) and pick its preset automatically. Every value stays editable in Settings.
- Keep each preset as one Godot Resource so the prototype can switch them at runtime and the Deck preset can be profiled on its own.

### Sound effects

- Weighty and dry, recorded-sounding rather than synthesized: metal on bone, cloth, leather, chain, stone. Every hit has three layers (impact, material, a low thump).
- Distinct signature sounds the player learns to listen for: the **Stand Firm ring** (a struck anvil with a bright tail), the **Break** (a cracking iron shield and a low choir hit), Prayer filling a Petition (a single tolling bell), the **red flash** cue (a short metallic scrape).
- Enemies have readable vocal telegraphs: big attacks start with a breath or a roar 0.5 s before the flash.

### Music

- Sparse, acoustic and mournful, all original: slow fingerpicked or bowed acoustic guitar, cello and viola drones, hand percussion, ambient field textures (wind, dripping, distant bells), and a small choir for bosses. Avoid bright brass fanfares except at true angelic moments.
- **Normal battle theme** in three stems tied to the Hymn Gauge: tier 0 is percussion and drone; tier 1 adds the guitar or cello melody; tier 2 adds a counter-line; tier 3 brings in the choir. Stems crossfade in 1 s at the bar line.
- **King themes:** each of the ten kings has a motif that starts as a beautiful, consonant hymn (the disguise) and turns dissonant when Discernment exposes them. Exposure switches stems instantly.
- **Victory** is not a fanfare: a short, tired resolution on guitar and a bell (3 s). Defeat is silence and one low string note.
- Sacred music in the score uses only public-domain texts and tunes (for example, plainchant or psalms from the KJV or WEB), per the story bible's licensing note.

### Battle UI

- **Controlled character:** two orbs at the bottom corners, red HP on the left and blue-grey Vigor on the right, in iron frames with a parchment backing. The other three allies show as small portraits with thin HP and Vigor bars along the bottom center.
- **Prayer meter:** a thin gold bar in three segments above the ally portraits. A full Petition rings a bell and flashes the segment.
- **Hymn Gauge:** three candles beside the Prayer bar; each tier lights one.
- **Enemies:** name, HP bar and Ward pips (small iron shields) over the targeted enemy only; others show only Ward pips. Broken enemies show a cracked shield icon and a countdown ring.
- **Called to Aid:** a cross of four small portraits around a D-pad icon on the left, greyed during cooldown with a radial timer.
- **Ring menus** (Prayer and Command) open around the controlled character, on an iron and parchment ring. Items, gifts and costs are in a gothic serif face; use an open-licensed font (for example, one under the SIL Open Font License).
- Damage numbers: white normal, gold crit, red for damage taken by the party, violet for Vigor drain.

## Godot implementation notes

The battle runs as its own scene on a fixed **60 Hz physics tick**, with every number above loaded from Resource files. Node and class names below are suggestions; the prototype may already use its own.

### Scene and class layout

| Piece | Godot type | Job |
| --- | --- | --- |
| BattleDirector | Node (autoload) | Starts battles from field contact, holds the snapshot for Retry, hands out rewards |
| BattleArena | Node3D scene per biome | Floor, fog wall (StaticBody3D ring), lights, spawn points, hazards |
| Combatant | CharacterBody3D | Shared by party and enemies; owns Stats, WardComponent, StatusComponent, ActionStateMachine |
| PlayerController / AIController | Node (child of Combatant) | Exactly one active; switching character swaps which one is enabled |
| ActionStateMachine | Node | States: Idle, Move, Attack(n), Art, LinkWindow, Backstep, StandFirm, Pray, Stunned, Broken, Down, Flee |
| HitBox / HurtBox | Area3D | Frame-ranged hitboxes driven by the move's data; HurtBox reads them |
| PrayerMeter, HymnGauge | Node in BattleDirector | Party-wide resources, emit signals for the UI and music |
| MusicDirector | Node (autoload) | Plays battle stems and crossfades by Hymn tier and boss phase signals |
| Data | Resource (.tres) | CharacterData, ArtData, GiftData, WeaponData, EnemyData, FormationData, TacticData, AidData |

### Rules that are easy to get wrong

- **Frame windows** (Stand Firm, link windows, cancel frames, red flash lead) count physics ticks, not rendered frames, so they behave the same at 30, 60 or 90 fps on the Deck.
- **Telegraph first.** An enemy attack's data lists the red flash start and the hitbox start; the flash must lead the hitbox by at least 12 ticks (8 on Martyr) or the attack is invalid. Add an editor check.
- **Pausing.** Ring menus with 2+ Petition gifts set `get_tree().paused = true`, with UI nodes on `PROCESS_MODE_WHEN_PAUSED`. The 10% slow for 1 Petition uses `Engine.time_scale = 0.1`, and frame windows must use scaled time.
- **Determinism for Retry and Deck suspend.** Seed one RandomNumberGenerator per battle and store the seed with the snapshot.
- **AI staggering.** Give each AI controller a random 0 to 14 tick offset so the four allies never think on the same tick.
- **Input.** Define InputMap actions by name (attack, backstep, prayer\_ring, command\_ring, art\_1, art\_2, shortcut\_mod, switch\_mod, aid\_up, aid\_right, aid\_down, aid\_left, target\_next, target\_prev, target\_nearest, party\_order). Read the last-used device to choose button glyphs.
- **Steam Input.** Ship a default gamepad config so the Deck needs no setup; GodotSteam can be added later for Steam Input action sets when Steamworks work starts.

### Build order for the slice

1. Movement, basic 3-hit chain, run-to-target, one enemy type with a telegraphed attack.
2. Backstep and Stand Firm with the frame window, hit-stop and the ring sound.
3. Ward pips, Break, and the Broken state.
4. Party switching and the AI with three tactics (Attack Nearest, Stay Back and Support, Heal Only).
5. Arts on LB and RB with close and far variants, then Linked Arts.
6. Prayer meter, the Prayer ring, and three gifts (Healing, Faith Shield, Discernment).
7. Field symbols with Ambush and Surprised, the candle-out transition, and Victory and Retry.
8. Hymn Gauge with music stems, then Called to Aid.

### Decisions

- Rhys's Act I tech skills use a separate Concord Battery that the Mark later cuts off (see Core combat).
- Graphics scale by preset: Ultra on PC, plus a Steam Deck preset with the same look (see Presentation).
- Duet Arts are chosen from the Command ring.
- Six formations at launch, more added later.
- Veyla receives the word of knowledge gift late in her arc.

## Sources

- [Requiem: The Ten Kings story bible](https://claude.ai/artifact/DvBSKADvhJfaj3EY1nUtAS)
- Genre research (published guides, interviews and frame data on classic action JRPGs and gothic action RPGs) is kept outside the repository, so no other game is named here.
