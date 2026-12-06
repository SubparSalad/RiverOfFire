# Requiem: The Ten Kings — Art & Audio Style Guide

Dec 5, 2026 · @d

## Style pillars

Requiem opens in a green, sunlit, living world and gets darker with every step toward hell. By the deep realms it looks like an illuminated manuscript left out in the dark: hand-pixeled characters walking through low-lit 3D ruins, where every light source is warm, scarce and worth fighting toward. The structure comes from Star Ocean: The Second Story R (pixel sprites fused into lit 3D scenes, painted portraits for dialogue). The mood of the descent comes from Diablo II: Resurrected (heavy shadow, torchlight, grime, dread, and quiet acoustic music that turns menacing).

1. **The world dies as you descend.** The Prelude is green, sunlit and full of life, so the player knows exactly what is being lost. Each act then takes away sunlight, color and green, until Tartarus is almost black. Green comes back only at the very end. The full arc is in "The descent: from green to dark" below.
2. **Light is hope.** From the Gates of Hades down, darkness is the default state of every realm. Torches, lamps, embers and holy light are the only saturated warm colors, so the eye always goes to them. This matches the story: the party carries light into places scripture calls "gloom" and "deep darkness."
3. **Worn, not shiny.** After the Prelude, stone is cracked, iron is rusted, cloth is frayed. Even the Concord's high tech is scorched and grimed by the time it is underground. Only the false seraphs are clean, and that cleanliness should feel wrong.
4. **Two worlds, two materials.** Above ground, Concord tech is cold white, chrome and cyan. Below ground, everything is scripture: bronze, ash, sulfur, bone, tar-black. When the two meet (a drilling rig welded to the Gates of Hades), the clash should be visible in one glance.
5. **Readable at handheld size.** The game must read clearly on a 7-inch Steam Deck screen at 1280×800. Silhouettes, rim lights and UI sizes are set for that screen first.
6. **Restraint in sound.** Like D2's best tracks, music sits under the world. Long silences, single instruments, then a swell when danger arrives. The score is at its fullest and warmest in the Prelude and thins as the party descends.

### What we take from D2R, and what we leave

| Take (technique) | Leave (anything recognizable) |
| --- | --- |
| Desaturated base palette with warm point lights | Any D2 asset, UI frame, font, icon, or traced shape |
| Ambient occlusion and grime on every surface | Names: Sanctuary, Tristram, Lut Gholein, Prime Evils, and so on |
| Grim fantasy materials: wrought iron, carved stone, bone | The red/blue orb health and mana globes and the stone belt bar |
| Ambient-first music: solo guitar, drones, sampled textures | Melodies, chord progressions or sound effects from the soundtrack |
| Dense, physical hit and loot sounds | Horned devils, pentagrams, and demon lords (the story bible bans them too) |

Originality rule for AI tools: never put "Diablo", "Blizzard", "Star Ocean", "Square Enix" or any artist's name in a prompt. Describe the qualities instead ("dark gothic fantasy, torchlit, grimy"). The prompt kit below follows this rule.

## Global palette, lighting and rendering

Every asset draws from one 50-color master palette made of ten ramps of five steps, dark to light. Sprites and UI use it strictly; 3D textures may blend between its colors but should not leave it. Keeping one palette is the single most effective way to make AI-made assets look like one game. The Life and Sky ramps belong to the living world: they dominate the Prelude, fade through Acts I and II, and never appear below the Gates of Hades except on the far side of the Great Chasm.

| Ramp | Use | Step 1 (dark) | Step 2 | Step 3 | Step 4 | Step 5 (light) |
| --- | --- | --- | --- | --- | --- | --- |
| Life | Grass, leaves, crops, moss; the living world | #0F1A0E | #233B1C | #3E6B2C | #6E9E3E | #B5D36B |
| Sky | Daylight sky, river water, distant hills | #1B2A44 | #2F4C78 | #4F7BB0 | #86B2DB | #CFE6F5 |
| Ash | Stone, shadow, neutral cloth | #0E0D0F | #1F1C1F | #37322F | #5A524A | #8A7F72 |
| Bone | Skin, parchment, bone, highlights | #3B2E25 | #6B5543 | #9C8468 | #C7B08E | #E8DCC0 |
| Blood | Wounds, cloaks, the Purple King's red | #1E0708 | #3E0E10 | #6B1A17 | #9A2A20 | #C4492F |
| Ember | Fire, torches, Gehenna | #3A1404 | #7A2C06 | #C2560D | #EE8A25 | #FFD27A |
| Bronze | Gates, armor, cherubim legs | #20170C | #4A361A | #7D5E2D | #B08A45 | #DDBE7A |
| Sulfur | Lake of Fire, poison, Abyss smoke | #1D1C06 | #45420E | #7C7419 | #B9AE2D | #EAE278 |
| Concord | Tech, cold light, false seraphs | #08141C | #12303F | #1F5D70 | #3FA3B5 | #B8F1F5 |
| Holy | True angels, gifts, healing, save points | #2A2410 | #5E5226 | #A8954F | #E6D9A0 | #FFFBEA |

One color is reserved: pure #FFFFFF appears only in the eyes of true angels and the final light of the Rider. Nothing else in the game is pure white.

### Lighting rules

