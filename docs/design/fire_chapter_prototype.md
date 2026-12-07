# Fire chapter prototype

Status: **reviewed, approved by the owner** (v3, 2026-12-06). A fresh-context spec review
(egm "goldfish") found 13 issues; 12 are fixed here with the owner's answers, 1 was stale (the
fence stash, already dropped). Next: build. Parent: `docs/design/incremental_pivot.md`;
later worlds: `docs/design/world_trees.md`.

**Question it answers:** is it fun to lose, grow the upgrade tree and retry the same chapter
until the boss falls?

## 1. Scope

In:
- One chapter: Fire, 15 waves and the chapter boss, **landscape and screen-wide**.
- One beast: Emberhorn, using today's fox sprites (Form 1 and Form 2) as stand-ins.
- The **Ember Heart** and its ward; **corrupted fire elites**.
- Manual aiming at the start; Auto-Launch and the aim bonus are tree nodes.
- Valor, a results screen and the Fire tree: 45 nodes shown, **27 built**, the rest
  shown locked as "coming later".

Out (later): other worlds and beasts, new art, story scenes, the Horn tree, node-reveal fog,
Steam features, new sound.

## 2. Screen: landscape, screen-wide (owner: no portrait column)

- Base resolution **640×360**, integer-scaled: ×2 = 1280×720, ×3 = 1920×1080. Steam Deck
  1280×800 shows thin bars above and below (stretch `keep`, decided 2026-12-07): every screen
  plays the same 640×360 arena, so the bot, the tests and players match. (`expand` made the
  headless test window square.)
- The arena **fills the screen**: walls at the left and right edges, monsters enter from the
  top, the Heart and launcher at the bottom centre. No HUD boards or frame lines (owner,
  2026-12-07): the HUD floats over the arena (wave, Valor, boss rage on top; the skill meter
  beside the launcher). Arena margins live in `RunConfig` (Layout).
- Everything is reshaped for the wide arena, not stretched: wall positions, monster spawn
  lanes (more lanes across the width), march speed and distances, launch power, beast and
  monster sprite scale, the ward line, and the results and tree screens. Numbers that change
  go into data (`RunConfig`, chapter data), checked by the bot.
- The game boots straight into the chapter (title → chapter). The mobile hub, stage map and
  other mobile screens are no longer reachable in this build (their code stays until the
  cleanup; the full mobile game lives on the `mobile` branch).
- **A PC game, not a phone game (owner, 2026-12-07):** mouse and keyboard first; Esc pauses;
  small HUD in the screen corners (bounce badge top left, pause top right, Heart and wave bars
  bottom left), wave text with no box, no thumb-sized buttons, no portrait layouts, no
  limited events (Christmas and the like stay on the `mobile` branch; `GameData.events_enabled`
  is off).
- **The ward** (`systems/ward.gd`): an arc over the core shaped like a parenthesis lying on its
  side, highest above the Heart and curving down to the side walls, drawn in code as a glowing
  magic barrier. **Not there at the start (owner, 2026-12-07):** the Ember Ward node puts it
  up. Its peak and ends are in `RunConfig` (Layout).
- **Monsters:** drawn at `RunConfig.monster_size` (0.75 for now; the Fire art is drawn at its
  final size). They march in calmly; the fast rush-in starts at `rush_from_wave` (10).
- **Fantasy look (art phase):** magic, not modern or holiday: runes, glowing wards, crystals,
  ember shrines, ancient stone, enchanted forests. Each world's concept board follows this.

## 3. One attempt

- **The Ember Heart** sits at the bottom centre, under the launcher. **Monsters head for it**
  (owner, 2026-12-07) and a monster that touches it deals its `attack` to the Heart. Heart HP 0:
  defeat. At the start there is **no ward and no bounce home**: the beast flies straight home
  after a shot. Two separate tree nodes add them: **Rebound** (Launch: +1 bounce back up per
  level, a wall bounce; off a flat line above the launcher, or off the arc when it is up) and
  **Ember Ward** (Heart: the arc). Code: `RunConfig.home_bounces` (0) + modifier `bounces`,
  `RunConfig.ward_on` (false) + modifier `ward`.
