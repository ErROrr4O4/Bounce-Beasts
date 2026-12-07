# Theme, squad relay and evolution

Owner-approved direction, 2026-12-03. What sets Bounce Beasts apart from Ball x Pit and
similar bounce games: **the balls are pets you raise**, in a **bright world you heal**, with a
**squad whose order is the strategy**, sold by a **gacha that is fair on purpose**.

## 1. Theme: Meadow guardians vs. the Gloom
- The **Gloom** is a shadowy blight creeping into cozy worlds. Monsters are Gloom critters:
  cool purples and dark blues, glowing eyes, a bit silly rather than scary.
- **Guardians** are everyday meadow animals with one elemental quirk each (Emberkit's tail
  flame, Dewdrop's dew, Sparkbug's spark). Warm colours.
- **Beating a world's boss heals it:** grass regrows, flowers open, colour returns, and the
  world map keeps the healed look. Each biome has a *blighted* and a *healed* palette
  (`data/biomes/`), mostly done in code. A grey world bursting into colour is the core
  muted-clip moment (Phase 2 gate, Phase 4 clips).

## 2. Squad relay (order matters)
Launch order is automatic and follows the squad order the player sets before the run. Each
creature leaves something the next can use, so building a squad means finding the best chain.
Examples (tuning in data, built in Phase 3):
- Emberkit leaves monsters burning; Sparkbug's zap makes a burning monster explode.
- Dewdrop leaves sticky puddles that slow monsters; Emberkit's fire on a puddle makes steam
  that blinds (monsters stop moving briefly).

## 3. Evolution: three forms, three names
Every creature is a **line of three forms**, each with its own name, art and poses.

| Line | Form 1 | Form 2 | Form 3 |
|---|---|---|---|
| Fire fox (`ember_fox`) | Emberkit | Blazetail | Solflare |
| Dew slime (`jelly_slime`) | Dewdrop | Bubblump | Tidalith |
| Spark beetle (`bolt_beetle`) | Sparkbug | Voltshell | Stormhorn |

**What a form changes** (numbers in `data/creatures/*.tres`, rules in
`data/economy/evolution.tres`):
- Form 2: more damage, slightly bigger body, its ability gets stronger.
- Form 3: more again, plus its **relay link** (the bonus it gives or takes in the chain).

**How you evolve** (superseded in detail by `docs/design/progression.md`: evolution now also
needs a star level from shards, with Wild Shards as the free path):
- Creatures gain levels with Coins (earned every run). Form 2 needs level 10, Form 3 level 20.
- Each evolution also costs **Sunseeds**, a new free currency that comes from healing worlds:
  boss clears, first clears and daily quests. Sunseeds are never sold for Gems, so the
  strongest form of every creature is reachable by a free player who plays.
- Duplicates stay separate: they give Shards for **stars** (traits), as in the economy draft.
  Evolution and stars are two axes, so a duplicate is always useful and a free player is never
  stuck at Form 1.
- Evolving is permanent and keeps everything (level, stars). Nothing expires.

Currency table addition (copy into the economy draft when Phase 3 starts):

| Currency | Role | Sources | Sinks |
|---|---|---|---|
| Sunseeds | Evolution only | Boss clears, first clears of a world, daily quests | Form 2 and Form 3 evolutions |

## 4. Art budget (PixelLab)
Per form: still (5) + ready pose (5) + 5 pose animations (5) ≈ 15 generations, so a line is
≈ 45 and a 24-creature Phase 3 cast with 3 forms each is ≈ 1,080. That is most of the current
budget (≈ 1,150 left until 2027-01-02). Options: animate only idle/ready/hit for forms 1-2
(saves ≈ 2 per form), reuse poses via edits, or a higher PixelLab tier before Phase 3.
