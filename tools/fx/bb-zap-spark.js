// Bounce Beasts: a zap lands on a monster. Seen from above: a white flash, a knot of short forked arcs
// crackles out and re-forms every couple of frames, sparks skid away and slow, a ring of light fades.
import { Rng, fit, clamp, ease, WHITE, TAU, bolt } from "../../core/index.js";

export const meta = {
  name: "Zap spark (Bounce Beasts)",
  desc: "Top-down zap hit: a white flash, short forked arcs crackle out from the point and re-form every few frames, sparks skid away and slow, a ring of light fades.",
  tags: ["lightning", "zap", "hit", "electric", "one-shot", "top-down"],
  size: [60, 56],
  origin: [30, 28],
  duration: 0.45,
  loop: false,
  fps: 30,
  bg: "ground",
  options: { palette: ["#24160a", "#5e3a0c", "#a8680f", "#e8a218", "#ffd23c", "#fff08a", "#ffffff"], seed: 6 },
};

const D = meta.duration;

export function draw(p, t, o) {
  if (t >= D) return;
  const C = fit(o.palette, 7), R = new Rng(o.seed);
  const fade = 1 - clamp((t - 0.12) / (D - 0.12));
  p.glow(0, 0, 22, C[4], 0.5 * fade);
  // arcs: new shape every 2 frames (deterministic per step), shrinking as the charge bleeds off
  const step = Math.floor(t * 15), A = new Rng(o.seed * 97 + step);
  const arcs = t < 0.3 ? 5 : t < 0.38 ? 3 : 0;
  for (let i = 0; i < arcs; i++) {
    const g = (i / arcs) * TAU + A.range(-0.5, 0.5), len = A.range(10, 18) * (t < 0.3 ? 1 : 0.6);
    const path = bolt(A, 0, 0, Math.cos(g) * len, Math.sin(g) * len * 0.85, { jag: 0.35, depth: 3 });
    p.polyline(path, i % 2 ? C[5] : WHITE);
    for (const [x, y] of path) p.glow(x, y, 3, C[4], 0.18);
  }
  // sparks skidding away
  for (let i = 0; i < 9; i++) {
    const g = R.range(0, TAU), far = R.range(14, 24), life = R.range(0.2, 0.38), delay = R.range(0, 0.05);
    const age = t - delay;
    if (age < 0 || age >= life) continue;
    const u = age / life, d = far * ease.outQuart(u), d0 = Math.max(0, d - 4 * (1 - u));
    const cx = Math.cos(g), cy = Math.sin(g) * 0.85;
    p.line(cx * d0, cy * d0, cx * d, cy * d, u < 0.4 ? WHITE : C[5]);
    p.glow(cx * d, cy * d, 3, C[4], 0.3 * (1 - u));
  }
  // ring
  const rk = clamp(t / 0.25);
  if (rk < 1) p.ring(0, 0, 4 + 14 * ease.outCubic(rk), 1, C[5], 1 - rk);
  // the flash
  if (t < 0.07) {
    const q = t / 0.07;
    p.circle(0, 0, 5 + 2 * q, C[5]);
    p.circle(0, 0, 3 + 2 * q, WHITE);
  }
}