- **Launching:** before Auto-Launch the player drags to aim every shot, as today. With
  **Auto-Launch**, Emberhorn waits about 1 s at home (data; Quick Return shortens it), then
  launches at the closest monster. **Dragging during that wait aims the shot yourself: that
  launch is "aimed"** and gets the Hunter's Eye bonus; every hit of an aimed launch counts as
  an aimed hit.
- **Corrupted elites** (a stronger, darker variant of a world's monster with a shadow aura and
  more HP) appear from wave 6. The Fire chapter has corrupted fire elites; each of the six
  elements gets its own elites in its world.
- **Wave 16, the chapter boss**, walks in and **stops near the top**, leaving a gap between it
  and the top wall so the beast can bounce off the wall and hit it from behind. It does not
  march. A visible **rage bar** fills over the boss time (data); when it is full the boss
  smashes the Heart and the attempt ends. Valor for the boss pays per share of its HP taken.
- **Time limit** (owner, 2026-12-07: attempts ran long before the first death, so players
  met the tree too late). `RunConfig` "Timer" group:
  - The attempt starts with `time_start` (30 s, owner 2026-12-07; tried 60 and 15) on a timer that drains `time_drain` (1 s)
    per second of play: physics time while not paused, the whole attempt, boss included
    (the boss's rage bar stays; whichever ends first ends the attempt).
  - Every kill (pieces and summons too) adds `time_per_kill` (1 s); an elite kill adds
    `time_per_elite` (2 s) instead. The timer never holds more than `time_max` (90 s).
  - Tree: `time_bonus` (Long Fuse) adds its seconds to both the start and the most it holds;
    `kill_time_bonus` (Kindling) adds to every kill's seconds (elites too). Logic:
    `RunState.time_left`, `time_cap()`, `add_kill_time(elite)`, `tick_time(delta)`.
  - Order in a physics step: the boss's rage first, then the drain. The timer stops once the
    last wave is cleared (the win is pending). Kills count only while playing.
  - **Time's up:** at 0 the run enters `Phase.RUSH`: the shout "TIME'S UP" shows, time scale
    resets to 1, balls are removed, every monster stops its own processing and moves in a
    straight line to the Heart over `rush_time` (1.5 s, through the ward; arrivals deal no
    damage and count no leaks). Spawns, splits, summons, launches, wave changes and pause stop
    (they all need `Phase.PLAYING`). With no monster on the field the rush still lasts
    `rush_time`. Then one final blow breaks the Heart (Last Ember does not save it) and the
    results open titled "TIME'S UP". Valor and challenges are kept as in any loss.
    `stats.time_up` is true (false otherwise).
  - HUD: a bar top right, under the attempt's Valor, in the theme's `main` colour, filled
    `time_left / time_cap()`, with `ceili(time_left)` seconds on it. Bot and showcase runs use
    the timer too.
  - The pacing model: `wave_kills` (kills in a full clear of each wave, pieces included; a
    test keeps it equal to the wave files) refill the timer as the share of the wave is
    killed; the attempt ends when the time runs out. `fire_chapter.json` holds `wave_kills`,
    `time_start`, `time_max`, `time_per_kill` (`test_time_limit` checks them against the game).
- **Fire spread is off by default** (a `RunConfig` flag); the Wildfire keystone turns it on.
- **Damage becomes decimal** inside the game (shown rounded), so small % nodes always count.

## 4. Rules and definitions

- **Wave reached:** the wave you were on when the Heart broke counts, and pays its Valor.
- **Challenges** are checked during the attempt; "by wave N" means at the moment wave N is
  cleared. Challenge timers stop while paused and between waves.
- **Quitting mid-attempt** (pause → quit, or closing the window) keeps the Valor earned so
  far and any challenge met: a loss only ever costs time.
- **Valor comes from kills** (owner, 2026-12-07; `RunConfig` "Valor": `kill_valor` 1,
  `wave_growth` 1.045):
  - A kill in wave n pays `kill_valor × wave_growth^(n-1) × the kind's valor_share`, **at
    least 1** (a wave-1 Cinderling pays exactly 1). `MonsterData.valor_share` is the kind's HP
    share (Cinderling 1, Ashwing 0.8, Flarepup 1.2, Emberclump 1.6, Magmaback 4, Sparklet
    0.25); an elite pays × `elite_hp_mult`. Pieces and summons pay like any kill.
  - Waves themselves pay nothing; later waves pay more per kill and hold more and bigger
    monsters (a full clear: about 8 in wave 1, 32 in wave 8, 95 in wave 15).
  - A monster that reaches the Heart pays nothing.
  - The boss pays `kill_valor × wave_growth^(n-1) × its valor_share` (Cinder Tyrant 100) times
    the share of its HP taken, as the damage lands (overkill counts no more).
  - Multipliers (tree modifiers): everything × (1 + `valor`); kills also × (1 + `kill_valor`),
    the boss × (1 + `boss_valor`).
  - A decimal (`RunState.valor`), shown with `UiKit.num`: a gold "+1" over each kill and the
    attempt's total top right, left of the pause button.
  - The pacing model holds each wave's full-clear Valor in `wave_valor` (a test keeps it equal
    to the wave files) and costs are ×2.4 the first draft, so the first win stays on attempt 9.
  - **Banked** into the world's progress every `valor_save_every` (5 s) while Valor is
    waiting, when each wave starts, when the attempt ends, and when the run leaves the tree
    (quit, restart, window close), then saved. Bot and showcase runs bank nothing.
