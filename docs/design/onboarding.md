# Onboarding, recommended levels and unlock order

Status: **draft for the owner** (2026-12-05). Nothing here is built yet.

Owner's brief (2026-12-05):
- Every stage shows a recommended level.
- A player must not clear World 2 on day 1; it should take about 2-3 days.
- The same power and level system gates the event: an event unlocks only after World 2 is
  cleared.
- The game opens with a story. Then comes a tutorial stage with Emberkit alone.
- Another story shows the slime (Dewdrop) trapped, fighting monsters on 1-1. Dewdrop fights
  beside Emberkit from 1-1 to 1-4, and clearing 1-1 gives Dewdrop to the player.
- A story at 1-5 shows the bug (Sparkbug) fighting the mini boss. Sparkbug joins on 1-5, and
  clearing 1-5 gives Sparkbug and unlocks summons.
- Clearing 1-2 unlocks level up, with a guide on how to level up.
- Later: a lock and an unlock moment for mail, quests and other features.

## 1. What the numbers say

### 1.1 Measured: levels move win rates a lot

Bot runs from `tests/bot_runs.gd -- 40 stage=… level=N`, all three starters at level N, Form 1,
1 star (2026-12-05):

| Stage | Lv 1 | Lv 4 | Lv 7 | Lv 10 | Lv 13 |
|---|---|---|---|---|---|
| 1-5 Brood Hollow | 22 % | 42 % | 52 % | 82 % | 72 % |
| 2-3 Capstone Path | 45 % | 62 % | 68 % | — | 92 % |

Both stages fit one curve: the log-odds of a win rise by about 7 for each unit of
ln(team power ÷ stage power). Level 10 is +36 % damage, and that alone turns a hard stage
(about 25 %) into an easy one (about 80 %).

Today every stage is tuned for a level-1 squad. Any level-up therefore makes every stage
easier. With level-ups added, World 2 would fall on day 1.

### 1.2 Simulated: days to clear World 2

`tools/pacing/onboarding_sim.py` plays 2,000 simulated free players. Each player:
- gets energy (9 max, 1 per 20 min, refunded on a loss);
- earns coins from runs, Sunseeds and shards from first clears;
- levels the lowest beast first, and evolves when allowed;
- wins with the bot's curve plus a personal aim bonus (humans aim better than the bot);
- tries the next stage when its win chance is at least 30 %, and replays a cleared stage
  for coins otherwise.

Two player types:
- **Casual:** 3 sessions a day, 6 runs each (about 20 min).
- **Engaged:** 6 sessions a day, 8 runs each.

With the proposal below:

| Player | World 1 cleared | World 2 cleared |
|---|---|---|
| Casual | day 1 (slowest 10 %: day 2) | **day 3** (10 %-90 %: day 2-6) |
| Engaged | day 1 | **day 2** (10 %-90 %: day 1-2) |

Aim skill matters as much as time played:
- An engaged player who aims as badly as the bot needs 3 days.
- A very good engaged player can still finish on day 1, after about 3 hours of play.

