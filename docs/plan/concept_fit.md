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
| 3 | Fire arena is a greybox floor; no Ember Heart drawn at the core | Fire arena art, Ember Heart sprite under the ward | Step 3 (Heart greybox), phase 2 (art) |
| 4 | Monsters are the meadow Gloom set (Gloomlet, Murkbat, Shadebeetle, Gloom King) | Fire monsters and elites | Step 3 (elites greybox), phase 2 (art) |
| 5 | UI is the phone wood-and-cream kit (buttons, panels) | Fantasy UI set; STYLE.md restyle (needs the owner's yes) | Art phase |
| 6 | STYLE.md still describes the phone screens (summon banners, hub) | Rewrite for the PC look | Art phase, with the owner |
| 7 | No Valor counter, upgrade tree or best-wave on results | Valor, tree screen and results with Valor | Step 4 |
| 8 | One Emberhorn loses every attempt on wave 3 (bot: 0 % wins, 20 runs): the waves were tuned for a 3-beast squad | Retune with the tree in place: the first attempts should lose, the tree should carry the player to the boss | Steps 3-4 (`tools/pacing/chapter_sim.py` + bot) |
| 9 | Launch is manual every shot | Auto-launch option from the tree | Step 3 |
| 10 | Damage is whole numbers | Decimal damage for the tree's small steps | Step 3 |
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
