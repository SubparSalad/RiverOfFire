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
Hosea gives you the bed free if you're short. The waystone heals for free. Enemies drop denarii, and fleeing a fight costs 5% of your purse, so fight rather than run when you are broke.

**I don't see any enemies. Why does a fight start out of nowhere?**
Regular fights are random encounters that start as you walk. Roads and the ground around Bethabara are safer; the Gates are the most dangerous. See [Random encounters](bestiary.md#random-encounters-). Hold Back / L for a second to flee.

**How do I get Pell and Tamsin?**
Pell joins through her quest in Bethabara (bring her 3 Iron Scrap). Tamsin joins after you beat the Porter: find her camp in the north woods of the world map and hunt the jackal pack's Leader. See the [walkthrough](walkthrough.md).

**How do I get back to the Gates, or back home?**
Pray at the waystone in the Gates once. After that, the waystone by Bethabara's north gate takes you down. After the Porter is beaten, the Gates' waystone also offers the return to Bethabara.

**A strange named enemy appeared.**
That is a Unique. See [the four Uniques](bestiary.md#the-four-uniques-).

**Where is the minimap, and where did I read that dialogue?**
Press M (Back / View on a pad) to toggle the minimap. The camp menu's Log page keeps everything said this session.

## Saves

**How many save slots are there?**
Three, plus an autosave. Save from the camp menu (Start / Tab) anywhere outside battle and pick a slot; the inn's "Record your journey?" saves to the slot you last used. The autosave is written each time the party arrives in a town, the world map or a dungeon (turn it off in Options). On the title screen, **Continue** loads whichever save is newest, autosave included, and **Load** lists every slot.

**Will my save survive an update?**
Yes. Each save records its version and is brought up to date when it loads. If an update removes an item, piece of gear or quest your save had, it is set aside rather than lost, and comes back if that content returns. A save from a newer build than yours still loads and says "from a newer build" on its slot.

**What if the game closes while saving?**
The slot's previous save is kept beside it as a `.bak` file until the new one is fully written, and a slot that will not read loads from its `.bak`.

**Where are the save and settings files?**
In Godot's user data folder for the game:

| Platform | Folder |
|---|---|
| Linux / Steam Deck | `~/.local/share/godot/app_userdata/`, then the game's folder |
| Windows | `%APPDATA%\Godot\app_userdata\`, then the game's folder |

The game's folder is named after the game; characters that aren't allowed in folder names (such as the colon) may be swapped for an underscore.

Saves are in `saves/`: `slot_1.json` to `slot_3.json` and `autosave.json` (a save from before slots, `save_1.json`, moves into slot 1 the first time the game starts). Settings are `settings.cfg`, and logs are in `logs/`.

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

## Testing and the debug room

**How do I start the debug room?**
Launch the game with `godot --path . -- --debug` (or add `--debug` after the `--` in a built game's launch options). A **Debug** page then appears in the camp menu (Start / Tab), just before Quit to Title. Every control on it is a button, so it works on a pad. It lets testers:

- add or remove Pell and Tamsin (a button for each), and raise the whole party's level by 5;
- step the hidden **Harvest** up by 20 (it wraps from the top to −100), and each pair's affection up by 10 (it wraps to 0 at 100);
- step the story **act** (Opening, Act I to Act IV) to preview how the party's clothes look in each, and toggle story flags: the Porter defeated, the Concord bulkhead open, and the prologue, intro, waystone seen, descended, epilogue and reunion flags;
- raise **Resolve** by 10 (it wraps);
- see which of the ten endings the run would reach, set the rescue count (+50, up to 412), toggle the flags the endings read and each member's Mark, and open any ending's card (see [Testing endings in the debug room](endings.md#testing-endings-in-the-debug-room-));
- add 500 denarii or 5 of every crafting material, jump to Bethabara, the valley or the Gates, and start the Porter fight.

Everything done there is real: it changes the save if you then save, so use a throwaway save. Harvest and affection are otherwise hidden in play, so this is the only way to see them.

## Reporting problems

Use the [bug report template](https://github.com/subparsalad/riveroffire/issues/new/choose). Include the build (version or commit), your platform and input device, and the steps. Attach the log from the `logs/` folder above if the game crashed.
