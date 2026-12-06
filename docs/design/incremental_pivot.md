# Bounce Beasts as a Steam incremental (pivot brief)

Status: **decided** (owner, 2026-12-06). Nothing here is built yet. Next: the Fire chapter
prototype (`docs/design/fire_chapter_prototype.md`), an `egm-lite` review, then code.
**Everything is redesigned to fit each world** (owner): the arena, monsters, boss, upgrades and
music of a world all come from its element.

## 1. Pitch

Shadow has corrupted the beasts of four elemental worlds. Your horned beast launches itself
into the corrupted monsters again and again. Each time you lose, you keep a little **Valor**.
Spend it on permanent upgrades, then try the chapter again and get further. Beat the chapter
boss to free that world and move on. In the end you learn the Light that helped you was the
real enemy.

- **Not endless, no offline gains** (owner: "this is not a cookie clicker game"). Progress
  only comes from playing.
- The core of the old game stays: launching beasts that bounce off walls, the fence and
  monsters.

## 2. The loop

Structure reference: Booster Pack Heroes (lose, keep a meta currency, upgrade, retry, beat the
chapter boss to open the next chapter). We copy that pattern only, never its art, names,
packs, screens or wording.

1. **Attempt:** the chapter is one battle of waves (about 15) and then the chapter boss. The
   beast launches on its own. Aiming a launch yourself pays a bonus (×1.5 damage), so active
   play is faster but idling still works.
2. **Defeat:** the fence breaks. You keep the Valor earned from every wave reached and from
   damage dealt to the boss.
3. **Upgrade screen** between attempts: permanent upgrades bought with Valor (damage, launch
   speed, fence bounces, skill charge, fence HP, Valor gain, aim help, evolve).
4. **Retry** in one click. Each attempt reaches a little further.
5. **Chapter boss beaten:** the world is freed and the next chapter opens. Upgrades that belong
   to the world stay with it; a few global ones carry on.

Feel targets: an attempt takes 3-5 minutes; a chapter's first win takes 6-10 attempts and
30-60 minutes (`tools/pacing/chapter_sim.py`).

## 3. Worlds and story

| # | World | Hero | Enemies | Its twist (ideas) |
|---|---|---|---|---|
| 1 | Fire | **Emberhorn** | Shadow-corrupted fire beasts | Burn, lava walls |
| 2 | Water | **Ripplehorn** | Corrupted water beasts | Splits, currents that bend shots |
| 3 | Earth | **Terrahorn** | Corrupted earth beasts | Shields, quakes, rock walls |
| 4 | Air | **Galehorn** | Corrupted air beasts | Wind, gusts, **lightning as an upgrade** (no Lightning world) |
| 5 | Shadow | All 4 heroes, each with **shadow abilities** | Shadow's own army | A special boss that looks like the final boss but is not |
| 6 | Final | **The four elements combined** (one avatar-like beast) | The Light's army | The true final boss: the evil Light |

**Story (owner):** the Shadow world is corrupt. The **Light** guides the four heroes against
it, but it used the Shadow's corruption, and the heroes, to steal power from behind. When the
Shadow world falls: "it was evil Light all along", and the true final world opens.

The Light's beast is **Aurelhorn** (golden, holy, trusted), revealed later under an evil name.

Ideas the owner asked for later (not decided): each hero's shadow abilities in world 5; the
combined final beast; evil names.

## 4. The beasts

One species, a horned dragon-calf, in six element looks (`docs/concept/concept_15_element_beasts.jpg`):

| Element | Name | Role in the story |
|---|---|---|
| Fire | Emberhorn | Hero of world 1 (the starter) |
| Water | Ripplehorn | Hero of world 2 |
| Earth | Terrahorn | Hero of world 3 |
| Air | Galehorn | Hero of world 4 |
| Shadow | Gloomhorn | The corruption's beast; needs an evil name too |
| Light | Aurelhorn | The helper who turns out to be the villain |

- **Forms come from meta "Evolve" upgrades** bought with Valor (Form 2 mid-chapter, Form 3
  later), each adding a behaviour, not only numbers.
- The old roster (Emberkit, Dewdrop and the rest) leaves the Steam game; it stays on the
  `mobile` branch.

Evil name proposals (owner to pick or replace):
- Gloomhorn's evil name: **Dreadhorn**, **Hexhorn**, **Nighthorn**.
- Aurelhorn's reveal: **Glarehorn**, **Searhorn**, **Lumenmaw**.

## 5. What carries over from the mobile game

| Mobile | Steam incremental |
|---|---|
| Drag to aim each launch | Auto-launch; aiming pays a bonus; an upgrade aims more shots for you |
| 3-5 min runs, 5 waves + boss | One chapter battle (about 15 waves + boss), replayed until beaten |
| Pick 1 of 3 between waves | Permanent upgrade screen between attempts |
| Abilities and charged skills, fence bounce | Stay; upgrades improve them |
| Levels, stars, gacha, pity, energy, login gift, events | Gone from the Steam build (kept on `mobile`) |
| Worlds 1-2, 10 stages each | 6 chapters, one world each, all redesigned |
| Comic story, tutorial coach | Stay, rewritten for the new story |

## 6. PC screen and tech

- Widescreen 16:9 at a 1280×720 base, scaled to 1080p and the Steam Deck's 1280×800. GL
  Compatibility renderer for low-end PCs. Mouse first; keyboard and controller later.
- Numbers stay small (a chapter-based game, not an endless one): plain floats are enough, no
  BigNumber.
- Balance in data (`data/*.tres`); `tools/pacing/chapter_sim.py` checks pacing, and the bot
  (`tests/bot_runs.gd`) checks the real physics.
- Save: `user://save.json` with its versioning carries over. Steam Cloud later.

## 7. Price and length (to revisit)

Earlier choice: $6.99 and about 20 hours. Six chapters at 1-2 hours each suggest **8-12 hours**,
which fits $5-7 well. Decide after the Fire prototype shows how long a chapter really takes.

## 8. Build order (each step ends with a go/no-go)

1. **Fire chapter prototype** (greybox): the loop, Valor, the upgrade screen, the boss,
   widescreen. Gate: is it fun to lose, upgrade and retry for 30 minutes?
2. **Emberhorn art** (PixelLab, needs its own yes) and the Fire world redesign.
3. **Water, Earth, Air chapters**, then Shadow and the final world, the story scenes.
4. **Demo and store page** (`steam-store-launch-ops`), Next Fest, launch (`steam-publish`).

## 9. Owner's decisions (2026-12-06)

1. Name: **Bounce Beasts**.
2. Play: mixed (auto-launch, aimed launches pay a bonus). **No offline gains, not endless.**
3. Loop: lose, keep Valor, upgrade, retry; the chapter boss opens the next chapter.
4. Worlds: Fire, Water, Earth, Air, Shadow, Final (the four combined). No Lightning world;
   lightning may become an Air upgrade.
5. Beasts: one species in six elements (names in §4). Forms via meta Evolve upgrades.
6. Screen: widescreen, low-end PCs. Mobile code kept on the `mobile` branch.
7. Everything is redesigned to fit each world.
