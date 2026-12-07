# Onboarding, recommended levels and unlock order

Status: **steps A and C built** (2026-12-05): energy, stage locks, recommended levels, stage
pay, login gift, unlocks, tutorial stage and coach, guests and joins, guides, save v2. Step D
(comic) built too; step B (retune) is provisional.

Owner's brief (2026-12-05):
- Every stage shows a recommended level.
- A player must not clear World 2 on day 1; it should take about 2-3 days.
- An event unlocks only after World 2 is cleared.
- The game opens with a story, drawn like a comic. Then comes a tutorial stage with Emberkit
  alone. The tutorial is guided and impossible to lose.
- A story shows the slime (Dewdrop) trapped at 1-1. Dewdrop fights beside Emberkit from 1-1 to
  1-4, and clearing 1-1 gives Dewdrop to the player.
- A story at 1-5 shows the bug (Sparkbug) fighting the mini boss. Sparkbug joins on 1-5, and
  clearing 1-5 gives Sparkbug and unlocks summons.
- Clearing 1-2 unlocks level up, with a guide on how to level up.
- Locks and unlock moments for summon, mail and other features.
- **Stages pay Coins, Gems and Treats (the level-up material) only.** Sunseeds and creature
  shards come from summons, the shop, events, gifts, login and missions, never from stages.
- The stage tuning here is provisional. The owner wants 7-10 worlds before launch and will
  retune then, so the retune is a repeatable script (section 4, step B).

## 1. What the numbers say

### 1.1 Measured: levels move win rates a lot

Bot runs from `tests/bot_runs.gd -- 40 stage=… level=N`, all three starters at level N, Form 1,
1 star (2026-12-05, before the retune):

| Stage | Lv 1 | Lv 4 | Lv 7 | Lv 10 | Lv 13 |
|---|---|---|---|---|---|
| 1-5 Brood Hollow | 22 % | 42 % | 52 % | 82 % | 72 % |
| 2-3 Capstone Path | 45 % | 62 % | 68 % | — | 92 % |

Both stages fit one curve: the log-odds of a win rise by about 7 for each unit of
ln(team power ÷ stage power). Level 10 is +36 % damage, and that alone turns a hard stage
(about 25 %) into an easy one (about 80 %). Stages tuned for level 1 therefore fall fast once
level-ups exist; the retune (step B) scales monster HP with the recommended level.

### 1.2 Simulated: days to clear World 2

`tools/pacing/onboarding_sim.py` plays 2,000 simulated free players. It reads the costs and
pay from `data/economy/*.tres`. Each player:
- gets energy (9 max, 1 per 20 min, refunded on a loss; World 1 first clears are free);
- earns Coins and Treats from runs, and Sunseeds and starter shards from the login gift;
- levels the lowest beast first, and evolves when allowed;
- wins with the bot's curve plus a personal aim bonus (humans aim better than the bot);
- tries the next stage when its win chance is at least 30 %, and replays a cleared stage
  otherwise;
- follows the story team: two beasts until 1-4, a guest at 1-1 and 1-5, and level up only
  after 1-2.

Two player types: **casual** (3 sessions a day, 6 runs each) and **engaged** (6 sessions,
8 runs each). Result (2026-12-05):

| Player | World 1 cleared | World 2 cleared |
|---|---|---|
| Casual | day 1 (slowest 10 %: day 2) | **day 3** (10 %-90 %: day 2-5) |
| Engaged | day 1 | **day 3** (10 %-90 %: day 2-3) |

- The day gate is the login gift: World 2's top stages need three Form 2 beasts, and the
  third starter's shards and Sunseeds arrive on login day 3.
- Only very skilled engaged players (about the top 7 %) can still clear on day 1 with an
  extra Form 2 from summons.
- Energy speed does not change the days. Losses are refunded, so energy only limits wins.

## 2. Rules (built)

The **stage index** is (world − 1) × 10 + (stage − 1), so 1-1 is 0 and 2-10 is 19. The
tutorial stage `w1_t` is not in `WorldData.stages`; its index is −1.

### 2.1 Energy

- `GameData.start_run` spends `run_cost` and saves `run_open`. A loss refunds it in
  `end_run` (called by `reward_run`). A run left open by a killed app is refunded on load.
