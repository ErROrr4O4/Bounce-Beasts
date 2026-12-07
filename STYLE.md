# Bounce Beasts art style

> **Status: LOCKED 2026-12-07 (fantasy PC restyle, owner).** Read this file before every
> PixelLab call. It replaces the phone-era wood-and-cream storybook look (kept on the `mobile`
> branch). Concept art: `docs/concept/concept_15_element_beasts.jpg` sets the heroes;
> `concept_01_gameplay.jpg` only the top-down arena idea. The other concept sheets are phone-era:
> take nothing from their UI, worlds or monsters.

## The look in one line
High-fantasy pixel art on a dark stage: one horned elemental beast per world fighting
shadow-corrupted beasts, magic made visible (runes, glowing wards, crystals, ember shrines,
ancient stone), each world in its own element's palette, a slim themed HUD in the corners.
Mood: heroic and warm, never cute-silly, never horror; no modern, holiday or event art.

## Worlds and palettes
Each world has a `WorldTheme` (`data/themes/`; field table and Fire hex values in
`docs/design/world_look.md` §1) and a `BiomeData` (`data/biomes/`). The palette below is the
art direction; the theme file is the source of truth for UI colours.

| World | Hero | Palette | Arena (layers per `world_look.md` §2) |
|---|---|---|---|
| 1 Fire | Emberhorn | obsidian black, ember orange, molten gold, ash white; violet corruption haze | cooled lava rock with glowing seams, ember shrines, rune stones |
| 2 Earth | Terrahorn | slate, moss green, amber crystal | ancient stone ruins, crystal veins, roots |
| 3 Water | Ripplehorn | deep teal, sea glass cyan, pearl | sunken temple floor, coral, glowing tide runes |
| 4 Air | Galehorn | sky white, pale blue, storm violet accents | cloud-top terraces, wind banners, floating stones |
| 5 Shadow | all four | ink indigo, violet, cold silver | broken shrines swallowed by dusk |
| 6 Final | the combined beast | too-bright gold and white over violet corruption | a radiant citadel that feels wrong |

Corruption is always the same violet family on every world (Fire haze `Color(0.32, 0.1, 0.42)`,
`data/biomes/fire.tres`), so players read "Shadow-touched" at a glance.

## Heroes: one horned species, six elements
- **Shape** (from `concept_15`): a sturdy four-legged horned beast, curled horns, long tail,
  calm brave eyes; side or 3/4 view. The element *is* the body: Fire has flame mane and tail,
  Water a liquid body, Earth moss and stone, Air cloud fur, Shadow smoke, Light glowing gold.
  One silhouette for all six so they read as one species.
- **Forms:** 3 per hero; the element grows each form (Fire: a flame tail tip → a full flame
  mane → horns of fire and a sun crest), same outline and palette ramp.
- **Today:** Emberhorn uses the old Ember Fox stills and poses as a stand-in
  (`assets/sprites/creatures/ember_fox*`, `concept_fit.md` #2). Its real art follows this file.
- **Canvas:** 48x48 (about 36 px drawn, feet at the bottom); form 3 may fill the canvas.
- **Poses** (frame strips, `PoseAnim` on the creature's `.tres`): idle (8 frames, 6 fps,
  loop), ready (crouched, roughly symmetric: it spins in flight; 8 / 10, loop), hit (4+1 / 16),
  cheer (8 / 8, loop), ability (8+1 / 12). Loops pin the last frame to the first.
  Tools: `tools/pack_poses.py` packs PixelLab jobs into strips, `tools/wire_art.py` wires them.

## Monsters: new designs, corrupted element beasts
- Every kind, piece and boss is a new design (`docs/design/monster_roster.md`: kinds per world,
  behaviours, what each must show). Until drawn, a kind is a greybox body in its
  `MonsterData.placeholder_color`.
- **Look:** the world's own element beasts twisted by the Shadow: their element palette with
  violet corruption cracks or smoke and glowing eyes. Menacing but readable, never gory.
  Monsters sit a step cooler and duller than the hero so the hero always reads on top.
- **One body per kind;** the corrupted elite is the same body with an in-engine violet aura
  and a gold glint. Behaviour must read from the body: a hopper has strong legs, a tank a
  shell, a splitter visible cracks, a summoner something it calls with.
- **Sizes** (same pixel scale for all): small 24-32 px, normal 32-48 px, bosses up to 96 px.
  Poses: idle (8 frames, 8 fps, loop) and hit (4+1, 16 fps).

## UI (PC, `scenes/ui/ui_kit.gd`)
- Landscape 640x360 base, integer-scaled; mouse and keyboard; a slim HUD in the corners, the
  arena never covered by boards.
- Panels and buttons take every colour from the active `WorldTheme` through `UiKit.tint`
  (`world_look.md` §1). Fire: obsidian panels with a glowing ember rim, molten-gold main
  button, ash-white text with a dark outline. Code-drawn now; painted frames (carved stone,
  rune borders, metal and crystal trim in the world's element) come in the art phase as
  optional textures on the same theme.
- **Text:** Lilita One (OFL), sizes 11, 16, 22, 33, 44, light text with a dark outline.
  It has letters, digits and basic punctuation only: symbols are icons (`assets/ui/icons/`);
  `test_text_fits_font` enforces it.
- **One main action per screen** in the theme's `main` colour.
- **Icons:** 32 px objects at 1x, the world's palette, a dark outline, magic objects
  (runes, crystals, horns, flames) rather than modern symbols.

## Effects
- Made in-engine (pixelfx sheets in `assets/fx/` with `FxData` in `data/fx/`, or code-drawn),
  never baked into sprites; same pixel scale as sprites (a bigger effect = a bigger canvas).
- Element colour for the hero's hits and trail; corruption violet for monster deaths and auras;
  the ward is a glowing rune arc in the world's `main` colour.
- Calm enough to read: glows under the outline, off or softened in the reduce-flashing and
  reduce-motion settings. Top-down: no particles that fall to a side-view floor.

## Fixed technical rules
- Nearest-neighbour filtering, pixel snap, one pixel scale everywhere: depth comes from
  position and shadow, never from scaling a sprite. Haze and fog are in-engine overlays.
- A soft oval shadow under every creature and monster; light from the top-left.
- One outline colour per world (near-black tinted to the world), at most about 16 colours
  per sprite; run `reduce_colors` when a sprite gets noisy.
- Every generated sprite goes through the cleanup pass in
  `docs/business/marketing_and_launch.md` §7 before it ships, and gets a row in
  `assets/CREDITS.md`.

## PixelLab recipe
- Check `get_balance` first. Generate candidates and let the owner pick.
- Heroes and monsters: `create_image_pro` (48 px, 25 candidates; bosses 96 px, 4) with a
  `concept_15` crop or an approved sprite of the same world as `style_image`, so the pixel
  scale, outline and shading match. Prompt pattern: "<creature>, high-fantasy pixel art,
  <element body detail>, dark 1px outline, 2-3 tone shading lit from the top-left, feet at
  the bottom, transparent background"; monsters add "corrupted by violet shadow, glowing eyes".
- Forms and the ready pose: `edit_image_pro_flash` on the approved still (5 generations).
- Poses: `animate_image` from the stills; keep the motion prompt to motion only.
