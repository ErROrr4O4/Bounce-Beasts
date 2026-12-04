# Asset sources and licences

| File | Source | Licence | Notes |
|---|---|---|---|
| `sprites/creatures/ember_fox.png` | PixelLab `create_image_pro` 48×48 (job ba9be208, candidate #9, 2026-12-04 restyle), old hero as reference | PixelLab ToS: generated output owned by the subscriber | Style hero for the wood/cream restyle; approved by owner |
| `sprites/creatures/{jelly_slime,bolt_beetle,pebblepup,zipwing,glimbun,thornhog,hootlet,shadepip,budhop,cometail,twinkledeer}.png` | PixelLab `create_image_pro` 48×48 with the hero as style image (outline, detail, shading), old sprite as reference, 2026-12-04 | PixelLab ToS: generated output owned by the subscriber | Redrawn Form 1 stills, owner's picks (candidates 1/1/13/19/15/2/13/11/1/1/6) |
| `sprites/creatures/*_ready.png` (Form 1) | PixelLab `edit_image_pro_flash` from each still (seed 7, palette correction), 2026-12-04 | PixelLab ToS: generated output owned by the subscriber | Ready-to-pounce poses |
| `sprites/creatures/*_anim_{idle,ready,hit,cheer,ability}.png` (Form 1) | PixelLab `animate_image`, first and last frame pinned to the still (seed 3, 1 generation each), 2026-12-04 | PixelLab ToS: generated output owned by the subscriber | 48×48 frame strips; loops drop the duplicate end frame |
| `sprites/creatures/ember_fox_form{2,3}*.png` | PixelLab `edit_image_pro_flash` (jobs 07380629, d16ffcd6, seed 11) and `animate_image`, 2026-12-03 | PixelLab ToS: generated output owned by the subscriber | Blazetail and Solflare, **old style**: to redraw in the 2026-12-04 look |
| `sprites/monsters/{gloomlet,murkbat,shadebeetle,gloom_king}*.png` | PixelLab `create_image_pro` with the hero as style image (picks 1/1/9/1; boss 96×96) and `animate_image` idle/hit, 2026-12-04 | PixelLab ToS: generated output owned by the subscriber | Gloom monsters and boss, redrawn |
| `fx/gloom-poof.png`, `fx/gloom-poof-boss.png` | Rendered with pixelfx (github.com/patch-gg/pixelfx, commit 5294518) from `tools/fx/*.js`, adapted from its `spawn/poof` | MIT, Copyright (c) 2026 Patch and Hugo Duprez | Gloom death poofs |
| `fx/bb-*.png` | Rendered with pixelfx (commit 5294518) from `tools/fx/bb-*.js`, written for this project with the library's helpers | MIT (pixelfx library), effect code ours | Ability effects: burning, flame burst, split splash, zap spark |
| `ui/icons/*.png` | Drawn by code with `tools/make_icons.py`, 2026-12-03 | Project's own | Squad-wide upgrade icons (claws, momentum, launch, berry, snail, heart) and hub icons (paw, egg, ball, book, bag, gear, lock, back, star) |
| `fonts/LilitaOne-Regular.ttf` | Lilita One by Juan Montoreano, from github.com/google/fonts `ofl/lilitaone` | SIL Open Font License 1.1 (`fonts/LilitaOne-OFL.txt`) | UI and in-game text |
| `backgrounds/meadow.png` | PixelLab `create_image_pro` 424×632 (job 66a8387c), 2026-12-03; middle 80 px cut out and flat light patches recoloured to grass | PixelLab ToS: generated output owned by the subscriber | Meadow arena floor and title backdrop |
| `ui/icons/{coin,gem,bolt}.png` | Drawn by code, 2026-12-04 | Project's own | Placeholder top-bar currency chips (Coins, Gems, Energy); to replace with PixelLab art |
