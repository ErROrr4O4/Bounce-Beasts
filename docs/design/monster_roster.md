# Monster roster: what attacks each world

Status: **Fire decided** and built in step 4a (2026-12-07): `RunConfig.waves` is now
`data/waves/fire/wave_01..16.tres` (the 5 old test waves are gone); the other worlds are a starting
list, fixed when each world is built. Owner's rule: every world's monsters are its own element's
beasts, corrupted by the Shadow (`story_bible.md`), and everything is redesigned per world
(`incremental_pivot.md` §3). Archetypes and teaching rules: the `stage-wave-design` skill.
Ideas from other games are patterns only; every name and look here is ours.

**Every monster is a new design for this game (owner, 2026-12-07).** Nothing comes from the
phone version (the meadow and Gloom monsters, the mushroom set) or its concept sheets; the old
monster files and sprites are deleted (they live only on the `mobile` branch). Until a kind's
art is made, it is drawn as a greybox body in its own colour (`MonsterData.placeholder_color`).

## 1. Kinds and variants

- A **kind** is one monster species with one behaviour (walker, dodger, tank, hopper, ...).
- Every kind has **two variants** in its world:
  1. **Normal.**
  2. **Corrupted elite** (from `RunConfig.elite_from_wave`, wave 6): a dark violet aura with a
     gold glint (the Light's clue, `story_bible.md` §3), `elite_hp_mult` ×2.5 HP and
     `elite_attack_mult` ×1.5 attack. Same body, same behaviour. Built (step 3).
- A **golden** variant (rare, pays a lot of Valor) arrives later as a tree node in every world
  (`world_trees.md`, Golden Monsters). It is a third variant, not part of the base waves.
- **Pieces** (what a splitter bursts into) and **summons** are kinds of their own but are
  never elite.
- Each world has **one chapter boss** (it parks near the top, rage bar, `world_look.md` §3).
- Each world teaches **one new behaviour per kind**, and later worlds add behaviours that need
  new code (marked **new**). A world never needs a kind the hero's tree cannot answer.

| World | Kinds | Pieces | Looks with elites | Boss | New behaviours |
|---|---|---|---|---|---|
| 1 Fire | 5 | 1 | 10 + 1 | Cinder Tyrant | none (walker, dodger, tank, hopper, splitter, summoner exist) |
| 2 Earth | 6 | 1 | 12 + 1 | Monolith Colossus | burrow, rock armour, charge |
| 3 Water | 6 | 1 | 12 + 1 | Abyss Serpent | inflate, submerge |
| 4 Air | 6 | 0 | 12 | Tempest Roc | dive, glide, static, gust |
| 5 Shadow | 7 | 1 | 14 + 1 | Hexhorn | blink, curse |
| 6 Final | 7 | 1 | 14 + 1 | Searhorn | reflect, shield aura, two phases |

About 37 kinds, 74 kind-variant looks, 5 pieces and 6 bosses in all. The art phase draws one
body per kind; the elite variant is the same body with the code-drawn aura (a painted aura
later), so the art count is kinds + pieces + bosses (48).

## 2. Fire (Emberhorn): shadow-corrupted fire beasts (built, step 4a)

Uses only behaviours the code already has, plus one fix: a hit during a hopper's crouch
cancels its leap (`Enemy.take_damage`). Each kind is its own `MonsterData` in
`data/monsters/fire/` (name, description, tip, behaviour); until the Fire art (phase 2) it
draws a greybox body in `placeholder_color` (the art phase gives each kind its own new art).

| Kind | Archetype | Does | Teaches | First wave | Greybox colour |
|---|---|---|---|---|---|
| **Cinderling** | walker | A slow ember blob heading for the Heart | Aim and bounce chains | 1 | ember orange |
| **Ashwing** | dodger | An ash bat, faster, wide side-to-side flutter | Bank shots off the walls | 3 | ash grey |
| **Magmaback** | tank | A lava tortoise: slow, lots of HP | Burn and focus fire | 5 | dark lava red |
| **Flarepup** | hopper | A salamander that crouches (marker shown) and leaps toward the Heart | Hit it during the crouch to cancel the leap | 7 | bright orange |
| **Emberclump** | splitter | A cluster of embers that bursts into 3 Sparklets | Finish the pieces with long chains | 9 | red |
| Sparklet | piece | A tiny fast ember from an Emberclump | - | 9 | yellow |
| **Cinder Tyrant** | boss, summoner | Parks near the top; every 8 s plants 2 Cinderlings (1 s glowing ring first); rage bar | Kill the summons, then bounce off the top wall to hit it | 16 | crimson-violet |

**Stats** (first draft, tuned with the bot; the wave files are the source of truth):

| Kind | HP share | Attack | Speed | Radius | Wobble | Behaviour |
|---|---|---|---|---|---|---|
| Cinderling | 1.0 | 3 | 14 | 13 | 10 | - |
| Ashwing | 0.8 | 2 | 19 | 12 | 26 | - |
| Magmaback | 4.0 | 7 | 9 | 17 | 4 | - |
| Flarepup | 1.2 | 4 | 11 | 12 | 6 | hop every 3.5 s, 46 px, 0.8 s crouch |
| Emberclump | 1.6 | 4 | 12 | 15 | 6 | splits into 3 Sparklets |
| Sparklet | 25 HP | 1 | 24 | 7 | 6 | piece |
| Cinderling (summoned) | 70 HP | 3 | 14 | 13 | 10 | summon |
| Cinder Tyrant | see below | 20 | 8 | 30 | 6 | summons 2 every 8 s |

**HP rule:** wave n's total HP is `B × 1.28^(n-1)` (B = 100, wave 1's total: 20 seeded bot runs with no upgrades end on a median
wave 8, range 6-9, in about 5 minutes; 2026-12-07), split across its monsters by HP share. The boss wave's escort (6 Ashwings) holds
a quarter of wave 15's total; the boss has `B × 1.28^15 × 1.8` (the pacing model's
`boss_hp_mult`; `RunConfig.boss_hp_scale` is back to 1). The escort is the wave's normal
monsters, so it comes in before the boss.

