# Stages: 10 per world (built 2026-12-04)

Owner asked (2026-12-04) for 10 stages per world on a scrolling map, a mini boss on stage 5 and
the world's final boss on stage 10. Each stage is 5 waves (`data/stages/w<world>_s<n>.tres` →
`*_run.tres` → `data/waves/w<world>/`). Stages without a boss end on a bigger "Final Wave".
`StageData.boss_rank`: 1 = mini boss (stage 5), 2 = world boss (stage 10); the map and
pre-battle badge it.

**Difficulty ramp (my choice, tell the owner):** bot win rate with the starter squad (Emberkit,
Dewdrop, Sparkbug at Form 1) of about 45-60 % on stages 1-2, 33-45 % on 3-4 and 25-33 % on
5-10. Levels and evolution (Phase 3) will make later stages easier for a real player; retune
then. The last trim per stage is `RunConfig.hp_scale` (multiplies every monster's HP) after the
mix is right. Bot: `godot --headless --path . --fixed-fps 60 --script res://tests/bot_runs.gd -- 100 stage=w1_s4`.

## World 1: Sunny Meadow (Gloomlet walker, Murkbat dodger, Shadebeetle tank)

| # | Stage | Teaches / test | Waves (main monsters) | Ends with |
|---|---|---|---|---|
| 1 | Meadow Edge | Basics: aim, walls | Gloomlets only, rising | Final wave |
| 2 | Bramble Path | **Murkbat** (dodger): bank off walls | 2 bats walk in first, then mixes | Final wave |
| 3 | Windmill Farm | Bounce chains through a flock | bats, tighter spacing | Final wave |
| 4 | Old Bridge | **Shadebeetle** (tank): burn, focus fire | 2 beetles walk in first, then mixes | Final wave |
| 5 | Brood Hollow | Priority targets | gloomlets, bats, beetles | **Mini boss: Broodmother** (hatches 2 Gloomlets every 10 s, 1 s ring telegraph) |
| 6 | Flower Fields | Swarm: many small monsters close together | 12-20 gloomlets per wave | Final wave |
| 7 | Bat Cliffs | Dodgers en masse | mostly bats | Final wave + 3 beetles |
| 8 | Beetle Rise | Tanks en masse | mostly beetles | Final wave |
| 9 | Gloomwood Gate | Everything at once | all three mixed | Final wave |
| 10 | Gloom Tower | The original balanced run (`data/run/run_config.tres`) | 8/12/16/20 + 10 | **World boss: Gloom King** |

## World 2: Mushroom Forest (see `world_2.md` for the new monsters)

| # | Stage | Teaches / test | Ends with |
|---|---|---|---|
| 1 | Spore Hollow | **Puffcap** (splitter) | Final wave |
| 2 | Capstone Path | **Shellcap** (shield from below): wall shots | Final wave |
| 3 | Hopping Glade | **Hopspore** (hops; landing marker) | Final wave |
| 4 | Glowing Stream | Splitters + shields + bats | Final wave |
| 5 | Puffcap Grove | Save a strong shot for the pieces | **Mini boss: Big Puffcap** (splits into 4 Puffcaps) |
| 6 | Fairy Ring | Hit hoppers while they crouch | Final wave |
| 7 | Root Tunnels | Shields with bats overhead | Final wave |
| 8 | Shellback Den | A **Big Shellcap** elite walks in first in the last wave | Final wave |
| 9 | Spore Gate | Everything at once | Final wave |
| 10 | Rotcap's Ring | The old W2-3 stage | **World boss: Old Rotcap** (summons, cap shield) |

## Balance (bot, starter squad, 2026-12-04)

Win rate from the last bot pass of each stage (100 runs unless noted) and its `hp_scale`.
Bot win rates move ±5-10 points between 60-run batches, so read them as bands.

| Stage | W1 win | W1 hp_scale | W2 win | W2 hp_scale |
|---|---|---|---|---|
| 1 | 56 % | 1.9 | 49 % | 1.4 |
| 2 | 54 % | 1.53 | 53 % (60 runs) | 1.15 |
| 3 | 40 % (60 runs) | 1.35 | 39 % | 1.24 |
| 4 | 35 % (60 runs) | 1.05 | 35 % (60 runs) | 0.94 |
| 5 (mini boss) | 31 % (boss_hp_scale 0.82) | 1.07 | 33 % (boss_hp_scale 0.61) | 0.94 |
| 6 | 32 % | 1.4 | 27 % | 1.01 |
| 7 | 32 % (60 runs) | 1.04 | 29 % | 1.0 |
| 8 | 30 % | 0.86 | 29 % | 1.01 |
| 9 | 27 % | 0.83 | 22 % | 0.805 |
| 10 (world boss) | 31 % (boss_hp_scale 0.72) | 1.0 | 28 % (boss_hp_scale 0.86) | 0.97 |

**Bosses must be beaten (owner 2026-12-04).** A boss that reaches the defence line ends the run in
defeat, even with HP left. Before this, the bot "won" boss stages by surviving the boss's leak (it
killed the World 1 boss in about 1 run in 40). Each boss stage now has `RunConfig.boss_hp_scale`
(boss HP only, on top of `hp_scale`), tuned so the bot wins 25-33 % by a real KO. Try values without
editing files: `bot_runs.gd -- 100 stage=w1_s5 boss_hp=0.8`.

W2-9 is a step function around 0.80: HP rounds to whole points, so 0.80 gave 40 % and 0.81 / 0.805
gave 22 %. Left at 22 % (a hair under the band); fix with the mix (one fewer Murkbat in the last
wave) rather than HP if playtests find it too hard. Stages 1-2 of World 2 sit at ~50 % even
though a player arrives from World 1's 28 % boss: each teaches a new monster, so the dip is
intended.
