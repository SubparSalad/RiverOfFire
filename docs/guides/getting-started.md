# Getting started

Everything you need for your first half hour.

## Starting the game ✅

From the **title screen**:

| Option | What it does |
|---|---|
| New Game | Starts in Bethabara on the evening before the descent |
| Continue | Loads your save (one slot) |
| Options | Video, graphics, audio, controls, gameplay, accessibility and AI dialogue ([Options](#options)) |
| Quit | Exits to the desktop |

## Controls ✅

The game is built for a controller. Labels are Xbox / Steam Deck, with PlayStation in brackets.

### In the field and in towns

| Action | Controller | Keyboard |
|---|---|---|
| Move | Left stick / D-pad | WASD / arrows |
| Talk, examine, enter a place | A [Cross] | E |
| Camp menu | Start / Menu | Tab / Esc |
| Minimap on / off | Back / View | M |
| Confirm / cancel in menus | A / B | J or Enter / K or Esc |

### In dialogue

| Action | Controller | Keyboard | Notes |
|---|---|---|---|
| Next line | A [Cross] | E / Enter | A press while a line is still appearing shows all of it first |
| Fast-forward | Hold RB [R1] | Hold Ctrl | Each line shows whole and moves on by itself after a short read pause (a quarter of a second, plus a little for every letter). Let go to read at your own pace again |
| Skip the scene | Back / View | Backspace | Only in conversations of four lines or more. Asks **Skip this scene?** first; **Keep watching** is selected, so a stray press costs nothing |

The bottom left of the dialogue box shows both buttons while a line waits; **Skip** appears only where the scene can be skipped. Fast-forward also turns the prologue's story cards. Neither ever answers a question for you: fast-forward stops at every choice, and a skip ends at the next one. Skipped lines still go to the camp menu's **Log** page, and everything the scene gives you (a quest, an item, a new companion, a step in the story) still happens.

### In battle

| Action | Controller | Keyboard | Notes |
|---|---|---|---|
| Attack | A [Cross] | J | Runs to the target, then a 3-hit chain |
| Backstep / Stand Firm | B [Circle] | K | Time it to the red flash to Stand Firm |
| Prayer ring | X [Square] | Space | Cast gifts; pauses or slows time |
| Art slot 1 | LB [L1] | U | Close Art under 6 m, far Art beyond |
| Art slot 2 | RB [R1] | I | Same rule |
| Switch character | RT + LB / RB | Q / E | Take control of another member |
| Change target | Right stick flick | F | |
| Nearest target | R3 | R | |
| Flee (random fights only) | Hold Back / View | Hold L | Hold for 1 second; costs a little money. See [Random encounters](bestiary.md#random-encounters-) |

### Display keys (keyboard)

| Key | What it does |
|---|---|
| F2 | Toggle PS1 mode (line grid, dither, colour depth, vertex jitter; set it up in Options > Video) |
| F3 | Cycle graphics presets |

Button hints follow the last device you touched: pick up the pad and every prompt on screen shows pad buttons, touch a key and they switch back to keys. Text is sized for the Steam Deck's 1280×800 screen.

🗺️ **Planned controls**: Y opens the Command ring (items, Duet Arts, formations, swap, flee); LT + face buttons fire four shortcuts; the D-pad calls benched companions (Called to Aid); L3 cycles quick orders; Steam Deck back grips copy the switch and ring buttons. See the [combat spec](../design/combat-spec.md#controls).

## The battle screen ✅

| Element | Where | What it tells you |
|---|---|---|
| Your panel | Bottom left | HP, Ward pips (iron shields), Vigor or Battery, and the Prayer bar |
| Prayer bar | In your panel | 0–300, split into three **Petitions**. Gifts cost whole Petitions |
| Ally cards | Right side | One card per ally, with their portrait, HP and Vigor. The member you control has no card |
| Boss bar | Top | Name, HP, Ward pips, phase, and timers such as "Exposed 19 s" |
| Art hints | Bottom right | Each slot's current Art and its cost |
| Red flash | On an enemy | A counterable attack lands in 12 ticks. Press B now |
| Purple flash | On an enemy | Cannot be countered. Get out of the way |
| Opening banner | Centre, at the start | **AMBUSH!** or **FIRST STRIKE!** on a random fight (see [Random encounters](bestiary.md#random-encounters-)) |
| Enemy name and rim colour | On an enemy | A Veteran has a magenta rim, a Leader a gold rim and larger body, a Unique a gold rim and a tinted body (see [Tiers](bestiary.md#tiers-)) |

## How the screens look ✅

Menus and dialogue sit in dark ash-grey panels with wrought-iron frames. **Gold appears only on the item you have selected or pressed**, and a small flickering flame sits beside it, so you can always see where your cursor is. Reading surfaces use a parchment frame. Text is set in EB Garamond, and titles and place names in Uncial Antiqua. In the quest log ◇ marks an open quest and ◆ a finished one; in the Prayer ring ◆ is a full Petition and ◇ an empty one. Everything, sprites and interface alike, is drawn from one **50-colour palette** (ten ramps of five). The green, sunlit colours of the prologue never appear below the Gates of Hades.

The party's clothes wear the journey. In the slice they start in the dust and soot of the road; after the first trip down through the Gates they turn scorched and grey, and stay that way, even back in Bethabara. Their portraits in menus, dialogue and the battle HUD change with them.

## Screens in towns and the field ✅

| Element | Where | What it tells you |
|---|---|---|
| Area banner | Centre, on arrival | The place name between two thin gold rules |
| Quest notice | Top centre | A gold line when a quest starts, moves on or is done. Two at once stack one under the other. One that comes while the camp menu is open waits and shows when you close it |
| Objective line | Top left, under the place name, in town, on the world map and in the Gates | What to do next: the current stage of the first unfinished Main quest |
| Objective marker | Over the place it points at, or pinned to the screen edge | Where the objective line sends you: a gold diamond ◆ floats over the spot with the distance in metres under it. When the spot is out of view, the diamond sits at the edge of the screen with a pointer toward it. In town it points at the person you need, or at the way out (the north gate, or the waystone once it leads down to the Gates); in the Gates at the waystone, the sealed door and the gates, or at the way out; on the world map at the place itself, or at the pass when it lies in the next region. It hides during dialogue and while the camp menu is open |
| Minimap | Top right corner | A live top-down view, north up, with your leader's arrow in the middle. Gold stars mark people with a quest for you, quest spots and Uniques; doors mark exits; a gold diamond with a pulsing ring marks where the objective sends you. Press **M** or **Back / View** to hide or show it |
| Chatter bubbles | Over heads | The party trade a short line now and then while you explore, and townsfolk mutter as you pass. They never appear during dialogue or menus. Nothing depends on them |
| Portraits | Dialogue box and menus | A painted bust of whoever is speaking, and a face and full portrait for each member on the camp menu |

## The camp menu ✅

Open it with Start / Tab anywhere outside battle. The panel beside the party names where you are (the town, the dungeon or the world map region), with your denarii, play time and the Swallowed rescued. The pages are, in order: Items, Equip, Skills, Craft, Quests, Log, Status, Tactics, Gifts & Arts, Options, Save and Quit to Title. **Skills** spends SP from battle on skill ranks, which open the crafting specialties ([Skills](crafting/skills.md#in-the-build-)). (A Debug page is added when the game is started in debug mode: see the [FAQ](faq.md#testing-and-the-debug-room).)

| Page | Use it to |
|---|---|
| Items | Use bread, balm, oil or myrrh on a member |
| Equip | Change each member's weapon, the six Armor of God pieces, a charm and their ammunition (see [Items](items.md#gear-)) |
| Craft | Make ammunition and gear from materials (see [Crafting](crafting/README.md)) |
| Quests | The quest log: Main quests, Optional quests, and the Uniques you have met, each with its current objective |
| Log | Everything said this session, newest at the bottom, up to the last 200 lines (the page shows the latest 80). Scroll to reread a dialogue you skipped |
| Status | See stats and the six Armor of God slots |
| Tactics | Set how each AI ally fights (see [Party tactics](tactics.md)) |
| Gifts and Arts | See each member's gifts, costs and Art loadout |
| Options | Seven tabs of settings: see [Options](#options) below |
| Save | Save to the single slot. The slot names where you saved: the town, the dungeon or the world map region |

## Your first battle ✅

1. Walk through the Gates of Hades. Fights start at random as you walk (see [Random encounters](bestiary.md#random-encounters-)); there are no enemies standing about in the hall.
2. Press **A** to run in and hit. Keep pressing for the 3-hit chain; the third hit is the strongest.
3. Watch for a **red flash** on an enemy. Press **B** right as it flashes. If the hit arrives early in your backstep you **Stand Firm**: no damage, you blink behind the enemy, strike off one Ward pip, and refill Vigor and Prayer.
4. Empty an enemy's **Ward pips** (the iron shields over its bar) to **Break** it. A Broken enemy is stunned and every hit is a critical that ignores defence.
5. When your **Prayer** bar fills a Petition, press **X** to open the Prayer ring and cast a gift. Ilka's Healing costs one Petition.
6. Use **LB / RB** for Arts. Up close they fire a melee Art; from range, a far Art.

Numbers on the battle screen are in a chunky pixel font. Over the fighters, pale bone numbers are your hits, gold ones with a **!** are criticals, red ones are damage to the party and white ones with a **+** are healing. The panel at the bottom left shows the member you control: **HP** and their Ward pips (◆ standing, ◇ struck off), then **Vigor** and **Prayer** with the Petitions filled. Allies' HP sits beside their names on the right.

Then read the [strategy guide](strategy.md).

## Tips for the first hour ✅

- **Talk to everyone in Bethabara.** Joss tells you how the Porter's disguise works and how to time Stand Firm.
- **Buy a second Myrrh** at Lydia's stall before you leave. It is the only revive.
- **Check your gear** in the Equip page after every fight: Leaders always drop a piece of Fine gear.
- **Pray at the waystone** before the bulkhead. It raises Resolve by 10, which you need to open the door.
- **Leave Ilka on "Stay back and support"** for the boss. She carries Discernment and the heals.


## Options

Open Options from the title screen or the camp menu. LB / RB (U / I on a keyboard) change tabs; on a row, left and right change the value and A steps it forward. Every change applies at once and is saved when you close the menu.

| Tab | What is in it |
|---|---|
| Video | Window mode, resolution, V-Sync, frame rate limit, render scale and upscaler (FSR 1.0, FSR 2.2), sharpness, brightness, contrast, PS1 mode (line grid, dithering, colour depth, vertex jitter) |
| Graphics | A preset (Ultra, High, Deck, Low), then each effect on its own: MSAA, FXAA or SMAA, TAA, shadows, ambient occlusion, indirect light, reflections, bloom, fog, volumetric fog, grass density, model detail. Changing an effect marks the preset custom |
| Audio | Master, Music, Sound effects, Ambience, Voices and Menu volumes; mute when the window is in the background; mono |
| Controls | Button prompts (follow the device, Xbox, PlayStation, Steam Deck, keyboard), vibration, stick deadzone, hold or toggle for held actions, and a keyboard and a controller binding for every action. Choose a binding and press the new key or button; Esc or five seconds cancels |
| Gameplay | Difficulty (Story halves the damage you take, Hard raises it), the Stand Firm timing window (Strict to Very generous), random encounters (fewer, normal, more), text speed, auto-advance dialogue, damage numbers, objective marker, minimap, party chatter |
| Accessibility | Dialogue text size, box opacity, high-contrast dialogue, screen shake, screen flashes, the sound cue before a counterable attack, colour-vision filters (protanopia, deuteranopia, tritanopia) and their strength |
| AI Dialogue | The optional AI-written lines and the API key ([FAQ](faq.md)) |
