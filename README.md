# Requiem: The Ten Kings

A real-time action JRPG in the Star Ocean tradition: low-res pixel sprites in lit 3D scenes, a party that fights together in real time, and a descent through seven realms of hell named in scripture. Built with **Godot 4.7** for Linux and Windows (Steam), with full controller and Steam Deck support. Design sources live in `docs/` (story bible, combat spec, style guide, content scope); start with `CLAUDE.md`.

This branch holds the **vertical slice**: a title screen, the town of Bethabara, a world map, one dungeon (I. The Gates of Hades), the 2.5D sprite look, a camp menu with saving, and a real-time boss battle against Taddeus Gall, the Porter.

## Run it

1. Install Godot 4.7 (standard build, not .NET). On CachyOS / Arch: `sudo pacman -S godot`.
2. Open `project.godot` in Godot, let it import, press **F5**.

Or from a terminal: `godot --path .`

## Controls

Controller first (combat spec), keyboard as fallback. Xbox / Steam Deck labels:

| Action | Controller / Steam Deck | Keyboard |
|---|---|---|
| Move | Left stick / D-pad | WASD / arrows |
| Attack (runs to target, 3-hit chain) | A | J |
| Backstep / Stand Firm | B | K |
| Prayer ring (gifts) | X | Space |
| Art slot 1 / 2 (close or far by range) | LB / RB | U / I |
| Switch party member | RT + LB / RB | Q / E |
| Change target / nearest | Right stick flick / R3 | F / R |
| Talk / interact / enter a place | A | E |
| Camp menu (items, status, tactics, options, save) | Start / Menu | Tab / Esc |
| Retro filter / graphics preset | | F2 / F3 |

On-screen hints use controller labels as soon as a pad is used. UI text is sized for the Steam Deck's 1280x800 screen.

## Graphics presets

| Preset | What it does |
|---|---|
| Ultra (PC default) | Native resolution, 4x MSAA, SSAO and SSIL, high-res volumetric fog, 8K shadow atlases |
| High | 2x MSAA, no SSIL, medium fog and shadows |
| Steam Deck (auto when `SteamDeck=1`) | Same look (fog, glow, AO, shadows) at 77% resolution with AMD FSR upscaling and FXAA, smaller shadow maps |
| Low | 67% resolution, no volumetric fog or AO |

Pick one with `godot --path . -- --preset=high`, or press F3 in game. F2 or `-- --retro` turns on an optional PS1 filter (240-line point sampling, dither, 15-bit colour).

## What is in the slice

**Title screen**: New Game, Continue (from the save), Options, Quit.

**Bethabara**, a walled town on the Dry River at night. Talk to the townsfolk, buy bread, balm, lamp oil and myrrh from Lydia, rest and save at Hosea's inn (the first night plays a Fellowship scene, Star Ocean's Private Actions), and leave by the north gate. Coming home after the boss plays a reunion.

**World map**: the Dry River country between the town and Harrowmere Crater, with the Concord's sky city on the horizon. Walk into a place and press A to enter it. A band of warders roams the riverbed.

**Camp menu** (Start / Tab): Items, Status (with the Armor of God slots), Tactics for each ally, Gifts and Arts, Options (graphics preset, retro filter, volume, AI dialogue), Save.

**AI-written dialogue (optional, off by default).** Turn it on under Options and townsfolk and party banter are written live by Claude, in character and within the story's rules, remembering what each person said last. Every scene has written lines that play whenever it is off, offline or slow (20 s timeout), so the game never depends on it. It needs an Anthropic API key: paste one in Options, or set `ANTHROPIC_API_KEY` before launching. The request uses Claude Opus 5.5 with server-side fallbacks enabled (`"fallbacks": "default"`), so if that model is busy the API may answer with another Claude model instead of failing. A key is stored in `user://settings.cfg`; for a Steam release this should move to a small proxy server so players never need a key.

**Field: the approach to the Gates of Hades.** A cavern under the Dry River, lit by braziers and the glow of the Concord's drill. Rhys leads and Ilka follows on his trail. Enemy groups wander in plain sight and touching one starts a battle. A waystone heals the party and raises Resolve. A Concord bulkhead blocks the way and opens only when the party *stands firm* (Resolve check), never by force.

**Battle**, following the combat spec:

- **Attack**: run to the target, then a 3-hit chain at 100 / 100 / 150 power. Ilka slings at targets past 6 m. Hits 1 and 2 cancel into an Art or a Backstep.
- **Stand Firm**: every counterable enemy attack flashes red 12 ticks before it lands, with a metallic scrape. Backstep so the hit arrives on ticks 1 to 10 of the hop: no damage, a blink behind the attacker, one Ward pip struck off, +20% Vigor and +8 Prayer, with the anvil ring. Arriving late (ticks 11 to 22) is a failed Stand and you stagger. Purple flashes cannot be countered.
- **Ward and Break**: iron-shield pips over every enemy. Empty them to Break the enemy, which stuns it, ignores its DEF and makes every hit critical. Ward regenerates after 5 s without being hit.
- **Arts** on LB / RB pick a close or far variant at 6 m. Rhys's are Concord techniques that run on his battery. Ilka's run on Vigor.
- **Prayer**: 0 to 300 in three Petitions. It fills only by enduring: losing HP, Stand Firm (+8), Breaks (+10), and staying on your feet (+4 every 5 s with nobody down). Gains scale with Resolve. Gifts are cast from the **Prayer ring**: the member kneels and channels, and a hit interrupts with a 50% refund unless the gift is Steadfast. A ring holding a 2-Petition gift pauses the battle; otherwise it slows time to 10%.
  - Rhys: *Wisdom* (Stand Firm window +6 ticks for 15 s).
  - Ilka: *Healing*, *Laying on of Hands*, *Discernment*. She also has passive prophecy warnings.
