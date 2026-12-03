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
  pixel font in pale blue-white.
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
| 1. Sunny Meadow (`meadow`) | Green, welcoming, bright | Grass `#6bad4a` with lighter patches `#78ba52` and dark tufts `#4c8533` | First world. Warm sun haze at the top. Monsters: meadow pests (bats, beetles, moles) in muted purples and browns. |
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
- **Still open:** the theme that sets the game apart from Clash of Critters / Ball x Pit.
