# pixelfx effect sources

Effects baked into `assets/fx/` with [pixelfx](https://github.com/patch-gg/pixelfx) (MIT, Copyright
(c) 2026 Patch and Hugo Duprez), commit 5294518.

To change one: clone pixelfx, copy the `.js` into its category folder (`src/fx/<category>/`,
see the table), edit, then `node tools/render.mjs <category>/<name>` (look at `records/.../contact.png`),
`node tools/check.mjs <category>/<name>` and `node tools/render.mjs <category>/<name> --sheet`.
Copy the PNG to `assets/fx/` and put frames, columns, fps and pivot from the JSON
(`meta.pixelfx`) into `data/fx/<name>.tres`.

| File (category) | From | Used for |
|---|---|---|
| `gloom-poof.js` (spawn) | `spawn/poof`, Gloom palette, gold stars, `scale` option | Regular monster cleared |
| `gloom-poof-boss.js` (spawn) | the same at `scale` 1.9 on a 208×176 canvas | Gloom King cleared |
| `bb-burning.js` (fire) | new, flame tongues from the fire library | Burning monster (loop, `RunConfig.burn_fx`) |
| `bb-flame-burst.js` (fire) | new, top-down ring at the 60 px spread radius | Fire spreading (`spread_fx`) |
| `bb-split-splash.js` (water) | new, top-down droplets and ripple | Dewdrop splitting (`split_fx`) |
| `bb-zap-spark.js` (lightning) | new, crackling arcs and skidding sparks | Sparkbug zap landing (`zap_fx`) |

Top-down rules: rings lie on the floor as ellipses (`band` with sy ≈ 0.72), nothing falls to a
side-view floor, and no dithered fills (use light). The flame burst is drawn for the base 60 px
radius; the "wider blast" upgrade makes the real radius a little bigger than the picture.