- **Vigor and battery come back on their own** (Vigor 4/s, battery 2.5/s, half again when not attacking), and every landed basic hit recharges a little more. Stand Firm still gives the big refill.
- **AI allies** follow one of seven tactics, set in the camp menu: Attack with all your might, Attack the nearest enemy, Attack the leader's target, Protect the leader, Stay back and support, Save Vigor and Battery, Stay out of harm's way. They step out of telegraphed ground, flank instead of stacking, spend Arts when the target is open (recovering, staggered or Broken), turn on the Porter when he hauls on the gates, leave a veiled king for his servants first, Stand Firm more often when low on Vigor, and won't kneel to pray inside a winding-up enemy's reach. They leave you the last Petition except to save a life or to unveil a king, and when no gift is ready they feed a badly hurt ally bread or balm from the pack.
- **Enemy AI** scores targets by distance, who hurt them most, wounds, and who is kneeling in prayer, and spreads out across the party. Spirits take turns (no more than two winding up on one member). Drones kite, back off when hurt, and lead a moving target.
- **Defeat** offers Retry from the battle's start, or waking at the waystone.

**King: Taddeus Gall, the Porter.** Three phases.

- 1800 HP and DEF 6 (down from 3000 and 10 after the first playtest), ATK 34 (from 40).
- **Radiance** (the seraph disguise, the only clean white in the game) cuts damage to 10% and blocks Ward damage until Discernment exposes him for 25 s. It returns at each phase change.
- 10 Ward pips. A Break lasts 2.5 s and is followed by 6 s of immunity.
- **Hook Swing** and **Chain Hook** are red-flash attacks you can Stand Firm. He picks between them by scoring: he hooks where the party is bunched and chains whoever kneels in prayer or hangs back slinging. Windups vary in length, but the red flash always comes 12 ticks before the hit. Each move has its own cooldown, and he pauses 1.8 to 2.8 s between moves in phase 1 (1.0 to 1.6 s in phase 3).
- **Shut the Gates** (every 24 / 20 / 16 s by phase): land 6 / 7 / 8 hits while he hauls on the rig to hold the gates open and Break him. If you don't, the gates slam on the whole party (purple, unblockable).
- Drones join in phase 2. Phase 3 is faster and brings an unclean spirit.

**Placeholder audio**: synthesized cues for the Stand Firm ring, the red-flash scrape, Break, the Petition bell, hits, gifts and the gate slam (`scripts/autoload/sfx.gd`).

Not in the slice yet (later steps of the spec's build order): Hymn Gauge and music stems, Called to Aid, formations, the Command ring (Duet Arts), status effects, Armor of God equipment.

## Project layout

```
project.godot, export_presets.cfg   engine config; "Linux" and "Windows" export presets
scenes/                              main (title), town, world_map, field, battle
scripts/autoload/                    GameState (party, items, gift and Art data, flow, saves, dialogue),
                                     InputSetup, Graphics (presets, retro filter), Sfx (placeholder sounds),
                                     AIDialogue (optional Claude-written lines)
scripts/visual/                      pixel_art (procedural placeholder sprites + normal maps),
                                     sprite_rig (lit camera-facing sprite), env_builder (set dressing),
                                     seraph_veil
shaders/                             pixel sprites; triplanar stone, plank and bronze surfaces; rock; lava; flame
scripts/town/, scripts/world/        Bethabara and its people; the world map
scripts/field/                       dungeon level, party walker and followers, field enemies
scripts/battle/                      battle manager, combatant base, party AI, enemies, boss
scripts/ui/                          theme (fonts, gothic frames), camp menu, battle HUD, Prayer ring
assets/fonts/                        Liberation Serif (SIL Open Font License)
tests/                               headless smoke test, screenshot renderer
.github/workflows/build.yml          CI: import, smoke test, export Linux + Windows, screenshots
```

### Placeholder art

Every sprite is drawn procedurally in `scripts/visual/pixel_art.gd`, and its normal map is built from the silhouette, so lighting and rim light already behave the way final art will. To drop in real sprite sheets, build the same dictionary (`albedo`, `normal`, `hframes`, `vframes`, `cell`) from imported textures and pass it to `SpriteRig.setup()`. Every sprite is snapped to the 50-colour master palette (10 ramps of 5, from the style guide), painted in three tones per part with a selective outline, and carries an emission map for glowing parts. Character sheets are 4x4 cells of 96x96 px: walk toward camera, walk away, walk sideways, then windup / strike / hurt / cast.

## Exports

```
godot --headless --path . --export-release "Linux"   build/linux/RequiemTheTenKings.x86_64
godot --headless --path . --export-release "Windows" build/windows/RequiemTheTenKings.exe
```

Both need the Godot 4.7.2 export templates (Editor > Manage Export Templates). CI builds both on every push and uploads them as workflow artifacts, along with rendered screenshots at 1080p and at Steam Deck resolution.

## Tests

```
godot --headless --path . --import
godot --headless --path . res://tests/smoke.tscn
```

The smoke test covers script loading, the input map, palette and frame sizes, items and saves, the camp menu, the town (talking, the inn, the Fellowship scene), the world map, and the field: walking, the follower, the waystone and the Resolve door. It checks the party AI (stepping out of telegraphs, regen, Same Target, enemies going for a kneeling caster). In combat it checks Prayer gain rules, Stand Firm (success, failed, uncounterable), Ward and Break, Arts costs, gift channel and interrupt, Wisdom, and the Prayer ring pause. For the king it checks Radiance, Discernment, Break and immunity, all three phases, Shut the Gates, and victory. It also runs an AI-only battle to completion, and a balance probe where the AI party fights the Porter at full strength and the result is printed as a `BALANCE:` line.
