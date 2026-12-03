// Bounce Beasts: a monster on fire. The flame tongues use the fire library's flameTongue
// (adapted from Sprite Fusion's open-source fire, https://www.spritefusion.com/pixel-art-vfx/fire,
// MIT License, Copyright (c) 2026 Hugo Duprez).
import { fit, clamp, WHITE, mix } from "../../core/index.js";
import { noiseFor, hotFirst, flameTongue, looped, ember } from "./_lib.js";

export const meta = {
  name: "Burning (Bounce Beasts)",
  desc: "A small creature on fire, seen from above: flames lick up its sides and off its head, embers drift up and wink out, a warm glow pulses around it.",
  tags: ["fire", "status", "burn", "loop", "top-down"],
  size: [44, 48],
  origin: [22, 42],
  duration: 1.2,
  loop: true,
  fps: 20,
  bg: "ground",
  options: {
    palette: ["#4a1712", "#8a1f17", "#c9281f", "#f2561d", "#ff8a2a", "#ffc23d", "#ffe26b", "#fff3a6", "#ffffff"],
    seed: 5,
  },
};

const D = meta.duration, NL = noiseFor(D);
// small hot tongues: an orange rim round gold and a pale heart
const SMALL = [[1, 1, 5], [0.75, 0.85, 3], [0.5, 0.65, 2], [0.25, 0.4, 1]];
// where the tongues stand on a ~26 px body (feet at 0,0): the sides and the top of the head
const TONGUES = [[-11, -9, 8, 2.2], [11, -11, 9, 2.2], [-6, -24, 9, 2.4], [5, -25, 11, 2.6], [0, -27, 7, 1.8]];

export function draw(p, t, o) {
  const F = fit(o.palette, 9), H = hotFirst(F), S = o.seed;
  const N = (rate, seed = 0, off = 0) => NL(t, rate, seed, off);
  const fl = 0.85 + 0.1 * N(3, S + 1) + 0.05 * N(9, S + 2);
  const GLOW = mix(H[3], WHITE, 0.2);
  p.glow(0, -14, 26 * fl, GLOW, 0.32 * fl);
  TONGUES.forEach(([x, y, h, w], i) => {
    const hh = h * (0.8 + 0.3 * (0.5 + 0.5 * N(4, S + 10 + i)));
    const sway = N(2, S + 20 + i) * 1.5;
    flameTongue(p, x, y, hh, w, sway, N, S * 17 + i * 7, H, SMALL, 0.45, 0.9);
  });
  // embers that rise off the flames and wink out
  looped(t, D, 7, S + 300, (r) => ({ x: r.range(-11, 11), y: r.range(-26, -10), vx: r.range(-6, 6), vy: -r.range(14, 26), life: r.range(0.5, 0.9), ph: r.range(0, 6.3) }), (q, age) => {
    const k = clamp(1 - age / q.life);
    ember(p, q.x + q.vx * age + Math.sin(age * 9 + q.ph), q.y + q.vy * age, k, k > 0.7 ? 2 : 1, [H[0], H[2], H[4], H[6]], age * 20 + q.ph);
  });
  p.glow(0, -20, 9, H[1], 0.3 * fl);
}
