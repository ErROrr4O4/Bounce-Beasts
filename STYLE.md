# Bounce Beasts art style

> **Status: LOCKED 2026-12-03.** Hero: `assets/sprites/creatures/ember_fox.png` (owner picked
> candidate #4 of 25). Every new creature must sit next to it without looking out of place.
> Direction reference: `docs/concept/concept_01_gameplay.jpg`. Read this file before every
> PixelLab call.

## What to take from the concept art
- **Camera:** high top-down (3/4) view of a flat arena floor. Creatures and monsters stand on
  the floor with a soft oval shadow under them.
- **Layout:** creatures launch from the bottom; monsters enter from the top through a light
  haze; "WAVE n" banner top centre; squad slots in a slim panel on the left; HP and a
  "WAVE PROGRESS" bar at the bottom.
- **Characters:** chunky, cute pixel creatures with big heads, a dark 1 px outline and 2-3
  tone shading lit from the top-left. Creatures are warm and saturated (orange fox, cyan
  crystal turtle). Monsters are cooler and duller (purples, slate blues) so creatures always
  read against them.
- **UI frames:** dark navy fill with a lighter blue-grey 2 px border, square corners, chunky
  pixel font in pale blue-white. Built: `assets/ui/theme.tres` (project theme: navy `#1b2236`,
  border `#4a5f8a`, text `#dfe8f2`, gold focus `#c9a04a`) and **Lilita One** (OFL, owner's pick
  2026-12-03 over the earlier pixel font): thick rounded white text with a dark navy outline
  (labels 3 px, buttons 6 px), titles gold `#ffd84a` with a 10 px outline and drop shadow.
  Sizes 11, 16, 22, 33, 44. Upgrade cards take the colour of the creature they boost.
- **Effects:** warm sparks and glows on hits. These are made in-engine (particles, pixelfx),
  not baked into sprites.

## What NOT to copy from the concept
- **Its colours are not the game's colours.** Each world has its own palette (see Worlds).
  The concept's dark teal stone is a candidate for a later dungeon world.
- **Mixed pixel sizes.** The concept scales the same bat to different sizes. In the game every
  sprite uses the same pixel scale; depth comes from position and shadow, never from scaling
  a sprite.
- **Painted fog and soft gradients inside sprites.** Sprites stay crisp; haze is an in-engine
  overlay.

## Fixed technical rules
- Game resolution 360×640 portrait, integer-scaled, nearest-neighbour filtering, pixel snap on.
- Creatures: 48×48 px canvas, about 32 px tall in practice. Monsters: 32-48 px; bosses up to 96 px.
- Animations per creature: idle, launch (curl/spin), hit, special.
- One shared outline colour per world, max ~16 colours per sprite.

## Worlds (one `data/biomes/*.tres` each)
| World | Mood | Floor | Notes |
|---|---|---|---|
| 1. Sunny Meadow (`meadow`) | Green, welcoming, bright | Grass `#6bad4a` with lighter patches `#78ba52` and dark tufts `#4c8533` | First world. Warm sun haze at the top. Monsters: meadow pests (bats, beetles, moles) in muted purples and browns. Floor art `assets/backgrounds/meadow.png` (344×526, the arena at 1:1, bushes along the top where monsters enter, flowers and pebbles at the walls, calm centre). |
| Later: Misty Dungeon (`dungeon`) | Dark, mysterious | Stone tiles `#1c272f` / `#212d35`, grid `#141d25` | Palette from the concept art. |

## Locked from the hero (Ember Fox)
- **Look:** chibi, big head (about 40 % of the height), sitting front-facing 3/4 pose for idle,
  dark warm outline, 2-3 tone shading lit from the top left, small bright highlight on cheeks
  and chest. About 30×32 px of drawn pixels inside the 48×48 canvas, feet at the bottom.
- **Outline colour:** `#251417` (near-black warm brown) for all creatures; monsters may use a
  cool near-black.
- **Fox palette (main ramps):** fur `#773121 #9e4217 #c1501b #cb5319 #d95c1a`, cream
  `#e6b769 #ecb759`, outline/dark `#251417 #1b0e11`. The PixelLab output has ~60 colours;
  run `reduce_colors` (≤16) on new creatures if the set starts to look noisy.
- **Element accents** are hand-painted, saturated and small (the fox's tail flame: `#cd3e1c
  #f78c24 #ffd65c #fff6be`). Each creature gets one readable accent like this.
- **PixelLab settings that produced it:** `create_image_pro`, 48×48, 25 candidates, references
  = concept-art fox crop + concept slot crop, prompt "cute chibi fire fox ... high top-down 3/4
  view facing the viewer, dark 1px outline, 2-3 tone shading lit from the top-left". The hero
  itself is a good reference image for the next creatures (`create_image_pro_from_style`).
- **Poses per creature:** `sprite` = sitting idle, front 3/4 (squad slot, collection);
  `ready_sprite` = crouched ready-to-pounce, front-facing, compact and roughly symmetric
  (shown at the launcher, then spun clockwise in flight, so it must read at any angle). Make it
  with `edit_image_pro_flash` on the idle sprite (5 generations).
- **Animated poses (every creature):** 48×48 frame strips made with PixelLab `animate_image`
  from the stills (≈1 generation each), saved as `<id>_anim_<pose>.png` and listed in the
  creature's `anims` (`PoseAnim`: frames, fps, loop). Loops pin the last frame to the first
  and drop that duplicate frame.

  | Pose | From | Frames / fps | Loop | Motion prompt (keep it to motion) |
  |---|---|---|---|---|
  | idle | idle still | 8 / 6 | yes | breathing, tail sway, element accent flickers, one blink |
  | ready | ready still | 8 / 10 | yes | eager wiggle, tail swish, accent flickers, stays crouched |
  | hit | ready still | 4+1 / 16 | no | quick flinch, squash, recover to the crouch |
  | cheer | idle still | 8 / 8 | yes | happy hop or paw wave, accent flares |
  | ability | ready still | 8+1 / 12 | no | the creature's ability in miniature (reserved for later) |

  Tools: `python3 tools/pack_poses.py <assets/.../base> pose:<job>:loop|once ...` packs the
  jobs into strips; `python3 tools/wire_art.py <creature_id> <form>` adds the stills and strips
  to the creature's `.tres`. New creatures: `create_image_pro_from_style` with the hero's idle
  and ready stills as style (10 generations, 25 candidates; owner picks).

  The game plays idle in the squad slot, ready at the launcher and (spinning) in flight, hit
  when it strikes a monster, cheer in the slots between waves and after a win.
- **Theme (decided 2026-12-03):** meadow guardians vs. the Gloom; see
  `docs/design/theme_and_evolution.md`. Guardians warm, Gloom monsters cool purple/navy with
  glowing eyes, silly not scary.
- **Evolution forms:** every creature has 3 forms with their own names. Make forms 2 and 3 with
  `edit_image_pro_flash` on form 1 (5 generations each), keeping the outline, palette ramp and
  the line's landmark (fox: flaming tail). Size grows: form 1 about 30×32 px of drawn pixels,
  form 2 about 36×44, form 3 fills the 48×48 canvas. The element accent grows with each form
  (fox: tip flame → whole tail on fire → three flaming tails and a sun crest). Each form gets
  its own pose set.
- **Gloom monsters (World 1, 2026-12-03):** Gloomlet (goo blob), Murkbat, Shadebeetle and the
  Gloom King boss in `assets/sprites/monsters/`, data in `data/monsters/*.tres` (`MonsterData`),
  picked per wave in `data/waves/` (`monster`, `boss_monster`). Made with
  `create_image_pro_from_style` with the fox and Dewdrop stills as style (48 px, 25 candidates);
  the boss used the fox padded onto a 96 px canvas so the pixel scale matches (4 candidates).
  Poses: idle (8 frames, 8 fps, loop, **made with the last frame pinned to the first**, or
  the loop drifts and snaps) and hit (4+1 frames, 16 fps). Monsters draw at 1:1 with their feet
  on a flat shadow; the body is about as wide as the collision circle (wings may stick out).
- **Effects (pixelfx):** baked sprite sheets in `assets/fx/`, data in `data/fx/*.tres` (`FxData`),
  played by `FxSprite` at their pivot. Sources and steps in `tools/fx/README.md`. Effects use the
  same pixel scale as sprites: make a bigger effect with a `scale` option on a bigger canvas,
  never by scaling the sheet. Gloom colours: `#1e1430 #3b2a5c #5e4590 #8f73c0 #d6c8f4`, light
  is gold `#ffd84a #fff3a6`. Top-down: avoid effects whose particles fall to a side-view floor.

