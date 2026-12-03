---
name: gacha-economy
description: >
  Designs and checks Bounce Beasts' gacha and free-to-play economy: banners, rarity odds, soft
  and hard pity, duplicates, currencies and their sources and sinks, the monthly pass, offers,
  pricing and store-law rules, with a Monte Carlo pity simulator. Use for anything that touches
  pulls, pity, odds, currencies, the shop, passes, offers, rewards per run or "is this
  economy fair / too stingy / too generous". Not for run-internal upgrades between floors
  (`roguelike`), save files (`save-systems`) or shop screen layout (`game-ui-ux`).
---

# Gacha economy

Owns how players get creatures and what they pay for them. The goal is the **value-growth**
model, not the hype model: steady, trusted revenue from players who like the game, never
spikes bought with community anger. Read `references/war-robots-gdc.md` for the case study
these rules come from.

## Non-negotiable rules

1. **Every pull is useful.** A duplicate is never a dead pull: it gives shards that raise star
   level and unlock the next on-hit trait. Each pull also fills a visible bar toward a
   guaranteed reward (the "Kinder Joy chocolate": the toy may disappoint, the chocolate never
   does).
2. **Pity is shown on screen.** Soft pity raises the top-rarity rate after N pulls; hard pity
   guarantees it at M. The counter is always visible and carries over between banners of the
   same type. Pity makes luck feel fair: streaks of bad luck feel like cheating even when they
   are true randomness.
2b. **Every banner has pity, including limited ones** (owner rule, 2026-12-03). A summon-only
   creature is always guaranteed: with enough pulls, one copy within the banner's time limit.
   Limited banners: no 50/50, so hard pity always gives the creature, and the event's free
   currency must buy enough tickets for hard pity before it ends (checked by tests).
3. **Published odds are the real odds.** Show base rates and the consolidated rate including
   pity before any purchase (Google Play and Apple both require odds disclosure; UK listings
   say "includes random-item purchases"). Odds live in `data/banners/*.tres`, and the screen
   reads the same file the roll uses, so they can never disagree.
4. **Pulls use their own currency.** Players refuse to spend the premium currency they value
   on chests (War Robots tried and reverted). Pull Tickets come from play, the pass and events;
   premium Gems can buy tickets, but the two are separate wallets.
5. **Nothing a player paid for expires.** Event-only tokens may rotate, but on rotation they
   convert to another currency at a stated rate (War Robots' key-card compensation), and paid
   currency never expires.
6. **One price per item for everyone.** No personalised pricing for the same thing. Offers may
   vary in *what* they contain, never in price for the same content (War Robots fielded "why
   did my friend pay $5 and me $10"). No region tricks.
7. **No fake urgency.** Offer timers count from when the player first *sees* the offer, last
   at least 12 hours (one-hour timers did not work), and never reset to pressure.
8. **Fair leaderboards.** The daily seeded run uses a fixed or drafted loadout, so money
   cannot buy the top of the board.
9. **Free play is a good game.** A free player who plays daily should finish a featured
   creature by hard pity within a banner's run (about 2 weeks). Never charge $10 for what a
   player earns free in one day.
10. **Loot-box law per country.** Before launching in a market, check its rules (Belgium bans
    paid random rewards). Have a direct-purchase fallback for those markets, behind a flag.

## Workflow

1. **Read the data, not the code.** Rates, pity, prices and rewards are in
   `data/banners/*.tres` and `data/economy/*.tres`. Never hard-code a number in `systems/`.
2. **Write down the sources and sinks** for every currency before adding one (template in
   `references/economy-draft.md`). A currency with no sink inflates; one with no source is a
   paywall.
3. **Simulate before shipping.** Run
   `python3 .claude/skills/gacha-economy/scripts/simulate_pity.py --base 0.02 --soft 50 --hard 70 --step 0.06`
   and check the effective rate, the average pulls to a top-rarity creature, and the 90th
   percentile. Paste the output into the PR or design note.
4. **Check free-player time to goal**: (pulls to a guaranteed featured creature) ÷ (free pulls
   per day) must fit inside the banner's length. Write the number down.
5. **Test the roll in Godot** with a seeded RNG: hard pity always triggers at M, the counter
   resets correctly, the 50/50 featured guarantee carries over, and the shown odds match the
   data file.
6. **Track after release:** pulls per player per day, % of players at pity, conversion to
   first purchase, pass renewal rate, revenue share by spend tier, store rating, and community
   sentiment. War Robots' metrics looked fine while ratings and team morale fell; watch both.

## Prefer value-growth features
- Monthly pass (daily Gems), season pass with free and paid tracks, cosmetics (trails, peg
  skins, palettes) and a one-time starter pack: predictable and trusted.
- Use limited banners as rhythm (one every 2 weeks), not as the only revenue source; their
  revenue spikes fade as players stop valuing them.
- Most revenue will come from a small group who treat the game as a hobby. Serve them with
  depth and cosmetics, not with pressure, and consider an optional monthly spend limit.

## Sources
- GDC talk "Monetization Design: The Dark Side of Gacha" (Pixonic, War Robots), transcript
  supplied by the user: `references/war-robots-gdc.md`.
- The project's research PDF "Gacha Market Research and Game Concept" (monetization and
  store-rules sections).
- Not yet read (blocked from this environment): Takamura's F2P economy guide (dev.to), Zengin's
  resource balancing guide (Medium), Scott Fine's GDC 2025 page, Castronova's GDC talk. Add
  their notes here if the user pastes the text.
