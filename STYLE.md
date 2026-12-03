# Bounce Beasts art style

> **Status: DIRECTION SET, not yet locked.** Reference: `docs/concept/concept_01_gameplay.jpg`
> (owner's concept, Dec 2026). Lock happens when the owner approves the first PixelLab hero
> creature (Ember Fox) made with these rules. Read this file before every PixelLab call.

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

## To fill when the hero creature is approved
- Exact palette hex list per world:
- Outline colour:
- PixelLab settings that produced the approved hero (tool, view, outline, shading, detail):
- What sets the world apart from Clash of Critters / Ball x Pit:
