# Creature batch 2: 8 new lines (approved 2026-12-03, Form 1 built)

Drafted 2026-12-03. Brings the roster from 3 to 11 lines, covers all 7 elements and all 4 roles,
and follows `progression.md` (rarity buys complexity, not a stat gap) and the run rules (walls
and monsters only, no gravity, no pegs). Every number below is a starting value for `data/`.
Names are our own; check them for trademarks before launch (open item with the Play name check).

## Summary

| # | Line (Form 1 → 2 → 3) | Animal | Element | Role | Rarity |
|---|---|---|---|---|---|
| 1 | Pebblepup → Boulderhound → Quarryfang | Puppy with a stone back | Earth | Controller | Common |
| 2 | Zipwing → Galeswift → Tempestrix | Swallow with a breeze tail | Air | Striker | Common |
| 3 | Glimbun → Lumihare → Aurabbit | Bunny with a glowing tail | Light | Support | Common |
| 4 | Thornhog → Bramblequill → Spinewarden | Hedgehog with thorny quills | Earth | Splitter | Rare |
| 5 | Hootlet → Glimmowl → Lanternhorn | Owlet carrying a firefly lamp | Light | Support | Rare |
| 6 | Shadepip → Duskprowl → Nightveil | Kitten made of shadow (a Gloom critter that turned good) | Shadow | Striker | Epic |
| 7 | Budhop → Lilytoad → Bloomcroak | Toad on a lily pad, blows bubbles | Water | Splitter | Epic |
| 8 | Cometail → Orbitail → Starwhirl | Squirrel with a starry swirl tail | Air | Controller | Legendary |

With the starters (Emberkit fire striker, Dewdrop water splitter, Sparkbug lightning controller):
striker 3, splitter 3, controller 3, support 2; Common 3, Rare 2 (+3 starters), Epic 2,
Legendary 1. Shadepip's "Gloom critter that turned good" ties into the healing theme.

## Abilities

Form 1 is the ability; Form 2 adds a utility twist; Form 3 adds a relay link (what the next
creature in the squad gets). New status effects: **Weakened** (takes +25% damage, 3 s) and
**Dazzled** (stops moving, 0.8 s). Both get one colour and one overlay like Burning.

### 1. Pebblepup (Common, earth controller)
- **Form 1 Heavy Paws:** every hit knocks the monster back 24 px up the board.
- Form 2: a knocked-back monster that hits another monster deals 5 damage to it.
- Form 3 link: monsters it knocked back are Weakened for the next creature.
- Why: buys time against the line; teaches the controller role simply.

### 2. Zipwing (Common, air striker)
- **Form 1 Tailwind:** +1 damage for every wall bounce this launch (caps at +8). The number shown
  on hits grows, so the sweet spot is visible.
- Form 2: after 4 wall bounces it leaves a short wind trail that hits monsters it passes.
- Form 3 link: the next creature launches with 2 wall bounces' worth of bonus already.
- Why: rewards long bank shots, the core skill.

### 3. Glimbun (Common, light support)
- **Form 1 Lucky Glow:** every monster it hits adds 5% damage to the next creature launched
  (caps at +40%). A glow on the next slot shows the stack.
- Form 2: the glow also gives the next creature +1 bounce of speed (launch 10% faster).
- Form 3 link: the strongest support link: the next creature's first hit is a crit (x2).
- Why: the first support; makes launch order matter right away.

### 4. Thornhog (Rare, earth splitter)
- **Form 1 Quill Burst:** on its 5th bounce (wall or monster) it fires 4 quills in an X; each
  quill hits one monster for half its damage.
- Form 2: quills fire on the 5th and the 10th bounce.
- Form 3 link: quills that hit a burning monster spread the burn (pairs with Emberkit).
- Why: a Rare "condition" ability; good against swarms.

### 5. Hootlet (Rare, light support)
- **Form 1 Lamp Flash:** on each wall bounce it flashes; monsters within 40 px are Dazzled.
- Form 2: Dazzled monsters take +20% damage while dazzled.
- Form 3 link: the next creature's wall bounces also flash (smaller, 24 px).
- Why: controller-style support that rewards wall play; answers dodgers (they can't dodge while
  dazzled).

### 6. Shadepip (Epic, shadow striker)
- **Form 1 Phase Pounce:** passes through the first monster it hits each launch (dealing
  damage) and leaves it Weakened, then bounces normally.
- Form 2: passes through the first two monsters.
- Form 3 link: Weakened monsters it leaves also take the next creature's ability effect twice
  (burn ticks, zaps, splits each count double on them).
- Why: Epic "bends a rule" (pierce); reaches the back of the line, answers shield monsters later.

### 7. Budhop (Epic, water splitter)
- **Form 1 Bubble Pop:** every 3rd monster hit blows off a bubble that bounces on its own for
  3 s (like a small creature, 40% damage), then pops for area damage (32 px).
- Form 2: bubbles trap the first monster they hit for 1 s before popping.
- Form 3 link: bubbles popping near a Slowed monster (Dewdrop puddles) freeze it for 1 s.
- Why: two triggers plus area; fills the screen with satisfying pops for clips.

