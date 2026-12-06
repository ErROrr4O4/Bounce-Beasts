# Fire chapter prototype

Status: **draft for the owner's review** (v2, 2026-12-06). No code yet. After the owner's yes
and an `egm-lite` review, this becomes the build plan. Parent: `docs/design/incremental_pivot.md`.

**Question it answers:** is it fun to lose, grow the upgrade tree and retry the same chapter
until the boss falls?

## 1. Scope

In:
- One chapter: Fire, 15 waves and the chapter boss, on a widescreen 1280×720 screen.
- One beast: Emberhorn, using today's fox sprite as a stand-in (no new art yet).
- The **Ember Heart** at the bottom of the arena, guarded by its ward.
- Manual aiming at the start; Auto-Launch and the aim bonus are upgrades.
- Valor, a results screen and the **Fire upgrade tree** (45 nodes), saved between sessions.

Out (later steps): other worlds and beasts, new art, story scenes, the global Horn tree, the
hub, Steam features, sound beyond the current effects.

## 2. One attempt

- The arena is today's battle in the middle of the widescreen view. Side panels show the
  wave number, the Heart's HP, Valor earned this attempt and the skill meter.
- **The Elemental Heart** (here the Ember Heart) sits below the defence line. A glowing
  **ward** in front of it is what the beast bounces off on its way home (today's fence bounce,
  same rules: counts as a wall bounce). Monsters that reach the ward hurt the Heart. Heart
  HP at 0: defeat.
- At first the player aims and releases every launch, as in the mobile game. **Auto-Launch**
  (a cheap node, bought around attempt 3) makes Emberhorn launch by itself; clicking still aims
  the next launch. **Hunter's Eye** makes aimed launches stronger, so active play stays worth it.
- Wave 16 is the chapter boss (a Shadow-corrupted fire beast, an existing boss as stand-in).
  It must be beaten within a time limit, or it breaks the Heart.
- Every wave reached pays Valor, and so does damage dealt to the boss.

## 3. Between attempts

- **Results:** waves reached, best wave so far, Valor earned (counts up), any challenge
  completed. Buttons: Upgrade tree, Retry.
- **Upgrade tree:** the Ember Heart in the centre, five branches around it and challenge nodes
  at the edges. Buying a node reveals its neighbours (their names show; their effects show
  once they can be bought). Nodes with levels grow in cost per level (cost × growth^level).
  ★ marks a **keystone**: one level, it adds a new mechanic rather than a number.
- **Challenge nodes** show their goal while locked. Meeting the goal in an attempt makes the
  node buyable.

## 4. The Fire tree (45 nodes)