- **Save v3** (`user://save_pc.json`): `settings` as before, plus
  `worlds.<world id>` = `{valor, nodes: {id: level}, challenges: [ids], best_wave, attempts,
  wins}` (Fire: `worlds.fire`). Each world has its own Valor, so a new world starts at 0. An
  attempt counts when it starts; best wave updates with each wave reached. The v2→v3
  migration moves every key except `version`, `saved_at` and `settings` into
  `mobile_archive` and starts with no worlds (Valor 0).
- **Results screen:** waves reached, best wave, Valor (counts up), challenges met. Buttons,
  top to bottom: RETRY (focused), UPGRADE TREE, TITLE (Esc).
- **Tree screen:** spec in "Tree screen (step 4d)" below.

### Tree screen (step 4d)

Approved by the owner from the mockup on 2026-12-07; owner rule: no columns, nothing added
without asking first.

- **Open and close:** the results screen's UPGRADE TREE button opens it as a full-screen layer
  over the run (its own CanvasLayer above the HUD); the results panel is hidden, not freed,
  while the tree is open, so its buttons take no keys, and shows again on close. All tree
  buttons have `FOCUS_NONE`; the tree takes Esc, Space, WASD and the arrows in `_input` and
  marks them handled. Top bar: RESULTS (back to the results; also Esc), the world's tree title
  ("EMBER TREE", `WorldTheme.tree_title`), the world's Valor, PLAY (the main action; starts a
  new attempt with the tree applied). Class `TreeScreen` (`scenes/chapter/tree_screen.gd`).
- **Layout:** the world's Heart in the centre, the six branches around it (Challenges up,
  Launch upper right, Valor lower right, Heart down, Skill lower left, Beast upper left).
  Each node's place is `TreeNodeData.pos` (offset from the Heart in screen pixels at zoom 1),
  written by `make_tree.py`: each branch gets a 58° sector (Heart 70°) centred on its angle (0° right,
  90° down: Challenges -90, Launch -30, Valor 30, Heart 90, Skill 150, Beast -150), a child
  sits 110 px further out than its parent (first ring 150 px), and siblings share their
  parent's angle span by their number of leaves (built or not). A node's **parent** is the
  first requirement in its own branch, else the Heart; every other requirement is a dashed
  root. With more than three first nodes (Challenges) they alternate between two rings. A test keeps every name, level and cost label clear of the others
  at zoom 1.
- **Move freely:** the tree is bigger than the screen. Drag with the left or right mouse
  button (a press that moves less than 4 px is a click), WASD or the arrow keys
  (300 px/s), the mouse wheel zooms around the pointer (0.5, 0.75, 1, 1.5, 2), Space glides
  back to the Heart at zoom 1. The view can't leave the tree's bounds plus a 100 px margin.
  The last view is kept for the next open in this session: `GameData.tree_view`
  (Dictionary, world id -> `{center: Vector2, zoom: float}`, not saved; none = the Heart at
  zoom 1).
