"""Days for a free player to clear Worlds 1 and 2 (docs/design/onboarding.md).

Monte Carlo over simulated players: sessions per day, energy, coins, Sunseeds, shards and
levels, with a win chance from the bot's measured curve (win rate vs team power / the stage's
recommended power). Numbers marked DESIGN are proposals in the doc; the rest are read from
data/economy/*.tres so the sim follows the game.

    python3 tools/pacing/onboarding_sim.py            # summary
    python3 tools/pacing/onboarding_sim.py --trace    # one median player, run by run
"""
import math, random, re, statistics, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

def tres(path, key):
    text = (ROOT / path).read_text()
    m = re.search(rf"^{key} = (.+)$", text, re.M)
    v = m.group(1)
    if v.startswith("Array"):
        return [float(x) for x in re.findall(r"[-\d.]+", v.split("(", 1)[1])]
    return float(v)

CAPS = tres("data/economy/progression.tres", "level_caps")
COST_BASE = tres("data/economy/progression.tres", "level_cost_base")
COST_GROW = tres("data/economy/progression.tres", "level_cost_growth")
DPL = tres("data/economy/progression.tres", "damage_per_level")
STAR_COST = tres("data/economy/progression.tres", "star_costs")
STAR_DMG = tres("data/economy/progression.tres", "star_damage")
CPW = tres("data/economy/progression.tres", "coins_per_wave")
WIN_BONUS = tres("data/economy/progression.tres", "coins_win_bonus")
EVO_LV = tres("data/economy/evolution.tres", "form_levels")
EVO_SEED = tres("data/economy/evolution.tres", "sunseed_cost")
EVO_STAR = tres("data/economy/evolution.tres", "star_gate")
E_MAX = tres("data/economy/energy.tres", "max_energy")
E_MIN = tres("data/economy/energy.tres", "regen_minutes")

# DESIGN: recommended team level per stage, W1 then W2 (index 0 = stage 1-1).
REC = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10,  11, 12, 13, 14, 15, 16, 17, 18, 19, 20]
RANK = [0, 0, 0, 0, 1, 0, 0, 0, 0, 2] * 2           # 1 = mini boss, 2 = world boss
COIN_GROWTH = 0.03      # DESIGN: run coins x (1 + growth * stage index)
FIRST_CLEAR_COINS = 50 # DESIGN: extra coins on a first clear, x the same growth
# Owner 2026-12-05: stages give no Sunseeds or shards. Early ones come from the beginner login
# gift (data/economy/login.tres): login day -> (Sunseeds, {starter slot: shards}).
LOGIN = {1: (10, {0: 10}), 2: (10, {1: 10}), 3: (10, {2: 10}), 6: (10, {})}
TREAT_BASE, TREAT_GROWTH = 1.0, 1.0   # DESIGN: Treats for one level = round(base * L^growth)
TREATS_PER_WAVE = 1      # DESIGN: Treats per wave cleared, x (1 + growth * stage index)
FIRST_CLEAR_TREATS = 5   # DESIGN
FREE_FIRST_W1 = True      # DESIGN: first clears in World 1 cost no energy
LEVEL_UP_AFTER = 2        # DESIGN: level up unlocks once this many stages are cleared (1-2)

def team_size(stage): return 2 if stage < 4 else 3   # story: Dewdrop 1-1..1-4, Sparkbug from 1-5
# Bot curve (tests/bot_runs.gd, w1_s5, 40 runs per level, 2026-12-05): logistic in
# ln(team power / stage power). Slope fitted from lv1 22 %, lv4 42 %, lv7 52 %, lv10 82 %.
SLOPE = 7.4
BOSS_OFFSET = -0.3     # a boss stage plays a little harder at the same power
TRY_IF = 0.3          # a player tries the next stage when its win chance is at least this
PLAYERS = {            # sessions per day (hour of day), runs a session lasts
    "casual": ([9, 13, 21], 6),
    "engaged": ([8, 11, 14, 17, 20, 23], 8),
}

def level_cost(lv): return round(COST_BASE * lv ** COST_GROW)
def treat_cost(lv): return round(TREAT_BASE * lv ** TREAT_GROWTH)
def power(lv, stars): return (1 + DPL * (lv - 1)) * (1 + STAR_DMG[stars - 1])

