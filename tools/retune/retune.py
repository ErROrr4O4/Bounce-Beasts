"""Tune each stage's monster HP so the bot wins about half its runs at the stage's recommended
level (docs/design/onboarding.md 2.3). Repeatable: run it again after adding a world or
changing creatures, costs or levels. It edits RunConfig.hp_scale in each stage's run config.

    python3 tools/retune/retune.py                     # every stage w*_s*, 4 at a time
    python3 tools/retune/retune.py w3_s1 w3_s2         # some stages
    python3 tools/retune/retune.py --dry-run           # measure only, change nothing
    python3 tools/retune/retune.py --from-level1 ...   # first scale HP by the team's power at
                                                       # the rec level (for stages tuned at lv 1)

The bot's team: the stage's own story team (team size, guest) from its RunConfig squad, every
beast at the stage's rec_level, in the form that level needs (Form 2 above level 10, Form 3
above 20) with that form's star gate (data/economy/evolution.tres).

Each round plays --runs bot runs per stage and moves hp_scale on the bot's measured curve:
the log-odds of a win fall by SLOPE per unit of ln(monster HP), so
hp *= exp((logit(win) - logit(target)) / SLOPE). It stops when the win rate is within --tol.
"""
import argparse, math, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SLOPE = 7.0   # measured 2026-12-05 on 1-5 and 2-3 (onboarding.md 1.1)


def tres_value(text, key):
    m = re.search(rf"^{key} = (.+)$", text, re.M)
    return m.group(1) if m else None


def numbers(v):
    return [float(x) for x in re.findall(r"-?[\d.]+", v.split("(", 1)[-1])]


PROG = (ROOT / "data/economy/progression.tres").read_text()
EVO = (ROOT / "data/economy/evolution.tres").read_text()
CAPS = [int(x) for x in numbers(tres_value(PROG, "level_caps"))]
DPL = float(tres_value(PROG, "damage_per_level"))
STAR_DMG = numbers(tres_value(PROG, "star_damage"))
STAR_GATE = [int(x) for x in numbers(tres_value(EVO, "star_gate"))]


def grown(level):
    """(form, stars) a team at this level needs: the lowest form whose cap holds the level."""
    form = next((i + 1 for i, cap in enumerate(CAPS) if level <= cap), len(CAPS))
    stars = STAR_GATE[min(form, len(STAR_GATE)) - 1]   # star_gate[0] is Form 1's
    return form, stars


def power(level, stars):
    return (1 + DPL * (level - 1)) * (1 + STAR_DMG[min(stars, len(STAR_DMG)) - 1])


class Stage:
    def __init__(self, sid):
        self.id = sid
        text = (ROOT / f"data/stages/{sid}.tres").read_text()
        self.rec = int(tres_value(text, "rec_level") or 1)
        cfg_id = re.search(r'^config = ExtResource\("([^"]+)"\)', text, re.M).group(1)
        path = re.search(rf'path="res://([^"]+)" id="{re.escape(cfg_id)}"', text).group(1)
        self.cfg = ROOT / path
        self.form, self.stars = grown(self.rec)

    def hp(self):
        v = tres_value(self.cfg.read_text(), "hp_scale")
        return float(v) if v else 1.0

    def set_hp(self, hp):
        text = self.cfg.read_text()
        line = f"hp_scale = {hp:.3f}".rstrip("0").rstrip(".")
        if tres_value(text, "hp_scale") is None:
            text = text.rstrip("\n") + f"\n{line}\n"   # [resource] is the last section
        else:
            text = re.sub(r"^hp_scale = .+$", line, text, flags=re.M)
        self.cfg.write_text(text)

    def bot(self, runs):
        args = ["godot", "--headless", "--path", str(ROOT), "--fixed-fps", "60", "--script",
                "res://tests/bot_runs.gd", "--", str(runs), f"stage={self.id}", f"level={self.rec}",
                f"stars={self.stars}", f"form={self.form}"]
        out = subprocess.run(args, capture_output=True, text=True).stdout
        m = re.search(r"BALANCE runs=(\d+) win_rate=(\d+)%", out)
        if not m:
            raise RuntimeError(f"{self.id}: bot gave no result\n{out[-2000:]}")
        return int(m.group(2)) / 100.0


def logit(p):
    p = min(max(p, 0.04), 0.96)
    return math.log(p / (1 - p))


def tune(st, a, log):
    if a.from_level1 and not a.dry_run:
        st.set_hp(st.hp() * power(st.rec, st.stars) / 1.14)
    rows = []
    for rnd in range(a.rounds):
        hp = st.hp()
        win = st.bot(a.runs)
        rows.append((hp, win))
        log(f"{st.id} lv{st.rec} F{st.form}*{st.stars} round {rnd + 1}: hp_scale {hp:.3f} -> win {win:.0%}")
        if abs(win - a.target) <= a.tol or a.dry_run:
            break
        st.set_hp(hp * math.exp((logit(win) - logit(a.target)) / SLOPE))
    return st, rows


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("stages", nargs="*")
    ap.add_argument("--runs", type=int, default=50)
    ap.add_argument("--rounds", type=int, default=3)
    ap.add_argument("--target", type=float, default=0.5)
    ap.add_argument("--tol", type=float, default=0.08)
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--from-level1", action="store_true")
    a = ap.parse_args()
    ids = a.stages or sorted(
        (p.stem for p in (ROOT / "data/stages").glob("w*_s*.tres") if not p.stem.endswith("_run")),
        key=lambda s: [int(x) for x in re.findall(r"\d+", s)])
    stages = [Stage(s) for s in ids]
    log = lambda m: print(m, flush=True)
    with ThreadPoolExecutor(a.jobs) as pool:
        done = list(pool.map(lambda st: tune(st, a, log), stages))
    print("\n| Stage | Rec. level | Team | hp_scale measured | Bot win | hp_scale now |\n|---|---|---|---|---|---|")
    for st, rows in done:
        hp, win = rows[-1]
        print(f"| {st.id} | {st.rec} | Form {st.form}, {st.stars}★ | {hp:.3f} | {win:.0%} | {st.hp():.3f} |")


if __name__ == "__main__":
    sys.exit(main())