Without the changes below (today's numbers, recommended levels and the current tuning), the
sim clears World 2 on day 1 for both types.

## 2. Proposal

### 2.1 Recommended level per stage

The recommended level is the average level of a 3-beast team at which the bot wins about half
its runs. A human at that level wins most of them.

| World 1 | 1-1 | 1-2 | 1-3 | 1-4 | 1-5 | 1-6 | 1-7 | 1-8 | 1-9 | 1-10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Rec. level | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |

| World 2 | 2-1 | 2-2 | 2-3 | 2-4 | 2-5 | 2-6 | 2-7 | 2-8 | 2-9 | 2-10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Rec. level | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 20 |

- World 2 starts at level 12, past Form 1's cap of 10. A team needs Form 2 there.
- Form 2 needs 2 stars and 10 Sunseeds.
- Two pieces of World 1 pay for this: its first clears give 26 Sunseeds, and clearing 1-10
  gives each starter its 2nd star (2.3).
- Level 20 is Form 2's cap. The world boss asks for a full Form 2 team.

**Where it shows:**
- **Stage map node:** a small "Lv 12" tag.
- **Pre-battle:** "Recommended Lv 12 · Your team Lv 9". It turns red when the team is 3 or
  more levels under.
- **Defeat screen:** when the team was under the recommended level, the one hint is "Your
  team is Lv 9, this stage expects Lv 12. Level up on the Beasts tab." That is free
  progression, never a shop (`stage-wave-design`).

**Data:** `StageData.rec_level: int`.

**Tuning (bot, per stage):**
- `hp_scale` is multiplied by power(rec level) ÷ 1.14, then checked with
  `bot_runs.gd -- 100 stage=… level=<rec>`.
- Target: about 50 % at the recommended level, and under 10 % at 4 levels below it.
- A test checks every stage has a `rec_level`, and that it never falls from one stage to
  the next.

### 2.2 Coins grow with the stage

- **Run coins:** a run pays (10 per wave + 50 for a win) × (1 + 0.03 × stage index). 1-1 pays
  100 for a win; 2-10 pays 157.
- **First clears:** each pays 50 coins more, with the same growth. Players are paid for
  moving on, not only for farming.

New `ProgressionRules` fields: `coin_growth_per_stage`, `first_clear_coins`.

### 2.3 Starter shards

- Clearing 1-10 for the first time gives 10 shards to each starter. That is exactly 2nd
  star, the star gate for Form 2.
- The run's results show the shards with the shard icon.
- Summon duplicates still give shards as before.

Data: `StageData.first_clear_shards: Dictionary` (creature id → shards).

### 2.4 World 1 first clears cost no energy

The stage rule is "no energy wall in World 1" (`stage-wave-design`), so:
- A first clear in World 1 costs no energy. The pre-battle START button shows "FREE"
  instead of the energy cost.
- Replays cost 1 energy, as everywhere else.
- World 2 costs energy as now. This is where energy starts pacing play.

### 2.5 The event needs World 2

- An event's banner, stages and Event tab open once 2-10 is cleared.
- Before that, the Event tab shows the event's art with a padlock and "Clear 2-10 Spore Gate
  to join the event".
- Event stages get recommended levels too, starting around level 20. They are tuned for a
  full Form 2 team.
- The testing flag `events_always_on` and UNLOCK ALL still bypass the lock until launch.

## 3. Story and tutorial

### 3.1 Flow for a new save

| Step | What the player sees | Team | Gets |
|---|---|---|---|
| 1 | **Story: "The Gloom"** (4 panels): the meadow at peace, the Gloom pours out of a tower, Emberkit wakes up and runs toward it | | |
| 2 | **Tutorial stage T "First Spark"**: 3 short waves of Gloomlets, guided first shot (a hand draws the drag), an upgrade pick after wave 2 with a pointer; cannot be lost (monsters stop at the line) | Emberkit | |
| 3 | **Story: "Trapped"** (3 panels): Dewdrop trapped by Gloomlets at Meadow Edge, bouncing alone | | |
| 4 | **1-1 Meadow Edge** | Emberkit + Dewdrop (guest) | **Dewdrop joins** (reveal card) |
| 5 | **1-2 Bramble Path** | Emberkit + Dewdrop | **Level up unlocks** (guided, 3.3) |
| 6 | 1-3, 1-4 | Emberkit + Dewdrop | Quests (1-3) and Mail (1-4) unlock |
| 7 | **Story: "The Brood"** (3 panels) plays before 1-5: Sparkbug fights the Broodmother alone and is losing | | |
| 8 | **1-5 Brood Hollow** | Emberkit + Dewdrop + Sparkbug (guest) | **Sparkbug joins**, **Summon unlocks** (guided first summon, 10 tickets) |
| 9 | 1-6 to 1-10 | Free team pick | 1-10: starter shards, World 2 opens |

- Before Sparkbug joins, the third team slot shows a padlock: "A friend joins at 1-5".
- A **guest** fights at the player's team level and uses its starter form.
- The guest appears in the battle and on the pre-battle screen with a "GUEST" tag. It cannot
  be levelled until it joins.

**Squad size changes the balance.** Stages T and 1-1 to 1-4 have 1-2 beasts, so the bot tunes
them with that exact team: T with Emberkit alone, 1-1 to 1-4 with Emberkit and Dewdrop.

### 3.2 Story scenes

- Each scene is 3-4 full-screen panels: painted art, 1-2 short lines each, tap to go on.
- A SKIP button is top right.
- Each scene plays once. It can be watched again from Settings → Story.
- The back button skips, the same as SKIP.
- The art follows `STYLE.md`, made with PixelLab.
- Budget: about 10 panels. Each is 1 generation with candidates, so about 10-20 generations.

Data:
- `StoryData`: id, panels (art + text lines).
- `StageData.story_before`: the scene that plays before a stage's first attempt.

### 3.3 Guides (level up, summon, evolve)

A guide is a short chain of steps. Each step has:
- a target button;
- a hand pointer that taps toward it;
- a dark screen around a cut-out;
- one line of text.

Only the target button works during a step. The back button ends the guide (it can be
replayed from Settings).

| Guide | Starts | Steps |
|---|---|---|
| Level up | Back on the hub after clearing 1-2 | Beasts tab → Emberkit → LEVEL UP (the player has enough coins from 1-1 and 1-2) → "Levels raise damage. Match the recommended level on each stage." |
| Summon | After clearing 1-5 | Summon tab → SUMMON ×10 (10 free tickets) → the reveal |
| Stars | First time a beast has enough shards | Beast page → STAR UP |
| Evolve | First time any beast can evolve | Beast page → EVOLVE → the evolution moment |

Data: `GuideData` (id, steps: node name + text). Finished guides are saved in the save file.

### 3.4 Unlock order

| Feature | Unlocks after | Locked look |
|---|---|---|
| Battle (stage map) | Tutorial | |
| Beasts tab, Level up | 1-2 | Tab with padlock: "Clear 1-2" |
| Daily quests | 1-3 | Side button greyed with a padlock |
| Mail | 1-4 (a welcome letter with 100 coins waits) | Side button greyed with a padlock |
| Summon tab | 1-5 | Tab with padlock: "Clear 1-5" |
| Star up | First shards | Button says "Need N shards" (already built) |
| Home beast | 1-6 | Hidden until then |
| Shop | 1-7 | Tab with padlock |
| Evolve | A beast reaches level 10 | Button lists what is missing (already built) |
| World 2 | 1-10 | World tab with padlock (already built) |
| Event | 2-10 | Event tab shows the event art with a padlock |

When a feature unlocks:
- the results screen shows an "UNLOCKED" card with the feature's icon;
- the feature's button pops once on the hub with a red badge until it is first opened
  (`mobile-meta-ui` badges).

**Data:** `data/onboarding/unlocks.tres`, a list of feature id → stage id or condition. Every
locked button reads it, so its "Clear 1-5" text and the real unlock cannot disagree.

### 3.5 Starting save

- `new_player.tres`: `starters` becomes Emberkit only.
- Dewdrop and Sparkbug come from the `StageData.joins` creature of 1-1 and 1-5.
- `join_stages` goes away.
- An existing save keeps its beasts. It sees the story only from Settings → Story.

## 4. Build order (after the owner's go)

1. `rec_level`, coin growth, first-clear coins, first-clear shards, free World 1 first clears.
   Shown on the map, pre-battle and defeat. Bot retune of all 20 stages at their
   recommended level. Tests.
2. Unlock table and locked looks. The event lock. Tests for every lock and its text.
3. Tutorial stage T, guest beasts, `joins`, squad-size bot tuning for T and 1-1 to 1-4.
4. Guides (level up and summon first).
5. Story scenes: greybox first (text on coloured panels), then PixelLab art after the owner
   approves the panel list.

## 5. Questions for the owner

1. Is "very good players who play 3 hours can finish World 2 on day 1" acceptable? If not,
   the next lever is a third Form 2 gate (the world boss 2-10 needs all three beasts at
   Form 2), not slower coins.
2. Should the tutorial stage be impossible to lose (monsters stop at the line), or a normal
   stage that is very easy?
3. Story text: should I draft the lines, or will you write them?
4. Should mail open at 1-4 with a welcome gift, or wait until there is something real to send
   (Phase 3 rewards)?
