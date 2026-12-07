#!/usr/bin/env python3
"""Writes data/tree/<world>/<id>.tres from the pacing model (fire_chapter_prototype.md §4).

The JSON holds names, costs, levels and requirements; EFFECTS below is what each built node
does in the game (modifier key -> amount per level). Usage: python3 tools/pacing/make_tree.py
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EFFECTS = {
    "b_horns": {"damage_pct": 0.2}, "b_burn": {"burn_pct": 0.25}, "b_crit": {"double_hit": 0.05},
    "b_shadow": {"elite_damage": 0.15}, "b_wild": {"fire_spread": 1}, "b_evolve": {"form": 1},
    "l_legs": {"launch_speed_bonus": 0.1}, "l_auto": {"auto_launch": 1}, "l_rate": {"auto_wait_cut": 0.1},
    "l_bounce": {"bounce_speedup": 0.06}, "l_rebound": {"bounces": 1}, "l_eye": {"aim_bonus": 0.25},
    "l_keen": {"aim_bonus": 0.08}, "l_twin": {"twin_launch": 1},
    "h_hp": {"heart_hp_pct": 0.2}, "h_arc": {"ward": 1}, "h_thick": {"ward_hp_pct": 0.2},
    "h_glow": {"heart_heal": 0.02}, "h_last": {"last_ember": 1},
    "s_flare": {"skill": 1}, "s_power": {"skill_damage_pct": 0.2}, "s_boss": {"skill_boss": 1},
    "v_gain": {"valor": 0.15}, "v_waves": {"kill_valor": 0.08},
    "c_untouched": {"damage_pct": 0.1}, "c_sharp": {"aim_bonus": 0.15}, "c_ricochet": {"damage_pct": 0.1},
    "c_brave": {"valor": 0.2}, "c_swift": {"launch_rate": 0.1},
}
# Challenge goals: goal, goal_count, goal_wave, goal_time.
GOALS = {
    "c_untouched": ("unhurt", 8, 0, 0.0), "c_sharp": ("aimed_hits", 20, 0, 0.0),
    "c_ricochet": ("launch_bounces", 10, 0, 0.0), "c_flare": ("skills", 5, 0, 0.0),
    "c_brave": ("reach_boss", 0, 0, 0.0), "c_swift": ("swift", 0, 10, 180.0),
}
NEEDS_WAVE = {"b_evolve": 12}


def tres(k, n):
    text = n["text"].replace("KEYSTONE: ", "").replace("goal: ", "")
    reqs = ", ".join(f'&"{r}"' for r in n["requires"])
    fx = ", ".join(f'&"{a}": {float(b)}' for a, b in EFFECTS.get(k, {}).items())
    lines = [
        '[gd_resource type="Resource" script_class="TreeNodeData" format=3]', "",
        '[ext_resource type="Script" path="res://systems/tree_node_data.gd" id="1_tn"]', "",
        "[resource]", 'script = ExtResource("1_tn")', f'id = &"{k}"',
        f'display_name = "{n["name"]}"', f'branch = &"{"challenge" if k in GOALS else n["branch"]}"',
        f'text = "{text}"', f'max_level = {n["max"]}', f'cost = {float(n["cost"])}',
        f'growth = {float(n["growth"])}', f"requires = Array[StringName]([{reqs}])",
        f"needs_wave = {NEEDS_WAVE.get(k, 0)}", f'keystone = {"true" if n["text"].startswith("KEYSTONE") else "false"}',
        f'built = {"true" if n.get("built", True) else "false"}', "effects = {" + fx + "}",
    ]
    if k in GOALS:
        g = GOALS[k]
        lines += [f'goal = &"{g[0]}"', f"goal_count = {g[1]}", f"goal_wave = {g[2]}", f"goal_time = {g[3]}"]
    return "\n".join(lines) + "\n"


def main():
    cfg = json.loads((ROOT / "tools/pacing/fire_chapter.json").read_text())
    out = ROOT / "data/tree/fire"
    out.mkdir(parents=True, exist_ok=True)
    for k, n in cfg["nodes"].items():
        if n.get("built", True) and k not in EFFECTS:
            raise SystemExit(f"{k} is built but has no game effect in EFFECTS")
        (out / f"{k}.tres").write_text(tres(k, n))
    print("wrote", len(cfg["nodes"]), "nodes to", out.relative_to(ROOT))


if __name__ == "__main__":
    main()
