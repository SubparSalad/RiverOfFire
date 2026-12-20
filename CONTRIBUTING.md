# Contributing

Thanks for helping build *Requiem: The Ten Kings*. This page is the short version; [`CLAUDE.md`](CLAUDE.md) holds the full standing rules, and the [design documents](docs/) are the source of truth for every decision.

## Before you start

1. Install **Godot 4.7.2** (standard build, not .NET).
2. Read [`CLAUDE.md`](CLAUDE.md) and the design document for the area you are touching:
   - combat → [`docs/design/combat-spec.md`](docs/design/combat-spec.md)
   - story, characters, places → [`docs/design/story-bible.md`](docs/design/story-bible.md)
   - art, UI, audio → [`docs/design/style-guide.md`](docs/design/style-guide.md)
   - content size and roadmap → [`docs/design/content-scope.md`](docs/design/content-scope.md)

## Workflow

1. Branch from `main` (`claude/<topic>` for agent sessions, `feature/<topic>` or `fix/<topic>` otherwise).
2. Make the change, with a test (see below).
3. Add a line to [`CHANGELOG.md`](CHANGELOG.md) under **Unreleased**.
4. If you changed numbers, items, enemies, controls or content that players see, update the matching guide in [`guides/`](docs/guides/README.md).
   If you changed the game script (`script/`), run `python3 tools/script_to_scenes.py` and commit the scene files it writes in `data/scenes/`; never edit those by hand (see [`script/README.md`](script/README.md#how-chapters-become-scenes-in-the-game)).
5. Open a pull request to `main` and fill in the template.
6. **Once every CI check passes, the PR is merged into `main`.** `main` must always open and run in Godot.

## The fixed rules, in brief

| Rule | What it means in practice |
|---|---|
| Tag story elements | Every new character, place, enemy, item, gift or lore line is tagged **[S]** scripture, **[T]** later tradition, or **[G]** game invention, with a reference. Never present [G] as [S]. |
| Tone pillars | The heroes rescue and endure; they never defeat Satan. Angels of light lie. True angels are terrifying and say "Do not be afraid." The dead stay beyond the chasm. |
| One palette | Sprites and UI snap to the master palette. The Life and Sky ramps never appear below the Gates of Hades. |
| Controller first | Every action works on a pad and has a key fallback in `scripts/autoload/input_setup.gd`. Text is legible at 1280×800. |
| A test for every feature | Add checks to `tests/smoke.gd` and, if visible, a shot to `tests/screenshots.gd`. Never skip, weaken or delete a test to get green. |
| No secrets | Never commit API keys. AI dialogue reads keys from Options or `ANTHROPIC_API_KEY`. |
| Original work | Borrow the genre's structure and mood, never another game's names, characters, art, music, UI frames or fonts, and never name other games in the repo. |

## Testing

```sh
godot --headless --path . --import
godot --headless --path . res://tests/smoke.tscn
```

Before and after any combat tuning, read the `BALANCE:` line the smoke test prints at the end (the AI party fighting the Porter alone), and quote both in your PR.

Without Godot (for example in a cloud session), check syntax with `gdparse` from gdtoolkit and let CI compile. Godot's parser is stricter: write `var x: float = ...` when the value comes from an untyped variable, an Array or Dictionary element, `duplicate()`, or `and` / `or`.

## Commit messages

Write the subject in the imperative, describing what the player gets: "Make the prologue a green, living world", not "update field.gd". Keep it under about 72 characters, and explain the why in the body when it is not obvious.

## Reporting bugs and ideas

Use the [issue templates](https://github.com/subparsalad/riveroffire/issues/new/choose). For a bug, give the build (version or commit), platform and input device, and steps to reproduce.
