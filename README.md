<div align="center">

# Requiem: The Ten Kings

**A real-time action JRPG in the classic PS1-era tradition.**
Hand-pixeled sprites in lit 3D scenes · a party that fights together in real time · a descent through seven realms of hell named in scripture.

[![Build](https://github.com/subparsalad/riveroffire/actions/workflows/build.yml/badge.svg)](https://github.com/subparsalad/riveroffire/actions/workflows/build.yml)
![Engine](https://img.shields.io/badge/engine-Godot%204.7.2-478cbf)
![Platforms](https://img.shields.io/badge/platforms-Linux%20%7C%20Windows%20%7C%20Steam%20Deck-555)
![Status](https://img.shields.io/badge/status-vertical%20slice-b8860b)
![Version](https://img.shields.io/badge/version-0.4.0-informational)

[Play it](#play-it) · [Player guides](docs/guides/README.md) · [Game script](script/README.md) · [Patch notes](CHANGELOG.md) · [Design docs](docs/README.md) · [Contributing](CONTRIBUTING.md)

</div>

---

> *"And the earth opened its mouth and swallowed them up, with their households."* — Numbers 16:32

Centuries from now, the Concord rules the stars from its shining cities. Earth, the Cradle, was abandoned long ago. When a Concord starship falls on it carrying the key to the Abyss, the ground opens under the town of Harrowmere and 412 people go down into the earth alive.

**Rhys Kade**, a Concord ensign, and **Ilka Venn**, a shepherd's daughter whose little brother went down with the rest, follow them. Ten kings who pose as angels of light are opening hell's prisons for the last war. The party cannot win that war. They can bring the living back out.

## At a glance

| | |
|---|---|
| **Genre** | Real-time action JRPG (classic PS1-era party structure, dark gothic mood) |
| **Engine** | Godot 4.7.2, standard build (GDScript, Forward+) |
| **Platforms** | Linux and Windows on Steam, with full controller and Steam Deck support |
| **Look** | Low-res pixel sprites with normal maps, lit in 3D; a green living world above, darker with every step down |
| **Planned size** | 45 to 55 hours of story, 110 to 130 hours for everything ([content scope](docs/design/content-scope.md)) |
| **Current build** | **0.4.0, vertical slice**: Bethabara, the world map, the Gates of Hades and the Porter boss fight |

## What is playable today

The slice is one complete loop, from the title screen to a king fight and back home.

| Area | What you can do |
|---|---|
| **Title screen** | New Game, Continue from the save, Options, Quit |
| **The surface** | A green, living world: wind-swayed grass and wildflowers, oak copses, a painted cloud sky |
| **Bethabara** | A walled town of the Way on the Dry River. Talk to six townsfolk, shop at Lydia's stall, rest and save at Hosea's inn (with a Fellowship scene the first night) |
| **World map** | Walk the Dry River country between Bethabara and Harrowmere Crater, with the Concord's sky city on the horizon, and through its passes to the Lake and the Wilderness of Tombs. Regions stream in as you near them and change their look with the act. Pilgrim's waystones in each region, in Bethabara and at the Gates carry the party between them once attuned |
| **The Gates of Hades** | A cavern under the Dry River: visible enemy groups, a waystone, a Concord bulkhead that opens only to Resolve |
| **Real-time battle** | 3-hit chains, Arts on the shoulders, Stand Firm (perfect-timing counter), Ward and Break, the shared Prayer meter and the Prayer ring, seven AI tactics |
| **King: Taddeus Gall, the Porter** | A three-phase boss in seraph disguise. Discernment strips his Radiance; the party must stop him shutting the gates |
| **Camp menu** | Items, Equip, Craft, Quests, Log, Status (Armor of God slots), Tactics, Gifts and Arts, Options, Save |
| **Encounters and loot** | Random encounters by terrain with ambush and first strike, enemy families and Veteran and Leader tiers, four Uniques, gear in the Armor of God slots, sling stones, arrows and bombs, crafting at camp |
| **Quests and recruits** | A quest log with main and optional quests, and a gold objective marker on screen and on the minimap; Pell and Tamsin can join the party |
| **Presentation** | Painted portraits in dialogue and menus, a party HUD with a chunky pixel font for numbers, a minimap, field chatter bubbles, area banners, a dialogue log, and hold-to-fast-forward and scene skip in dialogue |
| **Optional AI dialogue** | Off by default. With an Anthropic API key, townsfolk and party banter are written live in character, with written fallbacks for every scene |

See [the walkthrough](docs/guides/walkthrough.md) for a step-by-step route through the slice.

## Play it

### Download a build

Every push builds Linux and Windows executables in CI. Open the latest green run under [Actions → Build](https://github.com/subparsalad/riveroffire/actions/workflows/build.yml) and download `requiem-linux` or `requiem-windows` from its artifacts.

### Run from source

1. Install **Godot 4.7.2** (standard build, not .NET). On Arch or CachyOS: `sudo pacman -S godot`.
2. Clone this repository and open `project.godot` in Godot. Let it import, then press **F5**.

Or from a terminal:

```sh
godot --path .                              # play from the title screen
godot --path . -- --preset=high             # pick a graphics preset
godot --path . -- --retro                   # PS1 filter: 240 lines, dither, 15-bit colour
```

### Controls

Controller first, keyboard as the fallback. Labels are Xbox / Steam Deck.

| Action | Controller | Keyboard |
|---|---|---|
| Move | Left stick / D-pad | WASD / arrows |
| Attack (runs to target, 3-hit chain) | A | J |
| Backstep / **Stand Firm** | B | K |
| Prayer ring (gifts) | X | Space |
| Art slot 1 / 2 (close or far by range) | LB / RB | U / I |
| Switch party member | RT + LB / RB | Q / E |
| Change target / nearest | Right stick flick / R3 | F / R |
| Talk, interact, enter a place | A | E |
| Camp menu | Start / Menu | Tab / Esc |
| Retro filter / graphics preset | | F2 / F3 |

Hints on screen switch to controller glyphs as soon as a pad is used. All text is sized for the Steam Deck's 1280×800 screen. The full layout is in [Getting started](docs/guides/getting-started.md).

### Graphics presets

| Preset | What it does |
|---|---|
| **Ultra** (PC default) | Native resolution, 4× MSAA, SSAO and SSIL, high-res volumetric fog, 8K shadow atlases |
| **High** | 2× MSAA, no SSIL, medium fog and shadows |
| **Steam Deck** (auto when `SteamDeck=1`) | The same look at 77% resolution with AMD FSR and FXAA, smaller shadow maps |
| **Low** | 67% resolution, no volumetric fog or AO |

## Player guides

Everything a player needs, from the first battle to the last secret. Each guide marks what is **✅ playable now** and what is **🗺️ planned** for the full game.

| Guide | What it covers |
|---|---|
| [Getting started](docs/guides/getting-started.md) | Controls, screens, the first ten minutes |
| [Walkthrough](docs/guides/walkthrough.md) | The slice step by step, then the full game's route act by act |
| [Strategy guide](docs/guides/strategy.md) | Stand Firm, Ward and Break, the Prayer economy, beating the Porter |
| [Party tactics](docs/guides/tactics.md) | The AI tactics, when to use each, formations and orders |
| [Characters](docs/guides/characters.md) | The two leads, eleven companions, and the recruit choices |
| [Arts and gifts](docs/guides/arts-and-gifts.md) | Every Art and gift, costs, cooldowns and uses |
| [Items and equipment](docs/guides/items.md) | Consumables, the Armor of God, key items, prices |
| [Codex and achievements](docs/guides/codex-and-achievements.md) | The in-game codex tabs and every achievement |
| [Bestiary](docs/guides/bestiary.md) | Every enemy and boss, stats and weaknesses |
| [Crafting (Bezalel's Craft)](docs/guides/crafting/README.md) | Skills, specialties, super specialties, and a guide per craft |
| [Secrets](docs/guides/secrets.md) | Hidden scenes, collectibles, secret recipes and endings (spoilers) |
| [Harvest and endings](docs/guides/endings.md) | The good and evil system and how each ending is reached (spoilers) |
| [World atlas](docs/guides/atlas.md) | Regions, towns, dungeons, Memorials |
| [Side content](docs/guides/side-content.md) | Side quests, mini-games, Vows and the Anakim hunts |
| [Glossary](docs/guides/glossary.md) | Every term and what it means |
| [FAQ and troubleshooting](docs/guides/faq.md) | Performance, Steam Deck, saves, AI dialogue |

## Development

### Tests

```sh
godot --headless --path . --import               # first import
godot --headless --path . res://tests/smoke.tscn # smoke test; exits 1 on any failed check
godot --path . res://tests/screenshots.tscn -- --out=/tmp/shots --prefix=hd
```

The smoke test covers script loading, the input map, the palette, items and saves, the camp menu, the town, the world map, the field, party and enemy AI, every combat rule (Prayer, Stand Firm, Ward and Break, Arts, gifts), all three phases of the Porter, and an AI-only **balance probe** that prints a `BALANCE:` line.

### Continuous integration

[`.github/workflows/build.yml`](.github/workflows/build.yml) runs on every push and pull request: import, smoke test, Linux and Windows exports, a launch of the Linux build, and screenshots at 1920×1080 and at Steam Deck resolution. Builds that pass every check are merged into `main`, which must always open and run.

### Exports

```sh
godot --headless --path . --export-release "Linux"   build/linux/RequiemTheTenKings.x86_64
godot --headless --path . --export-release "Windows" build/windows/RequiemTheTenKings.exe
```

Both need the Godot 4.7.2 export templates (Editor → Manage Export Templates).

### Repository layout

```
├── project.godot, export_presets.cfg   engine config; Linux and Windows export presets
├── scenes/                             title, town, world map, field, battle
├── scripts/
│   ├── autoload/                       GameState, InputSetup, Graphics, Sfx, AIDialogue
│   ├── battle/                         battle manager, combatants, party AI, enemies, the Porter
│   ├── field/  town/  world/           the Gates of Hades, Bethabara, the world map
│   ├── data/                           content loader and the tables it fills (gear, quests, encounters, chatter)
│   ├── ui/                             theme, camp menu, battle HUD, Prayer ring, minimap
│   └── visual/                         procedural pixel art, portraits, sprite rig, set dressing
├── data/                               content as resource files: items, gear, recipes, quests, enemies, areas, party, chatter, people, world regions and their looks, towns and dungeons
├── shaders/                            sprites, triplanar stone and bronze, rock, lava, flame
├── assets/fonts/                       EB Garamond and Uncial Antiqua (SIL Open Font License)
├── tests/                              headless smoke test, screenshot renderer
├── docs/
│   ├── design/                         design documents (story, combat, style, scope, tuning)
│   └── guides/                         player guides, with a crafting section
├── script/                             the full game script, one chapter per file
├── tools/                              script lint
├── .github/                            CI workflows, issue and PR templates
├── CHANGELOG.md                        patch notes
├── CONTRIBUTING.md                     how to propose a change
└── CLAUDE.md                           standing rules for every development session
```

### Design documents

| Document | What it decides |
|---|---|
| [Story bible](docs/design/story-bible.md) | Premise, cosmology, the seven realms, the ten kings, the cast, Harvest and endings |
| [Combat spec](docs/design/combat-spec.md) | Every battle rule, button, formula and tuning number |
| [Style guide](docs/design/style-guide.md) | Palette, lighting per realm, sprites, UI, music and sound |
| [Content scope](docs/design/content-scope.md) | Full-game size, every dungeon and boss, skills and recipes, the roadmap |
| [Tuning notes](docs/design/tuning.md) | Why the combat numbers are what they are, compared with genre archetypes |

### Game script

The [game script](script/README.md) holds every story scene, its dialogue and stage directions, one chapter per file in story order, with choices and their effects written next to them. It is written to be read on GitHub. [`tools/lint_script.py`](tools/lint_script.py) checks its format in CI.

Start with [`CLAUDE.md`](CLAUDE.md) before changing anything: it holds the fixed rules (scripture tags, tone pillars, one palette, controller first, a test for every feature).

## Roadmap

| Phase | Delivers | Status |
|---|---|---|
| Slice | Bethabara, world map, the Gates of Hades, the Porter | ✅ Playable (0.4.0) |
| 1. Foundations | Content as data files, story flags and quests, Harvest and affection in saves, debug room with an ending viewer, skills and crafting as data, a streaming world map dressed by act, waystone fast travel, an objective marker | ✅ Done |
| 2. Prelude, Opening, Act I | About 13 hours: the *Daystar*, Harrowmere, the Lake, the Tombs | 🗺️ Planned |
| 3. Act II | Aurelion and Vesper, the Mark economy, the three recruit forks | 🗺️ Planned |
| 4. Act III | The seven realms and their kings, the 412 swallowed | 🗺️ Planned |
| 5. Act IV and endings | The Gathering Field, ten named endings | 🗺️ Planned |
| 6–7. Optional world | Adullam, the Anakim, Memorials, hidden sets, secret creations | 🗺️ Planned |
| 8. Polish and ship | Balance, Steam Deck verification, New Game+, translation-ready text | 🗺️ Planned |

Details are in the [content scope's build roadmap](docs/design/content-scope.md#build-roadmap-from-the-slice).

## Credits and licence

- Design, direction and story: **d** ([@SubparSalad](https://github.com/SubparSalad)).
- Built with [Godot Engine](https://godotengine.org) (MIT).
- Fonts: EB Garamond (The EB Garamond Project Authors) and Uncial Antiqua (Astigmatic), both under the SIL Open Font License ([`assets/fonts/LICENSE.txt`](assets/fonts/LICENSE.txt)).
- Scripture quotations follow the ESV and KJV wording cited in the story bible.
- *Requiem* borrows the structure of classic action JRPGs and the mood of gothic action RPGs, never another game's names, characters, art, music or fonts.

All rights reserved. No licence is granted for the game's code, art or text beyond the third-party components listed above.
