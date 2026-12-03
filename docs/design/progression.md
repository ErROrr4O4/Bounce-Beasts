# Creatures, rarities and progression

Owner direction, 2026-12-03. Starting values; every number goes into `data/` when Phase 3 builds
it (`data/economy/`, `data/creatures/`). Follows the gacha-economy rules (every pull useful,
shown odds, nothing paid expires, a free path to everything, no power creep).

## 1. The three starters (story)
| Stage | Found | Line | Role |
|---|---|---|---|
| World 1, stage 1 | Emberkit | Emberkit → Blazetail → Solflare | Fire striker (burn, spread) |
| World 1, stage 2 | Dewdrop | Dewdrop → Bubblump → Tidalith | Water splitter / controller |
| World 1, stage 3 | Sparkbug | Sparkbug → Voltshell → Stormhorn | Lightning wall-zapper |

- Given by the story, free, and **never obsolete**: they have Rare-level power and their relay
  links are built around each other, so the starting squad stays a good squad.
- They are also in the standard banner pool (as Rare), so a pulled starter is a duplicate that
  gives shards, never a dead pull.
- Story stages also drop starter shards, so a player can evolve all three without pulling.
- Every other creature comes from the gacha (standard and limited banners).

## 2. What rarity means
Rarity buys **variety and complexity, not a big stat gap**. A maxed Common must still be a good
pick, and a squad's relay chain matters more than its rarity.

| Rarity | Pull rate (base) | Power at equal investment | Ability design | Relay link (form 3) |
|---|---|---|---|---|
| Common | 58% | 100 | One simple on-hit effect (burn, knockback, slow) | Strong and simple: Commons get the best links, so they stay in squads |
| Rare | 30% | 110 | On-hit effect + one condition (on wall bounce, on 5th bounce) | Normal |
| Epic | 10% | 120 | Two triggers or an area effect; can bend the rules a little (pierce one monster, curve) | Normal |
| Legendary | 2% (3.0% effective with pity) | 130 | A signature mechanic that changes the board (gravity well, time slow, permanent split) + a small squad aura | Normal |
| Limited (event) | Event banner only | 130, never more | Legendary-tier signature mechanic with an event theme + unique look | Normal |

Rules:
- **No power creep.** A new Legendary or Limited is never stronger than the 130 budget; new
  ones bring new *mechanics*, not bigger numbers.
- **Limited creatures come back.** Each returns in a rerun at least once a year, and each event
  has a free path (event tokens → event shop) to earn the event creature by its end. Leftover
  event tokens convert to Coins.
- **Variety beyond rarity:** every creature has an **element** (fire, water, lightning, earth,
  air, light, shadow) and a **role** (striker, splitter, controller, support). The squad screen
  shows both so players build chains, not just rarity piles.

## 3. Progression outside runs (meta)
Run upgrades (pick 1 of 3) reset every run. These persist:

| System | What it does | Paid with | Caps |
|---|---|---|---|
| **Level** | +4% base damage per level | Coins (every run, daily quests) | Form 1: lv 10, Form 2: lv 20, Form 3: lv 30 |
| **Skill (ability level 1-5)** | Ability gets stronger (longer burn, more droplets, harder zaps) | Coins + **Element Crystals** of the creature's element (stages of that element's world, daily quests) | Form 1: skill 2, Form 2: skill 4, Form 3: skill 5 + relay link |
| **Stars (★1-★5)** | Traits; ★2 and ★4 gate evolution | **Shards** of that creature | ★1 on unlock |
| **Evolution (forms 1-3)** | New name, art, bigger body, raises level and skill caps | Level cap reached + star gate + **Sunseeds** | Form 2: ★2 + lv 10 + 5 Sunseeds; Form 3: ★4 + lv 20 + 15 Sunseeds |

So a creature grows on four tracks, and each evolution opens room on the others: level up to the
cap, star up with shards, evolve, then level and skill up further.

### Shards and duplicates (how evolution uses them)
- A duplicate pull gives shards of that creature, by rarity: **Common 5, Rare 10, Epic 20,
  Legendary/Limited 40**.
- Stars cost shards: ★2 = 10, ★3 = 20, ★4 = 40, ★5 = 80 (150 in total).
- So Form 2 (★2) needs **2 Common duplicates or 1 of anything rarer**, and Form 3 (★4, 70
  shards) needs about **14 Common, 7 Rare, 4 Epic or 2 Legendary duplicates**.
- **Wild Shards** count as shards of any creature you choose. Sources: daily quests, boss
  clears, event shops, and overflow (shards past ★5 turn into Wild Shards at 50%). They are the
  free path for any creature, so a duplicate is never wasted and nobody is stuck waiting on luck.
- Starters also get their shards from story stages.

### Star traits (example: Emberkit line)
- ★2: +5% damage. ★3: first trait (burns last 0.5 s longer). ★4: +5% damage. ★5: second trait
  (burning monsters take +10% damage) and a gold frame.
- Each creature has its own two traits; Commons get traits that feed the relay chain.

### Free-player check (to simulate in Phase 3)
At ~6 free pulls a day and a Phase 3 pool of about 8 Common, 6 Rare, 5 Epic, 2 Legendary:
- Duplicates per specific creature per day: Common ≈ 0.44, Rare ≈ 0.3, Epic ≈ 0.12,
  Legendary ≈ 0.09.
- Days to ★4 (Form 3 gate) from duplicates alone: Common ≈ 32, Rare ≈ 23, Epic ≈ 29,
  Legendary ≈ 19. With ~5 Wild Shards a day aimed at one creature: about 2 weeks.
- Target: a daily free player evolves a favourite to Form 3 in 2-4 weeks and a whole squad in
  2-3 months. Check with the simulator before shipping; adjust shard yields, not prices.

## 4. Currencies (adds to the economy draft)
| Currency | Role | Sources | Sinks |
|---|---|---|---|
| Coins | Levels, skills | Every run, daily quests | Level-ups, skill-ups, upgrade rerolls |
| Element Crystals (7) | Skills | Stages of that element's world, daily quests | Skill-ups |
| Shards (per creature) | Stars | Duplicates, story (starters), event shops | Star-ups |
| Wild Shards | Shards for any creature | Daily quests, boss clears, event shops, overflow past ★5 | Star-ups of any creature |
| Sunseeds | Evolution | Boss clears, first clears, daily quests (never sold) | Form 2 and Form 3 |
| Pull Tickets / Gems / Event tokens | As in the economy draft | | |

Sunseeds, Element Crystals and Shards are **never sold for money**; Gems buy Pull Tickets and
cosmetics only. Paying speeds up *collecting*; playing is what makes a creature strong.

## 5. In the code today (Phase 2)
- Built: three forms per line with names, art and poses; form damage and size bonuses
  (`CreatureForm`), evolution rules data (`data/economy/evolution.tres`, level + Sunseeds).
- Not built yet: form ability upgrades and relay links, levels, skills, stars, shards, the
  evolve screen, saves. They come with the Phase 3 save system. When built, `EvolutionRules`
  gains the star gates above, and the ability tier per form becomes the skill cap.
