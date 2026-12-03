// Bounce Beasts: a water creature splits. Seen from above: a white pop, droplets fly out in a ring and
// slow, a thin ripple ring spreads on the floor, the drops shrink into mist.
import { Rng, fit, clamp, ease, WHITE, TAU, band } from "../../core/index.js";

export const meta = {
  name: "Split splash (Bounce Beasts)",
  desc: "Top-down split: a white pop, glossy droplets burst out in a ring and slow, a ripple ring spreads over the floor, the drops shrink into a soft mist.",
  tags: ["water", "splash", "split", "burst", "one-shot", "top-down"],
  size: [76, 68],
  origin: [38, 34],
  duration: 0.6,
  loop: false,
  fps: 30,
  bg: "ground",
  options: {
    palette: ["#0a2a36", "#145a6a", "#1f8a98", "#3cb8c0", "#7ee0dc", "#c8fbf4", "#ffffff"],
    seed: 4,
  },
};

const D = meta.duration, SY = 0.78;

export function draw(p, t, o) {
  if (t >= D) return;
  const C = fit(o.palette, 7), R = new Rng(o.seed);
  // ripple on the floor
  const rk = clamp(t / 0.45), rr = 4 + 26 * ease.outCubic(rk);
  if (rk < 1) {
    band(p, 0, 0, rr, SY, 1.5, 1 - rk, [o.palette[2], o.palette[3], o.palette[4], o.palette[5]], () => true, rk < 0.25);
  }
  // a few beads of spray left where drops slowed: lit specks that twinkle out
  for (let i = 0; i < 8; i++) {
    const g = R.range(0, TAU), d = R.range(10, 24), born = R.range(0.15, 0.3), life = R.range(0.15, 0.25);
    const age = t - born;
    if (age > 0 && age < life) p.px(Math.cos(g) * d, Math.sin(g) * d * SY, age < life * 0.5 ? WHITE : C[5]);
  }
  // droplets: burst out fast, drag stops them, they shrink away; a glossy highlight on each
  for (let i = 0; i < 11; i++) {
    const g = (i / 11) * TAU + R.range(-0.2, 0.2), far = R.range(16, 28), life = R.range(0.35, 0.55), s0 = R.range(1.6, 2.8), delay = R.range(0, 0.04);
    const age = t - delay;
    if (age < 0 || age >= life) continue;
    const u = age / life, d = far * ease.outQuart(clamp(age / (life * 0.6))), s = s0 * (1 - ease.inCubic(u));
    const x = Math.cos(g) * d, y = Math.sin(g) * d * SY;
    if (s < 0.5) continue;
    p.circle(x, y, s, C[3]);
    p.circle(x - s * 0.2, y - s * 0.2, s * 0.7, C[4]);
    p.px(x - s * 0.4, y - s * 0.5, WHITE);
    p.glow(x, y, 4, C[4], 0.25 * (1 - u));
  }
  // the pop
  if (t < 0.07) {
    const q = t / 0.07;
    p.circle(0, 0, 6 + 3 * q, C[4]);
    p.circle(0, 0, 4 + 2 * q, WHITE);
    p.glow(0, 0, 18, C[5], 0.6 * (1 - q));
  }
}
