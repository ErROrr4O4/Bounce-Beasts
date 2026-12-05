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

### Roster target before launch (owner decisions 2026-12-05; not started, do later)

| Rarity | Count | Now (2026-12-05) |
|---|---|---|
| Common | 7, one per element: the plain "base" beast of that element | 4: Dewdrop (water), Glimbun (light), Pebblepup (earth), Zipwing (air) |
| Rare | 10 | 3: Emberkit, Hootlet, Thornhog |
| Epic | 10 | 3: Sparkbug, Budhop, Shadepip |
| Legendary | 7, one per element (that element's champion) | 1: Cometail (air) |
| Limited | One per event, on top of the 34 | 1: Twinkledeer |

- 34 standard beasts, about 5 per element, covering all 4 roles in every element so no stage
  needs one beast.
- **Commons are being reworked (owner):** only 7, one base beast per element. The current
  Commons may stay as their element's Common, change, or move up to Rare or Epic (with a
  stronger ability and a rarity-framed look). Decide each one in the roster doc. Dewdrop is a
  story starter, so its story role stays whatever its rarity becomes.
- **Every banner release adds Rares and Epics too (owner):** a new Legendary or Limited never
  ships alone. Each release also brings new Epics and Rares, so the pool keeps a healthy
  pyramid instead of Legendaries piling up.
- With 7 Legendaries a given one is about 0.3 % a pull. Planned answer: the player picks
  their Legendary at the Standard Den's hard pity (or a weekly featured Legendary). Wild
  Shards need a steady free source (missions) because duplicates spread thin.
- Commons are simpler (one clear effect), not weaker: every beast can reach Form 3.
- Cost: about 23 new 3-form lines plus Forms 2-3 for the existing beasts, roughly 1,400
  PixelLab generations. Build in batches of about 6 (one element pair each), each with a
  roster doc (element x role grid, names, one-line abilities, what happens to each current
  Common) for the owner first, then art, then bot balance like batch 2.

## 3. Progression outside runs (meta)
Run upgrades (pick 1 of 3) reset every run. These persist:

| System | What it does | Paid with | Caps |
|---|---|---|---|
| **Level** | +4% base damage per level | Coins (every run, daily quests) | Form 1: lv 10, Form 2: lv 20, Form 3: lv 30 |
| **Skill (ability level 1-5)** | Ability gets stronger (longer burn, more droplets, harder zaps) | Coins + **Element Crystals** of the creature's element (stages of that element's world, daily quests) | Form 1: skill 2, Form 2: skill 4, Form 3: skill 5 + relay link |
| **Stars (★1-★5)** | Traits; ★2 and ★4 gate evolution | **Shards** of that creature | ★1 on unlock |
| **Evolution (forms 1-3)** | New name, art, bigger body, raises level and skill caps | Level cap reached + star gate + **Sunseeds** | Form 2: ★2 + lv 10 + 10 Sunseeds; Form 3: ★4 + lv 20 + 30 Sunseeds |

So a creature grows on four tracks, and each evolution opens room on the others: level up to the
cap, star up with shards, evolve, then level and skill up further.

### Shards and duplicates (how evolution uses them)
- A duplicate pull gives shards of that creature, by rarity: **Common 5, Rare 10, Epic 20,
  Legendary/Limited 40**.
- Stars cost shards: ★2 = 10, ★3 = 30, ★4 = 60, ★5 = 100 (200 in total).
- So Form 2 (★2) needs **2 Common duplicates or 1 of anything rarer**, and Form 3 (★4, 100
  shards) needs about **20 Common, 10 Rare, 5 Epic or 3 Legendary duplicates**, minus Wild Shards.
- **Wild Shards** count as shards of any creature you choose, but **only up to ★4** (the Form 3
  gate). ★5 needs the creature's own shards (duplicates, event shops). Earning is capped at about
  **20 a week** (daily quests, weekly boss, events), and overflow past ★5 turns into Wild Shards
  at 50%. They are the safety net against bad luck, not a shortcut to max.
- Starters also get their shards from story stages.

### Star traits (example: Emberkit line)
- ★2: +5% damage. ★3: first trait (burns last 0.5 s longer). ★4: +5% damage. ★5: second trait
  (burning monsters take +10% damage) and a gold frame.
- Each creature has its own two traits; Commons get traits that feed the relay chain.

### Pacing: content must last (owner direction)
Nothing maxes out in weeks. Two levers set the pace, both free and never sold:
- **Sunseeds** (~8 a week; the beginner login gift front-loads 30 so the starters reach Form 2 on days 1-3)
  gate evolution. One creature needs 40, so they are the long-term limiter.
- **The ★4 cap on Wild Shards** means ★5 always needs the creature's own shards.

