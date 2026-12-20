# Skills ✅ 🗺️

> ✅ playable · 🗺️ planned. Twenty-one skills and eight specialties are in the current main build (0.4.0 plus the Unreleased changes); the rest is from the [content scope](../../design/content-scope.md#the-48-skills) and may change.

## In the build ✅

Open the camp menu and choose **Skills**; left and right change the member. Each line shows a skill, its rank as ten diamonds (◆ earned, ◇ to go) and the SP for the next rank. Highlight a skill to read what it does; press to buy the rank.

- **SP** comes from battle: every member earns 1 SP for every 10 EXP the fight gives (at least 1). Everyone starts with 20 SP, and a recruit joins with 20.
- **Cost:** rank *n* costs 10 × *n* SP (rank 1 is 10, rank 2 is 20, and so on). Rank 10 is the top.
- **Stats:** every rank raises one stat, shown on the Status page.
- **Specialties** open when all their skills reach rank 1. Their level is the average of those ranks, rounded down, and the Craft page's recipes need a level (see [Crafting](README.md#what-you-can-craft-now-)).

| Skill | Group | Each rank adds | Feeds |
|---|---|---|---|
| Mineralogy | Wisdom | +6 max HP | Smithing |
| Concord Tech | Wisdom | +1 Faith | Engineering |
| Color Sense | Senses | +0.05 Speed | Weaving |
| Hammer and Anvil | Handcraft | +1 Attack | Smithing |
| Needle and Loom | Handcraft | +1 Defense | Weaving |
| Tools and Wiring | Handcraft | +1 Attack | Engineering |
| Herb Lore | Wisdom | +6 max HP | Compounding |
| Healing Arts | Wisdom | +1 Faith | Compounding |
| Scripture | Wisdom | +1 Faith | Writing |
| Languages | Wisdom | +1 Faith | Writing |
| Animal Lore | Wisdom | +6 max HP | Husbandry |
| Agriculture | Wisdom | +6 max HP | Cooking |
| Taste | Senses | +0.05 Speed | Cooking |
| Empathy | Senses | +0.05 Speed | Husbandry |
| Stillness | Senses | +0.05 Speed; widens the bite window when fishing | Fishing |
| Weather Sense | Senses | +0.05 Speed | Fishing |
| Knife Work | Handcraft | +1 Attack | Cooking |
| Mortar and Pestle | Handcraft | +1 Defense | Compounding |
| Pen and Ink | Handcraft | +1 Defense | Writing |
| Shepherd's Crook | Handcraft | +1 Attack | Husbandry |
| Net and Line | Handcraft | +1 Attack | Fishing |

| Member | Starts with | Specialties open |
|---|---|---|
| Rhys | Concord Tech 2, Mineralogy 1 | None: one rank of Hammer and Anvil opens Smithing, one of Tools and Wiring opens Engineering |
| Ilka | Needle and Loom 1, Color Sense 1, and rank 1 of Herb Lore, Mortar and Pestle, Healing Arts, Scripture, Pen and Ink, Languages, Animal Lore, Shepherd's Crook and Empathy | Weaving 1, Compounding 1, Writing 1, Husbandry 1 |
| Tamsin | Mineralogy 1, Hammer and Anvil 1 | Smithing 1 |
| Pell | Concord Tech 1, Tools and Wiring 2 | Engineering 1 |

**Tip:** Rhys's 20 starting SP open Smithing at once (10 SP), which is what Ilka's flint and iron shot need. Iron Shot, Pilgrim Boots and the Bronze Helm need level 2: both skills of the specialty at rank 2 or more.

**Cooking and Fishing** have no one to start them: each needs three skills at rank 1 (30 SP). Ilka's three Act I crafts reach level 2 when all three of a craft's skills reach rank 2 (20 SP each, 60 SP a craft). The skill sets in the table below are not sold yet; every skill can be raised on the Skills page.

## The full design 🗺️

Skills have ranks 0 to 10. The first three groups are bought with **SP**; Battle skills use a separate **BP** pool, trained at Naioth's sparring yard and Vesper's arena.

## The 48 skills

| Group | Skills | Each rank adds |
|---|---|---|
| **Wisdom** | Herb Lore, Mineralogy, Scripture, Languages, Concord Tech, Animal Lore, Agriculture, History, Healing Arts, Ledgers, Astronomy, Patience | INT or max HP. **Patience** lowers every other skill's SP cost |
| **Senses** | Taste, Pitch, Rhythm, Color Sense, Keen Eye, Sense of Direction, Night Sight, Weather Sense, Light Fingers, Empathy, Stillness, Faithfulness | DEX or luck. **Faithfulness** adds 3% to a random stat per rank |
| **Handcraft** | Knife Work, Hammer and Anvil, Needle and Loom, Pen and Ink, Tools and Wiring, Chisel and Burin, Mortar and Pestle, Harp and Lyre, Shepherd's Crook, Sickle, Net and Line, Lamp Trimming | STR or DEF. **Lamp Trimming** makes the lamp last longer in the realms |
| **Battle** (BP) | Stand Firm, Swift Feet, Endurance, Strength, Guard, Critical Eye, Prayerfulness, Vigor Flow, Battery Tuning, Aim, Watchfulness, Second Wind | Combat only: wider Stand Firm window, faster Prayer gain, back-attack immunity and so on |

**Buy Patience early.** It makes every later skill cheaper.

## Which skills open each specialty

| Specialty | Skills it needs |
|---|---|
| Appraise | Mineralogy, Keen Eye, History |
| Cooking | Taste, Knife Work, Agriculture |
| Compounding | Herb Lore, Mortar and Pestle, Healing Arts |
| Smithing | Mineralogy, Hammer and Anvil |
| Writing | Scripture, Pen and Ink, Languages |
| Engineering | Concord Tech, Tools and Wiring |
| Engraving | Chisel and Burin, Color Sense, Ledgers |
| Music | Pitch, Rhythm, Harp and Lyre |
| Weaving | Needle and Loom, Color Sense |
| Scouting | Sense of Direction, Night Sight, Weather Sense |
| Husbandry | Animal Lore, Shepherd's Crook, Empathy |
| Pickpocket | Light Fingers, Keen Eye |
| Gleaning | Sickle, Agriculture |
| Fishing | Net and Line, Stillness, Weather Sense |

## Where to buy skill sets

| Set | Skills | Where | Catch |
|---|---|---|---|
| Shepherd | Animal Lore, Shepherd's Crook, Empathy | Harrowmere, then Ashgate | Free from Ilka's family on her route |
| Teacher | Patience, Scripture, Faithfulness | Naioth | Reward for lessons |
| Fisher | Net and Line, Stillness, Weather Sense | Kinneret Landing | |
| Scribe | Pen and Ink, Languages, History | Ebenhold | |
| Smith | Hammer and Anvil, Mineralogy, Keen Eye | Ebenhold | |
| Farmer | Agriculture, Sickle, Knife Work | Mirrowfield | Cheaper with reputation |
| Apothecary | Herb Lore, Mortar and Pestle, Healing Arts | Saltmarch | |
| Hunter | Sense of Direction, Night Sight, Taste | Tamsin's camp | Only if the camp survives |
| Concord Technician | Concord Tech, Tools and Wiring, Ledgers | Port Cassia | **Mark only** |
| Artisan | Chisel and Burin, Color Sense, Needle and Loom | Aurelion | **Mark only; lost when Aurelion burns** |
| Musician | Pitch, Rhythm, Harp and Lyre | Aurelion | **Mark only**, or free from Calder |
| Night Market | Light Fingers, Astronomy, Lamp Trimming | Vesper's black market | Sable's contacts halve the price |

**Missable:** the Artisan set disappears when Aurelion burns at the end of Act II. Concord sets need the Mark, a forgery or a pickpocket, all of which have a Harvest cost except the honest route of recruiting Calder for Music.

---
[← Crafting overview](README.md)
