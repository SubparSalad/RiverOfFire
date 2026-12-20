# CLAUDE.md

Read this first in every session. The repo is the only memory that every
session shares. When a decision here and a request in chat disagree, follow
the request and update this file in the same change.

## What the game is

**Requiem: The Ten Kings** is a real-time action JRPG in the classic PS1-era
tradition. Hand-pixeled sprites move through lit 3D scenes, the
party fights together in real time, and the descent runs through seven realms
of hell named in scripture. Built with **Godot 4.7.2** (standard build, not
.NET, Forward+), shipping on **Linux and Windows (Steam)**, with full
**controller and Steam Deck** support.

The look: the prologue is a **green, sunlit, living world**, and the art gets
darker with every step toward hell. Below ground it is dark gothic (warm,
scarce light sources in low-lit stone), never a copy of any other game's
asset.

## Repository layout

```
project.godot, export_presets.cfg, icon.svg   Godot project (stays at the root)
scenes/ scripts/ shaders/ assets/ tests/      game source and its tests (res:// paths)
data/            content as Godot resource files (items, gear, recipes, skills, specialties, quests, enemies, areas, party, chatter, Fellowship, bosses, townsfolk, shops, regions, dressings, places, town layouts, endings, waystones, fish, collectibles, coin rewards, dungeons)
docs/design/     design documents, the source of truth (below)
docs/guides/     player guides, one page per topic, plus crafting/
script/          the full game script, one Markdown file per chapter
tools/           lint_script.py
.github/         CI workflows, issue and pull request templates
README.md, CHANGELOG.md, CONTRIBUTING.md, CLAUDE.md
```

`docs/`, `script/` and `tools/` each hold a `.gdignore`, so Godot does not
scan them. Moving a file means fixing every relative link to it; the README,
the guides and the script link to each other.

## Design documents (source of truth)

| File | What it decides |
|---|---|
| `docs/design/story-bible.md` | Premise, tone pillars, cosmology, the seven realms, the ten kings, the cast, Fellowship, Harvest, Discernment, the Swallowed |
| `docs/design/combat-spec.md` | Battle rules: buttons, Stand Firm, Ward and Break, Arts, Prayer and Gifts, AI tactics, bosses, the build order |
| `docs/design/style-guide.md` | Master palette, lighting per realm, sprite and UI rules, audio |
| `docs/design/content-scope.md` | Full-game size: regions, towns, dungeons, cast, hours |
| `docs/design/tuning.md` | Combat numbers (regen, cooldowns, boss timings) and the games they were compared with |

They live in `docs/design/` and are copies of the Claude Docs the owner edits. The live versions are:
story bible https://claude.ai/artifact/DvBSKADvhJfaj3EY1nUtAS, combat spec
https://claude.ai/artifact/1ke6s9YQDsExcjFePYm7Qb, style guide
https://claude.ai/artifact/LWyvRTp2xznZtExPEf9nna, content scope
https://claude.ai/artifact/FeACwZNzm9DzbZNZ5fiaTe. If you can read the live
doc and it has changed, refresh the copy in `docs/design/` in the same PR, and
replace any other game's name in it with neutral wording (rule 7) as you copy.

## The game script

`script/` holds the whole game script, one Markdown file per chapter, in a
classic JRPG script format (see `script/README.md` for the format key, the
LEAD/CO-LEAD convention and the [S]/[T]/[G] tags). It follows the story bible
and the content scope. Rules when touching dialogue:

- Lines already in the build (for example `scripts/town/town.gd`) are kept word
  for word in the script; `script/continuity.md` lists every place the two
  differ and the script's own decisions. Update it when either side changes.
- Scripture is quoted in the KJV, with the reference beside the line.
- New speakers go in `script/speakers.txt`. `python3 tools/lint_script.py`
  checks the whole script and runs in CI (`.github/workflows/script-lint.yml`).

## Fixed rules

1. **Tag every story element** as **[S]** scripture, **[T]** later tradition,
   or **[G]** invented by the game, with the reference, the way the story bible
   does. This applies to new characters, places, enemies, items, gifts and
   lore lines in code comments and data. Never present [G] as [S].
2. **Tone pillars hold** (story bible): the heroes rescue and endure, they do
   not defeat Satan; angels of light lie; true angels are terrifying and say
   "Do not be afraid"; the dead stay beyond the chasm; small warmth in a huge
   dark.
