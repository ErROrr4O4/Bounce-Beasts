// Bounce Beasts: fire jumps to every monster nearby. Seen from above: a white flash, a ring of flame
// races out over the floor to the spread radius, standing tongues burning down behind its front,
// embers flung out and rising, a scorch glow that cools.
import { Rng, fit, clamp, ease, WHITE, TAU, band } from "../../core/index.js";
import { noiseFor, hotFirst, flameTongue, ember } from "./_lib.js";

export const meta = {
  name: "Flame burst (Bounce Beasts)",
  desc: "Top-down fire spread: a white flash, a ring of flame races out over the floor, tongues stand up along its front and burn down behind, embers fly out and rise.",
  tags: ["fire", "burst", "spread", "ring", "one-shot", "top-down"],
  size: [148, 128],
  origin: [74, 66],
  duration: 0.8,
  loop: false,
  fps: 30,
  bg: "ground",
  options: {
    palette: ["#4a1712", "#8a1f17", "#c9281f", "#f2561d", "#ff8a2a", "#ffc23d", "#ffe26b", "#fff3a6", "#ffffff"],
    radius: 60,
    seed: 8,
  },
};

const D = meta.duration, NL = noiseFor(0), SY = 0.72, GROW = 0.32;
const SMALL = [[1, 1, 5], [0.75, 0.85, 3], [0.5, 0.65, 2], [0.25, 0.4, 1]];

export function draw(p, t, o) {
  if (t >= D) return;
  const F = fit(o.palette, 9), H = hotFirst(F), R0 = o.radius, R = new Rng(o.seed);
  const N = (rate, seed = 0, off = 0) => NL(t, rate, seed, off);
  const k = clamp(t / GROW), r = R0 * ease.outCubic(k), fade = 1 - clamp((t - GROW) / (D - GROW));
  // warm light over the scorched floor (light only: no dithered fill)
  if (r > 2) p.glow(0, 0, r * 1.05, H[3], 0.3 * fade);
  // the front: a hot band lying on the floor, white while it is fast
  if (k < 1 || fade > 0.5) {
    const a = k < 1 ? 1 : (fade - 0.5) / 0.5;
    band(p, 0, 0, r, SY, 3, a, [o.palette[3], o.palette[5], o.palette[6], o.palette[7]], () => true, k < 0.5);
    for (let i = 0; i < 12; i++) {
      const g = (i / 12) * TAU;
      p.glow(Math.cos(g) * r, Math.sin(g) * r * SY, 7, H[2], 0.22 * a);
    }
  }
  // flame tongues standing up along the ring, near ones in front; each burns down after the front passes
  const n = 22;
  const tongues = [];
  for (let i = 0; i < n; i++) {
    const g = (i / n) * TAU + R.range(-0.12, 0.12), born = R.range(0, 0.05), life = R.range(0.38, 0.55), hmax = R.range(9, 14);
    tongues.push({ g, born, life, hmax, i });
  }
  tongues.sort((a, b) => Math.sin(a.g) - Math.sin(b.g));
  for (const q of tongues) {
    const age = t - born(q) ;
    if (age < 0) continue;
    const u = age / q.life;
    if (u >= 1) continue;
    const h = q.hmax * Math.sin(Math.PI * Math.min(1, u * 1.4)) * (1 - u * 0.4);
    if (h < 1.5) continue;
    const x = Math.cos(q.g) * r, y = Math.sin(q.g) * r * SY;
    flameTongue(p, x, y, h, 2.6, N(3, q.i) * 1.2, N, 11 + q.i * 5, H, SMALL, 0.4, 0.8);
  }
  // embers flung out past the front, rising as they go
  for (let i = 0; i < 14; i++) {
    const g = R.range(0, TAU), sp = R.range(0.9, 1.25), life = R.range(0.4, 0.75), delay = R.range(0.02, 0.15), ph = R.range(0, 6.3);
    const age = t - delay;
    if (age < 0 || age > life) continue;
    const d = R0 * sp * ease.outCubic(clamp(age / (life * 0.8)));
    const kk = 1 - age / life;
    ember(p, Math.cos(g) * d, Math.sin(g) * d * SY - age * 22, kk, kk > 0.6 ? 2 : 1, [H[0], H[2], H[4], H[6]], age * 25 + ph);
  }
  // the flash where it started
  if (t < 0.08) {
    const q = t / 0.08;
    p.circle(0, 0, 6 + 4 * q, H[2]);
    p.circle(0, 0, 4 + 3 * q, WHITE);
    p.glow(0, 0, 24, H[1], 0.7 * (1 - q));
  }
}

function born(q) {
  return q.born + GROW * 0.5;
}
