# Fire chapter prototype

Status: **draft for the owner's review** (2026-12-06). No code yet. After the owner's yes and
an `egm-lite` review, this becomes the build plan. Parent: `docs/design/incremental_pivot.md`.

**Question it answers:** is it fun to lose, upgrade and retry the same chapter for 30 minutes
until the boss falls?

## 1. Scope

In:
- One chapter: Fire, about 15 waves and the chapter boss, on a widescreen 1280×720 screen.
- One beast: Emberhorn, using today's fox sprite as a stand-in (no new art yet).
- Auto-launch with an aimed-launch bonus, the fence bounce, Emberhorn's burn and Flare Burst skill.
- Valor, a defeat/victory screen and the upgrade screen, saved between sessions.

Out (later steps): other worlds and beasts, new art, story scenes, the hub, Steam features,
sound beyond the current effects.

## 2. One attempt

- The arena is today's battle in the middle of the widescreen view. Side panels show the
  wave number, fence HP, Valor earned this attempt and the beast's skill meter.
- Emberhorn launches on its own every few seconds. Clicking or dragging aims the next launch,
  and an aimed launch deals ×1.5 damage (shown with a gold trail).
- Waves come one after another. Monsters that reach the fence hurt it. Fence HP at 0: defeat.
- Wave 16 is the chapter boss (Shadow-corrupted fire beast, using an existing boss as a
  stand-in). It must be beaten within a time limit, or it breaks the fence.
- Every wave reached pays Valor, and so does damage dealt to the boss.

## 3. Between attempts

- **Results:** waves reached, best wave so far, Valor earned (counts up). Buttons: Upgrades,
  Retry.
- **Upgrade screen:** a grid of cards. Each card shows its level, effect, next cost, and a
  one-line "next level" preview. Costs grow per level (cost × growth^level).

| Upgrade | Effect per level | First cost | Growth | Max |
|---|---|---|---|---|
| Sharp Claws | +25 % damage | 8 | ×1.35 | 30 |
| Quick Launch | +12 % launch rate | 12 | ×1.55 | 10 |
| Extra Fence Bounce | +1 fence bounce | 60 | ×3 | 3 |
| Faster Skill | Flare Burst charges faster | 35 | ×2 | 4 |
| Stone Fence | +20 % fence HP | 10 | ×1.45 | 20 |
| Valor Gain | +15 % Valor | 20 | ×1.6 | 10 |
| Steady Aim | +15 % of auto launches get the aim bonus | 30 | ×2.2 | 3 |
| Evolve: Form 2 | Emberhorn evolves: ×1.6 damage and burn spreads | 400 | - | 1 |

## 4. Pacing

`python3 tools/pacing/chapter_sim.py` (numbers in `tools/pacing/fire_chapter.json`) plays a
greedy player. Today's tuning:

| Attempt | Reached | Total minutes | Notes |
|---|---|---|---|
| 1 | wave 9 | 3 | buys Claws ×3, Fence, Launch |
| 3 | wave 15 | 11 | |
| 4 | boss | 15 | first look at the boss |
| 6 | boss | 24 | buys Evolve: Form 2 |
| 9 | **boss down** | **35** | target: attempts 6-10, 30-60 min |

The model is rough. The bot will play the real game with each upgrade level to check it.

## 5. Build plan (after the yes)

| Step | Files |
|---|---|
| Widescreen project settings and a chapter scene around the arena | `project.godot`, `scenes/chapter/` |
| Chapter data: waves, boss, Valor per wave; upgrade data | `data/chapters/fire.tres`, `data/meta_upgrades/*.tres`, new `ChapterData`, `MetaUpgradeData` in `systems/` |
| Auto-launch with the aim bonus | `scenes/run/run.gd` (reuse launch and aiming) |
| Valor, upgrade levels in the save (save v3) | `systems/game_data.gd` |
| Results and upgrade screens | `scenes/chapter/` |
| Tests: costs, Valor, save, auto-launch, a bot attempt | `tests/test_runner.gd` |

Rough effort: 2-4 sessions. No PixelLab cost.

## 6. Decisions for the owner

1. The meta currency's name: **Valor** (proposal; Booster Pack Heroes calls theirs Mastery,
   so we avoid that word).
2. Chapter length: about 15 waves and the boss.
3. Aim bonus ×1.5, auto-launch on from the start.
