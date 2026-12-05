# Requiem: The Ten Kings

A real-time action JRPG in the Star Ocean tradition: low-res pixel sprites in lit 3D scenes, a party that fights together in real time, and a descent through seven realms of hell named in scripture. Built with **Godot 4.7** for Linux and Windows (Steam), with full controller and Steam Deck support.

This branch holds the **vertical slice**: one area (I. The Gates of Hades), the 2.5D sprite look, party movement, and a real-time boss battle against Taddeus Gall, the Porter.

## Run it

1. Install Godot 4.7 (standard build, not .NET). On CachyOS / Arch: `sudo pacman -S godot`.
2. Open `project.godot` in Godot, let it import, press **F5**.

Or from a terminal: `godot --path .`

## Controls

| Action | Keyboard | Controller / Steam Deck |
|---|---|---|
| Move | WASD / arrows | Left stick / D-pad |
| Attack (combo) | J | A |
| Gift 1 | K | X |
| Gift 2 | L | Y |
| Dodge | Space | B |
| Switch party member | Tab | RB |
| Talk / interact | E | A |

Button hints on screen switch to controller glyphs as soon as a pad is used. On a Steam Deck (Steam sets `SteamDeck=1`) the game goes fullscreen and turns off volumetric fog and SSAO; `-- --low-spec` does the same anywhere. The UI is laid out at 1920x1080 and scales to 1280x800.

## What is in the slice

**Field: the approach to the Gates of Hades.** A cavern under the Dry River, lit by braziers and the glow of the Concord's drill. Rhys leads and Ilka follows on his trail. Enemy groups wander in plain sight and touching one starts a battle. A waystone heals the party and raises Resolve. A Concord bulkhead blocks the way and opens only when the party *stands firm* (Resolve check), never by force.

**Battle: real time.** You control one member and the other fights on their own (Tab switches). Gifts draw on a shared **Prayer** meter that fills as the party endures hits and lands blows.

- **Rhys Kade**: phase-blade 3-hit combo. *Shield of Faith* (30 Prayer) halves party damage for 6 seconds. *Arc Lunge* is a Concord combat art (no Prayer, short cooldown).
- **Ilka Venn**: staff combo up close, sling at range. *Healing* (35) and *Discernment* (40). Her prophecy warns the party before the boss's big attack.

**Boss: Taddeus Gall, the Porter.**

- The **seraph veil** absorbs 90% of damage until Ilka's Discernment exposes the projector rig and the man underneath.
- **Hook Swing** (red ground telegraph) and **Chain Hook** (drags a distant member in).
- **Shut the Gates**: he hauls on the rig to slam the gates on the party. Land enough hits during the channel to hold the gates open and break him. Otherwise the whole party takes a crushing blow.
- Below half HP the projector reboots (the veil returns) and two rig drones join.

## Project layout

```
project.godot, export_presets.cfg   engine config; "Linux" and "Windows" export presets
scenes/                              main (title), field, battle
scripts/autoload/                    GameState (party, Prayer, Resolve, flow, dialogue), InputSetup
scripts/visual/                      pixel_art (procedural placeholder sprites + normal maps),
                                     sprite_rig (lit camera-facing sprite), env_builder (set dressing),
                                     seraph_veil
shaders/pixel_sprite.gdshader        nearest-filtered, normal-mapped, rim-lit sprite shader
scripts/field/                       field level, party walker and followers, field enemies
scripts/battle/                      battle manager, combatant base, party AI, enemies, boss
scripts/ui/battle_hud.gd             battle HUD
tests/                               headless smoke test, screenshot renderer
.github/workflows/build.yml          CI: import, smoke test, export Linux + Windows, screenshots
```

### Placeholder art

Every sprite is drawn procedurally in `scripts/visual/pixel_art.gd`, and its normal map is built from the silhouette, so lighting and rim light already behave the way final art will. To drop in real sprite sheets, build the same dictionary (`albedo`, `normal`, `hframes`, `vframes`, `cell`) from imported textures and pass it to `SpriteRig.setup()`. Character sheets are 4x4 cells: walk toward camera, walk away, walk sideways, then windup / strike / hurt / cast.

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

The smoke test checks that every script loads, the input map covers keyboard and pad, the field walk, follower, waystone and Resolve door work, and the full boss fight runs: veil, Discernment, phase two, Shut the Gates, gifts and victory. It also runs an AI-only battle to completion.