Patterns taken from the research (Booster Pack Heroes, BALL x PIT, Sir, We Have an Orc
Problem, Nodebuster's reviews), never their content:
- One tree, cheap number nodes near the centre, a keystone every few nodes in each branch.
- Fewer nodes than Booster Pack Heroes (500+), each one felt in play: Nodebuster's players
  asked for fewer, more meaningful upgrades.
- Hero-changing nodes (evolve) and quests in the tree (our challenges).
- Branches connect: Steady Aim needs both Hunter's Eye and Auto-Launch; Twin Launch needs
  Quick Return and Springy Hide.

**Beast (Emberhorn)**

| Node | Does | Levels | First cost | Needs |
|---|---|---|---|---|
| Sharp Horns | +20% damage | 12 | 8 | - |
| Hot Hooves | burn deals +25% more | 6 | 15 | Sharp Horns |
| Lucky Horn | +5% chance of a double hit | 5 | 20 | Sharp Horns |
| Blazing Charge | the first launch of each wave hits x3 | 3 | 40 | Lucky Horn |
| Shadow Burner | +15% damage to corrupted elites | 5 | 35 | Hot Hooves |
| **Wildfire** ★ | burning monsters spread fire when they die | 1 | 90 | Hot Hooves |
| **Evolve: Form 2** ★ | Emberhorn evolves | 1 | 300 | Wildfire; wave 12 reached |
| Magma Horns | Form 2: horns leave magma pools | 5 | 80 | Evolve: Form 2 |

**Launch**

| Node | Does | Levels | First cost | Needs |
|---|---|---|---|---|
| Strong Legs | +10% launch speed | 8 | 10 | - |
| **Auto-Launch** ★ | Emberhorn launches by itself; you can still aim | 1 | 25 | Strong Legs |
| Quick Return | +8% launch rate | 10 | 18 | Auto-Launch |
| Springy Hide | +1 bounce per launch | 5 | 22 | Strong Legs |
| **Hunter's Eye** ★ | aimed launches deal x1.25 | 1 | 30 | Strong Legs |
| Keen Eye | +8% aim bonus | 5 | 25 | Hunter's Eye |
| Steady Aim | +10% of auto launches count as aimed | 4 | 40 | Hunter's Eye, Auto-Launch |
| Wall Runner | +5% damage per wall bounce | 5 | 30 | Springy Hide |
| **Twin Launch** ★ | every 5th launch fires two Emberhorn shots | 1 | 150 | Quick Return, Springy Hide |
| Ember Trail | flying Emberhorn leaves a fire trail | 3 | 90 | Twin Launch |

**Heart**

| Node | Does | Levels | First cost | Needs |
|---|---|---|---|---|
| Ember Heart | +20% Heart HP | 15 | 10 | - |
| Ward Bounce | +1 bounce off the ward before going home | 3 | 50 | Ember Heart |
| Heart Glow | the Heart heals 2% after each wave | 5 | 25 | Ember Heart |
| Heat Haze | monsters near the Heart are 5% slower | 5 | 30 | Ember Heart |
| Burning Ward | monsters that touch the ward catch fire | 5 | 40 | Ward Bounce |
| **Ward Flare** ★ | each ward bounce bursts into flame | 1 | 120 | Burning Ward |
| **Last Ember** ★ | once per attempt the Heart survives a breaking blow | 1 | 100 | Heart Glow |
| Ember Roots | the Heart takes 20% less damage from bosses | 3 | 60 | Heat Haze |

**Skill (Flare Burst)**

| Node | Does | Levels | First cost | Needs |
|---|---|---|---|---|
| **Flare Burst** ★ | unlocks Emberhorn's skill | 1 | 20 | - |
| Quick Spark | the skill needs 1 hit less to charge | 4 | 30 | Flare Burst |
| Bigger Flare | +20% skill damage | 8 | 20 | Flare Burst |
| Wide Flare | +15% skill radius | 3 | 40 | Bigger Flare |
| Afterglow | the skill leaves burning ground | 3 | 50 | Wide Flare |
| **Heart of Flame** ★ | the skill deals x2 to bosses | 1 | 110 | Bigger Flare |
| **Overcharge** ★ | the meter can hold a second charge | 1 | 160 | Quick Spark |

**Valor**

| Node | Does | Levels | First cost | Needs |
|---|---|---|---|---|
| Valor | +15% Valor | 10 | 20 | - |
| Brave Waves | +8% Valor from waves | 5 | 25 | Valor |
| Lucky Embers | 5% of kills drop double Valor | 5 | 30 | Valor |
| Boss Bounty | +25% Valor from boss damage | 4 | 40 | Brave Waves |
| **New Record** ★ | passing your best wave pays x3 for that wave | 1 | 70 | Brave Waves |
| **Ember Market** ★ | every Fire node costs 10% less | 1 | 200 | Lucky Embers |

**Challenges (goal first, then buy)**

| Node | Does | Levels | First cost | Needs |
|---|---|---|---|---|
| Untouched | reach wave 8 with no Heart damage → +10% damage | 1 | 40 | - |
| Sharpshooter | 20 aimed hits in one attempt → +15% aim bonus | 1 | 40 | Hunter's Eye |
| Ricochet | one launch with 10 bounces → +10% damage | 1 | 50 | Springy Hide |
| Flare Master | 5 skills in one attempt → +8% damage | 1 | 60 | Flare Burst |
| Face the Boss | reach the chapter boss → +20% Valor | 1 | 60 | - |
| Swift | clear waves 1-10 in under 3 minutes → +10% launch rate | 1 | 80 | Auto-Launch |

Each world gets its own tree for its hero, redesigned for its element (lightning nodes in the
Air tree). Nodes not bought before the boss falls stay buyable: the Shadow world uses all four
heroes, so their trees matter again there. A small global **Horn tree**, paid for by chapter
bosses, carries across worlds (designed with world 2).

## 5. Pacing

`python3 tools/pacing/chapter_sim.py` reads `tools/pacing/fire_chapter.json` (the tree above
and the wave numbers) and plays a greedy player who buys Auto-Launch as soon as it opens:

```
try      wave   min  total  valor  bought
  1         7   2.1    2.5     36  b_horns, b_horns, h_hp
  2         9   2.6    5.4     57  b_horns, s_flare, b_horns
  3        11   2.9    8.6     86  h_hp, l_legs, l_auto, l_eye, b_burn
  4        13   3.3   12.3    127  l_rate, b_horns, h_hp, c_sharp, l_legs
  5        14   3.4   16.1    152  l_rate, l_keen, b_horns, v_gain, h_hp
  6      boss   4.3   20.7    249  b_wild, b_burn, l_rate, h_ward, l_legs, l_keen
  7      boss   4.0   25.0    270  h_hp, l_bounce, b_horns, v_gain, l_rate, b_crit, b_burn
  8      boss   3.8   29.2    321  b_evolve, v_waves
  9      boss   3.5   33.0    386  l_twin, c_swift, h_hp, l_legs, l_keen
 10      boss   3.2   36.5    430  b_horns, c_untouched, c_brave, l_bounce, l_rate, v_gain, h_glow, s_power, b_crit
 11 BOSS DOWN   3.0   39.9    565  h_last, h_hp, c_ricochet, s_boss, b_burn, l_keen, l_legs, b_shadow
nodes owned at the end: 27 of 45; levels: {'b_horns': 8, 'b_burn': 4, 'b_crit': 2, 'b_shadow': 1, 'b_wild': 1, 'b_evolve': 1, 'l_legs': 5, 'l_auto': 1, 'l_rate': 5, 'l_bounce': 2, 'l_eye': 1, 'l_keen': 4, 'l_twin': 1, 'h_hp': 7, 'h_ward': 1, 'h_glow': 1, 'h_last': 1, 's_flare': 1, 's_power': 1, 's_boss': 1, 'v_gain': 3, 'v_waves': 1, 'c_untouched': 1, 'c_sharp': 1, 'c_ricochet': 1, 'c_brave': 1, 'c_swift': 1}
first win: attempt 11, 40 min  (target 6-12 attempts, 35-70 min) -> OK
```

First win on attempt 11 after about 40 minutes, with 27 of 45 nodes owned (target 6-12
attempts, 35-70 minutes). The model is rough; the bot will play the real game to check it.

## 6. Build plan (after the yes)

| Step | Files |
|---|---|
| Widescreen project settings and a chapter scene around the arena | `project.godot`, `scenes/chapter/` |
| Ember Heart and ward (the fence renamed and redrawn as a greybox ward) | `scenes/run/run.gd`, `scenes/run/creature_ball.gd` |
| Chapter data (waves, boss, Valor), tree node data | `data/chapters/fire.tres`, `data/tree/fire/*.tres`, new `ChapterData`, `TreeNodeData` in `systems/` |
| Manual aim first, Auto-Launch and aim bonus as node effects | `scenes/run/run.gd` |
| Valor, node levels and challenge progress in the save (save v3) | `systems/game_data.gd` |
| Results screen and tree screen | `scenes/chapter/` |
| Tests: costs, requirements, challenges, Valor, save, auto-launch, a bot attempt | `tests/test_runner.gd` |

Rough effort: 3-4 sessions. No PixelLab cost.
