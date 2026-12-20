# Audio sources and licenses

Every file in this folder is **original work made for Requiem: The Ten Kings**.
No samples, recordings or third-party packs are used: each sound is
synthesized from nothing (additive, subtractive and plucked-string synthesis
in numpy) by a script in this repository, so it can be rebuilt exactly:

```
python3 tools/audio/music.py   # assets/audio/music/*.ogg
python3 tools/audio/sfx.py     # assets/audio/sfx/*.wav, assets/audio/ambience/*.ogg
```

**License:** the project releases these files under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Tag: [G] (made
for the game). The melodies (the "Requiem" theme, the Motif of the Way and the
Motif of the Kings) are the project's own.

When a recorded or third-party file replaces one, keep the same name and add
a row here with its author, source link and license; only CC0 or a license
checked for commercial game use (style guide, "AI tools and licenses").

## Music (Ogg Vorbis, 44.1 kHz stereo; loops except the victory sting)

| File | Instruments |
|---|---|
| `music/title.ogg` | cello and a lone voice on the Requiem theme over a low drone, soft string pad and harp |
| `music/prelude.ogg` | harp arpeggios, flute and village choir on the Motif of the Way, warm strings, violin, frame drum |
| `music/town.ogg` | finger-picked nylon guitar, wooden flute, harp, soft frame drum |
| `music/dry.ogg` | low drone, sparse ocarina, distant bells, oud and wind |
| `music/gates.ogg` | low brass swells, war drum, anvil strikes and a single cello |
| `music/battle.ogg` | driving low-string ostinato, war drums and toms, cello lead, choir stabs |
| `music/battle_prelude.ogg` | string ostinato, snare and timpani, horn lead |
| `music/boss.ogg` | pure-fifth choir chords with glass shimmer, brass ostinato and lead, war drums, anvil hits |
| `music/victory.ogg` | a short sting on a solo lyre |
| `music/campfire.ogg` | solo nylon guitar playing the Motif of the Way, fire crackle |

## Sound effects (WAV, 44.1 kHz mono, dry)

| File | What it is |
|---|---|
| `sfx/ring.wav` | Stand Firm, a hammer striking an anvil with a bright metallic ring |
| `sfx/scrape.wav` | the warning before a counterable attack, a short blade-on-iron scrape |
| `sfx/break.wav` | a Ward Break, iron-plate cracks over a falling low thump |
| `sfx/bell.wav` | confirm or Prayer filling, one small cast bell |
| `sfx/hit.wav` | a weapon impact: crack, thud body, debris tail |
| `sfx/gift.wav` | a gift resolving, bowed glass under a warm "ah" with two small bells |
| `sfx/slam.wav` | huge gates slamming |
| `sfx/tick.wav` | UI cursor move, a quill-nib tick |
| `sfx/open.wav` | menu open, a parchment slide |
| `sfx/coin.wav` | coins clinking into a palm |
| `sfx/cancel.wav` | UI cancel, a dull wood knock |
| `sfx/swing.wav` | a weapon whoosh |
| `sfx/heal.wav` | a healing gift, breathy choir swell and chime |
| `sfx/enemy_down.wav` | an enemy falls, body drop and a last breath |
| `sfx/step.wav` | one footstep on dusty stone |
| `sfx/loot.wav` | item pickup, two bright chime strikes |

## Ambience beds (Ogg Vorbis, 40 s loops)

| File | What it is |
|---|---|
| `ambience/meadow.ogg` | wind in grass, a far brook, sparse bird chirps |
| `ambience/town.ogg` | soft wind, a distant murmur, far hammer and cart knocks |
| `ambience/wind_dry.ogg` | gusting wind, sand hiss, a rare distant bell |
| `ambience/furnace.ogg` | deep rumble, furnace roar, far metal clanks and chain creaks |
