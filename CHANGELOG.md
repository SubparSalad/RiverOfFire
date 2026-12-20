# Patch notes

All notable changes to *Requiem: The Ten Kings*, newest first. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/) while the game is pre-1.0: a minor version is a new playable build, a patch is a fix or tuning pass.

Sections in each release: **Added** (new content and systems), **Changed** (tuning and reworks), **Fixed** (bugs), **Art and audio**, **Under the hood** (tools, tests, CI).

## [Unreleased]

### Added
- **Harrowmere, Ilka's home town.** In the Opening and Act I the town stands where the crater opens later, and the world map offers it instead of the crater until it is swallowed. Walk its square and well, the market stalls, the Venn house, the chapel and the Sling Gallery behind it, the smithy and Pell's junk heap, the weaver's, the healer's, the inn, and the sheepfold with its flock. The widow at the well, Farmer Joel and his wife, Pell, Calder and Amos say their Opening lines from the game script, and most have a line of their own for each visit after. Every town is now built from its files, and the town you are in is kept in your save.
- **Five more crafts and fishing.** Cooking, Compounding, Writing, Husbandry and Fishing join the Skills page with fifteen new skills, and the Craft page groups its recipes by craft: 27 new recipes, from lentil stew, honey cakes and fish and loaves to Balm of Gilead, oil and wine, psalm scrolls and a shepherd's whistle. Crafted food heals (Pell loves honey cakes), salves and scrolls restore Vigor, Prayer or Resolve, and AI allies eat healing food from your pack in battle. Lydia's stall now sells ingredients in a scrolling list. Ilka starts with Compounding, Writing and Husbandry. Cast a line at the Lake's jetty and east shore, or at a pool in the Dry River's stream when it runs: press A when the float dips to land musht, sardines, catfish or barbel, with a wider window as Fishing and Stillness rise, bait on the hook and a reed rod. The game counts every fish toward 153 (John 21:11) and keeps it in saves.
- **Lost Coins and Empty Jars.** The first finds of two hidden sets lie in the Dry River valley, Bethabara, the Lake, the Wilderness of Tombs and the Gates of Hades (13 coins and 5 jars of the game's 50 and 24). A coin glints only while the party's lamp is lit and the leader walks or stands still nearby; press L3 [Shift] to toggle walking. Hold B [Hold K] beside a heap of stones or ash to sweep it and turn up a buried coin, and press A to pick a find up. The **Book of Deeds**, at the foot of the camp menu's Quests page, counts both sets and names Widow Hanna's next reward. Finds are kept in saves; older saves load with none.
- **Camp rests and Act I's Fellowship scenes.** After praying at an attuned world map waystone, **Rest here** makes camp by a small fire: full HP and Vigor and Prayer +30, free, and a waiting camp Fellowship scene plays. The script's 31 Act I Fellowship scenes are in the game, with their responses (affection, Resolve, Harvest) listed one under another: they play in Act I at camps, on their lead's route, and at Ashgate's and Kinneret Landing's inns once those towns are built; many wait for Ys, Amos and Calder to join.
- **The *Daystar*, falling: the first story dungeon.** Rhys's Opening is playable from the debug room (**Go to: the Daystar**): burning corridors whose vents flare and gutter, a duct fire that spreads, Ys's twenty-second bulkhead that shuts for good, the crewman under the beam, a crawlway the long way round, Concord warders and ship sentries you can see on patrol, an emergency medical station, and the **Fire-Control Drone**, which sprays burning foam and stamps until three Breaks rupture its tanks. The escape pod ends it. Fire costs HP while you stand in it but never drops anyone below 1. Built on a new dungeon kit: a dungeon's rooms, doors, hazards, lights, enemies and story beats are one file in `data/dungeons/`. See the [walkthrough](docs/guides/walkthrough.md#the-daystar-falling-) and the [bestiary](docs/guides/bestiary.md#the-fire-control-drone).
- **Choose your lead.** New Game now asks **Whose story do you follow?**: Rhys Kade, the Concord ensign, or Ilka Venn, the shepherd's daughter. Your lead walks first, stands first in the party, is the one the endings follow, and is kept in saves (older saves load with Rhys). The debug room can switch it and play any scene of the game script from the Prelude to the end of Act I, through the dialogue box, with its choices, cards and effects.
- **Act I side stories on the world map.** Mending Nets at Kinneret Landing (fetch twine, mend three nets, 40 denarii), Locust Season at a farmhouse by the Lake (hold the door, Harvest +3) and The Man at the Tombs (bring Grael clothes from the Concord station). They open only in Act I: until Act I is built, reach them through the debug room's act switch.
- **Side story: Tobin's Trail.** After praying at the Gates' waystone, the quest log follows Tobin's carved marks. Once the gates are held, look low inside the porter's arch (a gold star on the minimap) for his second mark. The trail waits at 2 / 14 for the realms below.
- **Endings in the debug room.** The debug room names the ending your run would reach, sets the rescue count (+50, up to 412) and the flags and Marks the endings read, and opens a parchment card for each of the ten named endings: what happens, its scripture card, the rescue tier, a companion card for each party member and the last image. No ending plays yet.
- **Waystone fast travel.** Each world map region now has a pilgrim's waystone: on the road out of Bethabara, by the Lake's landing and on the tombs track. Press A beside one to pray and attune it; from any attuned waystone, **Travel** takes the party to another attuned one in an open region, Bethabara's and the Gates' camp included. Attuned waystones show pale blue on the minimap and are kept in saves.
- **An objective marker.** A gold diamond shows where the objective line sends you: it floats over the spot with the distance in metres, or sits at the screen edge pointing the way when the spot is out of view, and the minimap marks it too. In town it points at the person you need or the way out; in the Gates at the waystone, the door and the gates; on the world map at the place, or the pass into the next region.
- **Fast-forward in dialogue.** Hold RB [R1] or Ctrl: each line shows whole and moves on after a short read pause. Choices still wait for you. It also turns the prologue's story cards.
- **Skip a scene.** In a conversation of four lines or more, press Back / View or Backspace and confirm **Skip this scene?** (Keep watching is the default). Skipped lines still go to the Log, and whatever the scene gives (quests, items, companions, story steps) still happens; a skip ends at the next choice. Hints for both sit at the bottom of the dialogue box.
- The camp menu and the save slot name where the party is: the town, the dungeon, or the world map region (the Lake, the Wilderness of Tombs).
- **A bigger world map.** Two new regions join the valley of the Dry River: **the Lake**, through a pass in the north wall, and **the Wilderness of Tombs**, through a pass in the east wall, each with its own random encounters. Regions load as you near them and unload behind you, and the region's name shows as you cross.
- **The world changes with the act.** Each region has a look per act: a full river in the Prelude, the green valley in the slice, a dry bed under a smoke-dark sun with locusts on the horizon in Act I, and dust in Act II. Before Act I only the valley is open. Try it from the debug room's **Act** setting.
- **Skills and specialties.** Battles now give SP, which you spend on skill ranks on the camp menu's new **Skills** page. Each rank raises a stat. Smithing, Weaving and Engineering open when all their skills reach rank 1, and every recipe needs one of them at a set level. Ilka starts with Weaving, Pell joins with Engineering, Tamsin joins with Smithing, and Rhys can open Smithing with his first 20 SP.
- Harvest (hidden) and affection between each pair of party members, kept in saves; returning the lost ewe and sparing foes raise Harvest, the inn's Fellowship scene draws Rhys and Ilka closer.
- The Bethabara waystone by the north gate takes you down to the Gates once you have read it, and praying at the Gates waystone after the Porter offers the way home.
- Inn scenes for Pell ("Junk Run") and Tamsin ("Tamsin's Trail") after each joins, from script chapter 37.
- A debug room in the camp menu when the game is started with `-- --debug`: party, levels, Harvest, affection, Resolve, flags, supplies, jumps between places and the Porter fight.
- Random encounters by terrain, enemy families and tiers, four Uniques, gear, ammo, crafting at camp, loot drops and a quest log; Pell and Tamsin can join.
- Painted portraits in dialogue and menus, a right-side party HUD, a minimap, field chatter bubbles, area banners, a dialogue log and an objective line.
- **The game script, parts 2 and 3**: Acts II to IV, the endings, the Babylon path, Fellowship and secret Fellowship scenes, Naioth and the side stories.
- Player guides in [`docs/guides/`](docs/guides/README.md): getting started, walkthrough, strategy, party tactics, characters, arts and gifts, items, bestiary, crafting (one guide per craft), secrets, Harvest and endings, world atlas, side content, glossary, FAQ.
- This changelog, a contributing guide, and issue and pull request templates.
- A rewritten README with build status, controls, guides and roadmap.
- **The game script, part 1** in [`script/`](script/README.md): the Prelude, both Openings and Act I (chapters 3 to 10), with continuity notes and a script lint check in CI.

### Fixed
- Quest notices no longer print over the camp menu's party panel: one that comes while a menu is open waits and shows once the menu closes, and two at once stack instead of overlapping.
- A press while a dialogue line is still appearing now shows the whole line. Before, the line went on typing and the press seemed lost.
- Buttons in menus, the battle HUD and dialogue choices now use the iron frames, gold-leaf selection and EB Garamond. They had fallen back to the engine's plain look, because the game's theme did not reach menus drawn on their own layer.

### Art and audio
- Damage and heal numbers, Break and Stand Firm popups, the Ward pips and the battle HUD's HP, Vigor and Prayer numbers are now set in a chunky pixel font of the game's own, outlined so they read on any ground, in the style guide's colours (Bone for hits, Ember for criticals, Holy for healing, Blood when the party is hurt). Names stay in EB Garamond.
- The master palette now matches the style guide: 50 colours, ten ramps of five (Life, Sky, Ash, Bone, Blood, Ember, Bronze, Sulfur, Concord, Holy). Per-act party palette swaps are in place for later acts.
- The party's sprites wear the journey: road dust on the surface at the start of the slice, scorched and grey from the first descent through the Gates onward. Their portraits and HUD faces change with them. The debug room can step through the acts to preview each look.
- A small flame cursor marks the selected menu item, beside the gold leaf.
- New type: EB Garamond for all text and Uncial Antiqua for titles and place names. Prayer ring pips and quest marks are now diamonds (◆ filled, ◇ empty).
- Menus and dialogue use wrought-iron frames on dark Ash panels with gold leaf only on the selection, and a parchment frame for reading surfaces.

### Under the hood
- The game script is in the game: `tools/script_to_scenes.py` turns every sub-scene of chapters 00 to 10 into a scene file in `data/scenes/` (lines, stage directions, cards, choices with their parsed effects, `{conditions}`, battles, items, codex entries), and `scripts/story/scene_runner.gd` plays one, naming LEAD and CO-LEAD after the chosen lead, following routes, story flags and the party, and applying Harvest, Resolve, affection and flags. The script-lint workflow runs the converter's `--check`, so the scene files never drift from the script, and the smoke test plays a crafted scene and real ones. Long choice options now wrap and share the dialogue box's row.
- **Side stories as data.** A quest file in `data/quests/` can now carry its own scenes, stage points, conditions, opening rule, acts and reward (`scripts/data/side_stories.gd`), and plays with no code of its own.
- The ten named lead endings and the three rescue tiers live in resource files (`data/endings/`, `data/ending_tiers/`), and `scripts/data/endings.gd` picks the ending a run reaches by priority, following the story bible's matrix, with simple marked rules where the matrix leaves a gap. The smoke test checks every ending file, the pick for crafted runs and the ending card viewer.
- Bethabara's layout is a file (`data/town_layouts/bethabara.tres`, named by its place file): ground, houses, the inn and chapel, the well, Lydia's stall, the waystone, walls and the north gate, lamps, trees and grass. The town is built from it piece by piece and stands and collides exactly as before; the smoke test checks the counts and where the inn door, the shop counter, the gate and the waystone stand.
- Items, gear, ammunition, crafting materials and recipes, quests, enemies and Uniques, encounter areas, the party's starting stats and gear, field chatter, Fellowship scenes, the Porter's numbers, Bethabara's townsfolk and Lydia's stock now live in resource files under `data/`, so content can be added without touching code (roadmap Phase 1). The smoke test checks every id one file uses in another.
- The world map is a grid of regions (`data/regions/`) on one shared height field, so neighbours meet without a seam. A streamer builds a region in small steps over several frames as the party nears it and frees it once the party is far away. Each region names its look per act from `data/dressings/`. The smoke test checks the seams, the passes, the streaming and the act looks.
- Towns and dungeons have their own files (`data/places/`): where each stands on the world map, what entering it does, and what it offers inside (townsfolk, shop, inn price, Fellowship scenes, encounter area, chatter). The world map's slowest build steps are split into smaller batches so a region streams in without a stutter.
- The repository is reorganized: design documents in `docs/design/`, player guides in `docs/guides/`, with a `docs/README.md` index. Godot skips `docs/`, `script/` and `tools/` through `.gdignore` files.
- Other games are no longer named anywhere in the repository; the design intent is described in neutral terms instead.

---

## [0.4.0] — 2026-12-06 · "Wind in the Grass"

### Added
- `docs/design/tuning.md`: every combat number (regeneration, cooldowns, boss timings) and the genre archetypes it was compared against.
- **Ground clutter and sky**: wind-swayed grass and wildflowers, leaf cards on trees, a painted cloud sky, oak copses and river shingle on the surface. Bethabara's grass is about three times denser.

### Changed
- **Vigor and Battery play differently.** Ilka's Vigor is a *regenerator* (5/s base: 7.5/s standing or moving, 2.5/s while attacking; +2 per landed hit), like a modern action JRPG's technique gauge. Rhys's Battery is a *generator* (1.5/s base: 2.25/s idle, 0.75/s attacking; **+6 per landed hit**), like an isometric action RPG's rage resource.
- **Stand Firm refills more:** 35% of max Vigor or Battery (45% under 30% HP), up from 20% (30%).

---

## [0.3.0] — 2026-12-06 · "The Green Valley"

The surface becomes a living world, and the design documents move into the repo.

### Added
- Design documents in `docs/`: story bible, combat spec, style guide, content scope.
- `CLAUDE.md` with the project's standing rules, so every development session starts from the same decisions.

### Changed
- **The prologue is green.** Bethabara and the Dry River country are now sunlit and alive (grass, fig trees, a flowing stream), so the darkness below the Gates lands harder. The world map has a higher sun and a wider stream.
- The red fog at the Gates of Hades is thinner, so the bronze doors read clearly.

### Art and audio
- Taddeus Gall wears an A-line greatcoat with a ragged, split hem and lapels.
- Rocks and leaves are lit correctly; the well in Bethabara has a plank roof.

---

## [0.2.0] — 2026-12-06 · "Bethabara"

The slice grows from one dungeon into a full loop: town, world map, dungeon, king, and home again.

### Added
- **Bethabara**, a walled town of the Way. Six townsfolk to talk to, Lydia's stall (Barley Loaf, Balm of Gilead, Lamp Oil, Myrrh), Hosea's inn (10 denarii to rest and save) with a Fellowship scene on the first night, and a reunion scene after the boss.
- **World map** of the Dry River country between Bethabara and Harrowmere Crater, with a roaming band of warders.
- **Title screen** with New Game, Continue, Options and Quit.
- **Camp menu** (Start / Tab): Items, Status with the six Armor of God slots, Tactics per ally, Gifts and Arts, Options, Save.
- **Saving and loading** to a single save slot.
- **Optional AI-written dialogue** (off by default): townsfolk and party banter written live by Claude in character, with written fallback lines for every scene and a 20-second timeout.
- **Seven AI tactics**: Attack with all your might, Attack the nearest enemy, Attack the leader's target, Protect the leader, Stay back and support, Save Vigor and Battery, Stay out of harm's way.
- **Smarter party AI**: allies step out of telegraphed ground, flank instead of stacking, spend Arts on open targets, turn on the Porter when he hauls on the gates, and feed badly hurt allies bread or balm.
- **Smarter enemy AI**: enemies score targets by distance, threat, wounds and who is kneeling in prayer; spirits take turns; drones kite and lead moving targets.
- Defeat now offers **Retry** from the battle's start, or waking at the waystone.

### Changed
- **The Porter rebalanced** from the AI balance probe: HP 3000 → 1800, DEF 10 → 6, ATK 40 → 34. Exposure from Discernment lasts 25 s.
- **Vigor and Battery regenerate in battle** (Vigor 4/s, Battery 2.5/s, half again when not attacking), and each landed basic hit recharges a little. Art costs were lowered after the first playtest because Arts ran dry too fast. Stand Firm still gives the big refill.
- The AI prays Discernment first when a king is veiled.

### Fixed
- Capsule outlines now draw arms, legs and hooks.
- Type inference errors caught by Godot's stricter parser.
- The crater's entry ring on the world map is wider, so it is easier to walk into.

### Under the hood
- The balance probe reports stats; CI fails on any failed check; a harder caster-targeting test.

---

## [0.1.0] — 2026-12-05 · "The Gates of Hades"

The first playable vertical slice.

### Added
- **Godot 4.7 project** with Linux and Windows export presets.
- **The Gates of Hades** field: a cavern under the Dry River lit by braziers, visible enemy groups (touch one to fight), a waystone that heals and raises Resolve, and a Concord bulkhead that opens only to a Resolve check.
- **Real-time battle** following the combat spec: run-to-target 3-hit chain (100 / 100 / 150), Arts on LB / RB with close and far variants at 6 m, **Stand Firm** (12-tick red flash, 22-tick backstep, ticks 1–10 succeed), **Ward and Break**, the shared **Prayer** meter (0–300, three Petitions) and the **Prayer ring**.
- **Gifts**: Healing, Laying on of Hands and Discernment (Ilka); Wisdom (Rhys).
- **Rhys's Concord Battery** for his tech Arts.
- **King: Taddeus Gall, the Porter**: three phases, Radiance (the seraph disguise) broken by Discernment, Hook Swing, Chain Hook, and Shut the Gates.
- **Graphics presets**: Ultra, High, Steam Deck (FSR), Low; an optional PS1 retro filter (F2).
- Placeholder synthesized sound effects for Stand Firm, the red-flash scrape, Break, the Petition bell, hits, gifts and the gate slam.

### Art and audio
- Procedural pixel sprites with normal and emission maps, snapped to one master palette, lit as 2.5D sprites in 3D scenes.
- Triplanar stone, plank and bronze shaders; rock, lava and flame shaders; the white seraph veil.

### Under the hood
- Headless smoke test covering every combat rule, and a screenshot renderer.
- CI: import, smoke test, Linux and Windows exports, and screenshots at 1080p and Steam Deck resolution, with JPEG previews in the log.

[Unreleased]: https://github.com/subparsalad/riveroffire/compare/main...HEAD
[0.4.0]: https://github.com/subparsalad/riveroffire/pull/1
[0.3.0]: https://github.com/subparsalad/riveroffire/pull/1
[0.2.0]: https://github.com/subparsalad/riveroffire/pull/1
[0.1.0]: https://github.com/subparsalad/riveroffire/pull/1