3. **One master palette.** Sprites and UI snap to it (`PixelArt.palette()`
   quantizes every sheet). 3D textures may blend between palette colours but
   not leave them. The prologue uses the Life and Sky ramps; they never appear
   below the Gates of Hades.
4. **Controller first.** Every action works on a pad, hints follow the last
   device used, text is legible at 1280x800 (Steam Deck). Keyboard is the
   fallback. New actions go in `scripts/autoload/input_setup.gd` with both a
   pad and a key binding.
5. **Every feature gets a test** in `tests/smoke.gd` (headless checks) and, if
   it is visible, a shot in `tests/screenshots.gd`. Never skip, weaken or
   delete a test to get green; fix the cause.
6. **Never commit API keys or secrets.** The optional AI dialogue reads the
   key from Options (saved to `user://settings.cfg`, outside the repo) or from
   `ANTHROPIC_API_KEY`. A Steam build must go through a proxy, not player keys.
7. **Original work only, and no other game named.** Borrow the structure of
   classic PS1-era action JRPGs and the mood of gothic action RPGs, never
   another game's names, characters, art, music, UI frames or fonts. Do not
   name other games, their studios or their trademarked terms anywhere in the
   repository (docs, guides, script, code comments, file names). Describe the
   design intent instead: "classic action JRPG", "gothic action RPG", "modern
   remaster of the genre". Hardware and platform names (PS1-era, Xbox and
   PlayStation button glyphs, Steam Deck) are fine.
8. **Art is procedural for now** (no external asset hosts are reachable from
   the build machines). Sprites are painted in `scripts/visual/pixel_art.gd`,
   materials in `shaders/` and `scripts/visual/env_builder.gd`. Real sprite
   sheets can replace a sheet by returning the same dictionary from
   `PixelArt.sheet()`.

## Workflow

- Work on a `claude/...` branch and open a PR to `main`.
- **Standing rule from the owner: once a build passes all its CI checks, merge
  it into `main`.** `main` must always open and run in Godot.
- Commit messages end with the attribution lines the session gives you.
- When a change is visible to players, add a line under **Unreleased** in
  `CHANGELOG.md` and update the guide in `docs/guides/` that covers it.

## Running and testing

```
godot --path .                                   # play (title screen)
godot --headless --path . --import               # first import
godot --headless --path . res://tests/smoke.tscn # smoke test, exits 1 on any failed check
godot --path . res://tests/screenshots.tscn -- --out=/tmp/shots --prefix=hd
godot --path . -- --debug                         # play with the debug room in the camp menu
```

CI (`.github/workflows/build.yml`) runs on every push: import, smoke test (it
fails on any failed check or `SCRIPT ERROR`), Linux and Windows exports, a
launch of the Linux build, and screenshots at 1920x1080 and 1280x800 under
software Vulkan. Small JPEG previews of each screenshot are printed base64 in
the screenshots job log, between `PREVIEW_BEGIN name` and `PREVIEW_END`.

The smoke test ends with a **balance probe**: the AI party fights the Porter
alone and prints a `BALANCE:` line (result, time, HP, damage by source,
skills used). Use it before and after any combat tuning.

If Godot cannot be run where you are (cloud sessions), check syntax with
`gdparse` (gdtoolkit) and let CI be the compiler. Godot's parser is stricter
than gdparse: `:=` needs a typed right-hand side, so write `var x: float = ...`
whenever the value comes from an untyped variable, an Array or Dictionary
element, `duplicate()`, or an `and` / `or` with an untyped operand.

## Content files

Content is moving out of code into resource files under `data/` (content
scope, Phase 1). Each file is one thing, its `id` matches the file name, and
it carries a `source` tag ([S]/[T]/[G], rule 1). Adding a file adds the
content; `scripts/data/content.gd` loads every file in a folder.

