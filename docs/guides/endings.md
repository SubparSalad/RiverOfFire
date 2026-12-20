# Harvest and endings ⚠️

> **Spoilers for the whole game.** The endings below are 🗺️ planned and not in the current build. The first section, [Harvest in the slice](#harvest-in-the-slice-), describes the bookkeeping that is already playable ✅, and [Testing endings in the debug room](#testing-endings-in-the-debug-room-) shows how testers can already read every ending's card. The rest follows the [story bible](../design/story-bible.md#branching-and-endings).

The outcome of the war never changes: **the Rider wins in every ending**, because scripture says so (Rev 19:11–21). What you change is what happens to the people: who was brought out, who stood firm, and who ends up beside whom. Across both leads there are **10 named endings** and **more than 120 combinations**.

## Harvest in the slice ✅

The slice already keeps Harvest and affection in the background and saves them, but nothing in it reads them yet: no scene, ending or menu shows them. They exist so that a long playthrough is already recording how you played.

**Harvest.** One hidden number for the party, from **−100 to +100**, starting at **0**. It is never shown outside the debug room. In the slice only two things move it, both toward the Way:

| Act | Harvest |
|---|---|
| Return the lost ewe to Bram (Luke 15:4 **[S]**: leave the ninety-nine and go after the one) | **+3** |
| Spare a Marked enemy that yields in battle (Matt 5:7 **[S]**) | **+2** each (and Resolve +1) |

Nothing in the slice lowers it.

**Affection.** One number from **0 to 100** for each pair of party members, saved in the game. Rhys and Ilka start at **20**. A companion who joins starts at **10** with everyone already in the party. What raises it:

| Act | Affection |
|---|---|
| The first night's Fellowship scene at Hosea's inn | Rhys and Ilka **+3** (and Resolve +5) |
| A recruit's inn scene (Pell, then Tamsin; see [Characters](characters.md#pell-and-tamsin-in-the-slice-)) | That recruit and Rhys **+3** |

Affection is also used to choose who speaks first at a big choice (the member closest to the lead), which the full game builds on.

**Resolve.** A separate number from 0 to 100, starting at 60; the bulkhead scene shows it. Praying at a waystone (+10), the first inn night (+5), and sparing a foe (+1) raise it; losing a battle costs 10. The bulkhead in the Gates needs 50.

## Testing endings in the debug room ✅

No ending plays in the slice, but every one of the ten is already in the game as a card, and the game already knows which one your run would reach. Start with `-- --debug` (see the [FAQ](faq.md#testing-and-the-debug-room)), open the camp menu and go to **Debug**, then scroll to **Endings**:

| Control | What it does |
|---|---|
| **This run would end:** | Names the ending your run reaches right now, from Harvest, the rescue count, the flags below and who took the Mark. It follows every press on the page. |
| **Rescued** | Adds 50 of the Swallowed per press, stops at **412**, then wraps to 0. |
| The ending flags | All four hidden sets found, every secret Fellowship scene seen, the lead took the Mark, the Babylon path, the captive freed, the Eighth Realm entered, the throne taken. Nothing in the slice sets them yet. |
| **… took the Mark** | One per party member: marks a companion as Marked, which keeps a run out of **Not One Lost** and **Every Tear**. The lead's own Mark is the flag above, so the walking leader's switch here counts only once someone else leads. |
| One button per ending | Opens that ending's card. |

The card is a parchment page: the ending's name, its path and lead, how it is reached, what happens, its scripture card, the **rescue tier** for your current count, a **companion card** for each member of the party (Marked, or standing firm with a paired epilogue if their highest affection in the party is above **70**, or a solo one), and **the last image**. Press **(B)** / **K** / **Esc** or **Close** to put it away; up and down scroll a long card.

Where the matrix leaves a run without a row, the game fills the gap simply: on the Babylon path the captive decides (freed is **The Eleventh Hour**, refused is **One Hour of Kings**), on the Way any Harvest below zero is **Through Fire**, and all 412 rescued that misses **Not One Lost** is **The Gathered**. The slice has no choice of lead yet, so the walking leader stands in for it: make Ilka the leader (Tactics) to read her route's cards.

## Harvest: the good and evil system 🗺️

*"Whatever one sows, that will he also reap"* (Gal 6:7) **[S]**.

Harvest is one **hidden** score per lead, from **−100 (Babylon)** to **+100 (the Way)**. The number is never shown. Instead, the menu shows a small field where **wheat and tares** grow side by side (Matt 13:24–30). Other tells: the colour of the lamp, how NPCs greet the lead, Ilka's dreams, and what the shades in Sheol murmur as you pass.

### What moves it

| Toward the Way (wheat) | Toward Babylon (tares) |
|---|---|
| Giving alms (double when no party member is near to see it, Matt 6:3–4) | Pickpocketing, especially the poor |
| Sparing a defeated enemy who surrenders | Killing an enemy who surrendered |
| Rescuing one of the swallowed | Leaving a found captive behind to save time |
| Paying back what was stolen, fourfold | **Selling a rescued captive to Concord slavers** (the worst single act in the game, Rev 18:13) |
| Honest dealing in the Exchange | Insider trading, or fixing Ledger matches |
| Resting on the Sabbath | Buying Mark-forgeries for yourself (for refugees it costs nothing) |
| Telling the truth when a lie would be easier | Lying in key dialogue choices |
| Refusing sorcery relics, and burning them | Equipping sorcery relics (they drain Harvest every hour) |
| Forgiving a rival | Taking revenge on a rival |

### How the party reacts

| Who | Reaction |
|---|---|
| **Amos** | Warns you below 0. **Leaves below −40**; returns only if Harvest climbs back above 0 |
| **The other lead** | Argues below −20. **Leaves at the Act II turning point at −60 or lower** |
| **Sable** | Approves of theft until his own Zacchaeus scene; after it, disapproves more than anyone |
| **Ys** | Reports every theft out loud, every time, in a flat voice |
| **Juno, Hesper, Doran** | The only companions who will follow a lead deep into Babylon |

## The named endings

### The Way

| Ending | How to get it | What you see |
|---|---|---|
| **Every Tear** (secret) | Harvest **+100**; **all 412** rescued; no companion Marked; **all four hidden sets** found; **every secret Fellowship scene** seen | An extended epilogue with a scene for every character, rescued townsperson and rival, ending on Rev 21:4 |
| **Not One Lost** (best) | Harvest **+60** or more; **all 412** rescued; no companion Marked | Every house in Harrowmere is lit (John 18:9) |
| **The Gathered** | Harvest 0 or more; **200 to 411** rescued | Harrowmere rebuilt. **Tobin is home if 300+ were rescued before the last realm** |
| **A Remnant** | Harvest 0 or more; **fewer than 200** rescued | A small camp; the empty houses carry the names of the ones still below |
| **Through Fire** | Harvest **−1 to −59**; refused the Mark but lived carelessly | Saved "but only as through fire" (1 Cor 3:15). The rescued thank the companions, not the lead, and Amos's blessing is missing from the wedding |
| **The Second Death** (worst) | The lead's **Resolve hits 0** at the Act IV offer and you accept | White, then black, then silent credits (Rev 14:9–11) |

**Second chance:** on the Way path, a companion with **affection 70+** can pull the lead back once in the Second Death scene.

### The Babylon path

Unlocks if the lead's Harvest is **−60 or lower** when Ilsabet makes her first offer in Act II and you accept. A fully playable evil branch:

- **Act II:** the lead serves the Prince, unmarked for now. **Juno and Hesper** join already Marked; **Doran** joins unconverted. Every companion of the Way leaves.
- **Act III:** the same seven realms with goals reversed: you herd the swallowed down. You fight the companions you left behind. The Abyss's boss is **Ilka** (Rhys's route) or **Rhys** (Ilka's route).
- **The eleventh hour:** on the Lake of Fire's shore, an unmarked captive asks you to let them go. It is the last chance to turn back. A betrayed companion with **affection 70+** comes to the shore in person.

| Ending | Choice | What happens |
|---|---|---|
| **The Eleventh Hour** | Free the captive | Received fully, like the workers of the eleventh hour (Matt 20:1–16). Quiet and grateful, but companions killed on this path stay dead, and the betrayed decide whether to forgive by affection |
| **One Hour of Kings** | Refuse | Crowned and Marked, rule one hour with the Beast, fall on the Gathering Field (Rev 17:12–14). The epilogue is told by the companions you fought |

The door is open until the Mark, and closed after it (Rev 14:9–11).

### The Serpent's Promise

The deepest secret path: the lead is shown that they are god, and given the strongest form of that idea. In scripture it is the oldest promise there is: "you will be like God" (Gen 3:5).

**The Book of Deeds.** All game long, over 600 named NPCs quietly record how the lead treated them. It is shown only on this path (Rev 20:12).

**To unlock it you need all three:**
1. **All twelve Stones of Remembrance.**
2. **Every king defeated without ever equipping a sorcery relic.**
3. The lead's **Harvest between −20 and +20** on entering Tartarus. The path is offered to the undecided, not to saints or villains.

In Tartarus's deepest dark, a warm voice opens a door below the seven realms: **the Eighth Realm**, built from your Book of Deeds. Everyone you affected stands where you left them. *"Heaven and hell were never places. They were you. You are the god of this world."* (Attentive players will recognise "the god of this world" as one of Satan's titles, 2 Cor 4:4. Nobody points it out.)

At its centre is an empty throne.

| Ending | Choice | What happens |
|---|---|---|
| **You Will Be Like God** | Sit on the throne | The darkest ending. The throne is revealed to stand in the Prince's temple on the Gathering Field (2 Thess 2:4). You were the Beast's final Image all along |
| **In His Image** (true secret ending) | Refuse: "I'm not God. I was made in his image." (Gen 1:27) | The Eighth Realm breaks and its people are released. The epilogue is the Book of Deeds itself: everyone you helped, one by one, with Matt 25:40 |

## Layer 2: the rescue tier

| Rescued | Result |
|---|---|
| Fewer than 200 | **A Remnant** |
| 200 to 411 | **The Gathered** (Tobin home at 300+ before the last realm) |
| All 412, no companion Marked | **Not One Lost** |

The slice rescues **12 of 412** ✅ after the Porter.

## Layer 3: companion fates

- A companion who **took the Mark** (Resolve 0 in their Mark scene) gets a silent card.
- A companion who stood firm gets a solo epilogue, or a **paired** one if their highest affection is above **70**.

| Pair | Epilogue |
|---|---|
| Rhys and Ilka | A wedding in rebuilt Harrowmere, Amos officiating |
| Rhys and Veyla | They travel the Cradle telling the oracle-house towns what happened |
| Ilka and Sable | His empty vaults become Harrowmere's granary |
| Juno and Doran | The two former enforcers train the town watch and argue about everything |
| Calder and Tamsin | He sings, she hunts; her forgiveness of Veyla is the song's subject |
| Amos and Pell | A grandfather she picked herself |
| Grael and anyone | He goes home and tells everyone (Mark 5:20) |
| Ys and Hesper | Rebuilding Concord machines to serve rather than rule |
| Ys alone | It powers down by the town gate after the last of the rescued walks through: "Task complete." |

Romance is limited to adults, stays chaste, and points toward marriage.

## Layer 4: the last image

Every ending except the Second Death closes on the same shot: the holy city coming down, "he will wipe away every tear from their eyes" (Rev 21:1–4). On Ilka's route, the final frame is her mother's hand from the far side of the chasm, now with no chasm between them.

## Checklist for the best ending

- [ ] Rescue all 412 of the swallowed; keep the count above 300 before the last realm for Tobin
- [ ] Keep every companion's Resolve above 0 before their Mark scene (Fellowship, waystone prayer, rescues)
- [ ] Never steal from the poor; repay any theft fourfold
- [ ] Spare enemies who surrender
- [ ] Never equip a sorcery relic; burn the ones you find
- [ ] Rest on the Sabbath
- [ ] For **Every Tear**: all 50 Lost Coins, 12 Stones, the Hundredth Sheep, 24 Empty Jars, and all seven secret Fellowship scenes
