---
name: stage-wave-design
description: >
  Designs Bounce Beasts' stages, waves, monster archetypes, side modes and how a creature's forms
  and roles change play: teaching one mechanic per stage, wave escalation and boss telegraphs,
  "disruptor" monsters that punish one-note squads, squad roles and relay links, readable status
  effects, and fast retry after a loss. Use when adding or tuning a world's stages, a wave or
  monster (`data/waves/`, `data/monsters/`), a boss, a side mode (endless tide, hard modes, a
  weekly rule), or what Form 2/3 of a creature adds. Not for run structure and upgrades in general
  (`roguelike`), out-of-run screens (`mobile-meta-ui`), rewards and currencies (`gacha-economy`)
  or balance by hand without the bot (always run `tests/bot_runs.gd`).
---

# Stage and wave design (Bounce Beasts)

A run is 5 waves and a boss in 3-5 minutes; a world is a set of such stages. Players aim one
creature at a time, so the design levers are **what the monsters do**, **what each creature's
ability and form adds**, and **how clearly the board shows it**. Ideas from other games are
patterns only; every monster, mode and name here is our own.

Every monster is a new design per world: the kinds live in `docs/design/monster_roster.md`.

## When to use

- New stage, wave, monster, boss or world; a side mode; a Heroic/Nightmare tier.
- Deciding what a creature's Form 2 and Form 3 add, or a relay link between creatures.
- A stage that feels samey, unfair, too long, or that a loss leaves players stuck on.

## Workflow

1. **Write the stage card first** (template below): the one new thing it teaches, its monster
   mix, its boss rule, the reward preview players see before starting.
2. **Teach one thing per stage.** Stage 1 of a world uses only monsters players know plus *one*
   new archetype or hazard, shown early in a low-pressure wave. No text walls: the board teaches
   (the new monster walks in alone first).
3. **Build waves from archetypes** (table below), all as data: a `WaveData` per wave,
   `MonsterData` per monster. Behaviour new to the code gets a field in data, a test, and a
   placeholder look before art.
4. **Escalate by mix, then numbers.** Wave n+1 adds a second archetype or tightens spacing before
   it raises HP. The boss wave tests the stage's lesson.
5. **Run the bot** (`godot --headless --path . --fixed-fps 60 --script res://tests/bot_runs.gd -- 100`):
   World 1 target win rate 25-33 % for a fresh squad; later worlds and hard modes are tuned for
   the squad level the progression doc expects at that point, never "needs a paid creature".
6. **Check readability** in a recorded clip (`tools/clip/`): can a muted viewer tell which monster
   is the threat and why a shot was good?

## Stage card template

```
Stage W1-4 "Bat Swarm"          teaches: monsters that dodge sideways
Waves: 1 cinderling x8 | 2 cinderling x6 + ashwing x3 | 3 ashwing x10 (tight) | 4 mix + magmaback x2
       | 5 boss: Cinder Tyrant (rule: summons 2 cinderlings every 8 s, telegraphed 1 s)
Reward preview: Coins 120, Sunseeds 2 (first clear), Fire Crystals 3
Loss hint: "Ashwings dodge straight shots - bank off the walls."  (points to a skill, not a shop)
```

## Monster archetypes

| Archetype | Does | Counter it rewards | Readability rule |
|---|---|---|---|
| Walker (Cinderling) | Marches straight | Any shot; teaches basics | Baseline silhouette |
| Swarm | Many, low HP, tight spacing | Long bounce chains, splits, spread fire | Small, same colour |
| Dodger (Ashwing) | Wobbles or side-steps | Wall banks, area effects | Visible wind-up before a dodge |
| Tank (Magmaback) | High HP, slow | Burn over time, focus fire, combos | Bigger body, HP bar always shown |
| Shield | Front face blocks damage | Hitting from the side/back via walls | Shield drawn on the blocking side |
| Disruptor | Jumps or blinks past the line, or buffs others | Priority target, zaps, interrupts | Telegraph 0.6-1 s with a ground marker |
| Splitter | Splits into small ones on death | Spread/area to finish the pieces | Cracks before it splits |
| Boss | One stage rule (summons, phases, a shield) | The stage's lesson | Rule telegraphed, HP shown in numbers |

Disruptors exist so one strategy (always aim straight at the front) is never enough. Every
dangerous action is **telegraphed** (wind-up pose, ground marker, flash) and **fair** (the player
has a shot or ability that answers it).

## Creatures: roles, forms, links

- Roles (from `docs/history/mobile/progression.md`): **striker** (raw damage, burn), **splitter**
  (multiplies hits), **controller** (slows, pulls, zaps), **support** (buffs the next launches).
  A stage should reward at least two roles; never one that only one creature can beat.
- **Each form adds a distinct behaviour, not only numbers.** Form 1: the ability. Form 2: a
  utility twist (e.g. burn spreads further, zaps chain once more, droplets slow). Form 3: a relay
  link or small aura that changes how the squad plays together. Stats per form stay inside the
  rarity budget.
- **Sweet spots are visible:** if a shot is better close up, after 5 bounces or off a wall, the
  game says so with feedback (bigger number, colour, sound), not only in a tooltip.
- **Breakpoints on the card:** the creature detail and squad screens show what the next form or
  skill level unlocks, in one line.

## Status effects

Burning, Slowed, Zapped (stunned briefly), Weakened (takes more damage) and similar each get one
colour, one small icon or overlay effect (`data/fx/`) and a fixed max duration in data. At most two shown on
a monster at once; the newest replaces the oldest. They must read at phone size in a muted clip.

**Control limit:** pulls, dazzles, freezes and knockbacks fill a monster's control meter
(`RunConfig.control_limit`); at the limit it shakes them off and is immune for
`control_immunity`, drawn in a dim shadow. Every new control ability must go through
`Enemy.can_control()` / `add_control()`, and must be tested in its worst case (cast again and
again on one monster): a monster must never be pinned.

## Side modes (later phases)

Short modes reuse the run with one rule changed and a fixed budget, so they need no new core
code: **Endless tide** (endless waves, weekly leaderboard, weekly boss rule), **Heroic/Nightmare**
tiers per world (new archetype mixes, not just HP x2), event stages with a twist (fixed squad,
limited launches, a hazard on the board). Each mode states its rule and budget on its start
screen, and a locked mode says how to unlock it.

## Loss and retry

- Retry is one tap from the results screen and the run restarts in under 2 s.
- The defeat screen shows what killed the run (which monster leaked most) and one hint that
  points to play or free progression, never to a purchase.
- Never make a loss cost anything but time (no lost currency, no energy wall in World 1).

## Gotchas

- **HP inflation as the only escalation** makes later stages feel like sponges. Change the mix.
- **Untelegraphed disruptors** feel like cheating; players blame the game, not themselves.
- **A stage only one creature can beat** turns the gacha into a paywall. Check with the bot using
  each starter squad.
- **Balance numbers in code**: every number above lives in `data/` (project rule 1).
- **Tuning without the bot**: one person's feel is not a win rate.

## Related skills

- `roguelike`: run structure, upgrade drafts, meta vs run progression.
- `mobile-meta-ui`: stage select, pre-battle and results screens, locked-mode messages.
- `gacha-economy`: what stages pay out; no pay-to-pass walls.
- `game-feel`, `pixelfx`: telegraphs, status overlays, hit feedback.
- `level-design`: pacing and teaching principles in general.
