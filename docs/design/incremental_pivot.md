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
- The core of the old game stays: launching beasts that bounce off walls, the Heart's ward and
  monsters.

## 2. The loop

Structure reference: Booster Pack Heroes (lose, keep a meta currency, upgrade, retry, beat the
chapter boss to open the next chapter). We copy that pattern only, never its art, names,
packs, screens or wording.

1. **Attempt:** the chapter is one battle of 15 waves and then the chapter boss. Monsters
   march on the world's **Elemental Heart** (Ember Heart, Tide Pearl...), guarded by a glowing
   **ward** the beast bounces off. At first the player aims every launch; **Auto-Launch** and
   the aimed-launch bonus (**Hunter's Eye**) are upgrades bought in the tree.
2. **Defeat:** the Heart breaks. You keep the Valor earned from every wave reached and from
   damage dealt to the boss.
3. **Upgrade tree** between attempts: each world has its own tree (about 45-60 nodes) in five
   branches (Beast, Launch, Heart, Skill, Valor) plus challenge nodes. Keystones add mechanics
   (Auto-Launch, evolve, Wildfire); challenges unlock nodes by doing something in battle.
   **Each new world resets the tree and Valor** (Auto-Launch included) and adds new, more
   interesting nodes. The global **Horn tree** (Horns from chapter bosses) never resets: it
   makes each world faster than the last and holds special and secret upgrades. Details:
   `docs/design/world_trees.md`.
4. **Retry** in one click. Each attempt reaches a little further.
5. **Chapter boss beaten:** the world is freed and the next chapter opens. Upgrades that belong
   to the world stay with it; a few global ones carry on.

Feel targets: an attempt takes 3-5 minutes; a chapter's first win takes 6-12 attempts and
35-70 minutes (`tools/pacing/chapter_sim.py`).

## 3. Worlds and story

| # | World | Hero | Enemies | Its twist (ideas) |
|---|---|---|---|---|
| 1 | Fire | **Emberhorn** | Shadow-corrupted fire beasts | Burn, lava walls |
| 2 | Earth | **Terrahorn** | Corrupted earth beasts | Rock armour, rockslides, crystals; echoes Fire (magma) |
| 3 | Water | **Ripplehorn** | Corrupted water beasts | Splits, currents that bend shots; steam, mud |
| 4 | Air | **Galehorn** | Corrupted air beasts | Wind, gusts, **lightning as an upgrade** (no Lightning world) |
| 5 | Shadow | All 4 heroes, each with **shadow abilities** | Shadow's own army | A special boss that looks like the final boss but is not |
| 6 | Final | **The four elements combined** (one avatar-like beast) | The Light's army | The true final boss: the evil Light |

**Story (owner):** the Shadow world is corrupt. The **Light** guides the four heroes against
it, but it used the Shadow's corruption, and the heroes, to steal power from behind. When the
Shadow world falls, its beast **Gloomhorn** is freed from the corruption and tells the heroes
the truth: "it was evil Light all along". The true final world opens, and Gloomhorn fights
beside the heroes against the Light.

The Light's beast is **Aurelhorn** (golden, holy, trusted). At the reveal it becomes
**Searhorn**: the Light is what corrupted the Shadow, so Searhorn has **corruption powers and a
corruption form** (owner, 2026-12-06).

Ideas the owner asked for later (not decided): each hero's shadow abilities in world 5; the
combined final beast; Searhorn's corruption powers.

## 4. The beasts

One species, a horned dragon-calf, in six element looks (`docs/concept/concept_15_element_beasts.jpg`):

| Element | Name | Role in the story |
|---|---|---|
| Fire | Emberhorn | Hero of world 1 (the starter) |
| Water | Ripplehorn | Hero of world 3 |
| Earth | Terrahorn | Hero of world 2 |
| Air | Galehorn | Hero of world 4 |
| Shadow | Gloomhorn, corrupted: **Hexhorn** | Corrupted by the Light; cleansed when the Shadow world falls, then helps you in the final world |
| Light | Aurelhorn, revealed: **Searhorn** | The helper who turns out to be the villain; corruption form |

- **Forms come from meta "Evolve" upgrades** bought with Valor (Form 2 mid-chapter, Form 3
  later), each adding a behaviour, not only numbers.
- The old roster (Emberkit, Dewdrop and the rest) leaves the Steam game; it stays on the
  `mobile` branch.


## 5. What carries over from the mobile game

| Mobile | Steam incremental |
|---|---|
| Drag to aim each launch | Still the start; Auto-Launch and the aim bonus are tree upgrades |
| 3-5 min runs, 5 waves + boss | One chapter battle (about 15 waves + boss), replayed until beaten |
| Pick 1 of 3 between waves | Permanent upgrade screen between attempts |
| Abilities and charged skills | Stay; tree nodes improve them |
| The fence on the defence line | The Elemental Heart and its ward (same bounce rules) |
| Levels, stars, gacha, pity, energy, login gift, events | Gone from the Steam build (kept on `mobile`) |
| Worlds 1-2, 10 stages each | 6 chapters, one world each, all redesigned |
| Comic story, tutorial coach | Stay, rewritten for the new story |

## 6. PC screen and tech

- Landscape and screen-wide: 640×360 base, integer-scaled to 1280×720 and 1080p, with
  extra height on the Steam Deck. The arena fills the screen, everything reshaped to fit. GL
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

1. **Fire chapter prototype** (greybox): the loop, Valor, the Fire tree, the Ember Heart,
   the boss, widescreen. Gate: is it fun to lose, upgrade and retry for 30 minutes?
2. **Emberhorn art** (PixelLab, needs its own yes) and the Fire world redesign.
3. **Earth, Water, Air chapters**, then Shadow and the final world, the story scenes.
4. **Demo and store page** (`steam-store-launch-ops`), Next Fest, launch (`steam-publish`).

## 9. Owner's decisions (2026-12-06)

1. Name: **Bounce Beasts**.
2. Play: aim by hand at first; Auto-Launch and the aim bonus are upgrades. **No offline
   gains, not endless.**
3. Loop: lose, keep **Valor**, grow the upgrade tree, retry; the chapter boss opens the next
   chapter. Monsters attack the world's **Elemental Heart** (replaces the fence).
4. Worlds, in order: Fire, Earth, Water, Air, Shadow, Final (the four combined). No Lightning world;
   lightning may become an Air upgrade.
5. Beasts: one species in six elements (names in §4). Forms via Evolve nodes. Evil names:
   Hexhorn (Gloomhorn), Searhorn (Aurelhorn, with a corruption form).
6. Screen: widescreen, low-end PCs. Mobile code kept on the `mobile` branch.
7. Everything is redesigned to fit each world.
