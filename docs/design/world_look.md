# World look: themed UI and the moving battle

Status: decided by the owner 2026-12-07 (option A). Built in Fire prototype step 3
(`fire_chapter_prototype.md` §7, the Heart-to-elites rows plus this doc). Greybox now, drawn in code; painted art replaces it in the
art phase (roadmap phase 2) without changing the code paths below.

## 1. Every screen wears its world's look

- **What:** menus, buttons, panels, bars and HUD text take their colours from the world being
  played. Fire looks volcanic: obsidian-black panels with a glowing ember rim, molten-gold main
  buttons, ash-white text with a dark red-brown outline. Earth, Water and the rest get their own
  theme file when their world is built.
- **Data:** `WorldTheme` (`systems/world_theme.gd`, a `Resource`), one `.tres` per world in
  `data/themes/` (`fire.tres` first). `BiomeData` gets `@export var theme: WorldTheme`.
  Painted panel and button art (art phase) becomes optional texture fields on the same resource;
  until then panels and buttons are code-drawn `StyleBoxFlat`s.

  | Field (`Color`) | Fire | Used for |
  |---|---|---|
  | `panel_fill` | `#1d1416` | menu boards (the old wood panel) |
  | `panel_rim` | `#ff7a2a` | panel and button border |
  | `panel_glow` | `#ff6a1a` at 35 % | soft outer shadow around panels |
  | `panel_edge` | `#0a0506` | outer edge, text outline, dim layers (the old `OUTLINE`) |
  | `well_fill` | `#120c0d` | dark insets, bar tracks (the old `WOOD_DARK`) |
  | `card_fill` | `#2b1c1c` | inner cards (the old cream) |
  | `card_text` | `#f6d9b8` | text on cards (the old `INK`) |
  | `ribbon_fill` | `#8e2412` | title plates (the old ribbon) |
  | `text` | `#fbe9d6` | normal text (the old `TEXT`) |
  | `accent` | `#ffb238` | titles, highlights, shouts (the old `GOLD`) |
  | `neutral` | `#3b2624` | neutral buttons (the old `WOOD`) |
  | `main` | `#f09a1c` | the one main action (the old gold plate) |
  | `good` | `#c9601f` | confirm, Retry, Resume (the old green) |
  | `bad` | `#9e1f2a` | danger, quit, the Heart bar (the old red) |
  | `rim_light` | `#ffb07a` | light rims (the old `EDGE`, `WOOD_LIGHT`) |

- **Code:** `UiKit.theme: WorldTheme` (static) holds the active theme; `UiKit.use(theme)` sets
  it, `null` restores the wood look (tests reset it). The colour constants stay as **role keys**:
  `UiKit.tint(c)` returns the theme colour for a known constant (`WOOD→neutral`,
  `WOOD_DARK→well_fill`, `WOOD_LIGHT/EDGE→rim_light`, `GOLD/GOLD_DARK→main` for fills and
  `accent` for text, `GREEN→good`, `RED/DANGER→bad`, `OUTLINE→panel_edge`, `TEXT→text`,
  `CREAM/CREAM_DARK→card_fill`, `INK→card_text`) and any other colour unchanged (creature
  colours, rarity colours). Every builder runs its colours through `tint`: `label()` and
  `title()` (text), `box()`, `button()`/`plate()` (with a theme set, `plate()` returns a
  themed `StyleBoxFlat` instead of the painted texture), `panel(kind)` (`wood→panel_fill`,
  `well→well_fill`, `cream→card_fill`, `ribbon→ribbon_fill`). Code that draws with UiKit
  colours (`HudBar`, `ComboBadge`, `run.gd` `_draw`, `boot.gd`) calls `UiKit.tint` too.
- **When it is set:** the run calls `UiKit.use(biome.theme)` in `_ready`; the title screen uses
  the first world's theme (Fire, `boot.gd` `FIRST_THEME`) until a world choice exists.

## 2. The battle moves: the defence charges the corruption (option A)

- **Story:** the guardians carry the Elemental Heart toward the source of the corruption,
  fighting through the monsters it sends. Each wave the charge goes on; in the boss wave it
  slows and stops: the defence has reached the source, and the boss waits at the top.
  (`story_bible.md` gets this line.)