| Folder | Script | Read by |
|---|---|---|
| `data/items/` | `scripts/data/res/item_data.gd` | `GameState.ITEMS` (camp menu, battle, shops) |
| `data/npcs/<town>/` | `scripts/data/res/npc_data.gd` | the town's `PEOPLE` (who stands where). Bethabara's lines stay in the town script; townsfolk it has no hand-written lines for speak their file's `talk` (the first time) and `post` (after), through `Content.npc_talk(town)`; two who share an exchange name each other in `shares` |
| `data/shops/` | `scripts/data/res/shop_data.gd` | the shop screen (title and stock) |
| `data/gear/` | `scripts/data/res/gear_data.gd` | `Gear.GEAR` (stats go in its `stats` dictionary) |
| `data/ammo/` | `scripts/data/res/ammo_data.gd` | `Gear.AMMO` |
| `data/materials/` | `scripts/data/res/material_data.gd` | `Gear.MATERIALS` |
| `data/recipes/` | `scripts/data/res/recipe_data.gd` | `Gear.RECIPES` (the Craft page) |
| `data/fish/` | `scripts/data/res/fish_data.gd` | `Fishing.FISH` (`scripts/data/fishing.gd`: the fish pool, each fish's material, waters (`lake`, `stream`), weight and the Fishing level it needs; the window and pool rules are constants beside it) |
| `data/quests/`, `data/quests/uniques/` | `scripts/data/res/quest_data.gd` | `Quests.QUESTS`, `Quests.UNIQUE_QUESTS` (the quest log; each stage's entry in `targets` is where the objective marker points: `place:`, `spot:`, `region:`, `npc:<town>/<id>` or `pos:<location>:x,z`, see `scripts/ui/objective_marker.gd`) |
| `data/enemies/` | `scripts/data/res/enemy_data.gd` | `EnemyFighter.KINDS` (Commons and Uniques; tiers stay rules in code) |
| `data/areas/` | `scripts/data/res/area_data.gd` | `Encounters.AREAS` (area level and weighted formations) |
| `data/party/` | `scripts/data/res/member_data.gd` | `GameState.MEMBERS` and `RECRUITS` (starting stats, gifts, tactic, starting gear) |
| `data/chatter/` | `scripts/data/res/chatter_data.gd` | `Chatter.PARTY` (field banter per place); townsfolk mutters are the `mutters` field of their `data/npcs/` file |
| `data/fellowship/` | `scripts/data/res/fellowship_data.gd` | `Fellowship.SCENES` (`scripts/data/fellowship.gd`: `pick(place, state)` takes the first that can play) and the town's `FELLOWSHIP`; `GameState.play_fellowship()` plays one. Place: `bethabara_inn` (Hosea's inn), `camp` (Rest here at an attuned world map waystone), or a town or dungeon not built yet (`ashgate_inn`, `kinneret_inn`, `daystar_wreck`, the smoke test's pending list). Pair (`@lead` / `@co_lead` allowed), Affection, Resolve, lines word for word (a third entry `route:` or `party:` makes a line conditional), acts, route, needs, requires (story flags), region, and the responses with their affection, Resolve, Harvest and flags |
| `data/skills/` | `scripts/data/res/skill_data.gd` | `GameState.SKILLS` (the Skills page; each rank raises one stat) |
| `data/specialties/` | `scripts/data/res/specialty_data.gd` | `GameState.SPECIALTIES` (open at rank 1 of every skill; recipes name one in `craft` and a `level`) |
| `data/bosses/` | `scripts/data/res/boss_data.gd` | the king's script (`BossGall.NUM`: HP, Ward, phase timings, move power; see `docs/design/tuning.md`) |
| `data/regions/` | `scripts/data/res/region_data.gd` | `WorldTerrain.REGIONS` (the world map's grid tile, encounter area, opening act, passes, dressing per act, builder) |
| `data/dressings/` | `scripts/data/res/dressing_data.gd` | `WorldTerrain.DRESSINGS` (a region's look for an act: sky, sun, fog, ground, grass, water, locusts, party lamp) |
| `data/places/` | `scripts/data/res/place_data.gd` | `Places.PLACES` (towns and dungeons: map entrance and prompt, arrival point, when it can be entered (`acts`, `opened_by`, `closed_by`; `Places.is_open()`), quest stage set on entering, encounter area, chatter, townsfolk folder, shop, inn price, Fellowship place, a town's layout) |
| `data/endings/` | `scripts/data/res/ending_data.gd` | `Endings.ENDINGS` (the ten named lead endings: path, lead, Harvest and rescue ranges, flags required and forbidden, no companion Marked, summary, KJV card, last image; `Endings.pick()` takes the first match by `priority`) |
| `data/ending_tiers/` | `scripts/data/res/ending_tier_data.gd` | `Endings.TIERS` (the rescue tiers: A Remnant, The Gathered, Not One Lost; `Endings.rescue_tier()`) |
| `data/waystones/` | `scripts/data/res/waystone_data.gd` | `Waystones.WAYSTONES` (fast travel: name, scene, position, region for world map stones, arrival offset; world map stones are raised by their region's builder as `Waystone_<id>`, and `GameState.waystones` keeps which are attuned) |
| `data/town_layouts/` | `scripts/data/res/town_layout_data.gd` | `town.gd`'s `LAYOUT` through `Content.town_layout(id)` (sky, sun, ground, buildings with the inn's role and keeper, props with the shop's (well, stall, waystone, sheepfold, junk heap, sling targets, loom), walls, gates, lamps, trees, grass, exits with their hint label, the camera's south limit; `_build_world()` builds whatever it lists, pieces named after their `id` or kind and number) |
| `data/collectibles/` | `scripts/data/res/collectible_data.gd` | `Collectibles.ALL` (`scripts/data/collectibles.gd`: the Lost Coins and Empty Jars, each with its kind, scene (`world` with a `region`, or `town`/`gates` with a `place`), position, what buries it (`""`, `rubble`, `ash`) and the content scope row it counts toward; `Collectibles.PLAN` is the content scope's table; `scripts/field/hidden_finds.gd` lays them out in each scene, `GameState.collected` keeps what is swept and found) |
| `data/coin_rewards/` | `scripts/data/res/coin_reward_data.gd` | `Collectibles.REWARDS` (Widow Hanna's rewards: coins needed, item and count, or the scene it opens; `GameState.hanna_rewards_due()` and `give_hanna_reward()` are the hook for her scene) |
| `data/dungeons/` | `scripts/data/res/dungeon_data.gd` | `Dungeons.DUNGEONS` (`scripts/data/dungeons.gd`), built by `scenes/dungeon.tscn` (`scripts/field/dungeon.gd`, meshes from `dungeon_builder.gd`): rooms on a one-metre grid (walls rise where a room meets no other; south walls are cut away toward the camera), materials by palette ramp, doors (plain on a flag, a bulkhead on a beat's timer, a Resolve door), fire hazards that pulse or spread, lights, props, visible enemy groups with patrols and the boss's trigger, interactables (consoles, waystones, the exit), story beats with choices, goals for the objective marker, the walking party and guests, the way out, and the battle arena's look. Fights are encounters `dungeon:<id>:<group>`; the state lives in `GameState.dungeon_state` |

The tables keep their old names and shapes (`static var` in `gear.gd`,
`quests.gd`, `encounters.gd`, `chatter.gd` and `enemy_fighter.gd`), so code
reads them as before. Files point at each other by id; the smoke test's
`[content links]` checks every link (formation enemies, drops, starting gear,
gifts, chatter speakers, Fellowship pairs, specialty skills, recipe
specialties, region areas, dressings and passes, and each place's region,
area, quest, shop, townsfolk, Fellowship place and layout, and each town layout's place, keepers, kinds and exits, and each dungeon's place, enemies, sprites, colours, bulkheads and floor), so a broken id fails CI
instead of a fight. Dialogue that depends on story flags (town talk, barks, the
Swallowed) stays in code for now; a line moved into `data/` keeps its place
in `script/continuity.md`.

## Map of the code

```
scenes/              main (title), town, world_map, field (the Gates), dungeon
                     (the dungeon kit), battle
scripts/autoload/    GameState (party, items, flow, saves, dialogue), InputSetup,
                     Graphics (presets), Sfx, AIDialogue (optional Claude lines)
scripts/town/        any town (GameState.town_id: Bethabara, Harrowmere), built from
                     its data/town_layouts/ file, and its NPCs
scripts/world/       world map host (world_map.gd), the shared height field and
                     passes (world_terrain.gd), the region streamer
                     (world_streamer.gd), the region base (region.gd) and one
                     builder per region in regions/
scripts/field/       the Gates' field, the dungeon kit's scene (dungeon.gd) and
                     builder (dungeon_builder.gd), party walker (and the walk
                     toggle), field enemies, hidden finds (Lost Coins and
                     Empty Jars in any scene)
scripts/battle/      battle manager, combatant, party AI, enemies, the Porter
scripts/ui/          theme, pixel font, flame cursor, camp menu, battle HUD,
                     Prayer ring, minimap, chatter bubbles, fishing minigame, ending card viewer
                     (debug room), objective marker (each scene's
                     objective_target() turns the stage target into a point)
scripts/data/        content loader, resource scripts (res/), gear, quests, encounters,
                     places, endings (pick, rescue tier, companion cards),
                     waystones, fishing (window, pool, judge), collectibles (the
                     hidden sets), fellowship (which scene plays where),
                     dungeons (floor grid, walls, hazards, encounter ids),
                     chatter lines (data only)
data/                items, gear, ammo, materials, recipes, skills, specialties, quests, enemies,
                     encounter areas, party members, chatter, Fellowship scenes,
                     the Porter's numbers, townsfolk, shops, world map regions
                     and their dressings, towns and dungeons, town layouts,
                     endings and rescue tiers, waystones, fish, collectibles,
                     Widow Hanna's coin rewards and dungeons as .tres files
scripts/visual/      pixel_art (sprites), portraits (dialogue and menu busts), fx,
                     sprite_rig, env_builder, seraph_veil
shaders/             sprite, triplanar surfaces, rock, lava, flame
docs/design/         design documents
docs/guides/         player guides
script/              the full game script, one file per chapter
tools/               lint_script.py (script checks)
tests/               smoke test, screenshot renderer
```

## Known gaps against the docs

- UI frames (`scripts/ui/ui_theme.gd`) follow the style guide: Ash 1 panels
  at 90 percent with a Bronze 3 inked border and olive corners in riveted
  wrought iron, gold leaf only on focus and pressed, a "parchment" frame with
  INK text for reading surfaces, and the small flame cursor
  (`scripts/ui/flame_cursor.gd`, added by GameState) beside the focused
  button. Fonts follow the style guide too: EB Garamond for body text (drawn
  6 percent larger through `UiTheme.px()`), Uncial Antiqua for titles
  (`UiTheme.title_label`). EB Garamond has no stars, check marks or circles:
  use the diamonds (◆ ◇) it has; the smoke test fails on any missing glyph.
  Numbers use the game's own chunky pixel font (`scripts/ui/pixel_font.gd`,
  a bitmap `FontFile` painted from a glyph table at first use, outlined in
  Ash 1, scaled by whole numbers only): damage and heal popups, the Ward
  pips and the battle HUD's HP, Vigor, Prayer and Ward lines; names and
  sentences stay in EB Garamond.
- The per-act party palette swap (`PixelArt.sheet_for_act(id, act)`, data in
  `PixelArt.ACT_SWAPS`) is worn by party walkers and party fighters through
  `GameState.party_look()`: the slice is Act III (`GameState.act`), in Act II
  dust until `flags.descended` is set on first entering the Gates. Party
  portraits and HUD faces (`Portraits.portrait(id, act)`) follow the same
  look; townsfolk portraits keep their base colours.
- The world map streams regions (content scope, Phase 1). Each region owns
  one 140 m tile (`WorldTerrain.TILE`); its builder's static `shape()` must
  leave the ground unchanged within 10 m of the tile's edges, and a pass in
  one region's file needs the same pass on the facing side of its neighbour
  (the smoke test checks both). Region builders place everything in world
  coordinates under their own node, and long work goes in separate steps
  (or in `more`, for steps that need an earlier step's result); a step that
  scatters many points runs in batches of `Region.SAMPLE_BATCH` and puts
  itself back in `more` until done. The streamer's `stats` keep the slowest
  step's name. Towns and dungeons are `data/places/` files: the world map
  enters the ones in open regions, and `town.gd` and `field.gd` read their
  townsfolk, shop, inn, Fellowship, area and chatter from them. Every town
  is the one town scene: the world map's `enter()` sets `GameState.town_id`
  (kept in saves; every other way into the town scene sets Bethabara), and
  `town.gd` loads that place's files as it starts (`use_town()` switches its
  static `PLACE`, `LAYOUT`, `INN_COST` and `FELLOWSHIP`, which hold
  Bethabara's until then). Bethabara's prologue, inn, shop, waystone and
  hand-written talk run only in Bethabara (`is_bethabara()`); `EXIT_Z` and
  `WAYSTONE` stay its constants, which the smoke test checks against its
  layout, and other towns use their layout's exit and waystone (`exit_z`,
  `waystone_at`). Harrowmere (`data/places/harrowmere.tres`) stands where the
  crater opens: the map offers it in the Opening and Act I until
  `flags.harrowmere_swallowed` is set, and the Gates' crater only after that
  or from Act II (`WorldTerrain.crater`, set by the world map, picks the
  valley's rise and town model or the crater); nothing in the build sets that
  flag yet, and Harrowmere has no inn service, shop, Shepherd's Count or Sling
  Gallery game yet. The Gates' field is still built in `field.gd`.
- Endings are data (`data/endings/`, `data/ending_tiers/`, read by
  `scripts/data/endings.gd`), and `GameState.ending_state()` gives
  `Endings.pick()` the run: no ending plays yet. The debug room names the
  ending the run would reach and opens each one's card
  (`scripts/ui/ending_viewer.gd`). Nothing in the slice sets the ending flags
  (`Endings.FLAGS`) or a companion's Mark (`marked_<id>`) yet, and with no
  choice of lead the walking leader stands in for it.
- Act I crafts (Cooking, Compounding, Writing, Husbandry, Fishing) are data:
  their skills, specialties, recipes, materials and items. An item's effect
  fields are `hp`, `vigor`, `revive`, `party` (every living ally),
  `resolve`, `prayer` and `favorite` (a member id healed fully); the camp
  menu uses them through `GameState.use_item`, and in battle AI allies eat
  any single-target healing item (`battle.gd` `_heal_items()`). A material with a `price` can be in a
  shop's `stock` (`GameState.shop_entry()`). Fishing spots are a region's
  `fishing_spots()` (raised as `Fishing_<id>` in the `fishing_spot` group,
  kept clear of scatter by `clear_of_fishing()`); `GameState.fish_caught`
  and `fish_log` are saved. Not yet: skill sets sold in Act I shops (no
  Act I town shop exists yet, every skill is raised on the Skills page),
  poison, blindness and other statuses (salves and scrolls use Vigor,
  Prayer, Resolve and healing instead), Donkey Tack's use (Beast of
  Burden), favourite foods for companions who have not joined, and a
  reward for the 153rd fish.
- Lost Coins and Empty Jars (`data/collectibles/`) are placed in every area
  the build has: 13 coins and 5 jars. Still to place: the Prelude's coin (the
  Prelude has no scene of its own, and its valley has no party lamp, so its
  coin must sit somewhere lamplit), Harrowmere's four jars (a `town` file
  with `place = "harrowmere"` appears once the town's place exists), and
  every later region's share of `Collectibles.PLAN`. Widow Hanna is not in
  the game: her rewards are data and `GameState.hanna_rewards_due()` /
  `give_hanna_reward()` wait for her scene, and `rejoice_with_me` (the
  50-coin feast) sets the flag `rejoice_with_me_open` only. The Widow's Jar
  recipe can read `GameState.empty_jars()`; the Lamp of Naioth and the lamp
  lens can raise the gear stat `glint_radius` (`GameState.glint_radius()`).
  The build has no night: the glint shows by the party's lamp whenever its
  region's look keeps the lamp lit (every act after the Prelude).
- Fellowship scenes play at a rest: Hosea's inn and camps at world map
  waystones (`world_map.gd` `rest_at_waystone()`). The script's party split
  (walking around a town to find a pair) is not built. Act I's 31 scenes wait
  on things other Phase 2 work adds: member files for Ys, Amos and Calder,
  places for Ashgate, Kinneret Landing and the *Daystar*'s wreck, and story
  flags nothing sets yet (`harrowmere_swallowed`, `locusts`, `drowned_chapel`,
  `seraphs_sermon`, `angel_seen`, `hanna_reward_1`, `sabbath_camp`,
  `lost_coin_found`, `empty_jar_found`, `hundredth_sheep_heard`). The lead is
  `ending_state()`'s, and per-character Resolve is the party's one Resolve.
- The dungeon kit builds one dungeon, the *Daystar* (Rhys's Opening, story
  dungeon 1: `data/dungeons/daystar.tres`, its boss `data/enemies/fire_drone.tres`
  with the `sprayer` AI in `enemy_fighter.gd`). Only the debug room enters it
  ("Go to: the Daystar"); the Rhys route's start should call
  `GameState.start_dungeon("daystar")` once the lead choice exists. Rhys walks it
  alone (`party`), and Dace is a guest who does not fight (no party member file
  yet). The escape pod leaves for the world map (`exit_to`, `exit_pos`) until
  the Chapter 03 crash site exists. `script/continuity.md` B11 lists the rest.
