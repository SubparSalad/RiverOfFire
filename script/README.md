# Requiem: The Ten Kings · The Game Script

This folder is the complete script of the game: every story scene, its dialogue
and its stage directions, from the Prelude to the last ending card. It is written
to be read on GitHub, one chapter per file, in story order.

The script follows the story bible (`docs/design/story-bible.md`) and the content scope
(`docs/design/content-scope.md`). Where the script settles something the bible leaves
open, the choice is listed in [Continuity notes](continuity.md).

## How to read it

The layout is the classic PS1-era JRPG script format, adapted for
Markdown: numbered chapters by place and visit, lettered sub-scenes by area,
conditions in braces, numbered choices with their effects written right next to
them, and a repeatable one-liner after each conversation.

| Mark | Meaning |
| --- | --- |
| `## 4(b) THE SHEEPFOLD` | Chapter 4, sub-scene (b), and where it happens |
| `**ILKA:** Line.` | A line of dialogue. Speaker names are in capitals. |
| `*(She drops the bucket.)*` | Stage direction: movement, camera, sound, an emote |
| `[!]` `[?]` `[...]` `[sweat]` `[heart]` `[note]` `[anger]` | Emote balloon over the speaker, as in the original game |
| `{Rhys route}` `{If Pell in party}` | The block below only plays when this is true. It ends at the next `{End}` or the next heading. |
| `> **CHOICE**` and a numbered list | The player picks. Each option lists what it changes: `→ Ilka Affection +3`, `→ Harvest −5`, `→ Resolve +5 (party)` |
| `1a.` `1b.` | Follow-up choices under option 1 |
| `(Post-conversation)` | What the character says if you talk to them again |
| `PARTY SPLIT` / `PARTY REGROUP` | Start and end of a Fellowship scene |
| `[CARD]` | A full-screen caption card |
| `[BATTLE]` | A fight starts. The line names the fight. |
| `[CODEX]` | A codex entry unlocks |
| `[ITEM]` | An item, recipe or key item is gained |
| `[PARTY]` | A character joins or leaves the party |
| `[SYSTEM]` | A tutorial or system message |

### Tags: scripture, tradition, invention

Every chapter opens with a **Sources** box that tags what the chapter uses:

- **[S] scripture:** in the Bible, with the reference.
- **[T] tradition:** later Jewish or Christian tradition, or a popular image.
- **[G] game:** invented for this game.

Scripture that characters quote is **KJV** (King James Version, public domain)
unless the line is marked **(WEB)** for the World English Bible, also public
domain. Every quotation carries its reference in the Sources box or beside the line.
A quotation is never paraphrased into a slogan. When a character paraphrases on
purpose, the direction says so.

### Who is "LEAD"

Most scenes are written for both routes. **LEAD** means whichever of Rhys or
Ilka the player chose; **CO-LEAD** means the other one. Where the two routes say
different things, the scene splits into `{Rhys route}` and `{Ilka route}`
blocks.

## Contents