- **On screen:** the floor scrolls down past the fixed Heart, ward and launcher, so the screen
  reads as flying up toward the top. Three layers, each scrolled at its own share of the travel
  speed (parallax):
  1. **Deep layer** (0.4x): dim lava cracks and glowing seams far below.
  2. **Ground layer** (1x): the floor tiles and ember marks (today's greybox floor).
  3. **Near layer** (1.8x): sparks and ash streaking past, drawn as short lines.
  A **corruption haze** at the top edge marks where the monsters
  come from (`BiomeData.haze`, Fire set to dark violet); it thickens in the boss wave.
- **Speed:** `RunConfig.travel_speed` (28 px/s on the ground layer). Layer shares, near
  sparks and haze strength are `FeelConfig` "Moving battle" numbers: `parallax_deep` 0.4,
  `parallax_near` 1.8, `near_sparks` 26, `haze_boss_mult` 2.0, `reduced_motion_share` 0.25.
  The offset lives in `run.travel` (px, grows by speed x delta in `_process`, so hit-stop and
  slow motion slow it too).
- **When it moves:** while playing and between waves. When a boss wave starts (`_start_wave`
  on a wave with `boss`), the speed eases to 0 with a smoothstep over
  `RunConfig.travel_stop_time` (2.5 s) and the haze grows to `haze_boss_mult`. It stops on
  pause (the tree is paused) and on the results.
- **Painted floors** (art phase) scroll the same way: the tiled `biome.background` is drawn
  with its rows offset by `fposmod(travel, tile height)`.
- **Visual only:** monsters, beasts and the bot do not feel the scroll; physics is unchanged.
- **Reduce motion** (accessibility): `GameData.reduce_motion`, saved in "settings". The floor
  then moves at `reduced_motion_share` of its speed and the near layer is hidden. Switched in
  the pause menu ("Motion: Full" / "Motion: Reduced").
- **Low-end PCs:** every layer is a handful of rects and lines drawn in `_draw`, wrapped by
  `fposmod`; no new nodes per frame.
- **Story:** `docs/design/story_bible.md` gets the charge line above.

## 3. Step 3 battle rules (from `fire_chapter_prototype.md` §3)

The tree (step 4) changes these through `RunState.modifiers`, never by editing the shared
`run_config.tres`. Modifier keys named now: `fire_spread` (> 0 turns it on), `auto_launch`
(> 0 turns it on), `auto_wait_cut` (seconds off the wait), `aim_bonus` (share), `elite_damage`,
`bounces` (Rebound: extra home bounces), `ward` (> 0: Ember Ward puts the arc up).

| Rule | Data (default) | Notes |
|---|---|---|
| Ember Heart at the bottom centre, under the launcher | `RunConfig.heart_radius` (9) | Greybox: a glowing crystal in the theme's `main`; pulses; dims and cracks as HP falls |
| Monsters seek the Heart (owner, 2026-12-07) | - | Each monster's march point heads straight for the Heart (`Enemy.heart_pos`); its wobble shrinks over the last 60 px; touching it (`radius + heart_radius`) hurts the Heart. The red danger glow sits around the Heart and grows as the closest monster nears (`FeelConfig.danger_warn`) |
| No ward, no home bounce at the start (owner, 2026-12-07) | `RunConfig.ward_on` (false), `home_bounces` (0) | Two separate tree nodes: Ember Ward (`ward`) draws the arc (its barrier effect is built with the tree, step 4); Rebound (`bounces`) adds bounces back up, off a flat line above the launcher or off the arc when it is up. The Heart bar sits right of where the arc meets the bottom |
| Decimal damage | - | Float: `RunState.compute_damage` (at least 0.1), `Enemy.hp`/`max_hp`, `take_damage(float)`, `RunConfig.burn_damage` (1.0), skill damage, `stats.damage`. Heart HP and monster `attack` stay whole numbers. Shown with `UiKit.num(x)`: one decimal under 10 (`"%.1f"`, a trailing `.0` dropped), else rounded; used by floating numbers and the results |
| Fire spread | `RunConfig.fire_spread` (false) | On if the flag or `mod("fire_spread") > 0` |
| Auto-Launch | `RunConfig.auto_launch` (false), `auto_wait` (1.0 s) | On if the flag or `mod("auto_launch") > 0`. Home and ready, it waits `max(0.1, auto_wait - mod("auto_wait_cut"))`, then launches at the monster nearest the launcher. No monster: it keeps waiting. A press during the wait stops the timer; the release launches by hand |
| Aimed launches | `mod("aim_bonus")` (0) | Every launch the player drags by hand is aimed, with or without Auto-Launch. Its hits deal x(1 + aim_bonus) and count in `stats.aimed_hits` |
| Boss parks | `RunConfig.boss_park` (0.18 of the arena height; replaces `boss_entrance_depth`) | The boss rushes in to that line and stops there (wobbling in place), leaving a gap above it; it never marches to the Heart |
| Rage bar | `RunConfig.boss_rage_time` (90 s) | Starts when the boss reaches its park line; counts physics time (stops on pause); full: the boss smashes the Heart, defeat. A thin bar under the wave text in `bad` |
| Corrupted elites | `RunConfig.elite_from_wave` (6), `elite_share` (0.15), `elite_hp_mult` (2.5), `elite_attack_mult` (1.5) | `Enemy.is_elite`. Rolled with the run's RNG for wave-queue spawns from that wave on (never split pieces, summons or bosses; earlier waves draw nothing, so today's seeded runs are unchanged). Drawn with a dark violet aura and ember flecks |

