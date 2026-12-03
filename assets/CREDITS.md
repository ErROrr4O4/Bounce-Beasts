# Asset sources and licences

| File | Source | Licence | Notes |
|---|---|---|---|
| `sprites/creatures/ember_fox.png` | PixelLab `create_image_pro` (job 584fa685, candidate #4, 2026-12-03), tail flame hand-painted | PixelLab ToS: generated output owned by the subscriber | Style hero; approved by owner |
| `sprites/creatures/ember_fox_ready.png` | PixelLab `edit_image_pro_flash` from the hero (job e130890a, seed 7, 2026-12-03) | PixelLab ToS: generated output owned by the subscriber | Ready-to-pounce pose, also spun in flight |
| `sprites/creatures/ember_fox_anim_{idle,ready,hit,cheer,ability}.png` | PixelLab `animate_image` from the idle/ready stills (2026-12-03, seed 3, 1 generation each) | PixelLab ToS: generated output owned by the subscriber | 48×48 frame strips; loops drop the duplicate end frame |
| `sprites/creatures/ember_fox_form{2,3}.png` | PixelLab `edit_image_pro_flash` from the hero (jobs 07380629 and d16ffcd6, seed 11, 2026-12-03) | PixelLab ToS: generated output owned by the subscriber | Blazetail and Solflare stills (no poses yet) |
| `sprites/creatures/ember_fox_form{2,3}_ready.png`, `ember_fox_form{2,3}_anim_*.png` | PixelLab `edit_image_pro_flash` (ready, 5 each) and `animate_image` (poses, 1 each), 2026-12-03 | PixelLab ToS: generated output owned by the subscriber | Blazetail and Solflare pose sets |
| `sprites/creatures/jelly_slime.png`, `bolt_beetle.png` | PixelLab `create_image_pro_from_style` with the fox as style (jobs 13284553 #12, d37cdcac #1), 2026-12-03 | PixelLab ToS: generated output owned by the subscriber | Dewdrop and Sparkbug, owner's picks |
| `sprites/creatures/{jelly_slime,bolt_beetle}_ready.png`, `*_anim_*.png` | PixelLab `edit_image_pro_flash` and `animate_image`, 2026-12-03 | PixelLab ToS: generated output owned by the subscriber | Dewdrop and Sparkbug pose sets |
| `sprites/monsters/{gloomlet,murkbat,shadebeetle,gloom_king}*.png` | PixelLab `create_image_pro_from_style` (jobs a060a74d #1, 3bb9dc90 #11, fb7f1de9 #6, a0c3287a #3) and `animate_image`, 2026-12-03 | PixelLab ToS: generated output owned by the subscriber | Gloom monsters and boss with idle and hit poses |
| `fx/gloom-poof.png`, `fx/gloom-poof-boss.png` | Rendered with pixelfx (github.com/patch-gg/pixelfx, commit 5294518) from `tools/fx/*.js`, adapted from its `spawn/poof` | MIT, Copyright (c) 2026 Patch and Hugo Duprez | Gloom death poofs |
| `fx/bb-*.png` | Rendered with pixelfx (commit 5294518) from `tools/fx/bb-*.js`, written for this project with the library's helpers | MIT (pixelfx library), effect code ours | Ability effects: burning, flame burst, split splash, zap spark |
| `ui/icons/*.png` | Drawn by code with `tools/make_icons.py`, 2026-12-03 | Project's own | Squad-wide upgrade icons (claws, momentum, launch, berry, snail, heart) and hub icons (paw, egg, ball, book, bag, gear, lock, back, star) |
| `fonts/LilitaOne-Regular.ttf` | Lilita One by Juan Montoreano, from github.com/google/fonts `ofl/lilitaone` | SIL Open Font License 1.1 (`fonts/LilitaOne-OFL.txt`) | UI and in-game text |
| `backgrounds/meadow.png` | PixelLab `create_image_pro` 424×632 (job 66a8387c), 2026-12-03; middle 80 px cut out and flat light patches recoloured to grass | PixelLab ToS: generated output owned by the subscriber | Meadow arena floor and title backdrop |