- **Ambient follows the arc.** The Prelude uses a bright warm sun (about #FFF1D6) and a blue sky fill. From the Gates of Hades down, ambient is near-black and cool, around #1A1C24 at low energy, and the scene should be mostly unreadable without point lights. The per-act values are in the descent table below.
- **Key lights are warm and local underground.** Torches and braziers use Ember 4 (#EE8A25) with a gentle flicker (5 to 8 percent energy noise). Every walkable area needs a warm light within about 8 meters, so the player is never lost.
- **The party carries a light.** A soft omni light follows the lead (Bone 5, radius about 6 meters). It is off in daylight, appears once smoke darkens the sun in Act I, and becomes a resource in Tartarus.
- **Concord light is cold and hard.** Cyan-white spotlights with sharp shadows. Mixed scenes put warm and cold light on opposite sides of a character.
- **Fog sells depth.** In the Prelude, use soft blue aerial haze so distant hills fade into the sky. Underground, use depth fog tinted to the realm's darkest color, starting about 15 meters from the camera. Volumetric fog only on PC high settings.
- **Post-processing.** Mild filmic tonemap and light film grain everywhere. The vignette grows with the descent (0.1 in the Prelude to 0.45 in Tartarus). Bloom only on fire, magic, holy light, and the Prelude's sun.

### Rendering in Godot 4

- **Sprites in 3D.** Characters are Sprite3D or quad meshes with nearest-neighbor filtering, Y-axis billboarding and the shaded flag on, so scene lights color them. SO2 R's team built a custom shader so sprites matched their 3D surroundings ([Inverse interview](https://www.inverse.com/gaming/star-ocean-second-story-r-interview-developers-square-enix)); we should do the same: a hand-drawn normal map per sprite sheet (Aseprite or Laigter) lets torchlight wrap around the pixels.
- **Pixel scale.** Render sprites at a fixed ratio (1 sprite pixel = 3 screen pixels at 1080p) so pixels never shimmer. Camera zoom snaps between two preset distances rather than zooming freely.
- **Camera.** Fixed three-quarter view at about 45 degrees down, like SO2 R towns and dungeons, with a slight perspective (FOV about 30) rather than full orthographic, so 3D depth still reads.
- **3D environments.** Low to mid poly with 512 to 1024 px textures and baked lightmaps (LightmapGI) for static light, plus a small number of dynamic lights for torches and combat. Avoid shiny PBR; roughness stays high (0.7 to 1.0) except on wet stone and Concord metal.
- **Steam Deck budget.** Target 60 fps at 1280×800, with a 40 fps fallback mode. At most 8 dynamic shadowed lights on screen, SDFGI off, volumetric fog off, and the Deck uses the same art at lower shadow resolution.

## The descent: from green to dark

The game's look runs on one arc: the Prelude is the brightest, greenest and most saturated part of the game, and each chapter after it loses light, color and living green until Tartarus. The Lake of Fire breaks the curve with a sickly glare that has no life in it, and green returns only in the Epilogue. Brightness here is the average scene luminance a screenshot should hit; living green is how much of a typical frame shows grass, leaves or crops.

&#91;embedded content: Design targets set in this guide · 13 chapters, Prelude to Epilogue\]

| Chapter | Sky and sun | Dominant ramps | Living world | Light | Saturation |
| --- | --- | --- | --- | --- | --- |
| Prelude (twelve years before) | Clear blue sky, high warm sun, white clouds | Life, Sky, Bone | Lush meadows, olive groves, wildflowers, flocks on green hills, and a full river between green banks | Warm sun key (#FFF1D6), blue sky fill, soft shadows; no party lamp | 100% |
| Opening | Ilka: a golden late-summer Sabbath. Rhys: cold ship interiors, then the Cradle seen from orbit, green and blue | Life, Bone, Ember (Ilka); Concord, Sky (Rhys) | Green turning gold at the edges, the last ordinary day | Low golden afternoon sun; ends with the red streak of the falling star | 90% |
| Act I: The Star That Fell | Smoke darkens the sun (Rev 9:2): brown-orange sky, sun a dim red disc | Life (dulled to olive), Ash, Ember | The green is still there under the smoke. The locusts are told not to harm "the grass of the earth or any green thing" (Rev 9:4), so the surviving green reads as a promise | Dim amber ambient; the party lamp appears | 65% |
| Act II: Babylon | Aurelion: overexposed white-gold. The Cradle: dust-brown haze | Concord, Bronze, Ash; Ember and soot after the burning | Fields browned and dead; small gardens kept by towns of the Way are the only green left | Hard and flat in Aurelion; low and grey outside it | 80% in Aurelion, 50% on the Cradle |
| Act III: the seven realms | No sky | Per realm (see the realm table) | None, except the unreachable place of rest across the Great Chasm | Local fire and the party's own lamps | Falls from 40% at the Gates to 15% in Tartarus; the Lake of Fire is a yellow glare |
| Act IV: The Gathering | Storm-black sky over the Gathering Field, rain, lightning, then the heavens open | Ash, Bronze, then Holy and the reserved pure white | None | Lightning, then the strongest light in the game | 30%, rising to 70% when the heavens open |
| Epilogue | Spring morning, washed sky | Life, Sky, Bone | New grass on scorched ground in rebuilt Harrowmere | The Prelude's warm sun returns | 90% |

### Rules for the arc

- **Show what is lost.** The Prelude must be genuinely beautiful, not "beautiful with a hint of menace." Aurelion on Concord Day is honestly dazzling and Harrowmere is warm and green. The only dark thing in the Prelude is the dig at the seal: a black, warm stone that is the first darkness the player sees.
- **One set, three looks.** Harrowmere and the river road appear in the Prelude, Act I and the Epilogue. Build each as one 3D set with three material and lighting presets (lush, smoke-dimmed, reborn) and use the same camera angles each time, so the player recognizes the place and feels the change. It also saves art time.
- **Green is a motif, not decoration.** Below the Gates of Hades nothing living and green appears, with two exceptions: the far side of the Great Chasm and the optional Valley of Dry Bones, where the first new green shows as the bones rise.
- **Grade the whole scene, not each asset.** In Godot, give each chapter its own Environment with brightness, contrast and saturation adjustments plus a color-correction lookup texture, and blend between them on transitions. Sprites and props stay the same; the grade and the lights carry the arc.
- **Characters wear the journey.** Party sprites get a palette swap per act: clean in the Opening, dust and soot by Act II, torn and scorched by Act III. Same frames, new colors, so the cost is small.
- **The river still flows in the Prelude.** Twelve years before the main game, the Euphrates runs wide and slow between green banks, with reeds, palms, fishing boats and herds coming down to drink. By the Opening it has shrunk to a muddy channel, and by Act I it is the cracked Dry River, drained as the Wellspring drills. Build the riverbed as one set with three states (full, shrinking, dry) and frame the dry version from the Prelude's camera angles, so the player sees exactly what was taken.

## Realms: palette, light and mood

Each area owns two or three ramps and one signature light, so a screenshot from any of them is identifiable by color alone. The Prelude is the green, sunlit high point; the surface dims through Acts I and II; and the descent gets darker and less saturated until the Lake of Fire, which breaks the pattern with a sickly glare.

### Prelude (twelve years before)

| Area | Main ramps | Ambient / fog | Signature light | Mood and key visuals |
| --- | --- | --- | --- | --- |
| Aurelion on Concord Day | Concord, Sky, Holy-gold accents, Life in the gardens | Clear bright air, no fog | Midday sun on white marble, then fireworks at dusk | Honestly beautiful: hanging gardens, fountains, crowds, banners, the apartment where Ilsabet and Rhys play Starball. The player should want to live here. |
| Harrowmere in summer | Life, Bone, Sky | Soft blue aerial haze on the hills | Warm afternoon sun through olive trees | Green pastures, sheepfolds, wildflowers, laundry on lines, children running. The town Act I will swallow, shown at its happiest. |
| The river road to the dig | Life, Sky, Bone | Light morning mist over the water | Low gold sun | A full, living river: reeds, palms, green banks, fishing boats and flocks at the water's edge, giving way to bare earth and Concord survey stakes near the dig. The green thins as Ilsabet approaches the seal. |
| The dig and the seal | Ash, Concord, one Ember glow | Dust, then sudden dark | Work lamps, then a dull warm glow from the black stone | The first darkness in the game. A short shaft down to a black, warm, humming stone. It should feel wrong next to everything the player just saw. |

### Surface (Acts I, II and finale)

| Area | Main ramps | Ambient / fog | Signature light | Mood and key visuals |
| --- | --- | --- | --- | --- |
| Harrowmere and the Cradle towns | Bone, Ash, Ember | Grey-brown overcast, low dust fog | Hearth and candle glow in windows | Poor, stubborn, holy. Stone walls, sheepfolds, hand-copied scrolls, smoke from chimneys. In the Opening it is still green and gold, so its swallowing in Act I hurts. |
| The Dry River and Ash Wastes | Ash, Sulfur, Bone | Pale haze, sun a dim disc behind smoke | Low orange sun, long shadows | Cracked riverbed, wrecked Concord hulls, locust swarms on the horizon. |
| The Daystar (falling flagship) | Concord, Ash, Blood | Cold blue-black, alarm red pulses | Red emergency strobes over cyan panels | Sterile tech going wrong: sparks, fire in white corridors. |
| Aurelion (Concord capital) | Concord, Holy (false), Bronze | Clean, bright, sterile; no fog | Overexposed white-gold that flattens shadows | In Act II the only bright place left, and it should feel uneasy: the same streets as the Prelude, now overexposed and rotting under the gold. Marble, glass, gold markets, advertising holograms. After it burns: Ember and Ash, falling soot. |
| The Gathering Field (finale) | Ash, Bronze, Holy | Storm dark, heavy rain | Lightning, then the opened heavens | A plain of armies under a black sky. The final light is the only pure white in the game. |

### The seven realms (Act III)

| # | Realm | Main ramps | Ambient / fog | Signature light | Mood and key visuals |
| --- | --- | --- | --- | --- | --- |
| 1 | Gates of Hades | Bronze, Ash, Concord | Black rock, thin cold fog | Cyan floodlights from the drilling rig on bronze-black gates | Oppressive scale. Gates the height of a mountain, a rig welded across them like a brace. Tech versus scripture in one frame. |
| 2 | Sheol, the Land of Forgetfulness | Ash only, nearly monochrome | Flat grey, no light direction at all | None: the party's own lamp is the only warm color | "Light is as darkness." A grey dust plain, motionless shades. As the party forgets, the screen loses saturation and the minimap fades. |
| 3 | The Great Chasm | Blood, Ember / Holy and Life (far side) | Heat haze on our side, clear air beyond | Flames below the ledge; soft gold light on the unreachable far side | Longing. The place of rest, green and gold like the Prelude's world, is always visible and always out of reach. It is the only living green below the Gates. The bridge-engine is chrome and purple, the Purple King's color. |
| 4 | Gehenna, the Burning Valley | Ember, Ash | Thick smoke, orange glow from below | Foundry fire that never goes out; furnace mouths | The hottest, loudest realm. Stacked Concord foundries on an ancient valley floor, cages, soot on everything. |
| 5 | The Abyss | Sulfur, Ash, Bronze | Furnace smoke hiding the bottom, yellow-grey | Shafts of sickly light from above; glints off locust armor | Vertigo. A vertical shaft of scaffold ledges. Abaddon's crowned silhouette at the lip, always backlit, never detailed. |
| 6 | Tartarus | Ash 1 and tar-black, Bronze for chains | Darkness as a liquid; the fog itself is black | Only the party's lamps, which burn down | Claustrophobic. Chains thicker than towers, vast shapes that never move. Most of the screen should be pure dark. |
| 7 | Shore of the Lake of Fire | Sulfur, Ember, Blood | Yellow sulfur glare, no shadow anywhere | Light from the lake itself, from below | Dread through emptiness. A vast, still, burning lake with no one in it yet. Overbright and silent. |
| opt. | Valley of Dry Bones | Bone, Holy | Dawn mist | A slow sunrise that brightens as bones rise | The one hopeful dungeon: bleached bone fields becoming a living army, with the first new green since the surface sprouting between them. Leviathan's arena is storm-black sea. |

### Who glows what color

- **True angels:** Holy ramp plus the reserved pure white. Cherubim and seraphim follow Ezekiel 1 and Isaiah 6 exactly, as the story bible requires.
- **The ten kings' seraph disguises:** Concord cyan bleeding into Holy gold, with visible scanlines and slight hologram flicker. Their wings never cover their faces, and the faces don't match, as the bible's clue requires.
- **Fallen spirits and unclean spirits:** Ash and Blood, smoke-edged, no clean silhouette.
- **The Marked:** Ordinary people with a small Concord-cyan glyph on the forehead or right hand that glows faintly in the dark.

## Character sprites and portraits

Playable characters are 48 pixels tall on a 64×64 frame, drawn in 5 directions and mirrored to 8. That height keeps faces and weapons readable on a Steam Deck at the fixed 3× pixel scale, and it matches the 48 px sprites that current AI sprite tools generate natively ([Retro Diffusion on Scenario](https://help.scenario.com/en/articles/retro-diffusion-models-the-essentials/)).

### Sizes

| Class | Character height | Frame canvas | Colors per sprite (plus outline) |
| --- | --- | --- | --- |
| Party members, NPCs | 48 px | 64×64 | 16 |
| Children (Pell, Tobin) | 36 px | 64×64 | 16 |
| Common enemies (spirits, warders, the Marked) | 40 to 56 px | 64×64 | 12 |
| Large enemies (locusts, rig drones, Leviathan's spawn) | 70 to 110 px | 128×128 | 16 |
| Kings in seraph form, bosses | 140 to 220 px | 256×256 | 24 |
| Colossal (the Image, Leviathan, cherubim) | 3D model or layered sprite parts | n/a | Palette ramps only |

### Drawing rules

- **Outline:** a 1 px outline in the darkest step of the sprite's main ramp, never pure black. Use a lighter outline on the lit side (selective outlining) so torchlight reads.
- **Light source in the art:** draw sprites lit from the top front, mostly flat; the 3D scene lights and normal maps add direction. Never bake a strong side light into the pixels.
- **Proportions:** about 5 heads tall, slightly larger hands and weapons than real life so actions read. Grim and grounded, not chibi.
- **Silhouette test:** every character must be recognizable as a solid black shape at 1×. Give each one a unique shape element: Rhys's long blade, Ilka's crooked staff, Amos's tower shield, Ys's angular maintenance frame, Grael's trailing chains.
- **No anti-aliasing to the background.** Sprites have hard alpha edges (no semi-transparent pixels) so they sit cleanly in 3D.

### Animation set

Frame rate is 12 fps for most actions, with held frames for weight. Counts are per direction.

| Animation | Frames | Notes |
| --- | --- | --- |
| Idle (field) | 4 | Breathing; cloak or hair moves on frames 2 to 3 |
| Idle (battle stance) | 4 | Weapon ready, lower center of gravity |
| Walk | 8 | Towns and dungeons |
| Run | 6 | Battle movement and dashing |
| Attack combo hits 1, 2, 3 | 5 to 7 each | One anticipation frame, one smear frame, held impact frame of about 3 ticks |
| Special art or gift cast | 8 to 12 | Gifts (prayer) are a kneel or raised hand with light from above; Concord tech arts are a weapon flare |
| Guard / counter | 3 |  |
| Hit react | 2 | Plus a 2-frame white flash done in the shader, not drawn |
| Knockdown and get up | 6 |  |
| Victory pose | 6 to 8 | Short and restrained; no fist-pumping, this is a grim game |
| Downed | 2 | Kneeling, not dead |
| Emotes (cutscenes) | 2 to 4 each | Nod, shake head, kneel, pray, weep, recoil, point. Shared rig of poses across the cast |

With 5 drawn directions, one party member needs roughly 350 to 450 frames. Battles only use 2 drawn directions (facing toward or away from the camera, mirrored), which cuts the combat set by more than half.

### Portraits

- Dialogue uses painted half-body portraits, not pixel art, as SO2 R does. Size 768×1024, shown at about 40 percent of screen height.
- Style: painterly, dark background, strong single warm key light from one side and a cool rim from the other, visible brushwork, muted Ash and Bone skin tones. Faces are realistic and weathered, not anime-smooth.
- Each main character gets 6 expressions: neutral, angry, sorrowful, afraid, resolved, and one personal one (Ilka laughing, Amos ashamed, Rhys forcing a smile).
- The ten kings get two portraits each: seraph disguise (cold, luminous, too symmetrical) and true human face (tired, greedy, ordinary).

## Environments, props and enemies

Environments are modular 3D kits, one per realm, built on a 2-meter grid so pieces snap together and AI-generated textures can be swapped without remodeling. A sprite character is about 1.7 meters tall in world units.

- **Kit size per realm:** about 25 to 40 pieces: floor tiles (3 variants), walls (straight, corner, broken, doorway), pillars, stairs, a ledge or cliff edge, 8 to 12 dressing props, and 2 or 3 hero set pieces (the Gates, the bridge-engine, the furnace stacks).
- **Textures:** hand-painted look with visible grime and edge wear, 512 px for props and 1024 px for floors and walls, point-filtered at a texel density that roughly matches sprite pixels (about 64 texels per meter). This is what makes sprites and 3D look like one world.
- **Decals over unique textures:** blood, soot, scorch, scripture carved in stone, Concord warning stencils. Decals give variety cheaply.
- **Gothic vocabulary:** pointed arches, ribbed vaults, buttresses, iron grilles, reliquaries, candles in niches, chained lecterns. Concord additions are smooth white panels, cyan strip lights, cables and scaffolds, always damaged.
- **Scripture, not occult.** Carvings and props draw on the Way and on ancient Near East forms (bronze, cuneiform-like tablets, olive wood, clay lamps). No pentagrams, inverted crosses or goat heads, per the bible's "what the game does not borrow" list.

### Enemy design principles

- **Fallen spirits** are never horned devils. They are smoke, wrongness and borrowed shapes: a figure whose shadow moves first, a hollow robe, a face that is too smooth. Ash and Blood ramps, soft edges, glowing eyes in Ember 5.
- **Concord soldiers and machines** are clean silhouettes in Concord cyan and white, made grimy by the descent. Their visors and lights are the brightest thing on them.
- **The Marked** are ordinary townspeople and citizens. The horror is that they look normal; only the glowing glyph and empty expression set them apart.
- **Locusts** follow Revelation 9:7-10 literally: horse-shaped bodies in iron breastplates, gold crowns, human faces, long hair, lion's teeth, wings, scorpion tails. Bronze and Sulfur ramps.
- **Readability in combat:** every enemy has a telegraph color. Attacks that must be dodged flash Ember 5 on the attacker one beat before they land.

## UI style

The UI is an illuminated manuscript on dark iron: parchment panels with hand-inked borders, set in black wrought-iron frames, with gold leaf only on what is selected. It must be fully usable with a controller and readable on a Steam Deck screen without squinting.

### Look

- **Panels:** dark Ash 1 fill at 90 percent opacity with a thin Bronze 3 border and small corner ornaments (thorns, olive branches, lamp motifs). Parchment (Bone 4 and 5) is used for reading surfaces only: scripture quotes, journal, campfire scenes.
- **Selection:** the selected item gets a Holy 4 gold-leaf highlight and a small flame cursor. No bright blue selection boxes.
- **Health and resources:** horizontal bars, not orbs. HP is a Blood ramp bar, MP (Gifts) is a Holy ramp bar, and Resolve is a Bronze bar with notches. Each party member has a compact card in the lower left.
- **Icons:** 32×32 pixel art on the master palette, 1 px outline, readable as a silhouette. Items, gifts and status effects share one consistent lighting angle (top left).
- **Damage numbers:** chunky pixel font, Bone 5 for normal hits, Ember 5 for criticals, Holy 5 for healing, Ash 4 for misses. They rise and fade in 0.6 seconds.

### Typography

- **Display (titles, realm names):** a blackletter or Uncial-style face with a free commercial license. Candidates: UnifrakturMaguntia or Uncial Antiqua, both on Google Fonts under the SIL Open Font License, which allows commercial games.
- **Body (dialogue, menus):** a readable serif such as Cormorant Garamond or EB Garamond (both OFL), at 22 px minimum at 800p. Blackletter is never used for body text.
- **Numbers and HUD:** a pixel font with clear digits, minimum 16 px tall on the Deck.

### Controller and Steam Deck

- Every screen is navigable with a D-pad or stick plus face buttons. No mouse-only actions and no tiny hit targets.
- Button prompts switch automatically between Xbox, PlayStation and Steam Deck glyphs based on the last device used. Glyphs are drawn in the game's style (iron-framed), not stock.
- Design at 1280×800 first (16:10), then check 1920×1080 and ultrawide. Keep critical HUD inside a 5 percent safe margin.
- Minimum sizes at 800p: body text 22 px, HUD numbers 16 px, icons 32 px, focusable buttons 48 px tall.
- The battle quick menu is a radial or shoulder-button list, so the player never digs through nested menus mid-fight.
- Provide a text size setting (100, 125, 150 percent) and a high-contrast HUD option.

## VFX

Effects are pixel art too: sprite-sheet flipbooks on billboarded quads, at the same 3× pixel scale as characters, with additive blending and a real light attached for fire and holy effects. Particles are used for dust, embers and smoke only. This keeps effects in style and makes them cheap on the Deck.

| Effect family | Palette | Shape language | Light? |
| --- | --- | --- | --- |
| Gifts: healing, protection, prayer | Holy 3 to 5, touch of white at the core | Soft rising motes, vertical shafts of light from above, slow (0.8 to 1.2 s) | Yes, warm gold |
| Prophecy (Ilka's warnings) | Holy 4 with Bone | A brief golden outline on the incoming attack, eyes-closed vignette | No |
| Concord tech arts (Rhys early, Juno, Ys) | Concord 3 to 5 | Hard lines, hex grids, scanlines, fast (0.2 to 0.4 s) | Yes, cold cyan |
| Physical hits | Bone 5 slash smears, Blood sparks | 2 to 4 frame smears, hit-sparks, screen shake 2 to 4 px | No |
| Enemy sorcery | Blood and Ash, Sulfur for poison | Smoke that moves wrong, inverted shapes, dark cores with red edges | Faint red |
| Fire (Gehenna, foundries) | Ember full ramp | Tongues and embers, 8-frame loops | Yes, flicker |
| Seraph disguise glitches | Concord bleeding into Holy | Hologram tear, chromatic split, scanline flicker | Yes, cold |
| True angel presence | Holy and pure white | Eyes, wheels within wheels, wings; the screen briefly overexposes | Yes, strongest in game |

Rules: the attack telegraph (Ember 5 flash) always wins over other effects, so effects never hide a dodge cue. Screen shake and flashes have a reduce-effects setting. Hit-stop of 3 to 5 frames on heavy hits gives D2-style weight.

## Music

The score is mostly quiet: ambient, acoustic and sparse in exploration, then loud and percussive in battle. That contrast is what made D2's music work. For "Tristram" its composer recorded guitar, flute and ocarina bar by bar into a sampler and stitched the phrases together, with finger-picked guitar inspired by Peruvian waltzes ([liner notes](https://classic.battle.net/diablo2exp/mp3/000719.shtml)). We borrow that approach (real or realistic solo instruments, sampled textures, long reverb), not its melodies.

### Musical identity

- **Main theme, "Requiem."** One short melody (6 to 8 notes) in D minor or D Dorian, heard first on solo voice or cello. It returns in every realm, re-orchestrated, and finally in full choir at the ending.
- **Motif of the Way.** A simple hymn-like phrase in a major mode on lyre, harp or plucked strings. It is first heard in full in the Prelude, sung by the whole village of Harrowmere. Afterward it plays at campfires and when the party prays, on fewer instruments each act, until it is one voice in Tartarus. In the Epilogue the whole village sings it again. It is the sound of hope.
- **Motif of the Kings.** A cold, too-perfect choir chord on a synth pad with a glassy shimmer. It plays when a seraph appears, then later returns distorted when the disguise breaks.
- **Optional public-domain quote.** The medieval chant *Dies irae* is centuries old and in the public domain, so a phrase of it can be quoted safely in the final act. Use our own recording or arrangement.

The score follows the same arc as the picture. The Prelude has the fullest, warmest orchestration in the game: strings, woodwinds, harp, choir, bright major keys. Each act removes instruments and warmth, until the deep realms are drones, single instruments and silence. The full ensemble returns only when the heavens open and in the Epilogue.

### Score by area

| Area | Tempo | Mode | Instruments | Mood words |
| --- | --- | --- | --- | --- |
| Prelude: Aurelion on Concord Day | 110 to 120 BPM | Major (Lydian touches) | Full orchestra, bright brass fanfare, festival percussion, crowd choir | Proud, dazzling, celebratory |
| Prelude: Harrowmere and the river road | 80 to 90 BPM | G major, D Mixolydian | Strings, flute, harp, fiddle, village choir singing the Way motif | Pastoral, sunny, alive, safe |
| Prelude: the dig and the seal | No pulse | None | The pastoral theme thinning to one held note, then a low hum and whispered names | The first cold in the game |
| Harrowmere and Cradle towns (Opening, Act I) | 70 to 80 BPM | D Dorian, G major | Finger-picked nylon guitar, wooden flute, harp, soft hand drum | Worn, warm, fragile |
| Dry River and Ash Wastes | Free time, pulse at 60 | D Phrygian | Low drone, ocarina, wind, distant bells, oud | Empty, dry, watched |
| The Daystar and Concord areas | 100 to 110 BPM | Lydian (false brightness) | Analog synth pads, glassy bells, cold choir, pulsing arpeggios | Clean, impressive, uneasy |
| Aurelion burning | 120 BPM | Minor | The Concord theme collapsing into distorted brass, war drums, sirens | Panic, judgment |
| 1. Gates of Hades | 60 BPM | Minor | Huge low brass, metallic industrial hits, anvil, a single cello | Weight, iron, threshold |
| 2. Sheol | No pulse | Ambiguous, no clear key | Reversed piano, sustained strings, whispers, almost silence | Forgetting; music that fails to finish its phrases |
| 3. The Great Chasm | 66 BPM | Minor to major across the gulf | Distant warm choir and harp (the far side, an echo of the Prelude) against close low drones | Longing, grief |
| 4. Gehenna | 90 to 100 BPM | Phrygian | Industrial percussion, furnace roar, metal scrape, low male chant | Heat, machinery, rage |
| 5. The Abyss | 80 BPM | Locrian or atonal | Swarm drones, buzzing strings, falling glissandi, low choir clusters | Vertigo, insects, dread |
| 6. Tartarus | No pulse | Atonal | Sub-bass, chains as percussion, breath, a lone lamp-like bell | Suffocation, patience |
| 7. Lake of Fire shore | Very slow | None | Near-silence, crackle, a high sustained tone, one choir chord that never resolves | Emptiness, finality |
| Valley of Dry Bones | 72 BPM rising | Major | The Way motif growing from solo flute to full orchestra and choir | Resurrection, hope |
| Campfire scenes | 60 to 70 BPM | Major or Dorian | Solo guitar, lyre or harp, crackling fire | Rest, friendship |
| Epilogue: rebuilt Harrowmere | 80 BPM | G major | The Prelude's pastoral theme and full village choir, with the Requiem theme woven in | Peace, renewal |

### Battle music

- **Normal battles:** 130 to 150 BPM, driving low strings, war drums, aggressive cello ostinato, distorted guitar layers in later acts. Each realm gets a variant with its own lead instrument, so battles don't feel copied. Prelude battles are the exception: bright and heroic (major key, horns, snare), because Ilsabet is still the Concord's hero.
- **King boss fights:** the Kings motif in full choir and brass, broken by the realm's signature sound (anvils at the Gates, insects in the Abyss).
- **Final battle against the Image:** the Requiem theme in full, choir and orchestra, then silence when the heavens open.
- **Victory:** a short (4 to 6 second) restrained sting on solo instrument. No triumphant fanfare.

### Technical specs

- Exploration loops 2 to 3 minutes, battle loops 1.5 to 2 minutes, with loop points set in Godot's Ogg import.
- Export Ogg Vorbis at 44.1 kHz, about 160 kbps. Master to about -16 LUFS integrated for music, leaving headroom for SFX.
- Use Godot 4's interactive music stream (AudioStreamInteractive) to crossfade exploration into battle in 1 to 2 bars instead of a hard cut.

## Sound effects

SFX are physical, heavy and dry: you should feel iron hit bone. Most sounds are short, low-mid focused and slightly distorted, with the realm's reverb added in the engine rather than baked in, so one sound works in every realm.

| Category | Direction | Examples |
| --- | --- | --- |
| Weapon hits | Layer three parts: a sharp transient (crack), a body (thud or clang), a tail (debris, cloth). Hit-stop frames line up with the transient. | Phase-blade: metallic hum plus crunch. Staff: wooden crack. Mace: deep thud with ringing. |
| Footsteps | Per surface: stone, dust, metal grate, bone, sulfur crust, tar. 4 to 6 variants each, randomized pitch ±3 percent. |  |
| Gifts (prayer, healing) | Soft and organic: breath, bowed glass, warm choir "ah" swells, small bells. Never synthetic zaps. | Heal, protect, cleanse, prophecy chime |
| Concord tech | Clean, synthetic, electrical: servo whine, capacitor charge, digital chirps, radio static. | Drones, railgun, scanners, door locks |
| Enemy sorcery and spirits | Reversed audio, whispers in no real language, low growl under a hiss, pitch-dropped breath. | Unclean spirit wander, possession, curse |
| Locusts | Wing buzz layered with horse hooves and chariot rumble (Rev 9:9), plus a scorpion-tail stab. |  |
| UI | Quiet and tactile: parchment slide, a quill tick for cursor moves, a small bell for confirm, a dull wood knock for cancel. Under 150 ms each. |  |
| Loot and items | Satisfying and distinct by rarity: common is a cloth thump, rare a bright metallic chime, relics a short choir shimmer. |  |
| Ambience beds | 1 to 2 minute loops per realm with random one-shots layered on top. | Sheol: wind and distant murmurs. Gehenna: furnace roar, hammering. Tartarus: chain creaks, deep breathing. |

### Voice

- Battle barks only at first ("Stand firm!", grunts, effort sounds); full voiced dialogue can be decided later. If AI voices are used, record and keep consent and licenses for any cloned voice.
- Fallen spirits speak through processing: two pitch-shifted layers a fifth apart, with a short delay.
- The seraph disguises use a choir-like harmonized voice that glitches; true angels speak plainly, in one clear human voice, and their first words are "Do not be afraid."

### Technical specs

- WAV 48 kHz 16-bit for sources; import to Godot as WAV for short one-shots, Ogg for ambience longer than 5 seconds.
- Buses: Master, Music, SFX, Ambience, Voice, UI, each with its own volume slider. Realm reverb lives on the SFX and Ambience buses.
- Peak one-shots at about -6 dBFS and check the mix on Steam Deck speakers and on headphones.

## AI prompt kit

Consistency comes from the workflow more than from the words: one shared style block, a small set of approved reference images, the master palette enforced after generation, and a log of every prompt and seed. Prompts below fill in the bracketed parts and keep the rest word for word.

### Workflow for consistent assets

1. **Make a style bible set first.** Generate about 20 images (concept art, 3 sprites, 2 portraits, 3 textures), pick the 8 best, and fix them by hand. These become the reference images for every later generation.
2. **Train a style model once there are 20 to 40 approved images.** Scenario custom models or a Flux LoRA both work; train separately for sprites, portraits and textures.
3. **Always pass references.** Attach the approved character sheet when generating that character's animations or portraits.
4. **Enforce the palette.** Upload the master palette image where the tool allows it (Retro Diffusion does), and in every case run the output through Aseprite's palette conversion (Sprite > Color Mode > Indexed with the Requiem palette) before import.
5. **Hand cleanup pass.** Fix outlines, stray pixels and hands in Aseprite. This also strengthens copyright, since human editing is what copyright protects.
6. **Log everything.** Keep a sheet with tool, model, prompt, seed, date and the file it became. Steam's AI disclosure and any later copyright question both get easier.

### Dark style block (Act I onward: paste into every image prompt)

```
dark gothic fantasy, grim and somber, torchlit, deep shadows, desaturated earth tones with warm firelight accents, weathered and grimy materials, wrought iron, carved stone, bronze, ancient Near East and medieval influences, no modern logos, no text
```

Negative prompt (where the tool supports it):

```
anime, chibi, cute, glossy, plastic, neon, oversaturated, cartoon, horns, pentagram, inverted cross, goat head, text, watermark, signature, logo, blurry, smooth gradient shading, anti-aliased edges
```

### Living-world style block (Prelude, Opening and Epilogue)

Use this instead of the dark block for the Prelude, Ilka's Opening and the Epilogue. Everywhere a template below says \[SHARED STYLE BLOCK\], paste the block for that chapter. In these chapters, remove "horns" from the negative prompt so the flocks can include rams; keep the rest.

```
warm pastoral fantasy, lush green meadows and olive groves, clear blue sky, bright warm sunlight, soft shadows, rich natural colors, handmade stone and timber, ancient Near East and medieval village influences, peaceful and alive, no modern logos, no text
```

For the chapters between, blend the two by naming the light and the green directly. Act I example: "green fields under a smoke-darkened sky, sun a dim red disc, dulled olive greens, amber haze" plus the dark block.

### Character sprite (PixelLab, Retro Diffusion)

```
pixel art game sprite, 64x64 canvas, character 48 pixels tall, [NAME: short description, e.g. 19-year-old naval ensign in a scorched white-and-cyan uniform with a long glowing blade], [ACTION: idle / walk / attack], facing [south / southeast / east / northeast / north], limited palette of 16 colors, 1 pixel dark outline, flat top-front lighting, hard pixel edges, transparent background, [SHARED STYLE BLOCK]
```

### Enemy sprite

```
pixel art game sprite, [64x64 / 128x128] canvas, [ENEMY: e.g. a fallen spirit as a hollow hooded robe trailing smoke, face hidden, two ember-orange eyes], menacing idle pose, limited palette, 1 pixel outline, transparent background, [SHARED STYLE BLOCK]
```

### Dialogue portrait (Midjourney, Flux, Leonardo)

```
painterly half-body character portrait for a dark fantasy RPG, [NAME and description, age, clothing, a distinguishing feature], [EXPRESSION: neutral / angry / sorrowful / afraid / resolved], warm single key light from the left, cool blue rim light from the right, dark plain background, visible brush strokes, muted skin tones, weathered realistic face, 3:4 portrait, [SHARED STYLE BLOCK]
```

### Realm concept art

```
wide environment concept painting, [REALM: e.g. colossal bronze-black gates set into a cliff of black rock deep underground, a damaged futuristic drilling rig welded across them, cyan floodlights], three-quarter high camera angle, tiny human figures for scale, [AMBIENT and FOG from the realm table], [SIGNATURE LIGHT from the realm table], [SHARED STYLE BLOCK]
```

### Tileable texture

```
seamless tileable texture, top-down flat view, [MATERIAL: e.g. cracked dark flagstone with soot and dried wax], hand-painted, low detail noise, no perspective, no lighting direction, [MAIN RAMPS from the realm table], [SHARED STYLE BLOCK]
```

### Item and skill icon

```
pixel art icon, 32x32, [ITEM: e.g. a clay oil lamp with a small flame], centered, 1 pixel dark outline, lit from top left, limited palette, dark transparent background, [SHARED STYLE BLOCK]
```

### VFX sprite sheet

```
pixel art visual effect animation, [8] frames, [EFFECT: e.g. soft golden light shaft descending with rising motes], [PALETTE: Holy gold and warm white], additive glow look, black background, game sprite sheet, hard pixel edges
```

### Music (Suno: put this in the style field, keep it instrumental)

Never name an artist, game or composer in a music prompt. Describe instruments, tempo and mood instead.

| Area | Style prompt |
| --- | --- |
| Prelude: Aurelion | `instrumental, bright cinematic orchestral, brass fanfare, festival percussion, crowd choir, 115 bpm, major, celebratory, proud, dazzling city festival` |
| Prelude: Harrowmere | `instrumental, pastoral folk orchestral, strings, wooden flute, harp, fiddle, warm village choir humming, 85 bpm, G major, sunny, peaceful, green countryside, seamless loop` |
| Harrowmere / towns (Act I) | `instrumental, dark folk, fingerpicked nylon guitar, wooden flute, harp, soft hand drum, 75 bpm, D dorian, melancholic, warm, intimate, medieval village, seamless loop` |
| Dry River | `instrumental, dark ambient, low drone, ocarina, oud, distant bells, desert wind, sparse, free tempo, ominous, seamless loop` |
| Concord | `instrumental, cold cinematic synth, analog pads, glass bells, ethereal choir, pulsing arpeggio, 105 bpm, lydian, beautiful but unsettling` |
| Gates of Hades | `instrumental, dark orchestral, massive low brass, industrial metal hits, anvil, solo cello, 60 bpm, minor, heavy, doom, threshold` |
| Sheol | `instrumental, dark ambient, reversed piano, sustained strings, faint whispers, no rhythm, unresolved phrases, forgetful, grey, empty` |
| Great Chasm | `instrumental, cinematic, distant warm choir and harp against close low drones, 66 bpm, minor turning major, longing, grief` |
| Gehenna | `instrumental, dark industrial orchestral, metal percussion, furnace roar, low male chant, 95 bpm, phrygian, hellish heat, relentless` |
| Abyss | `instrumental, horror ambient, insect swarm drones, buzzing strings, falling glissandi, low choir clusters, 80 bpm, atonal, vertigo` |
| Tartarus | `instrumental, dark ambient, sub bass, chains used as percussion, slow breathing, single bell, no melody, suffocating darkness` |
| Lake of Fire | `instrumental, minimal ambient, near silence, fire crackle, high sustained tone, one unresolved choir chord, vast, empty, final` |
| Battle | `instrumental, dark epic battle music, driving low strings ostinato, war drums, aggressive cello, choir stabs, distorted guitar layer, 140 bpm, D minor, intense, loopable` |
| Battle (Prelude) | `instrumental, heroic adventure battle music, bright strings ostinato, snare and timpani, horns, 140 bpm, D major, energetic, confident, loopable` |
| King boss | `instrumental, dark epic boss battle, full choir and brass, cold glassy synth choir, war drums, 150 bpm, minor, overwhelming, false holiness` |
| Campfire | `instrumental, solo fingerpicked acoustic guitar and lyre, crackling fire, 65 bpm, major, gentle, hopeful, rest` |
| Epilogue | `instrumental, pastoral orchestral, strings, flute, harp, full village choir, 80 bpm, G major, peaceful, renewal, spring morning, gentle swell` |

### Sound effects (ElevenLabs Sound Effects)

Describe the sound physically and give a length. Generate 4 to 6 variants and keep the best 2 or 3.

```
heavy iron mace hitting a bone shield, sharp crack then deep thud with metallic ring, dry, close, 0.6 seconds
footstep on dry grey dust, soft crunch, single step, dry, 0.3 seconds
soft holy healing chime, bowed glass and warm choir breath swelling, gentle, 1.5 seconds
swarm of giant locusts approaching, wing buzz mixed with galloping hooves and rumbling chariot wheels, 4 seconds
ghostly whisper in no language, reversed breath, low growl under a hiss, 2 seconds
parchment menu slide, short, quiet, dry, 0.15 seconds
```

## AI tools for a commercial Steam release

Steam allows games made with AI-generated content, as long as the developer discloses it. Since January 2026 the disclosure covers AI content that players see or hear (in the game or on the store page), not behind-the-scenes tools like coding assistants. Pre-generated content follows the same rules as hand-made content; only live in-game generation needs described guardrails ([PC Gamer](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/)). Everything in this guide is pre-generated.

Every recommended tool below needs a **paid plan** for commercial rights. Free-tier output from Suno and Midjourney cannot be used in a sold game, and upgrading later does not license what was made on the free tier. Terms change often, so save a PDF of each tool's terms on the day you subscribe.

| Use | Tool | Commercial terms (as checked Dec 2026) | Notes |
| --- | --- | --- | --- |
| Pixel sprites and animation | [PixelLab](https://www.pixellab.ai/) | Commercial use of outputs allowed ([Cinevva comparison, Nov 2026](https://app.cinevva.com/guides/ai-pixel-art-generators)) | 4 or 8 directions, skeleton animation, Aseprite export. Best first pick for character sheets. |
| Pixel sprites, tiles, palette-locked art | [Retro Diffusion](https://help.scenario.com/en/articles/retro-diffusion-models-the-essentials/) | Local outputs usable commercially per the developer; cloud terms are separate ([Cinevva](https://app.cinevva.com/guides/ai-pixel-art-generators)) | Accepts a palette image, 48×48 walk cycles, VFX sheets. |
| Style-consistent asset sets, custom models | [Scenario](https://help.scenario.com/en/articles/commercial-use-licenses-of-scenario-platform-models) | Commercial use allowed for Flux, SDXL and their LoRAs, among others | Train a Requiem style model once there are 20 to 40 approved images. |
| Portraits and concept art | [Midjourney](https://licenseorg.com/blog/midjourney-license-explained) | Paid plans only; Pro or Mega required once the company earns over $1M a year | Basic and Standard publish your images publicly; Stealth needs Pro. No indemnity. |
| Music | [Suno](https://about.suno.com/blog/suno-updates-tos) (Pro or Premier) | Paid-plan downloads may be used commercially; trial downloads may not | Pro allows 20 downloads a month, Premier 60 (since Sept 2026). |
| Music, alternative | ElevenLabs Music (Pro plan or higher) | Pro covers independent games ([LicenseOrg, Feb 2026](https://licenseorg.com/blog/ai-music-licensing-suno-elevenlabs)) | Check whether the project still counts as "indie" at release. |
| Sound effects | [ElevenLabs Sound Effects](https://elevenlabs.io/sound-effects-terms) | Allowed inside games on a plan that permits commercial use | Cannot be resold as a standalone sound library. |
| Cleanup and animation | Aseprite (paid, one-time) | Your own work | Palette enforcement, outlines, normal maps with Laigter (free). |

Avoid for this project: **Udio** (downloads were removed after its 2025 label settlements, so output can't be used in a game), **Meta MusicGen** (non-commercial license) and **Google Lyria 2 on Scenario** (restricted), per the sources above.

Two cautions. First, purely AI-generated images may not be protected by copyright in the US, so the hand cleanup pass matters. Second, never prompt with a living artist's name or another game's title; it is the main way AI art ends up looking copied.

## Story ideas from Diablo II

The story bible is already complete, so these are structural ideas drawn from how D2 tells its story, offered as options rather than changes. They come from general knowledge of D2's plot rather than a source opened for this guide.

- **The pursuit structure.** D2's heroes spend the whole game one step behind a wanderer, arriving at each act just after the damage is done. Requiem can use this in Act III: the party always reaches a realm just after the kings have herded the swallowed deeper, finding traces (dropped belongings, scratched names, a prayer written in dust) that pull the player down.
- **A narrator between acts.** D2 frames its acts with cutscenes told by a broken survivor recounting what he saw. Requiem could give this role to one of the Harrowmere swallowed, recounting the descent from below while the party fights toward them. It gives the player a face for the 412 people.
- **The fallen hero.** D2's antagonist is a former hero corrupted by what he carried. Requiem already has the stronger version in Ilsabet Kade; the art can echo it by giving her the same heroic silhouette as her old propaganda posters, slightly bent.
- **An act hub with a caravan.** Each D2 act has a small safe camp with a few merchants and a healer. Requiem can do the same with a campfire camp in each realm (the Fellowship system), always lit by the party's own light, as the one warm place in the dark.
- **Ambient lore objects.** D2 used books and tomes found in dungeons to tell history. Requiem can place carved scripture verses and Concord survey logs in each realm, read on parchment UI panels.

## Sources

- [Inverse: SO2 R developer interview](https://www.inverse.com/gaming/star-ocean-second-story-r-interview-developers-square-enix)
- [GDC Vault: Diablo 2 Resurrected art talk overview](https://gdcvault.com/play/1027883/-Diablo-2-Resurrected-The)
- [Battle.net: "Tristram" liner notes](https://classic.battle.net/diablo2exp/mp3/000719.shtml)
- [PC Gamer: Steam AI disclosure update, Jan 2026](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/)
- [Suno: terms of service update, Aug 2026](https://about.suno.com/blog/suno-updates-tos)
- [LicenseOrg: AI music licensing in 2026](https://licenseorg.com/blog/ai-music-licensing-suno-elevenlabs)
- [LicenseOrg: Midjourney license explained](https://licenseorg.com/blog/midjourney-license-explained)
- [Cinevva: AI pixel art generators compared, Nov 2026](https://app.cinevva.com/guides/ai-pixel-art-generators)
- [Scenario: commercial use of platform models](https://help.scenario.com/en/articles/commercial-use-licenses-of-scenario-platform-models)
- [Scenario: Retro Diffusion essentials](https://help.scenario.com/en/articles/retro-diffusion-models-the-essentials/)
- [ElevenLabs: sound effects terms](https://elevenlabs.io/sound-effects-terms)
- [PixelLab](https://www.pixellab.ai/)
- [Requiem: The Ten Kings, Story Bible](https://claude.ai/artifact/DvBSKADvhJfaj3EY1nUtAS)