Tuning stays as today until the chapter data and tree arrive in step 4; the bot still loses
with one beast (concept_fit #8).

### The Ember Ward barrier (step 4c)

- **Up:** the Ember Ward node (modifier `ward`) puts the arc up at the start of every attempt
  with **ward HP** = `RunConfig.ward_hp_share` (0.3) × the Heart's max HP × (1 + `ward_hp_pct`,
  Thick Ward), rounded, at least 1.
- **Clawing:** a monster whose body reaches the arc (`y + radius >= Ward.y_at(x)`) stops
  there and claws: it deals its `attack` to the ward at once, then every
  `RunConfig.ward_claw_every` (1.0 s). The claw timer counts down in physics time while the
  monster is not stunned and never resets, so knocking it off and back never claws faster.
  A clawing monster stands still (a hop in progress ends) and can be hit; it still burns, gets
  stunned and can be pulled. Anything below the arc while it stands (split pieces, summons,
  knockback, a hop) is held on its outer side. Bosses never reach it (they park).
- **Not the Heart:** ward damage never counts as Heart damage (Untouched, Last Ember, leaks,
  the danger flash); a claw past 0 is lost; a monster that reaches the Heart after the break
  deals its full `attack`.
- **Break:** at ward HP 0 the ward breaks for the rest of the attempt: the arc vanishes with a
  ring and the ward sound, every monster walks on to the Heart, and Rebound bounces off the
  flat line above the launcher instead (beasts in flight switch at once). Ward Mend (later)
  restores it.
- **Shown:** the arc's glow dims with its HP share; a thin ward bar in the theme's `main`
  sits above the Heart bar while the ward is up.
- **Not Valor:** a monster that claws or breaks the ward pays nothing until it is killed.

## 4. Tests

- Ember Ward: ward HP = 30 % of the Heart's max HP (x1.2 with one Thick Ward); a monster at
  the arc stops and claws `attack` at once and each second; at 0 the ward breaks, the monster
  walks on and the next home bounce uses the flat line; without the node nothing claws.

- `UiKit.tint` maps every role constant to the Fire theme's field and leaves other colours;
  a label, a button and a panel built under Fire use Fire colours; `UiKit.use(null)` restores
  the wood look (every test that sets a theme resets it).
- The run sets the Fire theme; the pause menu and results use it; the title uses Fire.
- `run.travel` grows while playing, does not change while paused, reaches a stop within
  `travel_stop_time` + 0.5 s of a boss wave starting, and grows at `reduced_motion_share` with
  reduce motion; `reduce_motion` saves and loads.
- Damage keeps decimals (a 2.5 hit leaves 7.5 of 10); `UiKit.num` shows `7.5`, `12`, `3`.
- Fire does not spread with the flag off and does with `fire_spread` on.
- Auto-Launch: a headless 3 s attempt launches with no input when on, none when off; a press
  in the wait plus release makes an aimed launch whose hit deals x1.25 with `aim_bonus = 0.25`.
- The boss stops at its park line (it stays there 5 s); the rage bar ends the attempt once
  `boss_rage_time` has passed after parking (test sets a short time).
- Elites: 1000 rolls with seed 7 at `elite_share` 0.15 give 15 % ± 3 %; an elite has
  `elite_hp_mult` x the HP; no elite rolls before `elite_from_wave`.
