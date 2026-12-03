# World 2: Mushroom Forest (draft, 2026-12-03)

Owner picked the theme. World 1 teaches the basics with monsters that only differ in stats and
movement. World 2 is where monsters start doing things: each of its three stages teaches one new
monster behaviour, and the last stage ends with the world's boss. Names are our own.

## Look

A dim, cosy forest floor under giant mushrooms: mossy greens and teal shade, glowing caps in pink,
violet and soft cyan, floating spores. It must stay readable: monsters and creatures pop against a
darker, lower-contrast floor (World 1 is bright and green; World 2 is darker and cooler).

| Biome colour | Value (start) |
|---|---|
| floor / floor_alt | deep moss green-teal |
| edge | dark bark brown |
| haze | faint violet glow |

Background: one painted 360×640 forest-floor image like the meadow (PixelLab, style from `STYLE.md`).

## New monsters (the Gloom has spread into the mushrooms)

| Monster | Archetype | Does | Counter it rewards | Telegraph |
|---|---|---|---|---|
| **Puffcap** | Splitter | On death bursts into 2 small Spore Puffs (low HP, quick) | Area and splits: Budhop, Thornhog, Dewdrop, Emberkit's spread | Cap cracks and swells at low HP |
| **Shellcap** | Shield | Its hard cap faces down: hits from below deal 25% damage; hits from the sides or above deal full damage | Bank shots off walls, pierce: Zipwing, Shadepip, Hootlet | Cap drawn thick on the bottom; a "clink" spark and grey number on a blocked hit |
| **Hopspore** | Disruptor | Every few seconds hops 48 px forward | Priority target; control cancels the hop: Pebblepup, Cometail, Hootlet, Sparkbug | 0.8 s crouch and a ground marker where it will land |
| **Old Rotcap** (boss) | Boss | Every 10 s plants 3 Puffcaps around itself; cap shield like Shellcap | The world's lessons together | 1 s spore ring glows before planting; HP shown in numbers |

Control rule: Hopspore's hop is cancelled by a stun or knockback, through the control meter
(`Enemy.can_control()`), so the control limit still applies.

## Stages

```
Stage W2-1 "Spore Hollow"        teaches: monsters that split when they die
Waves: 1 gloomlet x10 | 2 gloomlet x6 + puffcap x2 (alone first) | 3 puffcap x10 | 4 puffcap + murkbat
       | 5 boss: Big Puffcap (splits into 4 Puffcaps)
Loss hint: "Puffcaps burst into spores - creatures with area hits clean them up."

Stage W2-2 "Capstone Path"       teaches: shielded monsters (bank shots)
Waves: 1 puffcap x8 | 2 shellcap x2 alone, then gloomlets | 3 shellcap x8 + gloomlets | 4 shellcap + puffcap
       | 5 boss: Big Shellcap
Loss hint: "Shellcaps block hits from below - bounce off a wall to hit their side."

Stage W2-3 "Rotcap's Ring"       teaches: hoppers that jump the line, then everything
Waves: 1 hopspore x3 alone, then gloomlets | 2 hopspore + puffcap | 3 shellcap + hopspore | 4 all three
       | 5 boss: Old Rotcap
Loss hint: "Hopspores crouch before they jump - hit them first."
```

World 2 is tuned for the same fresh squad (bot 25-33% per stage) until save and levels exist
(Phase 3); then it is retuned for the levels `progression.md` expects. Every stage must stay in
band with each starter squad, so no stage needs one particular creature.

## Code needed

- `WaveData` gets a monster mix (several monster types with counts) instead of one monster.
- `MonsterData` gets behaviour fields in data: `split_into` + `split_count`, `shield_dir` +
  `shield_mult`, `hop_every` + `hop_distance` + `hop_warning`, and a boss `summon` rule.
- World select on the stage path (World 1 / World 2 tabs). Without save, World 2 is open for
  playtesting; with save (Phase 3) it unlocks after World 1.
- Tests for each behaviour (split count, shield from below vs side, hop telegraph then hop, hop
  cancelled by control, boss summons), bot runs per stage.

## Art plan and budget

| Piece | Generations (≈) |
|---|---|
| Background (candidates + pick) | 10-20 |
| Puffcap, Shellcap, Hopspore, Old Rotcap: still candidates + idle + hit each | ≈ 12 each = 48 |
| Spore Puff (small) | reuse a shrunk Puffcap, or ≈ 12 |
| Death poofs | code-made with pixelfx, 0 |
| **Total** | **≈ 60-80** (of ≈ 850 left) |

Order: code and greybox first (monsters as coloured shapes, playable and bot-tuned), then art
candidates for the owner to pick, as with batch 2.
