# Bounce Beasts economy draft (starting values, all tunable in data/)

## Currencies
| Currency | Role | Sources | Sinks |
|---|---|---|---|
| Coins (soft) | Everyday progress | Every run, daily quests | Creature level-ups, upgrade rerolls |
| Treats (owner 2026-12-05) | Level-up material | Stages: 1 per wave, 5 on a first clear (x1.03 per stage), login day 5 | Level-ups (Treats = current level) |
| Pull Tickets | Gacha only | Runs (slow), daily login, pass, events, Gems | Banner pulls |
| Shards (per creature) | Stars and traits; ★2/★4 gate evolution | Duplicate pulls (C5/R10/E20/L40), login gift (starters, days 1-3), event shops; never stages | Star-ups (★2-★5: 10/30/60/100) |
| Wild Shards | Shards for any creature | Daily quests, boss clears, event shops, overflow past ★5 (50%); ~20/week cap | Star-ups up to ★4 only |
| Sunseeds | Evolution (never sold) | Login gift, events, mail, missions, summons (~8/week); never stages (owner 2026-12-05) | Form 2 (10) and Form 3 (30); the main pacing lever |
| Element Crystals | Skill levels (never sold) | Stages of that element's world, daily quests | Skill-ups |
| Gems (premium) | Convenience and cosmetics | Purchase, monthly pass, small free drips (first clears 10/30/50, login day 7: 100) | Tickets, cosmetics, pass |
| Event tokens | One event only | Event runs | Event shop; leftovers convert to Coins at event end |
| Energy (owner decision 2026-12-04) | Paces runs per sitting | Refills over time (1 per 20 min, max 9), player level-up refills it, daily quests | 1 per run started; **a lost run gives it back** (you only pay for wins, so a hard stage never drains you) |

Energy rules (value-growth, `SKILL.md`): the cap (9) is about 30-45 minutes of play, a full
refill takes 3 hours, and Retry after a loss is free. No timers that pressure, no paid refill
before Phase 3 decides one (if ever: one Gem refill per day at one fixed price). Event runs
use the same energy. Numbers in `data/economy/energy.tres`; the hub shows it now, spending
comes with save in Phase 3.

## Banner (starting point)
- Rarities: Common 58%, Rare 30%, Epic 10%, Legendary 2% (base).
- Soft pity: from pull 50, Legendary chance +6 percentage points per pull. Hard pity: pull 70.
- Featured: a Legendary is the featured one 50% of the time; if not, the next Legendary is
  guaranteed featured.
- Pity counter shared by all limited banners; shown on screen.
- Free player target: about 5-6 pulls a day, so hard pity (70) within about 2 weeks.

Run the simulator after any change and record: effective Legendary rate, mean and 90th
percentile pulls to a Legendary, and pulls to a guaranteed featured one (2 × hard pity worst
case).

## First simulation (base 2%, soft 50, step +6pp, hard 70)
- Effective Legendary rate 3.02% (disclose this, not just 2%).
- Pulls per Legendary: mean 33, median 35, p90 55.
- Pulls per featured: mean 50, p90 93, worst case 140.
- At 6 free pulls/day: mean 8-9 days, but p90 is about 16 days, which misses a 2-week banner.
  To fix: raise free pulls to about 7/day, make banners 3 weeks, or lower hard pity. Decide
  in Phase 3 with real run-reward numbers.
