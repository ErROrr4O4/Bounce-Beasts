# pixelfx effect sources

Effects baked into `assets/fx/` with [pixelfx](https://github.com/patch-gg/pixelfx) (MIT, Copyright
(c) 2026 Patch and Hugo Duprez), commit 5294518.

To change one: clone pixelfx, copy the `.js` into `src/fx/spawn/`, edit, then
`node tools/render.mjs spawn/<name>` (look at `records/.../contact.png`),
`node tools/check.mjs spawn/<name>` and `node tools/render.mjs spawn/<name> --sheet`.
Copy the PNG to `assets/fx/` and put frames, columns, fps and pivot from the JSON
(`meta.pixelfx`) into `data/fx/<name>.tres`.

| File | From | Used for |
|---|---|---|
| `gloom-poof.js` | `spawn/poof`, Gloom palette, gold stars, `scale` option | Regular monster cleared |
| `gloom-poof-boss.js` | the same at `scale` 1.9 on a 208×176 canvas | Gloom King cleared |
