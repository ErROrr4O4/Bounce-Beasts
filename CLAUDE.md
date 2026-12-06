# Bounce Beasts: project rules for Claude

Pixel-art creature collector for mobile (Android first). Each 3-5 minute run is a top-down
bounce roguelite: monsters march down in real-time waves; squad creatures come up in order automatically
(a creature still out is skipped); drag to aim and launch it upward; it ricochets off walls and monsters only (no pegs, no gravity) and triggers
its ability; pick 1 of 3 upgrades between waves; boss wave last. Owner's concept art:
`docs/concept/`. Each world has its own look (`data/biomes/`); World 1 is a green meadow.
Creatures come from a transparent gacha with pity. Concept and market research: the owner's
PDF "Gacha Market Research and Game Concept".

## Stack
- Godot **4.7.2**, GDScript only, GL Compatibility renderer (Android + Web).
- Portrait 360×640, integer scaling, pixel snap.
- Art and sound: PixelLab MCP (`.mcp.json`). Godot MCP is also configured.
- In cloud sessions Godot is at `/usr/local/bin/godot` (installed by the environment setup
  script).

## Layout
| Path | What |
|---|---|
| `data/creatures/*.tres` | `CreatureData`: one file per creature. Add creatures here, not in code. |
| `data/banners/*.tres` | `BannerData`: odds, pity, featured. The odds screen and the roll read the same file. |
| `data/stages/*.tres` | `WorldData` (world_1) and `StageData` per stage; each stage points at its run config. |
| `data/waves/*.tres`, `data/run/run_config.tres`, `data/upgrades/`, `data/biomes/` | Run tuning: waves, abilities, upgrades, world colours. |
| `data/economy/` | Currencies, rewards, prices (Phase 3). |
| `systems/` | Pure logic (`gacha.gd`, `save_game.gd`) and the `GameData` autoload (holds the saved state). |
| `scenes/boot/`, `scenes/run/`, `scenes/meta/` | Screens: title (boot), run + results, home hub (tabs, stage path) and pre-battle (meta). |
| `scenes/ui/` | Shared UI code: `UiKit` (colours, panels, buttons, floor) and `Meter` (smooth-filling bar). |
| `assets/` | Sprites, audio, fonts (record source and licence for each). |
| `tests/test_runner.gd` | Headless tests; CI runs them on every push. |

## Rules
0. **Plan first (owner, 2026-12-06).** Before any change (code, data, docs, installs, generations,
   commits), show the owner a short plan (what, why, files touched, cost) and wait for their yes.
   Read-only research and answering questions need no plan.
1. **Balance numbers live in data, never hard-coded.** If you type a tuning number in a `.gd`
   file, move it to a `.tres`.
2. **Run the tests before every commit:**
   `godot --headless --path . --import` (once per fresh checkout), then
   `godot --headless --path . --script res://tests/test_runner.gd` (exit code 0 = pass).
   Also run `python3 .claude/skills/godot-nodes-scenes/scripts/check_godot_project.py .`