| # | File | Act | Where |
| --- | --- | --- | --- |
| 00 | [Prelude: Twelve Years Before](00-prelude.md) | Prelude | Aurelion, the river country, Harrowmere, the seal |
| 01 | [Opening: The Daystar](01-opening-rhys.md) | Opening, Rhys | The *Daystar* |
| 02 | [Opening: A Sabbath in Harrowmere](02-opening-ilka.md) | Opening, Ilka | Harrowmere |
| 03 | [The Star That Fell](act1/03-the-star-that-fell.md) | I | The Dry River, the crash |
| 04 | [The Ground Opens](act1/04-the-ground-opens.md) | I | Harrowmere |
| 05 | [Ashgate and the Lake](act1/05-ashgate-and-the-lake.md) | I | Ashgate, Kinneret Landing |
| 06 | [The Tombs / The Wreck](act1/06-tombs-and-wreck.md) | I | The Tombs (Ilka), the *Daystar* wreck (Rhys) |
| 07 | [The Locusts](act1/07-the-locusts.md) | I | The Lake, Ashgate |
| 08 | [The Borrowed Name](act1/08-the-borrowed-name.md) | I | Kinneret's drowned chapel |
| 09 | [Ten Seraphs](act1/09-ten-seraphs.md) | I | The Wellspring rig |
| 10 | [Do Not Be Afraid](act1/10-do-not-be-afraid.md) | I | Harrowmere's ruins |
| 11 | [Ebenhold](act2/11-ebenhold.md) | II | The Hill Country |
| 12 | [The Oracle-House](act2/12-the-oracle-house.md) | II | The Ash Wastes |
| 13 | [Port Cassia](act2/13-port-cassia.md) | II | The Coast |
| 14 | [The Gate of Aurelion](act2/14-the-gate-of-aurelion.md) | II | Orbit |
| 15 | [The Healer of Nations](act2/15-the-healer-of-nations.md) | II | Aurelion's spire, the *Mercy* |
| 16 | [The Radiant Steward](act2/16-the-radiant-steward.md) | II | Aurelion's markets |
| 17 | [Three Times](act2/17-three-times.md) | II | Aurelion's holding cells |
| 18 | [The Street](act2/18-the-street.md) | II | Aurelion, the Witnesses |
| 19 | [The Uprooting](act2/19-the-uprooting.md) | II | Aurelion's forum |
| 20 | [Come Out of Her](act2/20-come-out-of-her.md) | II | Aurelion burning |
| 21 | [Bethabara and the Gates](act3/21-the-gates-of-hades.md) | III | Bethabara, I. the Gates of Hades |
| 22 | [Sheol](act3/22-sheol.md) | III | II. the Land of Forgetfulness |
| 23 | [The Great Chasm](act3/23-the-great-chasm.md) | III | III. the Chasm |
| 24 | [Gehenna](act3/24-gehenna.md) | III | IV. the Burning Valley |
| 25 | [The Abyss](act3/25-the-abyss.md) | III | V. the Abyss |
| 26 | [Tartarus](act3/26-tartarus.md) | III | VI. Tartarus |
| 27 | [The Eighth Realm](act3/27-the-eighth-realm.md) | III, secret | Below Tartarus |
| 28 | [The Shore](act3/28-the-shore.md) | III | VII. the Lake of Fire |
| 29 | [The Gathering Field](act4/29-the-gathering-field.md) | IV | Megiddo's Edge, the Field |
| 30 | [Endings](endings/30-endings.md) | Endings | Every ending, rescue tier, companion card |
| 31 | [The Babylon Path](branches/31-the-babylon-path.md) | II to IV | The evil branch and the eleventh hour |
| 32 | [Fellowship Scenes](fellowship/32-fellowship.md) | All | Fellowship scenes by region |
| 33 | [Secret Fellowship Scenes](fellowship/33-secret-fellowship.md) | All | The seven hidden scenes |
| 34 | [Naioth](side/34-naioth.md) | Optional | The tutorial school |
| 35 | [Side Stories](side/35-side-stories.md) | All | Hand-written side quests |
| 36 | [More Side Stories](side/36-more-side-stories.md) | All | The harvest towns, Ebenhold's walls, Vesper, the Valley of Dry Bones, Adullam |
| 37 | [Slice Recruits](side/37-slice-recruits.md) | Slice only (Act III debug-start) | Pell's Junk Run and Tamsin's Trail, the build's way in for Pell (Chapter 04 in the full game) and Tamsin (Chapter 12), and their inn Fellowship scenes |

## How chapters become scenes in the game

The game does not read these Markdown files. `tools/script_to_scenes.py` turns
every sub-scene of a chapter into one scene file the game plays, in
`data/scenes/` (chapters 00 to 10 so far):

```
python3 tools/script_to_scenes.py            # write data/scenes/
python3 tools/script_to_scenes.py --check    # fail if data/scenes/ is out of date
```

- `## 4(c) ...` becomes `data/scenes/04c.tres`. In a route-split chapter the
  parts' scenes are `06a_c` and `06b_d`, and a part that is a scene in itself
  (`# 6C · ...`) is `06c`. The heading's first part (before ` · `) is the
  scene's place; a chapter or part written for one route only
  (`Rhys route only`, `(Ilka route)`) gives its scenes that route.
- A dialogue line keeps its words; inline stage directions (`*(beat)*`) and
  emphasis are taken out of the shown text and kept beside it, and an emote
  (`[!]`) becomes the line's balloon. Whole-paragraph directions are kept but
  never shown.
- A choice's options become buttons: the bold label if there is one
  (`**Spare him.**`), else the option's words. What the option leads to is
  parsed: dialogue after the arrow plays when it is picked, and the effects
  written next to it apply (`Ilka Affection +3`, `Harvest −5`,
  `Party Resolve +5`, ``sets `flag` ``, `Pell joins the party`). The whole
  option is kept as written too, so nothing is lost. `*Rhys route:*` options
  are offered only on that route.
- `{Rhys route}`, `{If Pell}` (or `{If Pell in party}`), ``{If Prelude flag `x`}``
  and `{If option 2}` become conditions the game checks; anything else is kept
  and its block is skipped until the game can tell.
- `(Post-conversation)` lines, `[CARD]`, `[BATTLE]`, `[ITEM]`, `[CODEX]`,
  `[PARTY]`, `[SYSTEM]`, `PARTY SPLIT` / `PARTY REGROUP` and the closing
  `→ **Chapter NN**` all have their place in the file.

So keep to the marks in the table above: a new mark, or an effect written a
new way, needs a rule in the converter first. Never edit `data/scenes/` by
hand; CI checks that it matches the script.

## Checking the script

`tools/lint_script.py` runs in CI on every push. It checks that every chapter has
a Sources box, that every [S] tag carries a verse reference, that numbered choices
count up without gaps, and that every speaker is in the cast list
(`script/speakers.txt`), which catches misspelled names.

```
python3 tools/lint_script.py
python3 tools/script_to_scenes.py --check
```

The same workflow checks that `data/scenes/` matches the script.
