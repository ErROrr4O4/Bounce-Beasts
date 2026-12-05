# Bounce Beasts art style

> **Status: LOCKED 2026-12-04 (restyle).** The owner's six concept images
> (`docs/concept/concept_02_hub.jpg` to `concept_07_ui.jpg`) are the look of the whole game from
> now on; `concept_01_gameplay.jpg` still sets the run layout. Hero:
> `assets/sprites/creatures/ember_fox.png` (owner picked candidate #9 of 25, job ba9be208).
> Every creature and monster was redrawn from it the same day. Read this file before every
> PixelLab call.

## The look in one line
Cosy storybook pixel art: chunky chibi creatures with a thick dark-brown outline and soft
2-tone shading, warm wood-and-cream UI, a peach sunset sky over green meadows and pines. Never
copy the concept's placeholder name ("Forest Clash"); the game is Bounce Beasts.

## UI (built: `scenes/ui/ui_kit.gd`, `assets/ui/theme.tres`)
| Piece | Look | Colours |
|---|---|---|
| Buttons | Painted plates (`assets/ui/buttons/`: wood, light wood for the selected tab, gold, green, red; PixelLab) drawn as 9-slices by `UiKit.plate()`, so every size keeps its rim, corners and bottom bevel; pressed = darker and the text drops 3 px, disabled = greyed. Gold is the one main action. Custom-coloured buttons (upgrade cards) stay flat boxes in their creature's colour | |
| Panels | Painted 9-slices (`assets/ui/panels/`, PixelLab) via `UiKit.panel()`: wood board (popups, pause menu, headers, tab bar, summon frame; planks tile), cream parchment (`UiKit.card()`: cards, results stats, tips), red ribbon (`UiKit.ribbon_box()`: wave banner, page titles; an event skin with its own ribbon colour keeps a flat box), dark well (currency chips, toasts, battle squad row). Thin bars (meters, HP) stay flat. The battle screen's top and bottom HUD strips, the stage map's world strip and screen headers are the same wood board. **Event skins:** `UiSkin.panel_dir` points at a folder with the event's own `wood/cream/ribbon/well.png`; every panel, header, tab bar and the battle HUD boards switch to it while the event runs (missing files fall back to the base art) | |
| Summon banners | The Summon tab scrolls: the running event's banner on top, the Standard Den under it, each with its pity and odds card. A banner is a painted scene (`BannerData.art`, 316x186, left third calm) inside the carved-wood-and-gold frame (`ui/summon/frame.png`, 9-slice, 14 px margins), its name as a painted wooden sign (`BannerData.name_art`, like the title logo; none: the name typed in gold), and its two summon buttons on their own plates (`BannerData.button_art`: 1x crimson gem, 10x gold with a purple inlay) with the ticket icon of the kind it takes (`ui/icons/ticket.png` Pull Tickets, `ui/icons/ticket_limited.png` Limited Tickets: purple with a gold star and ribbon tail). Above the banners, one dark well chip per ticket kind (icon and count). The Standard Den's INFO opens its pool: every beast by rarity on cream cards with the roll's rates. A new banner gets all three from PixelLab. **Limited banners** play a showcase inside a taller frame (320x244 stage, `BannerData.showcase` → `data/showcase/`, `scenes/meta/banner_showcase.gd`, `docs/design/banner_showcase.md`): the beast hops in, its ability on 3 Gloom monsters, a glow-flash-sparks evolution into each form that has art (caption = the new form's name), then a hero pose (abilities are shown in the practice battle, TRY IN BATTLE on the beast's info screen; no camera zooms), then a dark fade and loop. Top-right a dark well chip with the real timer ("Ends in 11d 04h", red under a day; "PREVIEW" with the dates when shown outside them), a purple LIMITED LEGENDARY badge under the name sign, form pips 1-2-3 bottom-right. The caption is a slim red tag (11 px text) in the bottom-left corner and the beast stands right of it, so the tag never covers it. Top right: the timer, then FEATURED (gold: the featured beast's info screen) and INFO (wood: everything the banner can give, the featured beast marked in gold). Its stage art: the event's place, the left third and top-left calm under the sign | |
| Danger zone (battle) | The world's barricade on the defence line (`BiomeData.danger_art`, default `ui/danger_fence.png`: slanted stakes, rails, red-and-white ribbons, tiled across the arena) with a red glow above it that rises and pulses as the lowest monster closes in, and a red flash when one breaks through (`feel.tres` "Danger zone") | |
| Flight look | Beasts are drawn 1.1x in flight and 0.9x at the launcher (`FeelConfig.flight_art_scale`, `ready_art_scale`; owner 2026-12-05: smaller, so the field and the sleigh read), and a little bigger each form (x `CreatureForm.radius_scale`: Form 2 1.1, Form 3 1.2, the same as its hit circle). The Sleigh Ride sleigh is drawn 2x, above the trails. **Each beast's trail matches its ability** (`CreatureData.trail` → `data/fx/trails/`; every new creature gets one, plus a `_2` and `_3` file for its forms on `CreatureForm.trail`). **Trails grow with the forms** (owner 2026-12-05): Form 1 the plain trail; Form 2 braids it into 2 strands, adds 3 orbiting sparks and a burst of particles on every bounce, about 1.4x the particles; Form 3 is the complete trail: 3 strands, 4 orbiting sparks, bigger bursts, 3 fading afterimages of the beast along its path, and a pulsing aura with a crown of turning rays, all in the element's colours. Trails without a ribbon (dust, shadow) gain one at Form 2. Same element in every form; `test_form_trails` checks the steps: Emberkit fire (flame tongues, rising embers), Sparkbug lightning (jagged bolts re-struck 20x/s, sparks), Dewdrop water (wavy ribbon, droplets), Budhop bubbles, Cometail stardust, Glimbun golden glints, Hootlet light, Pebblepup dust puffs, Thornhog leaves on a breeze, Shadepip shadow smoke, Zipwing curling wind, Twinkledeer fairy lights. Ribbons: air, flame, lightning, water, wind or none; particles: dot, square, spark, star, leaf, bubble, smoke, bulb, shed by distance flown. On top of any style the rarity layer stays in the rarity colour (Common cream, Rare blue, Epic purple, Legendary gold): a bright bow wave on the front of the body, a soft glow for Rare and better, twinkles for Legendary. A beast without a trail falls back to rarity-coloured airflow (streaks wrapping the body into a wake 1.6x its width). Combo milestones (x14, x20) shout "xN COMBO!" mid-arena; a boss KO flashes white, slows time and shouts "K.O.!". Tuning: `data/run/feel.tres` "Flight look" and "Big moments" | |
| Panels, tab bar | Brown wood, light wood rim, thicker bottom edge (bevel), rounded 6 px corners, dark outer edge | wood `#7a4128`, dark wood `#4e2418`, rim `#b07444`, outline `#2a0e06` |
| Cards, lists, odds, quests | Cream parchment inside the wood, tan rim, dark-brown text | cream `#f3dfb5`, rim `#d9a877`, ink `#5a2c1c` |
| Text | Lilita One, cream-white with a dark-brown outline (labels 3 px, buttons 6 px); titles gold `#ffd84a`. Lilita One has letters, digits and basic punctuation only (· ~ … are fine): symbols such as ★ ✔ ♥ → are drawn as icons (`assets/ui/icons/`), never typed into text; `test_text_fits_font` fails the build otherwise | text `#fff4e0` |
| Action colours | Green = confirm / level up `#4f8a3c`; red = summon / danger and ribbons `#b03a2e`; gold = the one main action (PLAY) | |
| Selected tab | The light wood plate (`buttons/wood_light.png`, the wood plate recoloured), raised 8 px, bigger label; other tabs and the home side buttons use the wood plate | `#c99a62` |
| Currency bar | Dark wood chips: icon left, number right (Coins, Gems, Energy) | |
| Icons | PixelLab 32 px objects shown at 1x (`assets/ui/icons/`): thick dark-brown outline, soft 2-tone shading, warm colours, front view. Batch them in one `create_1_direction_object` (64 candidates for 10 generations) with concept crops as style images; only the back arrow and small star are still 16 px code-drawn | |
| Hub backdrop | The world's painted clearing (`WorldData.hub_art`, W1 `backgrounds/w1_hub.png`) over peach-to-gold sky bands for tall phones | `#f5c08a` to `#fde4b6` |
| Home beast | The favourite beast (or the squad leader) big in the home clearing at 4x, idling and hopping; a head pat floats 2 heart icons up, plays its cheer pose and a rising chime, with a cream speech bubble ("Hehe!") after 3 pats; over-patting shows its hit pose, a red pixel anger mark, "Hmph!" and a shake | |
| Title screen | `concept_13`: ONE painted illustration per title (`backgrounds/title.png`, 360×632), never game sprites: the starters launched through the air as if slingshotted (speed lines and trails, no sling drawn) with their effects (Emberkit flame trail, Dewdrop splash, Sparkbug lightning), a Gloomlet smacked with an impact burst, other Gloom monsters recoiling; sky left clear in the top third for the drawn logo (`ui/title_logo.png` at 2x: BOUNCE gold, BEASTS red, a paw print in the O, wooden sign with leafy vines and red berries), never typed in the UI font; gold pixel twinkles; a cream TAP TO START plate that breathes. No button: a tap anywhere starts. Limited events bring their own (`EventData.title`): Christmas = snowy dusk, falling code-drawn snow, Twinkledeer's final form tying Gloom monsters with its light string. The limited beast never appears on the normal title | |
| Stage map | A tall painted map of the world (`WorldData.map_art`, 384×688, colourful terrain with the road painted in, the world boss's lair at the top) that scrolls up and down under the wood header; 10 wood discs with cream numbers sit on the road at `map_stops`, names on cream tags beside them; current stage green with the favourite beast beside it, cleared ones gold-rimmed with a star, boss stages show their boss beside the disc (opposite the tag, never above it: the next stage would cover it) with a red MINI BOSS (stage 5) or WORLD BOSS (stage 10, red disc) plate under the tag; nothing on the map may overlap (`test_map_nothing_overlaps`); world tabs along the bottom | |

**Event skins (owner decision 2026-12-04):** the wood look is the base all year. A limited event
brings a `UiSkin` (`data/skins/*.tres`, set on its `EventData`) that adds trim while the event
runs: Christmas = holly sprigs with berries on panel corners, snow caps on frames, red ribbons.
`GameData.ui_skin()` picks it from today's date (`-- event` / `?event` previews it).

## Rarity look (owner decision 2026-12-04; cards and badge built, battle effects later)
Rarity must read at a glance everywhere a beast appears: its card (Beasts tab, team pick,
summon reveal, 10-pull grid) and the beast itself in battle. Card colours come from
`UiKit.RARITY_COLORS`; tiers only add effects, never stats.

| Tier | Card background | In battle |
|---|---|---|
| Common | Grey frame, plain cream | Nothing extra |
| Rare | Blue frame and tint | Faint blue outline glow |
| Epic | Purple frame and tint, soft sheen | Purple glow, a few sparkles while flying |
| Legendary | Bright gold card that glows, slow shine sweep, sparkles | Golden aura, sparkle trail in flight, stronger hit flash |
| Limited (event beasts, `event_id` set) | Its own card made for the event (Christmas: red-and-green holly frame, snow, lights), on top of its rarity | Its own glow and effects in the event's colours (Twinkledeer: twinkling fairy-light trail) |

**Built:** no stars anywhere: the rarity NAME on a `RarityBadge` (`scenes/ui/rarity_badge.gd`): Common plain grey, Rare blue with a pulsing glow, Epic purple with a glow and a light sheen sweeping across, Legendary gold with a stronger glow, a faster sheen and twinkles. Beast cards are framed and tinted in the rarity colour, the badge sits in its own strip above the beast and nothing on a card covers the beast (tested). **Summon reveal built (2026-12-04, `scenes/meta/summon_reveal.gd`, timings in `data/economy/summon_look.tres`)**: a glowing orb builds, turns the colour of the best rarity in the pull (holds longer for a Legendary), bursts in a white flash, then the cards pop in one by one in their rarity look with NEW! or +N shards; Rare and better glow behind their card, Legendary also twinkles. A tap skips to every card, never cancels. Still to build: the in-battle glows and limited beasts' own card.

Effects must stay readable and calm: glows under the outline, never hiding the sprite, and
off in the reduce-flashing setting. Build with shaders or pixelfx, not baked into sprites.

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
- **UI frames:** superseded by the wood-and-cream UI above (2026-12-04). Lilita One sizes
  11, 16, 22, 33, 44. Upgrade cards take the colour of the creature they boost.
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
| 1. Sunny Meadow (`meadow`) | Green, welcoming, bright | Grass `#6bad4a` with lighter patches `#78ba52` and dark tufts `#4c8533` | First world. Warm sun haze at the top. Monsters: meadow pests (bats, beetles, moles) in muted purples and browns. Floor art `assets/backgrounds/meadow.png` (344×526, the arena at 1:1; redrawn 2026-12-04 from concept_11: pines with red berries and round autumn trees along the top where monsters enter, berry bushes and dirt patches at the walls, calm olive-green centre `#919245`). Bosses: Broodmother (mini boss, stage 5, a huge purple shell beetle carrying its brood) and the Gloom King (stage 10). Map `w1_map.png` (tall, scrolling), home `w1_hub.png`. |
| 2. Mushroom Forest (`mushroom`) | Dim, cosy, cool | Moss green-teal `#33544c` with darker patches, glowing caps in pink, violet and soft cyan | Second world (2026-12-04). Giant glowing mushrooms along the top where monsters enter, roots, ferns and small mushrooms at the walls, a calm dark-moss centre. Floor `assets/backgrounds/mushroom.png` (344×526), map `w2_map.png`, home `w2_hub.png`, all made with the World 1 images as style. Monsters: Gloom mushrooms (Puffcap, Shellcap, Hopspore, Spore Puff; bosses Big Puffcap, Big Shellcap, Old Rotcap), same recipe as World 1's Gloom monsters (the Spore Puff is drawn on a 24 px canvas so it stays small at the same pixel scale). |
| Later: Misty Dungeon (`dungeon`) | Dark, mysterious | Stone tiles `#1c272f` / `#212d35`, grid `#141d25` | Palette from the concept art. |

## Locked from the hero (Emberkit, restyled 2026-12-04)
- **Look:** chibi, big round head (about 45 % of the height), sitting front-facing 3/4 for idle,
  thick dark-brown outline, soft flat 2-tone shading, pink cheek blush, cream chest and muzzle,
  muted warm palette (less saturated than before). About 32×36 px of drawn pixels inside the
  48×48 canvas, feet at the bottom.
- **How the roster was redrawn:** `create_image_pro` 48×48 (10 generations, 25 candidates) with
  the hero as `style_image` (`style_copy` outline, detail, shading, so each creature keeps its
  own colours) and the creature's old sprite as a reference for its design. Prompt pattern:
  "cute chibi <creature> sitting facing the viewer, <landmark>, happy face with pink cheeks,
  thick dark brown 1px outline, soft flat 2-tone shading, cozy storybook pixel art, feet at the
  bottom". Monsters add "cute but mischievous ... cool purple and indigo palette, glowing yellow
  eyes, silly not scary". Bosses: 96×96 (4 candidates).
- **Outline colour:** near-black warm brown for all creatures; monsters may use a cool
  near-black. The PixelLab output has many colours; run `reduce_colors` (≤16) if a set starts
  to look noisy.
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