3. New system → new tests in `tests/test_runner.gd` (add the function name to `TESTS`).
4. Anything about pulls, pity, currencies, shop, passes or offers → load the `gacha-economy`
   skill first and follow its rules (shown odds, one price for all, nothing paid expires).
   Home hub, tabs, meters, claims or the back button outside a run → load `mobile-meta-ui`.
   New stages, waves, monsters, bosses, side modes or what a form adds → load `stage-wave-design`.
   Plugins (in `.claude/settings.json`): before building from a new design doc in `docs/design/`,
   review it with `egm-lite` (fresh-eyes review; full `egm-review` for big ones, it is costly).
   `unslop` is for web pages only (playtest page, store or landing page), not Godot screens.
   `claude-code-setup` recommends hooks, agents and MCP servers when asked.
   `ecc` (ECC agent toolkit, owner 2026-12-06, minimal hooks): general skills and rules; where they
   disagree with this file or a project skill, this file wins.
   Hard bug → `diagnosing-bugs` (red test first). Editing skills or this file → `writing-for-agents`.
   Owner says "grill" or wants a plan stress-tested → `grilling`. (Adapted from Matt Pocock's skills, MIT.)
   Analytics/telemetry (Phase 3) → `game-analytics-setup`. Launch prep (Phase 5) → `game-launch` (type its name)
   and `android-playstore-setup` (checklist only; Godot builds the AAB). Each has a Bounce Beasts note at the top.
   Reference games give patterns only; never copy their art, icons, layout or names.
5. Before any PixelLab call → read `STYLE.md`. If it says NOT LOCKED, only greybox or
   explicitly approved test generations. Watch the generation budget (`get_balance`).
6. Keep the game offline-first; no server until Phase 3 decides one.
7. Commit `.uid` sidecar files; never commit `.godot/`, keystores or exports.

## Roadmap (each phase ends with a go/no-go gate)
- **Phase 0 Setup** ✅ project, data classes, gacha core, tests, CI.
- **Phase 1 Greybox (≈2 wks)** ✅ owner playtested 2026-12-03: keep, move on (`docs/phase1_brief.md`).
  Playtest link: https://errorr4o4.github.io/bounce-beasts/ (built by `.github/workflows/web.yml`
  on every push). Bot balance check: `godot --headless --path . --fixed-fps 60 --script res://tests/bot_runs.gd -- 100`.
  Target win rate 25-33% (31% on 2026-12-04 after the rule "a boss that reaches the line is a defeat", boss HP x0.72 via `RunConfig.boss_hp_scale`; earlier numbers counted runs that survived the boss leaking). Before that date the bot played on a square
  640×640 arena (headless window + `expand`), so older balance numbers are void; a test now checks
  the run sees the 360-wide phone screen.
  Scope: bottom launch, walls + monsters only, real-time waves, squad slots, 3 placeholder
  creatures with abilities, 5 waves with a boss, pick-1-of-3 upgrades, web build.
  Gate: 5 friends ask for "one more run" unprompted.
