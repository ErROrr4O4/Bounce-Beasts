# Incremental Games Studio: project rules for Claude

We make incremental (idle) games for Steam/PC. A mobile version may follow later. Studio name:
**Tickbloom** (pending trademark checks, `docs/business/marketing_and_launch.md` §5).

**Current game: Bounce Beasts**, a mobile bounce roguelite being turned into a Steam incremental
(plan: `docs/design/incremental_pivot.md`, decided 2026-12-06). Lose, keep Valor, grow an upgrade
tree, retry the chapter until its boss falls (monsters attack the world's Elemental Heart); **no offline gains, not endless**. Six worlds (Fire,
Earth, Water, Air, Shadow, Final; trees reset per world, `docs/design/world_trees.md`), each fully redesigned for its element. Heroes: one horned
species in six elements (Emberhorn, Ripplehorn, Terrahorn, Galehorn, Gloomhorn, Aurelhorn).
The old roster stays only on the `mobile` branch. Bounce combat carries over.
What the mobile game was and why: `docs/history/mobile_roadmap.md`. Owner's concept art:
`docs/concept/`.

## Stack
- Godot **4.7.2**, GDScript only, GL Compatibility renderer.
- **A PC game, not mobile:** landscape 640×360 base, integer-scaled (1280×720, 1080p), stretch
  `keep`; mouse and keyboard first, Esc pauses, small HUD in the corners, no events, low-end
  PCs (pivot brief §6, prototype §2). Phone-only screens and skills (`mobile-meta-ui`,
  `gacha-economy`) are for the `mobile` branch only.
- Art: PixelLab MCP (`.mcp.json`). Sound is code-made (`tools/make_sfx.py`).
- In cloud sessions Godot is at `/usr/local/bin/godot`.

## Layout
| Path | What |
|---|---|
| `data/creatures/*.tres` | `CreatureData`: one file per beast (forms, ability, skill). |
| `data/run/`, `data/waves/`, `data/biomes/`, `data/monsters/` | Combat tuning (`run_config.tres` is the chapter). |
| `systems/` | Pure logic and the `GameData` autoload (settings save). |
| `scenes/boot/`, `scenes/run/`, `scenes/ui/` | Title, battle (pause and results inside it), shared UI (`UiKit`, `HudBar`). |
| `assets/` | Sprites, audio, fonts; source and licence of each in `assets/CREDITS.md`. |
| `tests/test_runner.gd` | Headless tests; CI runs them on every push. |
| `docs/design/` | Design docs, one per system. Phone-era docs: `docs/history/mobile/`; phone skills: `docs/skills_archive_mobile/`. |
| `docs/plan/concept_fit.md` | Where the game still clashes with the concept, the fix and when. |
| `docs/plan/roadmap.md` | Phases and gates; where every approved idea is scheduled. |
| `docs/business/` | Marketing, Steam launch steps, business/tax/trademark how-to, music sources, AI-art cleanup. |
| `docs/design/story_bible.md` | Story, its references and how we tell it. |

## Rules
0. **Plan first (owner, 2026-12-06).** Before any change (code, data, docs, installs, generations),
   show the owner a short plan (what, why, files touched, cost) and wait for their yes. Once
   approved work is done and tested, commit and push it without asking. Read-only research and
   answering questions need no plan.
   **Build exactly what the owner approved (owner, 2026-12-07).** Every extra (a feature,
   option, layout change or shortcut they did not ask for) is a question first: list it, let
   them pick, build only what they picked. A mockup they approved is the spec; follow its
   layout.
1. **Balance numbers live in data, never hard-coded.** A tuning number typed in a `.gd` file
   moves to a `.tres`.
2. **Run the tests before every commit:** `godot --headless --path . --import` (once per fresh
   checkout), then `godot --headless --path . --script res://tests/test_runner.gd` (exit 0 = pass),
   then `python3 .claude/skills/godot-nodes-scenes/scripts/check_godot_project.py .`
3. New system → a design doc in `docs/design/` first, then tests in `tests/test_runner.gd` (name in `TESTS`).
4. Skills to load first:
   - Incremental economy, generators, big numbers, offline progress, prestige → `godot-genre-idle-clicker`.
     Its scripts are LGPL-3: write our own code from its patterns; never copy its scripts into the game.
   - Steam builds, depots, branches → `steam-publish`. Store page, wishlists, demo, Next Fest →
     `steam-store-launch-ops`. Press kit, trailer, GIFs, creator emails → `press-kit-trailer`.
   - Stages, waves, monsters, bosses, forms → `stage-wave-design`.
   - Hard bug → `diagnosing-bugs` (red test first). Editing skills or this file → `writing-for-agents`.
     Owner says "grill" → `grilling`.
   - Before building from a new design doc, review it with the `egm` plugin (`egm-lite`; full
     `egm-review` only for big docs, it is costly).
   - Reference games give patterns only; never copy their art, icons, layout or names.
5. Before any PixelLab call → read `STYLE.md` (locked, fantasy PC look) and check the budget (`get_balance`).
6. Offline-first: no server.
7. Commit `.uid` sidecar files; never commit `.godot/`, keystores or exports.
8. **Concept check (owner, 2026-12-07).** After every change, check the game against the
   concept above (PC, one horned hero per world, no events, no offline gains, fantasy look),
   update `docs/plan/concept_fit.md`, and tell the owner what still clashes. Find the clashes
   yourself; the owner should never have to point them out.

## Reminders for Claude
- Whenever a task lacks a good skill, tell the owner and suggest one to add.
- The fence bounce and charged skills (`docs/design/skills.md`) are built but untuned.
- Next build: `docs/design/fire_chapter_prototype.md`; pacing check `python3 tools/pacing/chapter_sim.py`.
- Steam AI disclosure: yes (owner). PixelLab art goes through a cleanup pass toward hand-made
  (`docs/business/marketing_and_launch.md` §7).
- Open items: music licence (sources in the business doc §6; UI font Lilita One is OFL); Steam
  name check for "Bounce Beasts"; Tickbloom trademark checks; Steamworks account and app fee
  before any Steam upload.
