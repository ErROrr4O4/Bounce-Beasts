#!/usr/bin/env python3
"""Chapter pacing simulator: attempts until the chapter boss falls.

Model (rough on purpose; the bot in tests/ checks the real physics later):
- Each wave gives `wave_time` seconds before monsters reach the Elemental Heart. Damage dealt
  is dps * time; the wave HP left over leaks and hurts the Heart.
- The attempt ends when the Heart breaks, when the timer runs out (it drains 1 s per second,
  each kill adds `time_per_kill`; `wave_kills` per full clear), or at the boss if it outlives
  `boss_time`.
- Kills pay Valor: a fully cleared wave pays `wave_valor[w]` (the wave's kills, computed from
  the wave files; a test keeps them in step), a partly cleared one its share; boss damage pays
  its share of `kill_valor x wave_growth^waves x boss_valor_share`. After each attempt a greedy player buys the
  upgrade-tree node with the best gain per Valor, among nodes whose requirements are owned and
  whose gate wave (challenges, evolve) was reached.
- Before Auto-Launch the player aims every launch but launches slower (`manual_rate`); after
  it, launches are steady and the player aims `active_aim_share` of them (+ Steady Aim).

Usage: python3 tools/pacing/chapter_sim.py [config.json]   (default fire_chapter.json)
Exit 1 if the first win falls outside the config's target bands.
"""
import json, math, sys
from pathlib import Path


def total(cfg, lv, kind):
    return sum(n["effect"] * lv[k] for k, n in cfg["nodes"].items() if n["kind"] == kind)


def stats(cfg, lv):
    """Returns (wave dps, boss dps, heart hp, valor multiplier)."""
    mult = math.prod(1 + n["effect"] * lv[k] for k, n in cfg["nodes"].items() if n["kind"] == "dps_mult")
    auto = total(cfg, lv, "auto") > 0
    rate = (1.0 if auto else cfg["manual_rate"]) * (1 + total(cfg, lv, "rate_add"))
    aimed = min(1.0, cfg["active_aim_share"] + total(cfg, lv, "aim_share")) if auto else 1.0
    aim_mult = 1 + aimed * total(cfg, lv, "aim_bonus")
    dps = cfg["base_dps"] * (1 + total(cfg, lv, "dps_add")) * mult * rate * aim_mult
    hp_mult = math.prod(1 + n["effect"] * lv[k] for k, n in cfg["nodes"].items() if n["kind"] == "hp_mult")
    hp = cfg["heart_hp"] * (1 + total(cfg, lv, "hp_add")) * hp_mult
    return dps, dps * (1 + total(cfg, lv, "boss_add")), hp, 1 + total(cfg, lv, "valor_add")


def attempt(cfg, lv):
    """Returns (waves reached, seconds, valor, won)."""
    dps, boss_dps, hp, vmult = stats(cfg, lv)
    t, valor = 0.0, 0.0
    # The time limit: starts at time_start (+ Long Fuse), kills refill it, capped.
    bonus = total(cfg, lv, "time_add")
    cap = cfg["time_max"] + bonus
    left = cfg["time_start"] + bonus
    per_kill = cfg["time_per_kill"] + total(cfg, lv, "time_kill")
    for w in range(1, cfg["waves"] + 1):
        whp = cfg["wave_hp"] * cfg["wave_hp_growth"] ** (w - 1)
        dealt = dps * cfg["wave_time"]
        d = max(cfg["min_clear_time"], min(cfg["wave_time"], whp / dps))
        share = min(1.0, dealt / whp)
        net = cfg["wave_kills"][w - 1] * share * per_kill - d
        if left + net <= 0:  # time runs out partway through the wave
            f = left / -net
            return w, t + d * f, valor + cfg["wave_valor"][w - 1] * share * f * vmult, False
        left = min(cap, left + net)
        t += d
        valor += cfg["wave_valor"][w - 1] * share * vmult
        if dealt < whp:
            hp -= (whp - dealt) / whp * cfg["leak_damage"]
            if hp <= 0:
                return w, t, valor, False
    boss = cfg["wave_hp"] * cfg["wave_hp_growth"] ** cfg["waves"] * cfg["boss_hp_mult"]
    fight = min(cfg["boss_time"], boss / boss_dps, left)
    t += fight
    share = min(1.0, boss_dps * fight / boss)  # boss damage pays Valor too
    valor += cfg["kill_valor"] * cfg["wave_growth"] ** cfg["waves"] * cfg["boss_valor_share"] * share * vmult
    return cfg["waves"] + 1, t, valor, share >= 1.0