- The tutorial and World 1 first clears cost nothing; pre-battle shows "FREE: first clear".
- Short of energy, the hub says when the next point arrives.

### 2.2 Locks

- The tutorial opens World 1. Each stage opens the next. A world's last stage opens the next
  world.
- Locked stage nodes show a padlock and say "Clear stage 1-4 first."; locked world tabs too.
- UNLOCK ALL opens everything for testing.

### 2.3 Recommended level per stage

| World 1 | 1-1 | 1-2 | 1-3 | 1-4 | 1-5 | 1-6 | 1-7 | 1-8 | 1-9 | 1-10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Rec. level | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |

| World 2 | 2-1 | 2-2 | 2-3 | 2-4 | 2-5 | 2-6 | 2-7 | 2-8 | 2-9 | 2-10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Rec. level | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |

- World 2 starts past Form 1's cap of 10, so it asks for Form 2 (2 stars + 10 Sunseeds, from
  the login gift for the starters).
- Shown on the stage node ("Bramble Path  Lv 2") and on pre-battle ("Recommended Lv 5 · Your
  team Lv 1", red at 3 or more under). Team level is the rounded mean of the team, guests
  included (`GameData.team_level`).
- A loss under the recommended level shows "Your team is Lv X, this stage expects Lv Y. Level
  up on the Beasts tab." in place of the monster TIP: free progression, never a shop.
- Data: `StageData.rec_level`.

### 2.4 What stages pay

`ProgressionRules.run_pay` (`data/economy/progression.tres`):
- **Coins:** 10 per wave cleared + 50 on a win; +50 on a first clear.
- **Treats** (level-up material): 1 per wave cleared; +5 on a first clear.
- Both × (1 + 0.03 × stage index): a 1-1 win pays 100 coins, a 2-10 win 157.
- **Gems** (free) on a first clear only: 10, or 30 for a mini boss stage, 50 for a world boss.
- A level up costs Coins and Treats (Treats = the current level).
- No Sunseeds and no shards from stages.

### 2.5 Login gift (beginner, 7 days)

`data/economy/login.tres`, one claim per UTC day, shown as a popup on the hub:

| Day | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| Gift | 10 Emberkit shards, 10 Sunseeds | 10 Dewdrop shards, 10 Sunseeds | 10 Sparkbug shards, 10 Sunseeds | 5 Pull Tickets | 1000 Coins, 50 Treats | 10 Sunseeds | 100 Gems, 10 Pull Tickets |

Shards for a beast the player does not own yet wait in the wallet and move into the beast
when it joins.

### 2.6 The event needs World 2

- The Event tab and side button are locked until 2-10 is cleared ("Clear 2-10 … to unlock
  Events").
- `events_always_on` and UNLOCK ALL still bypass it until launch.

## 3. Story and tutorial

### 3.1 Flow for a new save

| Step | What the player sees | Team | Gets |
|---|---|---|---|
| 1 | **Comic: "The Gloom"**: the meadow at peace, the Gloom pours out, Emberkit wakes and runs toward it | | |
| 2 | **Tutorial `w1_t` "First Spark"**: 3 short waves, guided first shot, guided upgrade pick; cannot be lost (a monster at the line is pushed back with "BLOCKED!") | Emberkit | |
| 3 | **Comic: "Trapped"**: Dewdrop trapped by Gloomlets at Meadow Edge | | |
| 4 | **1-1 Meadow Edge** | Emberkit + Dewdrop (guest) | **Dewdrop joins** |
| 5 | **1-2 Bramble Path** | Emberkit + Dewdrop | **Beasts and Level Up unlock** (guide) |
| 6 | 1-3, 1-4 | Emberkit + Dewdrop | |
| 7 | **Comic: "The Brood"** before 1-5: Sparkbug fights the Broodmother alone | | |
| 8 | **1-5 Brood Hollow** | Emberkit + Dewdrop + Sparkbug (guest) | **Sparkbug joins**, **Summon unlocks** (guide) |
| 9 | 1-6 | Free team pick | Home Beast unlocks |
| 10 | 1-10 | | World 2 opens |

- A **guest** fights at the level of the player's highest beast, Form 1, 1 star, in the last
  slot with a GUEST tag; it cannot be removed. Data: `StageData.guest`, `team_size`, `joins`.
- The tutorial is a normal run with `RunConfig.no_defeat_pushback` set, so it plays the real
  game but cannot be lost.

### 3.2 Comic story scenes (step D)

- Each scene is 1-2 comic pages. A page holds 2-4 panels in a layout (`StoryPanel.frame`,
  fractions of the page), each with art, an optional caption box and an optional speech
  bubble with a tail toward the speaker.
- Tap shows the next panel; the page turns when it is full. SKIP top right; back skips too.
- Each scene plays once (`GameData.onboarding.stories`); Settings → Story replays them.
- Art: PixelLab, `STYLE.md` first, about 10 panels.
- Data: `StoryData` (id, title, panels), `StoryPanel` (new_page, art, frame, caption, speaker,
  speech, tail); `NewPlayer.intro` plays before the tutorial, `StageData.story_before`
  before a stage's first pre-battle.

### 3.3 Guides (step C)

A guide is a short chain of steps: a hand pointer toward one target button, the screen dimmed
around it, one line of text. Only the target works; back ends the guide. Finished guides are
saved (`GameData.onboarding.guides`).

| Guide | Starts | Steps |
|---|---|---|
| Level up | Hub after clearing 1-2 | Beasts tab → Emberkit → LEVEL UP → "Levels raise damage. Match the recommended level on each stage." |
| Summon | Hub after clearing 1-5 | Summon tab → SUMMON → the reveal |

### 3.4 Unlock order

`data/onboarding/unlocks.tres` (`UnlockRules`): feature → stage that unlocks it, and its name.
`GameData.is_unlocked` and `unlock_text` read it, so the locked text and the real unlock
cannot disagree.

| Feature | Unlocks after | Locked look |
|---|---|---|
| Stage map | Tutorial | |
| Beasts tab, Level up | 1-2 | Tab with padlock: "Clear 1-2 Bramble Path to unlock Beasts and Level Up" |
| Summon tab | 1-5 | Tab with padlock |
| Home beast | 1-6 | Button hidden |
| World 2 | 1-10 | World tab with padlock |
| Event | 2-10 | Tab and side button dimmed with a padlock |

The results screen lists what a win unlocked. Mail, quests and the shop join the table when
they are built.

### 3.5 Starting save

- `new_player.tres`: `starters` is Emberkit only; `tutorial` is `w1_t`.
- `SaveGame.VERSION` is 2. A version-1 save gets all three old starters, the tutorial marked
  cleared, and the stories and guides marked seen.

## 4. Build order

- **A (built 2026-12-05):** energy, locks, recommended levels, stage pay with Treats and
  Gems, login gift, unlocks, tutorial stage, guests and joins, save v2. Tests:
  `test_onboarding_rules`, plus the save, progression and hub tests.
- **B: retune script.** For each stage: new `hp_scale` = old × power(rec level) ÷ 1.14, then
  `bot_runs.gd -- 100 stage=… level=<rec>` (World 2 with `stars=2 form=2`; 1-1 to 1-4 with
  their 2-beast team) toward about 50 % at the recommended level. Repeatable for every new
  world; provisional until the 7-10 worlds exist.
- **C (built 2026-12-05):** the tutorial coach (`scenes/run/tutorial_coach.gd`: a ghost finger
  shows the drag until two launches, an arrow points at the first upgrade card), the level-up
  and summon guides (`scenes/ui/guide.gd`, `data/onboarding/guides/`, listed in
  `unlocks.tres`), the event and its limited banner shut until 2-10. Tests: `test_guides`,
  `test_tutorial_coach`. Later: a drawn hand in place of the code-drawn arrow and finger.
- **D (built 2026-12-05):** comic scenes: `scenes/meta/story_view.gd`; the three scripts in
  `tools/story/make_stories.py` (writes `data/story/*.tres`; edit the text there and re-run);
  12 PixelLab panels in `assets/story/`; the intro plays before the tutorial, Trapped! before
  1-1's first pre-battle, The Brood before 1-5's; Settings → Story replays them. A speech
  bubble sits at the bottom, or at the top when its `tail` (the speaker) is low in the panel.
  Test: `test_story`.
