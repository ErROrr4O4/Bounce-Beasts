# Concept fit

A running list of places where the game still clashes with the concept (`CLAUDE.md` top,
`docs/design/incremental_pivot.md`): a PC bounce incremental, one horned hero per world, no
events, no offline gains, a fantasy look. After every change Claude checks the game against the
concept, updates this list and tells the owner what is still off (CLAUDE.md "Concept check").

Each row: what clashes, what fixes it, and when. Fixed rows move to the bottom with the date.

## Open

| # | Clash | Fix | When |
|---|---|---|---|
| 1 | Title screen is the old phone painting and wooden logo (berries, wood sign) | New fantasy title painting and logo for PC | Art phase (phase 2) |
| 2 | Emberhorn uses the old Ember Fox sprites; its forms "Blazehorn" and "Solhorn" are placeholder names | Final Emberhorn art and form names (PixelLab + cleanup) | Phase 2 |
| 3 | Fire arena, its moving layers and the Ember Heart are greybox shapes drawn in code | Painted Fire floor layers and an Ember Heart sprite (same code paths, `world_look.md` §2) | Phase 2 (art) |
| 4 | Every Fire monster and the Cinder Tyrant is a greybox body (a coloured circle) | New Fire monster designs and art, one body per kind (`monster_roster.md` §1); never the old meadow or Gloom looks | Phase 2 (art) |
| 16 | Monsters closing in on the Heart crowd the launcher at the end of a wave; untested for feel | Owner playtest; spacing or a push-back if it reads badly | Step 4 playtest |
| 5 | UI wears the Fire theme, but as flat code-drawn panels and buttons; the wood textures remain for screens with no theme | Painted Fire panel and button art on `WorldTheme` (`STYLE.md` UI) | Art phase |
| 7 | Tree squares are plain (a star on keystones, no icons), and the tree's hover box, Valor chip and buttons still show the phone-era wood plank textures | Element icons per node (32 px, `STYLE.md` icons) and painted Fire panels | Art phase |
| 8 | One Emberhorn loses every attempt (bot: 0 % wins; with no nodes, skill locked, ends on wave 6 of 15 in the Fire chapter, about 5 min per attempt): expected until the tree arrives | Retune with the tree in place: the first attempts should lose, the tree should carry the player to the boss | Steps 3-4 (`tools/pacing/chapter_sim.py` + bot) |
| 11 | No music; sounds are the phone set | Fire music (licence open, business doc §6) | Phase 2 |
| 12 | `assets/ui/icons/` still holds a few phone upgrade icons (claws, momentum, snail, launch, gear) | Replace or drop when the tree icons are made | Step 4 |

## Fixed

| Clash | Fixed by | Date |
|---|---|---|
| Portrait phone layout | Landscape 640x360, arena fills the screen | 2026-12-07 |
| Big HUD boards, wave box, centre fence | Corner HUD, plain WAVE text, ward arc near the core | 2026-12-07 |
| Christmas title and event skin on PC | Events off; event code and art removed | 2026-12-07 |
| Wave progress meter shows when the next wave comes | Removed; no countdown anywhere | 2026-12-07 |
| Three-beast squad, pick-1-of-3 upgrades, coins and stars, energy, guests, Sleigh Ride | One Emberhorn; all removed | 2026-12-07 |
| Phone screens (hub, summon, shop, quests, mail, login gift, pet, beast info, evolve, guides, comics) | Removed (kept on the `mobile` branch) | 2026-12-07 |
| Touch input, Android back button, phone builds only | Mouse and Esc, touch emulation off, Windows and Linux builds | 2026-12-07 |
| "Tap to start" | "Click to start" | 2026-12-07 |
| Launch is manual every shot | Auto-Launch (flag or tree modifier), hand-aimed shots keep a bonus | 2026-12-07 |
| Damage is whole numbers | Decimal damage (0.1 steps, shown as 7.5) | 2026-12-07 |
| No Ember Heart at the core | Greybox Ember Heart under the launcher, dims and cracks with HP | 2026-12-07 |
| Same wood UI in every world | `WorldTheme` per world; Fire theme on the title, battle, pause and results | 2026-12-07 |
| The battle stands still | The defence charges: three scrolling layers and the corruption haze; stops at the boss; reduce-motion option | 2026-12-07 |
| Boss marches to the ward like any monster | Boss parks near the top with a rage bar | 2026-12-07 |
| Monsters march to a line instead of attacking the Heart | Monsters head for the Ember Heart and hurt it on touch | 2026-12-07 |
| Free ward arc and bounce from the start (nothing left to earn) | Both off; Rebound and Ember Ward become separate tree nodes | 2026-12-07 |
| Heart HP bar covered the arc's end | Bar placed right of where the arc meets the bottom | 2026-12-07 |
| A 5-wave Gloom test chapter; elites never appeared | The Fire chapter: 15 waves of five Fire kinds and the Cinder Tyrant; elites from wave 6 | 2026-12-07 |
| Old meadow and Gloom monster designs reused (Fire stand-ins, the Shadow army, Earth from the meadow concept sheet) | All removed; every kind is a new design (`monster_roster.md`); old files deleted | 2026-12-07 |
| No plan for which monsters attack each world | `docs/design/monster_roster.md`: kinds and variants for all six worlds | 2026-12-07 |
| STYLE.md described the phone wood look, meadow worlds and Gloom monsters | Rewritten for the fantasy PC look: horned heroes from `concept_15`, element palettes per world, new corrupted monster designs | 2026-12-07 |
| No Valor, best wave or saved progress; the boss paid nothing | Valor from kills (at least +1, more each wave) and per share of boss HP, banked on quit; HUD and results show it; save v3 keeps Valor, nodes, challenges and best wave per world | 2026-12-07 |
| Attempts ran long before the first death, so players met the tree late | Time limit: a draining timer that kills refill; at 0 the monsters rush the Heart ("TIME'S UP"); Long Fuse and Kindling add time | 2026-12-07 |
| No screen to spend Valor on | Ember Tree screen: the Heart in the centre, branches of square nodes joined by glowing roots, drag/WASD/zoom, minimap, hover box with BUY (Shift buys max), path to locked nodes, Fire embers and lava cracks; UPGRADE TREE on the results | 2026-12-07 |
| Ember Ward only drew an arc; no tree nodes existed | 50 tree nodes in data (29 built; 52/31 with the time nodes) with buying, locks, effects and challenges; the ward is a barrier monsters claw down | 2026-12-07 |