def win_chance(team, stage, skill):
    team = team[:team_size(stage)]   # a guest fights at the team's top level
    top = max(b["lv"] for b in team)
    p_team = statistics.mean(power(top if i > 0 and stage in (0, 4) else b["lv"], b["stars"]) for i, b in enumerate(team))
    x = skill + SLOPE * math.log(p_team / power(REC[stage], 1))
    x += BOSS_OFFSET if RANK[stage] else 0.0
    return 1 / (1 + math.exp(-x))

def coins_for(stage, won, waves):
    m = 1 + COIN_GROWTH * stage
    return round((waves * CPW + (WIN_BONUS if won else 0)) * m)

def play(kind, seed, trace=False):
    rng = random.Random(seed)
    hours, per_session = PLAYERS[kind]
    skill = rng.gauss(0.6, 0.4)          # 0 = plays like the bot; humans aim better
    team = [{"lv": 1, "stars": 1, "form": 1, "shards": 0} for _ in range(3)]
    coins = seeds = treats = 0
    cleared = 0                          # stages cleared, in order
    energy, last_h = E_MAX, hours[0]
    done = {}
    for day in range(1, 15):
        got = LOGIN.get(day, (0, {}))
        seeds += got[0]
        for slot, n in got[1].items():
            team[slot]["shards"] += n
        for h in hours:
            t = (day - 1) * 24 + h
            energy = min(E_MAX, energy + (t - last_h) * 60 / E_MIN)
            last_h = t
            for _ in range(per_session):
                if cleared >= 20 or energy < 1:
                    break
                nxt = cleared
                stage = nxt if win_chance(team, nxt, skill) >= TRY_IF or cleared == 0 else cleared - 1
                p = win_chance(team, stage, skill)
                won = rng.random() < p
                waves = 5 if won else rng.randint(1, 4)
                coins += coins_for(stage, won, waves)
                treats += round(waves * TREATS_PER_WAVE * (1 + COIN_GROWTH * stage))
                if won:
                    if not (FREE_FIRST_W1 and stage == cleared and stage < 10):
                        energy -= 1
                    if stage == cleared:
                        cleared += 1
                        coins += round(FIRST_CLEAR_COINS * (1 + COIN_GROWTH * stage))
                        treats += FIRST_CLEAR_TREATS
                        if cleared in (10, 20):
                            done[cleared] = day
                # Spend: stars, evolve, then level the lowest beast.
                for b in team:
                    while b["stars"] < 5 and b["shards"] >= STAR_COST[b["stars"] - 1]:
                        b["shards"] -= STAR_COST[b["stars"] - 1]; b["stars"] += 1
                    f = b["form"]
                    if f < 3 and b["lv"] >= EVO_LV[f] and b["stars"] >= EVO_STAR[f] and seeds >= EVO_SEED[f]:
                        seeds -= EVO_SEED[f]; b["form"] += 1
                while cleared >= LEVEL_UP_AFTER:
                    owned = team[:1 if cleared < 1 else 2 if cleared < 5 else 3]
                    b = min(owned, key=lambda x: x["lv"])
                    if b["lv"] >= CAPS[b["form"] - 1] or coins < level_cost(b["lv"]) or treats < treat_cost(b["lv"]):
                        break
                    coins -= level_cost(b["lv"]); treats -= treat_cost(b["lv"]); b["lv"] += 1
                if trace:
                    print(f"day {day} {h:2d}h  stage {stage + 1:2d} p={p:.2f} {'WIN ' if won else 'loss'}"
                          f"  cleared {cleared:2d}  lv {[b['lv'] for b in team]} forms {[b['form'] for b in team]}"
                          f"  coins {coins} seeds {seeds} energy {energy:.1f}")
    return done

def main():
    trace = "--trace" in sys.argv
    for kind in PLAYERS:
        if trace:
            print(f"--- {kind}"); play(kind, 7, True); continue
        res = [play(kind, s) for s in range(2000)]
        for w, n in ((1, 10), (2, 20)):
            # day = the calendar day of the player's first session
            days = sorted(r.get(n, 99) for r in res)
            print(f"{kind:8s} World {w} cleared: median day {days[1000]}, fastest 10% day {days[200]},"
                  f" slowest 10% day {days[1800]}")

if __name__ == "__main__":
    main()