**Waves** (`data/waves/fire/wave_01..16.tres`): one new kind at a time, shown first as a lead
group; escalation by mix before HP. Total wave HP grows about ×1.28 a wave (the pacing model,
`tools/pacing/fire_chapter.json`); the exact numbers live in the wave files and are tuned with
the bot.

| Waves | Mix |
|---|---|
| 1-2 | Cinderlings |
| 3-4 | Ashwings join (lead in wave 3) |
| 5-6 | Magmaback (lead in 5); elites start in 6 |
| 7-8 | Flarepups (lead in 7) |
| 9-10 | Emberclumps (lead in 9); the rush-in starts at 10 |
| 11-15 | All five, tighter spacing, more tanks and hoppers |
| 16 | Cinder Tyrant with an Ashwing escort |

## 3. Earth (Terrahorn): corrupted stone and crystal beasts (ideas)

Earth's twist is shielded and armoured monsters (`world_trees.md`: Boulder Body breaks rock
armour).

| Kind | Archetype | Does |
|---|---|---|
| Pebblit | walker | A rolling pebble critter |
| Delvemaw | disruptor (**new: burrow**) | A stone-jawed digger: sinks underground (a moving rubble trail, cannot be hit) and surfaces closer |
| Spinecrag | shield | Crystal spines on its back: hits from below deal little; bank off walls to hit it from above |
| Quakeleaper | hopper | Stone-legged; leaps toward the Heart after a crouch |
| Crystal Golem | tank (**new: rock armour**) | Its first hits only chip armour; once broken it takes full damage |
| Rubble Ram | disruptor (**new: charge**) | Stops, scrapes the ground (telegraph), then dashes toward the Heart |
| Pebble shard | piece | What a broken golem's armour leaves behind |
| **Monolith Colossus** | boss | A walking standing-stone; stone plates shield it until broken; summons Pebblits |