- **Phase 2 Art & feel (≈2 wks)** 🔨 juice layer in (`data/run/feel.tres`: shake, hit-stop,
  sparks, squash), code-made SFX (`tools/make_sfx.py`), Emberkit hero approved and style LOCKED, ready pose + flight spin,
  automatic launch order, idle "alive" animation (breathing, hops, hover, blinks), PixelLab pose
  animations (idle/ready/hit/cheer/ability, recipe in `STYLE.md`), Gloom monsters (3 + Gloom King
  boss, `data/monsters/`), Gloom death poofs and ability effects via pixelfx (`data/fx/`, `tools/fx/`). Still to do:
  UI and presentation (owner, 2026-12-03): (1) ✅ pause button + pause menu (resume, restart, quit to
  menu), auto-pause when the app loses focus, Android back button; (2) ✅ upgrade cards coloured and
  iconed by the creature/element they boost; (3) ✅ meadow background art; (4) ✅ UI skin from `STYLE.md`
  (pixel font, navy panels) for HUD, buttons and cards; (5) ✅ a real title screen; (6) ✅ Lilita One font and the menu shell: title → home hub (Squad, Pulls, Battle, Beasts, Shop tabs) → stage path → pre-battle → run → results with Retry. Pulls, Beasts and Shop say "coming" until save (Phase 3); stages 2-5 locked. (7) ✅ 8 new creatures, Form 1 art + abilities, bot-balanced, squad picking on the Squad tab
  (`docs/design/creatures_batch2.md`; forms 2-3 art in Phase 3). (8) ✅ 2026-12-04 restyle to the owner's concepts (`docs/concept/concept_02`-`07`, now the approach for all art and UI):
  wood/cream UI (`STYLE.md`), event skins on a base look (`data/skins/`, preview with `-- event` or `?event`; **until launch every event shows always**: `new_player.tres` `events_always_on`, owner 2026-12-04, turn off before Phase 5), hub tabs
  Play/Summon/Roster/Shop/Event (Event always in the bar; "stay tuned" when none runs) with a world map behind PLAY, energy shown (`data/economy/energy.tres`; spent with save in
  Phase 3), all Form 1 creatures and Gloom monsters redrawn with poses. Emberkit Forms 2-3 (Blazetail, Solflare), hub and upgrade icons and the holly trim redrawn too (2026-12-04); other creatures' Forms 2-3 come in Phase 3. (9) ✅ more concepts (`concept_08`-`12`); Roster became **Beasts** (owned creatures only, level up/evolve
  come with save); the team is picked on pre-battle from owned beasts (`GameData.owned`); World 1 arena, stage map and home
  backdrop redrawn (`WorldData.map_art`/`hub_art`). (10) ✅ battle screen and results from concept_11: wood frame,
  `HudBar` HP/wave bars, cream team slots and upgrade cards, VICTORY/DEFEAT plaques, results stat cards. (11) ✅ 2026-12-04 World 2 Mushroom Forest (`docs/design/world_2.md`): 3 stages, monster mixes (`WaveGroup`), splitters, shields, hoppers and a summoning boss as `MonsterData` behaviour fields, world tabs on the stage map, PixelLab art; bot per stage with `-- 100 stage=w2_s1` (see the doc). (12) ✅ 2026-12-04 10 stages per world (`docs/design/stages.md`): tall painted scrolling stage maps with the road painted in (`WorldData.map_stops`), mini boss on stage 5 (W1 Broodmother, W2 Big Puffcap), world boss on stage 10 (`StageData.boss_rank`), per-stage `RunConfig.hp_scale` tuned by the bot; stage clears and the home beast kept in `user://prefs.cfg` until the real save (Phase 3). Home beast: pick a favourite beast and form (HOME BEAST button or a beast's page); pat its head for hearts, over-pat it and it sulks (`scenes/meta/pet_beast.gd`, `data/home/pet.tres`). (13) ✅ 2026-12-04 title screen from `concept_13`: one painted battle scene (starters slingshotted into Gloom monsters) and a drawn logo, TAP TO START anywhere (`data/title/title.tres`); the Christmas event has its own snowy title with Twinkledeer's final form (`EventData.title`, preview with `-- event`). Gate: a 15-s clip looks good muted.
- **Phase 3 Vertical slice (≈4 wks)** 🔨 Owner said go 2026-12-04. (1) ✅ save (`docs/design/save.md`): `user://save.json`, guest account, starters on loan, UNLOCK ALL / RESET ALL in Settings for testing; accounts = guest now, Google sign-in + cloud save in Phase 5, iOS later. (2) ✅ summons: Pull Tickets, pity saved per `BannerData.pity_group` (carries between banners of a group), duplicates give shards (5/10/20/40), the Summon tab shows tickets, a live pity counter and the overall Legendary rate with pity (3.02%, `Gacha.effective_top_rate`), and the summon reveal (orb, rarity cards, tap to skip). The Summon tab scrolls (event banner above the standard one); Standard Den art, name sign, frame and summon button plates from PixelLab (2026-12-04). Limited banners play a showcase loop of the beast evolving (abilities in the practice battle: TRY IN BATTLE on every beast's info screen, dummy monsters and a boss that never die or march, form buttons for any team slot (tap the slot), TEAM picks the companions, flight trails grow with the form (Form 2 braided with orbiting sparks, Form 3 complete with afterimages and an aura, `STYLE.md` Flight look), `data/run/practice.tres`; owner 2026-12-05); limited banners are 50/50 with a guarantee (standard Legendaries drop there too; 140-pull worst case, event tickets 30 Snowflakes, cap 140); Twinkledeer Form 2 Relay and Form 3 Sleigh Ride (the whole ready team charges along its path, all piercing, pulling a red sleigh that leaves snow) work in the run (owner chose them 2026-12-05, `docs/design/limited_events.md`); two ticket kinds (2026-12-05): Pull Tickets for the Standard Den, Limited Tickets for limited banners (own icon, traded for Snowflakes on the Event tab; won runs during an event pay Snowflakes), both shown as icon chips on the Summon tab; every banner's INFO lists its pool (`scenes/meta/banner_pool.gd`), and a limited banner also has FEATURED for its beast's info; every beast has an info screen (`scenes/meta/beast_info.gd`, INFO on its beast page and on a limited banner): forms, ability numbers, where to get it; a form says "In battle" only with `CreatureForm.twist_in_battle` with an honest timer (`docs/design/banner_showcase.md`); Twinkledeer Forms 2-3 (Tinselbuck, Yulestag) drawn with poses; one UTC clock for dates; Reduce flashing in Settings (2026-12-04). (3) ✅ 2026-12-05 grow beasts (`docs/design/progression.md` §5): LEVEL UP (coins), STAR UP (shards), EVOLVE (level, stars, Sunseeds) on each beast's page with an evolution moment; saved level/stars/form power real runs; results pay coins (`data/economy/progression.tres`). (4) 🔨 onboarding (`docs/design/onboarding.md`): ✅ step A 2026-12-05: energy spent (World 1 first clears free, losses refunded), stage and world locks, recommended level per stage (map, pre-battle, defeat hint), stages pay Coins, Treats (level-up material) and first-clear Gems only (owner: Sunseeds and shards never from stages), 7-day login gift (starter shards + Sunseeds, World 2 takes ~3 days), feature unlocks (`data/onboarding/unlocks.tres`), unlosable tutorial stage `w1_t` with Emberkit alone, guests and joins (Dewdrop 1-1, Sparkbug 1-5), save v2. Next: B retune script (provisional, owner retunes for 7-10 worlds), C guides, D comic story. Scope: 4 biomes, boss, collection, gacha UI
  with pity, save, analytics, cloud-save/leaderboard choice. Gate: D1≈40%, D7≈15%.
- **Phase 4 Viral test** (parallel from Phase 2): clips, Discord.
- **Phase 5 Android soft launch**, **Phase 6 global + live ops.**

## Reminders for Claude (tell the owner at the right time)
- Style locked with the Emberkit hero (`STYLE.md`). Theme, squad relay and 3-form evolution are
  decided (`docs/design/theme_and_evolution.md`); starters, rarities, levels, skills, stars,
  shards and evolution costs in `docs/design/progression.md`; evolution UI and Sunseeds come with save in
  Phase 3. Warn the owner about the art budget (≈45 generations per 3-form line). PixelLab sound/music need Tier 2; sound is code-made
  for now (owner's choice), revisit before Phase 4 clips.
- **To do later (owner, 2026-12-04):** rarity look per `STYLE.md` "Rarity look". Done: no stars, rarity name badge with tier
  glow/sheen/twinkles, rarity-framed beast cards, painted button plates, battle danger-zone barricade. Summon reveal built 2026-12-04. Still to do: rarity glows
  in battle, limited (event) beasts' own card and effects.
- **Summon art, later (owner, 2026-12-04):** PixelLab art for the summon animation (replacing the code-drawn
  orb) and a summon background; (ticket chips with drawn icons: done 2026-12-05). Read `STYLE.md` first; check the generation budget.
- **Later (owner, 2026-12-04):** loading screens, and a "downloading data" screen if the game grows too big for the store install (Android asset packs / Play Asset Delivery). Raise it in Phase 5. `concept_14` (critter details, skill tree, item bag, squad synergy meter) is ideas for Phase 3's beast page, skills and synergy.
- **Whenever a task lacks a good skill, tell the owner** and suggest one to add (they asked
  for this). Known gaps: monetization/economy written sources (dev.to, Medium, Scott Fine,
  Castronova) could not be fetched; ask the owner to paste them when Phase 3 economy work
  starts. Analytics and Android release skills are installed (2026-12-04).
- Open items: Google Play name check for "Bounce Beasts"; music licence (UI font: Lilita One, OFL);
  PixelLab generation budget before Phase 3; Google Play developer account before Phase 5.
- **Roster target before launch (owner, 2026-12-05; later, not now):** 7 Common (one base beast per element; current Commons get reworked or moved up a rarity), 10 Rare, 10 Epic, 7 Legendary (one per element) + limited event beasts. Every banner release also adds new Rares and Epics, never a Legendary/Limited alone. Plan in `docs/design/progression.md` §2 "Roster target"; draft a roster doc for the owner before any art.
- Progression pacing (one creature maxed ≈ 3 months, Sunseeds are the lever) is in `docs/design/progression.md`; re-run `simulate_pacing.py` when costs change.
- The economy draft's first simulation shows unlucky free players miss a 2-week banner
  (p90 ≈ 16 days); resolve in Phase 3 (see `.claude/skills/gacha-economy/references/`).