- **Minimap** bottom right: the whole tree as dots in their state colours and a rectangle
  for the view; clicking or dragging on it moves the view there.
- **Nodes are squares:** 22 px; keystones 28 px with an inner frame and a star. Name above,
  `level/max` at the lower right (nodes with more than one level), the next cost below
  (when it can be bought or is short of Valor; "goal" on an unmet challenge; a met challenge
  shows its cost like any node). States, first match wins: not built → later (very dim);
  at max → maxed (bright gold); level 1+ → owned (gold, glowing); `why_locked` starts
  "Goal:" → goal (dim, "goal"); any other `why_locked` → locked (dim); `can_buy` → can buy
  (dark, gold rim, glowing); else → too little Valor (dull).
- **Roots, not lines:** each node grows from its parent in the same branch (first nodes from
  the Heart) as a curved root with a few short side rootlets, thinner further out. Roots to
  owned nodes glow in the world's colour with embers running along them. A requirement in
  another branch is a dashed root.
- **Hover box:** hovering a node shows its name and level, what it does, why it is locked
  (`UpgradeTree.why_locked`, including "Max level"; when that is "" and Valor is short, "Need N
  more Valor" with N = `ceili(cost - valor)`), and a BUY <cost> button when it can be
  bought. The box stays while the pointer is on the node or the box. Clicking BUY buys one
  level; **Shift-click buys as many levels as the Valor allows** (one on a one-level node).
  Each buy saves at once.
- **Buy feedback:** the square flashes, embers burst out of it, a light runs along its root
  from the parent, and the `chime` sound plays (reduce flashing: no flash; reduce motion:
  half the embers, no burst travel).
- **Show the path:** hovering a node whose requirements are not owned lights the roots and
  squares of every missing requirement, back to an owned node or the Heart.
- **World effects (Fire):** a dark radial glow, slow-pulsing lava cracks in the background,
  embers drifting up, the Heart a glowing diamond with rays. Colours and names come from the
  world's `WorldTheme` "Tree" group (`tree_title`, `heart_name`, `tree_bg`, `tree_glow`,
  `root_color`, `root_lit`, `crack_color`, `ember_color`, `spark_color`), so each world gets
  its own look from data; node state colours use the theme's existing roles (`main`,
  `accent`, `neutral`, `card_fill`, `panel_fill`, `rim_light`).
- **Not here:** no columns, no list view, no auto-buy, no respec.

### Tree data and buying (step 4c)

- **Data:** one `TreeNodeData` per node in `data/tree/fire/<id>.tres` (`systems/tree_node_data.gd`),
  written from `tools/pacing/fire_chapter.json` by `tools/pacing/make_tree.py`; a test keeps
  name, branch, levels, cost, growth, requirements and "built" equal to the JSON. The JSON's
  `kind`/`effect` are the pacing model's estimate; the game's effect is `effects`
  (modifier key → amount per level, below). `UpgradeTree` (`systems/upgrade_tree.gd`) loads a
  world's nodes (`GameData.tree(world)`).
- **Cost** of level n+1 (owning n): `round(cost × growth^n)` Valor. Buying spends exactly that.
- **Locked, with the reason shown:** not built ("Coming later"), at max level, a requirement
  not owned ("Needs Hot Hooves"), `needs_wave` not reached ("Reach wave 12"), a challenge's
  goal not met ("Goal: ..."), or too little Valor.
- **Into the attempt:** at the start `RunState.apply_tree(mods)` sets the modifiers (sum of
  level × amount per key), the form (1 + `form`) and the Heart's max HP. Bot runs use no
  nodes (until `nodes=`, step 4d).
- **Challenges:** checked during a player's attempt (`goal` + numbers on the node); met once,
  saved to the world's `challenges` at once with a "CHALLENGE MET" shout. Goals: `unhurt`
  (reach wave `goal_count` with no Heart damage), `aimed_hits` (count in one attempt),
  `launch_bounces` (one launch with `goal_count` bounces), `reach_boss`, `swift` (clear wave
  `goal_wave` within `goal_time` seconds of attempt time).