## 4. Water (Ripplehorn): corrupted sea beasts (ideas)

| Kind | Archetype | Does |
|---|---|---|
| Bubblet | walker | A floating bubble critter |
| Reef Eel | dodger | Fast, weaves in long curves |
| Shellcrab | shield | Walks sideways; its shell faces the beast |
| Jellyglow | splitter | Bursts into droplets that make the beast Wet |
| Puffermaw | tank (**new: inflate**) | Grows bigger and tougher as it nears the Heart |
| Tidecaller | summoner | Calls Bubblets in small waves |
| Droplet | piece | From a Jellyglow |
| **Abyss Serpent** | boss (**new: submerge**) | Sinks out of reach for a few seconds between attack phases |

## 5. Air (Galehorn): corrupted sky beasts (ideas)

| Kind | Archetype | Does |
|---|---|---|
| Gustling | swarm | Tiny, fast, many at once |
| Stormhawk | disruptor (**new: dive**) | Hovers, marks a line, then dives at the Heart |
| Fogpuff | shield | A cloud that hides the monsters behind it from the aim line |
| Kite Ray | dodger (**new: glide**) | Rides wind lanes sideways across the arena |
| Thunderbug | tank (**new: static**) | Hitting it zaps the beast, slowing it briefly |
| Featherback | summoner | Sheds Gustlings |
| **Tempest Roc** | boss (**new: gust**) | Its wingbeats push the beast off course (telegraphed) |

## 6. Shadow (all four heroes): the Shadow's own army (ideas)

| Kind | Archetype | Does |
|---|---|---|
| Umbrit | walker | A living drop of shadow ink |
| Nightflit | dodger | A moth of dusk that flits side to side |
| Duskshell | shield / tank | A heavy shell of hardened night |
| Blinkshade | disruptor (**new: blink**) | Vanishes and reappears a little closer (marker first) |
| Hexling | disruptor (**new: curse**) | While alive, the Heart loses a little HP over time |
| Voidbrood | summoner | Hatches Umbrits |
| Shell shard | piece | Splinters of a shattered Duskshell |
| **Hexhorn** | boss | Gloomhorn, corrupted; looks like the final boss but is not; freed when beaten |

Corrupted elites of all four earlier worlds also appear here, as echoes.

## 7. Final (the combined beast): the Light's army (ideas)

| Kind | Archetype | Does |
|---|---|---|
| Gildling | walker | Golden, too bright, smiling |
| Lightwing | dodger | Fast radiant bird |
| Prismite | disruptor (**new: reflect**) | Bounces the beast back at a sharper angle |
| Halo Warden | support (**new: shield aura**) | Shields the monsters near it until it falls |
| Sunflare | splitter | Bursts into Glints |
| Radiant Herald | summoner | Calls Gildlings |
| Glint | piece | From a Sunflare |
| **Searhorn** | boss (**new: two phases**) | Aurelhorn unmasked; its corruption form takes over at half HP |

## 8. Tests (Fire, step 4a)

- The chapter has 15 waves then a boss wave; each kind first appears in its wave above, as a
  lead group (Cinderlings in wave 1 need none); wave 15 holds over 10× wave 1's HP.
- Every Fire kind has a name, description and loss tip, and either art with idle and hit poses
  or a greybox colour; the Flarepup hops after a crouch, a hit in the crouch cancels the leap;
  the Emberclump splits into 3 Sparklets; the Cinder Tyrant summons Cinderlings.
- Elites: `elite_from_wave` is 6 (inside the chapter); the seeded share and the "none before"
  rule are checked by `test_elites` (step 3).
- Bot, by hand before committing: 20 seeded runs with no upgrades end on a median wave of
  5-9 (the pacing model's first attempt reaches 9). Not in CI (it takes minutes).