def cost(cfg, lv, k):
    n = cfg["nodes"][k]
    return n["cost"] * n["growth"] ** lv[k] * (1 + total(cfg, lv, "cost_mult"))


def score(cfg, lv):
    dps, boss_dps, hp, valor = stats(cfg, lv)
    timer = cfg["time_start"] + total(cfg, lv, "time_add") + 20 * total(cfg, lv, "time_kill")
    return (0.7 * math.log(dps) + 0.3 * math.log(boss_dps) + 0.5 * math.log(hp) + 0.3 * math.log(valor)
            + 0.4 * math.log(timer))


def open_nodes(cfg, lv, best_wave):
    for k, n in cfg["nodes"].items():
        if n.get("built", True) and lv[k] < n["max"] and best_wave >= n["gate_wave"] and all(lv[r] > 0 for r in n["requires"]):
            yield k


def shop(cfg, lv, wallet, best_wave):
    """Greedy: buy the best score gain per Valor until nothing is affordable."""
    bought = []
    while True:
        best, best_val = None, 0.0
        base = score(cfg, lv)
        for k in open_nodes(cfg, lv, best_wave):
            c = cost(cfg, lv, k)
            if c > wallet:
                continue
            lv[k] += 1
            gain = (score(cfg, lv) - base) / c
            lv[k] -= 1
            if cfg["nodes"][k]["kind"] == "cost_mult":
                gain = 0.02 / c  # a discount has no score of its own
            if cfg["nodes"][k]["kind"] == "auto":
                gain = math.inf  # comfort: real players buy it the moment they can
            if gain > best_val:
                best, best_val = k, gain
        if best is None:
            return wallet, bought
        wallet -= cost(cfg, lv, best)
        lv[best] += 1
        bought.append(best)


# Attempts whose node levels the bot replays to compare with the model (prototype §7).
CHECK_ATTEMPTS = (1, 5, 9)


def run(cfg, max_attempts=60, quiet=False):
    lv = {k: 0 for k in cfg["nodes"]}
    wallet, minutes, best_wave = 0.0, 0.0, 0
    if not quiet:
        print(f"{'try':>3} {'wave':>9} {'min':>5} {'total':>6} {'valor':>6}  bought")
    for a in range(1, max_attempts + 1):
        if not quiet and a in CHECK_ATTEMPTS:
            # The levels this attempt plays with, ready for the bot: tests/bot_runs.gd -- 20 nodes=...
            print(f"    attempt {a} plays with nodes=" + ",".join(f"{k}:{v}" for k, v in lv.items() if v))
        w, t, v, won = attempt(cfg, lv)
        best_wave = max(best_wave, w)
        minutes += (t + 20) / 60  # 20 s in the upgrade screen
        wallet += v
        label = "BOSS DOWN" if won else ("boss" if w > cfg["waves"] else str(w))
        wallet, bought = shop(cfg, lv, wallet, best_wave)
        if not quiet:
            print(f"{a:>3} {label:>9} {t/60:>5.1f} {minutes:>6.1f} {v:>6.0f}  {', '.join(bought) or '-'}")
        if won:
            return a, minutes, lv
    return None, minutes, lv


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else Path(__file__).with_name("fire_chapter.json")
    cfg = json.loads(Path(path).read_text())
    a, minutes, lv = run(cfg)
    owned = sum(1 for v in lv.values() if v)
    print(f"nodes owned at the end: {owned} of {len(lv)}; levels:", {k: v for k, v in lv.items() if v})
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