### 8. Cometail (Legendary, air controller)
- **Form 1 Star Whirl:** its first monster hit opens a small vortex (48 px) for 2 s that pulls
  nearby monsters toward its centre and holds them together.
- **Squad aura:** every creature in the squad launches 5% faster.
- Form 2: the vortex lasts 3 s and deals light damage each second.
- Form 3 link: the next creature's area effects (pops, burn spread, quills) are 30% bigger.
- Why: a signature board-changer; grouping monsters makes every area effect better, which is
  what a Legendary should do without a big stat gap (power 130 budget).

## Code needed (Phase 2, Form 1 only)

Each ability is an id on `CreatureData.on_hit_ability` with its numbers in the `.tres`
(`ability_params`), plus a test. New pieces: knockback, per-bounce damage ramp, next-launch buff
(shared by Glimbun and Hootlet's links later), quills (small projectiles), area dazzle, pierce +
Weakened, bubble sub-creature (reuses the split code from Dewdrop), vortex. Form 2/3 twists and
links come with save and evolution in Phase 3. Bot check after adding them: each new creature in
a squad with two starters must stay in the 25-33% win band (no creature that makes World 1 trivial).

## Art plan and budget

Per form ≈ 15 PixelLab generations (still, ready pose, 5 pose animations; recipe in `STYLE.md`).

| Plan | Generations | Left after (of ≈ 1,011) |
|---|---|---|
| A. Form 1 of all 8 now, forms 2-3 in Phase 3 (recommended) | ≈ 120 | ≈ 890 |
| B. All 3 forms of all 8 now | ≈ 360 | ≈ 650 |

Plan A gets all 8 playable in runs and clips this phase and keeps budget for World 2 art and for
the evolution screen in Phase 3, when forms 2-3 are actually reachable.

## Built (2026-12-03)

Owner picked the art (candidate numbers: Pebblepup 3, Zipwing 5, Glimbun 1, Thornhog 8, Hootlet 14,
Shadepip 3, Budhop 1, Cometail 25). Form 1 stills, ready poses and all five pose strips are in
`assets/sprites/creatures/` (≈ 160 PixelLab generations in all). Forms 2 and 3 have names only.

Ability numbers were tuned with the bot (`tests/bot_runs.gd -- 80 <creature>,jelly_slime,bolt_beetle`,
the new creature taking Emberkit's slot). The tuned values live in each `.tres` (`ability_params`,
`base_damage`) and differ from the starting values above.

| Creature | Win rate (bot, random card picks) |
|---|---|
| Default squad (Emberkit, Dewdrop, Sparkbug) | 28% |
| Pebblepup | 32% (base 3) |
| Zipwing | 31% |
| Glimbun | 26% (base 4) |
| Thornhog | 31% (base 4, 7 quills) |
| Hootlet | 31% |
| Shadepip | 27% (base 4, weak x1.2) |
| Budhop | 26% (pop damage 2.5) |
| Cometail | 28% (base 7) |

Measured with each creature's upgrade card in the pool (2026-12-03, 160 runs; Zipwing and Hootlet
80). The bot picks cards at random, so a creature card that takes a slot from a strong squad-wide
card (Sharp Claws) lowers its squad's win rate; base damage was raised to make up for it.

The bot aims at monsters and seldom banks off walls, so wall abilities (Zipwing, Hootlet) carry
more base damage than their cards suggest. Re-check once players test them: if wall play is common,
lower `base_damage` and raise the wall numbers instead.

## Control limit (owner playtest, 2026-12-03)

Owner found that casting Cometail at one monster again and again pinned it until it died. Now every
monster has a control meter (`RunConfig`: `control_limit` 2 s, `control_immunity` 2 s,
`control_decay` 0.5/s, `knockback_control` 1 s per knockback). Being pulled or dazzled fills it;
at the limit the monster shakes control off, a vortex lets go of it for good, and for 2 s it is
drawn in a dim shadow and cannot be pulled, dazzled or knocked back. Knockbacks also shrink as the
meter fills.

Measured in the worst case (a new vortex on the monster every 0.5-1 s, or a knockback every
0.5-1 s), over 10 s, as a share of its normal walk:

| Limit / immunity | Vortex spam | Knockback spam |
|---|---|---|
| No limit (before) | 6% (pinned) | pushed back to the top |
| 1 s / 1 s | 60% | pushed back |
| 1.5 s / 1.5 s | 55% | 14% |
| **2 s / 2 s (chosen)** | **51-60%** | **20-36%** |

Cometail lost most of its power with the pin (bot 27% → 5%), so its base damage went from 3 to 6.

## Upgrade cards (2026-12-03)

One card per creature raises one ability number (modifier `<creature>.<number>`, read through
`RunState.ability`): Heavier Paws (knockback +16), Jet Stream (Tailwind +1 per wall), Lucky Streak
(glow +15% per hit), Quill Storm (+4 quills), Bright Lamp (flash +16 px), Deep Shadow (pierce +1),
Big Bubbles (pop +24 px), Wide Whirl (whirl +24 px). They show only when that creature is in the squad.