Simulated free player, 6 pulls a day, everything aimed at one favourite
(`.claude/skills/gacha-economy/scripts/simulate_pacing.py`, 2,000 runs each):

| Goal | Common | Rare | Epic | Legendary |
|---|---|---|---|---|
| Form 2 | 2 weeks (days 1-3 for the starters, login gift) | same | same | same |
| Form 3 | 5 weeks | 5 weeks | 5 weeks | 5 weeks |
| ★5 (median / unlucky 10%) | 10 / 12 weeks | 7 / 10 weeks | 9 / 14 weeks | 7 / 11 weeks |

Level 30 and skill 5 (Coins and Element Crystals, rising costs past level 20) are tuned to land
at about the same time as ★5, so **one creature fully maxed takes about 3 months**. Because
Sunseeds are shared:

| Milestone | Time for a daily free player |
|---|---|
| First Form 2 | Starters: day 1-3 (beginner login gift, `onboarding.md`); other beasts: week 1 |
| Favourite at Form 3 | ~5 weeks |
| Favourite fully maxed | ~3 months |
| A full squad (3) at Form 3 | ~4 months |
| A full squad fully maxed | ~6-9 months |
| Every creature at Form 3 (21 at launch, more each banner) | ~2 years, and it keeps growing |

### What's left after maxing (long-term goals that add breadth, not power)
Maxing a creature never adds power past the rarity budget. Long-term play adds *more good
creatures and harder challenges*, not bigger numbers:
1. **More squads.** Worlds and bosses have element twists (a fire-resistant boss, a water
   world), so players need several maxed squads, not one. Every banner adds a new creature with
   a new mechanic to build around.
2. **Hard modes.** Each world gets Heroic and Nightmare tiers after the story, then **Gloom Tide**:
   endless waves with a weekly leaderboard and a weekly rotating boss with special rules.
3. **Creature mastery.** Using a Form 3 creature in runs fills a mastery track that gives
   cosmetics only: alternate palettes, launch trails, titles, a mastery badge on the squad card.
4. **Link codex.** Discover every relay link between creatures; completing pages gives Pull
   Tickets and cosmetics.
5. **Reserve lever (Phase 6, only if needed).** If players run out of goals, add new *sideways*
   systems (new link types, new modes), never a ★6 or level 40 that makes old content trivial.

## 4. Currencies (adds to the economy draft)
| Currency | Role | Sources | Sinks |
|---|---|---|---|
| Coins | Levels, skills | Every run, daily quests | Level-ups, skill-ups, upgrade rerolls |
| Element Crystals (7) | Skills | Stages of that element's world, daily quests | Skill-ups |
| Shards (per creature) | Stars | Duplicates, story (starters), event shops | Star-ups |
| Wild Shards | Shards for any creature | Daily quests, boss clears, event shops, overflow past ★5 | Star-ups of any creature |
| Sunseeds | Evolution | Login gift, summons, events, mail, missions, shop (never from stages; owner 2026-12-05) | Form 2 and Form 3 |
| Treats | Level up (Treats = current level) | Stages: 1 per wave, 5 on a first clear | Every level |
| Pull Tickets / Gems / Event tokens | As in the economy draft | | |

Sunseeds, Element Crystals and Shards are **never sold for money**; Gems buy Pull Tickets and
cosmetics only. Paying speeds up *collecting*; playing is what makes a creature strong.

## 5. In the code today (Phase 3, 2026-12-05)
- Rules in data: `data/economy/progression.tres` (`ProgressionRules`: level caps 10/20/30 per
  form, level cost `round(15 * L^1.25)` coins, +4 % damage per level, star costs 10/30/60/100
  shards, star damage, coins per wave and win bonus, first-clear Treats and Gems; stages pay no Sunseeds) and
  `data/economy/evolution.tres` (`EvolutionRules`: level 10/20, Sunseeds 10/30, star gates
  2/4; `missing()` lists what is still needed).
- Saved per beast: level, stars, form (`GameData.level_up`, `star_up`, `evolve`). Real runs use
  them (`RunState.power` per slot); practice and the bot use their own settings
  (`tests/bot_runs.gd -- level=N stars=N form=N`).
- Beast page (Beasts tab → tap a beast): level and cap, stars, shard meter, LEVEL UP / STAR UP /
  EVOLVE with the price or what is missing, and the evolution moment (`EvolveMoment`, look in
  `data/economy/evolve_look.tres`; gold glow instead of a white flash with Reduce flashing).
- Results pay Coins and Treats (per wave cleared plus a win bonus, growing 3 % per stage) and Gems on a first clear (`onboarding.md` 2.4).
- Not built yet: skills, star traits, Form 2-3 ability upgrades for non-starter beasts,
  recommended levels per stage and the onboarding story (next design doc).