- **Formulas:** hit = `compute_damage` (base × (1 + `damage_pct`) × combo) × (1 + aim bonus if
  aimed) × 2 on a Lucky Horn roll (hits only, its own dice `RunState.luck`); skill =
  `compute_damage(0)` × skill damage × (1 + `skill_damage_pct`) × (1 + `skill_boss` on a boss);
  burn = (`burn_damage` + `burn_damage_bonus`) × (1 + `burn_pct`). The older flat keys stay.
- **Twin Launch:** counts every launch of the attempt (`stats.shots`); the second shot goes
  0.15 rad toward the arena's middle, copies `aimed`, and either shot can fire the full skill.
  `launch_bounces` counts each shot on its own.
- **Swift's clock** is `RunState.challenge_time`: physics time while playing, not paused, not
  between waves; only attempts started at wave 1 count.
- **The skill is a node now:** Flare Burst (`skill`) unlocks it; until then the meter is hidden
  and never charges.

| Node | `effects` (per level) | Where it acts |
|---|---|---|
| Sharp Horns, Untouched, Ricochet | `damage_pct` 0.2 / 0.1 / 0.1 | hit damage × (1 + pct) |
| Hot Hooves | `burn_pct` 0.25 | burn damage × (1 + pct) |
| Lucky Horn | `double_hit` 0.05 | chance a hit deals ×2 |
| Shadow Burner | `elite_damage` 0.15 | (built in step 3) |
| Wildfire | `fire_spread` 1 | (step 3) |
| Evolve: Form 2 | `form` 1, `needs_wave` 12 | Emberhorn in Form 2 |
| Strong Legs | `launch_speed_bonus` 0.1 | launch speed |
| Auto-Launch, Quick Return | `auto_launch` 1, `auto_wait_cut` 0.1 | (step 3) |
| Springy Hide | `bounce_speedup` 0.06 | speed × (1 + x) per bounce, up to `RunConfig.bounce_speed_cap` (×2), resets each launch |
| Rebound | `bounces` 1 | (step 3) |
| Hunter's Eye, Keen Eye, Sharpshooter | `aim_bonus` 0.25 / 0.08 / 0.15 | (step 3) |
| Twin Launch | `twin_launch` 1 | every `RunConfig.twin_every` (5th) launch also fires a second shot 0.15 rad to the side |
| Ember Heart | `heart_hp_pct` 0.2 | Heart max HP × (1 + pct), rounded |
| Ember Ward, Thick Ward | `ward` 1, `ward_hp_pct` 0.2 | the barrier (`world_look.md` §3) |
| Heart Glow | `heart_heal` 0.02 | after each cleared wave the Heart heals that share of max HP (rounded up) |
| Last Ember | `last_ember` 1 | once per attempt a blow that would break the Heart leaves 1 HP (not the boss's rage) |
| Flare Burst, Bigger Flare, Heart of Flame | `skill` 1, `skill_damage_pct` 0.2, `skill_boss` 1 | skill on; skill damage × (1 + pct); × (1 + skill_boss) on bosses |
| Valor, Brave Waves, Face the Boss | `valor` 0.15, `kill_valor` 0.08, `valor` 0.2 | (step 4b) |
| Swift | `launch_rate` 0.1 | home wait and return cooldown ÷ (1 + rate) |
| Long Fuse, Kindling | `time_bonus` 10, `kill_time_bonus` 0.2 | timer start and cap + bonus; seconds per kill + amount |

## 5. The Fire tree

Patterns from the research (Booster Pack Heroes, BALL x PIT, Sir, We Have an Orc Problem,
Nodebuster's reviews), never their content: cheap number nodes near the centre, a keystone
every few nodes, hero-changing nodes, quests (challenges) in the tree, branches that need each
other (Steady Aim needs Hunter's Eye and Auto-Launch).

**Beast (Emberhorn)**

| Node | Does | Levels | First cost | Growth | Needs | Proto |
|---|---|---|---|---|---|---|
| Sharp Horns | +20% damage | 12 | 19 | ×1.38 | - | built |
| Hot Hooves | burn deals +25% more | 6 | 36 | ×1.5 | Sharp Horns | built |
| Lucky Horn | +5% chance of a double hit | 5 | 48 | ×1.55 | Sharp Horns | built |
| Blazing Charge | the first launch of each wave hits x3 | 3 | 96 | ×1.8 | Lucky Horn | later |
| Shadow Burner | +15% damage to corrupted elites | 5 | 84 | ×1.6 | Hot Hooves | built |
| **Wildfire** ★ | burning monsters spread fire when they die (off until bought) | 1 | 216 | - | Hot Hooves | built |
| **Evolve: Form 2** ★ | Emberhorn evolves (needs wave 12 reached) | 1 | 720 | - | Wildfire; wave 12 reached | built |
| Magma Horns | Form 2: horns leave magma pools | 5 | 192 | ×1.6 | Evolve: Form 2 | later |

**Launch**

| Node | Does | Levels | First cost | Growth | Needs | Proto |
|---|---|---|---|---|---|---|
| Strong Legs | +10% launch speed | 8 | 24 | ×1.45 | - | built |
| **Auto-Launch** ★ | Emberhorn waits about 1 s at home, then launches at the closest monster; drag during the wait to aim it yourself | 1 | 60 | - | Strong Legs | built |
| Quick Return | Auto-Launch waits 0.1 s less at home | 10 | 43 | ×1.5 | Auto-Launch | built |
| Springy Hide | +6% speed after each bounce (resets each launch) | 5 | 53 | ×1.6 | Strong Legs | built |
| Rebound | +1 bounce back up on the way home (off the ward when it is up) | 5 | 120 | ×2.2 | Strong Legs | built |
| **Hunter's Eye** ★ | aimed launches (dragged by you) deal x1.25 | 1 | 72 | - | Strong Legs | built |
| Keen Eye | +8% aim bonus | 5 | 60 | ×1.6 | Hunter's Eye | built |
| Steady Aim | +10% of auto launches count as aimed | 4 | 96 | ×1.9 | Hunter's Eye, Auto-Launch | later |
| Wall Runner | +5% damage per wall bounce | 5 | 72 | ×1.6 | Springy Hide | later |
| **Twin Launch** ★ | every 5th launch fires two Emberhorn shots | 1 | 360 | - | Quick Return, Springy Hide | built |
| Ember Trail | flying Emberhorn leaves a fire trail | 3 | 216 | ×1.8 | Twin Launch | later |

**Heart**

| Node | Does | Levels | First cost | Growth | Needs | Proto |
|---|---|---|---|---|---|---|
| Ember Heart | +20% Heart HP | 15 | 24 | ×1.42 | - | built |
| **Ember Ward** ★ | a glowing arc over the Heart; monsters must break it (ward HP = 30% of Heart HP) before they reach the Heart | 1 | 108 | - | Ember Heart | built |
| Thick Ward | +20% ward HP | 5 | 72 | ×1.6 | Ember Ward | built |
| Ward Mend | a worn or broken ward regains 15% HP after each wave | 3 | 96 | ×1.8 | Ember Ward | later |
| **Ward Pulse** ★ | when the ward breaks it pulses, pushing monsters near it back up (control limit applies) | 1 | 264 | - | Thick Ward | later |
| Guiding Arc | bounces off the ward turn 10° toward the nearest monster | 3 | 144 | ×1.9 | Ember Ward, Rebound | later |
| Heart Glow | the Heart heals 2% after each wave | 5 | 60 | ×1.6 | Ember Heart | built |
| Heat Haze | monsters near the Heart are 5% slower | 5 | 72 | ×1.6 | Ember Heart | later |
| Burning Ward | monsters clawing at the ward catch fire | 5 | 96 | ×1.6 | Ember Ward | later |
| **Ward Flare** ★ | each bounce off the ward bursts into flame | 1 | 288 | - | Burning Ward, Rebound | later |
| **Last Ember** ★ | once per attempt the Heart survives a breaking blow | 1 | 240 | - | Heart Glow | built |
| Ember Roots | the Heart takes 20% less damage from bosses | 3 | 144 | ×1.8 | Heat Haze | later |
| Long Fuse | +10 s on the timer at the start and on the most it holds | 5 | 36 | ×1.6 | Ember Heart | built |
| Kindling | +0.2 s more per kill | 5 | 60 | ×1.7 | Long Fuse | built |

**Skill (Flare Burst)**

| Node | Does | Levels | First cost | Growth | Needs | Proto |
|---|---|---|---|---|---|---|
| **Flare Burst** ★ | unlocks Emberhorn's skill | 1 | 48 | - | - | built |
| Quick Spark | the skill needs 1 hit less to charge | 4 | 72 | ×1.9 | Flare Burst | later |
| Bigger Flare | +20% skill damage | 8 | 48 | ×1.5 | Flare Burst | built |
| Wide Flare | +15% skill radius | 3 | 96 | ×1.8 | Bigger Flare | later |
| Afterglow | the skill leaves burning ground | 3 | 120 | ×1.8 | Wide Flare | later |
| **Heart of Flame** ★ | the skill deals x2 to bosses | 1 | 264 | - | Bigger Flare | built |
| **Overcharge** ★ | the meter can hold a second charge | 1 | 384 | - | Quick Spark | later |

**Valor**

| Node | Does | Levels | First cost | Growth | Needs | Proto |
|---|---|---|---|---|---|---|
| Valor | +15% Valor | 10 | 48 | ×1.55 | - | built |
| Brave Waves | +8% Valor from kills | 5 | 60 | ×1.6 | Valor | built |
| Lucky Embers | 5% of kills drop double Valor | 5 | 72 | ×1.7 | Valor | later |
| Boss Bounty | +25% Valor from boss damage | 4 | 96 | ×1.8 | Brave Waves | later |
| **New Record** ★ | passing your best wave pays x3 for that wave | 1 | 168 | - | Brave Waves | later |
| **Ember Market** ★ | every Fire node costs 10% less | 1 | 480 | - | Lucky Embers | later |

First costs are ×2.4 the first draft since kills pay Valor (2026-12-07): the first win stays
on attempt 9.

**Challenges (goal first, then buy)**

| Node | Does | Levels | First cost | Growth | Needs | Proto |
|---|---|---|---|---|---|---|
| Untouched | reach wave 8 with no Heart damage → +10% damage | 1 | 96 | - | - | built |
| Sharpshooter | 20 aimed hits in one attempt → +15% aim bonus | 1 | 96 | - | Hunter's Eye | built |
| Ricochet | one launch with 10 bounces → +10% damage | 1 | 120 | - | Springy Hide | built |
| Flare Master | 5 skills in one attempt → +8% damage | 1 | 144 | - | Flare Burst | later |
| Face the Boss | reach the chapter boss → +20% Valor | 1 | 144 | - | - | built |
| Swift | clear waves 1-10 in under 3 minutes → +10% launch rate | 1 | 192 | - | Auto-Launch | built |

The data is `tools/pacing/fire_chapter.json`; the game's `.tres` tree data must match it
(a test checks).

## 6. Pacing

`python3 tools/pacing/chapter_sim.py` plays a greedy player over the built nodes (buying
Auto-Launch as soon as it opens):

```
try      wave   min  total  valor  bought
  1         9   3.4    3.7    113  b_horns, b_horns, h_hp, b_horns
  2        11   3.8    7.9    176  s_flare, b_horns, h_hp, l_legs
  3        13   4.4   12.7    236  l_auto, l_eye, l_rate, b_horns
  4        14   4.5   17.5    311  h_hp, b_burn, c_sharp, l_rate, l_legs, v_gain
  5      boss   5.6   23.5    494  l_keen, b_horns, h_hp, b_wild, b_burn
  6      boss   5.3   29.1    600  l_rate, l_rebound, h_arc, l_legs, l_keen, l_bounce, v_gain
  7      boss   5.0   34.5    765  b_evolve, b_crit
  8      boss   4.6   39.4    914  b_horns, h_hp, l_rate, l_twin, b_burn, l_legs
  9 BOSS DOWN   4.3   44.1   1015  c_swift, l_keen, b_horns, h_hp, v_waves, c_untouched, c_brave, s_power
nodes owned at the end: 23 of 50; levels: {'b_horns': 8, 'b_burn': 3, 'b_crit': 1, 'b_wild': 1, 'b_evolve': 1, 'l_legs': 4, 'l_auto': 1, 'l_rate': 4, 'l_bounce': 1, 'l_rebound': 1, 'l_eye': 1, 'l_keen': 3, 'l_twin': 1, 'h_hp': 6, 'h_arc': 1, 's_flare': 1, 's_power': 1, 'v_gain': 2, 'v_waves': 1, 'c_untouched': 1, 'c_sharp': 1, 'c_brave': 1, 'c_swift': 1}
first win: attempt 9, 44 min  (target 6-12 attempts, 35-70 min) -> OK
```

First win on attempt 9 after about 44 minutes, attempts of 3.4-5.6 minutes (targets: 6-12
attempts, 35-70 min, 3-5 min each). The model is rough: the bot check below compares it with
the real game.

## 7. Build plan

| Step | Files |
|---|---|
| Landscape 640×360 base, integer scale, `expand`; boot → chapter | `project.godot`, `scenes/boot/` |
| Screen-wide arena: walls, lanes, march, launch power, sprite scale reshaped; values in data | `scenes/run/run.gd`, `systems/run_config.gd`, `data/run/` |
| Strip the mobile run flow (done 2026-12-07): one Emberhorn, no pick-1-of-3, coins, energy or squad; phone screens and events removed; mouse input; Windows and Linux presets; results with RETRY and TITLE | `scenes/run/run.gd`, `systems/run_state.gd` |
| Ember Heart and ward (fence renamed), Heart HP (done 2026-12-07, greybox) | `scenes/run/run.gd`, `scenes/run/creature_ball.gd` |
| Decimal damage and burn (done 2026-12-07) | `systems/run_state.gd`, `scenes/run/` |
| Fire spread flag (off by default) (done 2026-12-07) | `systems/run_config.gd`, `scenes/run/run.gd` |
| Auto-Launch with the home wait and drag-to-aim; aimed launches (done 2026-12-07) | `scenes/run/run.gd` |
| Boss parks near the top with a gap; rage bar (done 2026-12-07); Valor per HP share (done 2026-12-07, step 4b) | `scenes/run/run.gd`, `data/` |
| Corrupted fire elites (greybox aura on an existing monster) (done 2026-12-07; seen once the chapter has 6+ waves) | `data/monsters/`, `scenes/run/` |
| World theme and the moving battle (`world_look.md`) (done 2026-12-07) | `systems/world_theme.gd`, `data/themes/`, `scenes/ui/ui_kit.gd`, `scenes/run/run.gd` |
| Fire chapter data: 15 waves + boss (done 2026-12-07, step 4a; kinds in `monster_roster.md` §2) | `data/run/`, `data/waves/` |
| Tree data: one `TreeNodeData` per node; node effects applied to the run | `systems/tree_node_data.gd`, `data/tree/fire/*.tres` |
| Valor, node levels, challenge progress, best wave; **save v3** with a v2→v3 migration that archives the mobile fields (done 2026-12-07, step 4b; node buying and challenges are filled in 4c) | `systems/game_data.gd`, `systems/save_game.gd` |
| Results and tree screens | `scenes/chapter/` |
| Bot plays with node levels (`nodes=` argument) | `tests/bot_runs.gd` |
| Tests (below) | `tests/test_runner.gd` |

**Tests and pass conditions:**
- Node cost at level n equals `cost × growth^n`; buying spends exactly that Valor.
- A node cannot be bought until all its requirements are owned; "later" nodes never.
- A challenge node becomes buyable after its goal is met in one attempt, not before.
- Quitting mid-attempt keeps the Valor earned; Valor resets only on a new world.
- A v2 mobile save loads as v3 with the mobile fields archived and Valor at 0.
- With Auto-Launch, a headless 60 s attempt launches with no input; without it, none.
- An aimed launch deals ×1.25 with Hunter's Eye; an auto launch does not.
- Fire does not spread without Wildfire and does with it.
- The boss stops above its park line and the rage bar ends the attempt at the boss time.
- Every node in `fire_chapter.json` has a `.tres` with the same numbers.
- `python3 tools/pacing/chapter_sim.py` exits 0.
- **Bot vs sim:** at the sim's node levels after attempts 1, 5 and 9, the bot reaches within
  ±2 waves of the sim (else retune the sim or the data).

Effort: about 4-5 sessions. No PixelLab cost.
