#!/usr/bin/env python3
"""Chapter pacing simulator: attempts until the chapter boss falls.

Model (rough on purpose; the bot in tests/ checks the real physics later):
- Each wave gives `wave_time` seconds before monsters reach the fence. Damage dealt is
  dps * time; the wave HP left over leaks and hurts the fence (base HP).
- The attempt ends when the fence breaks, or at the boss if the boss outlives `boss_time`.
- Every wave reached pays Valor; after each attempt a greedy player buys upgrades.

Usage: python3 tools/pacing/chapter_sim.py [config.json]   (default fire_chapter.json)
Exit 1 if the first win falls outside the config's target bands.
"""
import json, math, sys
from pathlib import Path


def load(path):
    return json.loads(Path(path).read_text())


def stats(cfg, lv):
    up = cfg["upgrades"]
    dps_add = sum(up[k]["effect"] * lv[k] for k in up if up[k]["kind"] == "dps_add")
    dps_mult = math.prod(1 + up[k]["effect"] * lv[k] for k in up if up[k]["kind"] == "dps_mult")
    aim = min(1.0, cfg["aim_share"] + sum(up[k]["effect"] * lv[k] for k in up if up[k]["kind"] == "aim_share"))
    aim_mult = 1 + aim * (cfg["aim_bonus"] - 1)
    dps = cfg["base_dps"] * (1 + dps_add) * dps_mult * aim_mult
    hp = cfg["base_hp"] * (1 + sum(up[k]["effect"] * lv[k] for k in up if up[k]["kind"] == "hp_add"))
    valor = 1 + sum(up[k]["effect"] * lv[k] for k in up if up[k]["kind"] == "valor_add")
    return dps, hp, valor


def attempt(cfg, lv):
    """Returns (waves reached, seconds, valor, won)."""
    dps, hp, vmult = stats(cfg, lv)
    t, valor = 0.0, 0.0
    for w in range(1, cfg["waves"] + 1):
        whp = cfg["wave_hp"] * cfg["wave_hp_growth"] ** (w - 1)
        dealt = dps * cfg["wave_time"]
        t += max(cfg["min_clear_time"], min(cfg["wave_time"], whp / dps))
        valor += cfg["valor_per_wave"] * cfg["valor_growth"] ** (w - 1) * vmult
        if dealt < whp:
            hp -= (whp - dealt) / whp * cfg["leak_damage"]
            if hp <= 0:
                return w, t, valor, False
    boss = cfg["wave_hp"] * cfg["wave_hp_growth"] ** cfg["waves"] * cfg["boss_hp_mult"]
    t += min(cfg["boss_time"], boss / dps)
    share = min(1.0, dps * cfg["boss_time"] / boss)  # boss damage pays Valor too
    valor += cfg["valor_per_wave"] * cfg["valor_growth"] ** cfg["waves"] * cfg["boss_valor_mult"] * share * vmult
    return cfg["waves"] + 1, t, valor, share >= 1.0


def cost(u, n):
    return u["cost"] * u["growth"] ** n


def score(cfg, lv):
    dps, hp, valor = stats(cfg, lv)
    return math.log(dps) + 0.5 * math.log(hp) + 0.3 * math.log(valor)


def shop(cfg, lv, wallet):
    """Greedy: buy the best score gain per Valor until nothing is affordable."""
    bought = []
    while True:
        best, best_val = None, 0.0
        base = score(cfg, lv)
        for k, u in cfg["upgrades"].items():
            if lv[k] >= u["max"] or cost(u, lv[k]) > wallet:
                continue
            lv[k] += 1
            gain = (score(cfg, lv) - base) / cost(u, lv[k] - 1)
            lv[k] -= 1
            if gain > best_val:
                best, best_val = k, gain
        if best is None:
            return wallet, bought
        wallet -= cost(cfg["upgrades"][best], lv[best])
        lv[best] += 1
        bought.append(best)


def run(cfg, max_attempts=60):
    lv = {k: 0 for k in cfg["upgrades"]}
    wallet, total = 0.0, 0.0
    print(f"{'try':>3} {'wave':>9} {'min':>5} {'total':>6} {'valor':>6}  bought")
    for a in range(1, max_attempts + 1):
        w, t, v, won = attempt(cfg, lv)
        total += t + 20  # 20 s in the upgrade screen
        wallet += v
        label = "BOSS DOWN" if won else ("boss" if w > cfg["waves"] else str(w))
        wallet, bought = shop(cfg, lv, wallet)
        names = ", ".join(f"{b}" for b in bought) or "-"
        print(f"{a:>3} {label:>9} {t/60:>5.1f} {total/60:>6.1f} {v:>6.0f}  {names}")
        if won:
            return a, total / 60, lv
    return None, total / 60, lv


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else Path(__file__).with_name("fire_chapter.json")
    cfg = load(path)
    a, minutes, lv = run(cfg)
    print("levels at the win:", {k: v for k, v in lv.items() if v})
    if a is None:
        print("FAIL: boss never beaten")
        sys.exit(1)
    lo, hi = cfg["target"]["first_win_attempts"]
    mlo, mhi = cfg["target"]["first_win_minutes"]
    ok = lo <= a <= hi and mlo <= minutes <= mhi
    print(f"first win: attempt {a}, {minutes:.0f} min  (target {lo}-{hi} attempts, {mlo}-{mhi} min) -> {'OK' if ok else 'OUT OF BAND'}")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
