# FAQ and troubleshooting

## Playing

**Where do I get the game?**
Download a build from the latest green run under [Actions → Build](https://github.com/subparsalad/riveroffire/actions/workflows/build.yml) (`requiem-linux` or `requiem-windows`), or run it from source with Godot 4.7.2: `godot --path .`

**How long is it?**
The current slice takes 30 to 45 minutes. The full game is planned at 45 to 55 hours of story and 110 to 130 for everything.

**Is there a difficulty setting?**
Not yet. Three are planned: Pilgrim (easy), Faithful (normal) and Martyr (hard), which change enemy HP and damage and the Stand Firm window.

**I keep failing Stand Firm.**
Press B the instant the red flash appears; don't wait to see the swing. The flash leads the hit by 12 ticks and your window is ticks 1 to 10, so a fast reaction lands it. Rhys's **Wisdom** gift widens the window by 6 ticks for 15 s. See the [strategy guide](strategy.md#stand-firm).

**The Porter takes almost no damage.**
He is in seraph disguise (Radiance: 10% damage, no Ward damage). Ilka must cast **Discernment** to expose him for 25 s, and again after each phase change. See [Beating the Porter](strategy.md#beating-the-porter).

**The bulkhead won't open.**
It needs Resolve 50. Each defeat costs 10. Pray at the waystone (+10 each time) and try again.

**I ran out of money.**
Hosea gives you the bed free if you're short. The waystone heals for free.

## Saves

**How many save slots are there?**
One. Save from the camp menu (Start / Tab) anywhere outside battle. Continue on the title screen loads it.

**Where are the save and settings files?**
In Godot's user data folder for the game:

| Platform | Folder |
|---|---|
| Linux / Steam Deck | `~/.local/share/godot/app_userdata/`, then the game's folder |
| Windows | `%APPDATA%\Godot\app_userdata\`, then the game's folder |

The game's folder is named after the game; characters that aren't allowed in folder names (such as the colon) may be swapped for an underscore.

The save is `save_1.json`, settings are `settings.cfg`, and logs are in `logs/`.

## Performance and graphics

**It runs slowly.**
Press F3 to cycle presets, or start with `-- --preset=low`. Low drops volumetric fog and ambient occlusion and renders at 67%.

**Steam Deck?**
The Steam Deck preset is picked automatically (when `SteamDeck=1`): the same look at 77% resolution with FSR upscaling. All text is sized for 1280×800, and every action works on the built-in controls.

**What is the retro filter?**
F2 (or `-- --retro`) applies a PS1-style look: 240 lines, point sampling, dither, 15-bit colour.

## AI dialogue

**What is the AI dialogue option?**
An optional mode, off by default, where townsfolk and party banter are written live by Claude in character and within the story's rules. Every scene has written lines that play when it is off, offline, or slow (20 s timeout), so the game never depends on it.

**How do I turn it on?**
Options → AI dialogue, and paste an Anthropic API key, or set `ANTHROPIC_API_KEY` before launching. The key is stored in `settings.cfg` on your machine, never in the game files. A Steam release will route this through a server so players don't need a key.

## Reporting problems

Use the [bug report template](https://github.com/subparsalad/riveroffire/issues/new/choose). Include the build (version or commit), your platform and input device, and the steps. Attach the log from the `logs/` folder above if the game crashed.
