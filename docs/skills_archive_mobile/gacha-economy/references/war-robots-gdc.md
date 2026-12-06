# Case study: War Robots gacha (GDC, Pixonic)

Notes from the transcript of "Monetization Design: The Dark Side of Gacha" (Vladimir,
Pixonic). War Robots: mobile PvP mech shooter, released 2014, 120M+ installs.

## Two ways features make money
- **Hype model:** a big revenue spike at release, then a fast fall. Easy to design and to
  measure. Most content behaves like this.
- **Value-growth model:** gives up short-term revenue for long-term revenue, built on needs
  that never run out. Harder to design; success shows slowly.
- Neither is universally better; pick by goal. Pixonic chose hype in 2015 to fund user
  acquisition ("we ate the marshmallow").

## How their gacha evolved
1. Halloween 2016: event currency (pumpkins) from battles opens chests with robots, weapons and
   currency. Only UX addition: open many chests with one tap. Shipped inside an event as
   insurance: if it failed, the event simply ended.
2. New Year 2017: a progress bar fills a little on every chest; when full, a reward useful
   to everyone. Every opening becomes useful.
3. Lunar New Year 2017: added a cheap chest and a premium chest. First community complaints;
   ignored because metrics were good.
4. Birthday: chests opened with the game's hard currency. **Failed**: players found hard
   currency too valuable to spend on chests. Reverted to event currencies.
5. Permanent gacha (late 2017): three key-card currencies (red, green, blue) for rotating
   seasons. At season end, leftover keys are compensated in other currencies, so keys never
   pile up. Revenue went up 2-3x; their most successful money feature.
6. Then: "components" (selling half a robot, e.g. 5,000 of 10,000 parts) as another indirect
   sale.

Gacha hides the real price of an item: the player does not know how many chests they need.

## The cost
- After the Star Wars Battlefront 2 loot-box scandal, players joked that their top robot cost
  $300. Metrics (retention, conversion, monetization) stayed fine; **iOS rating fell**.
- Players messaged developers directly that they "suck". The team became ashamed of its work
  and production slowed out of fear of another backlash.
- Gacha revenue declined over time as it lost value to players.

## Wild Offers (their value-growth example)
- System-generated discounted offers inside designer-set bounds (e.g. 10-25% discount, allowed
  item types).
- Pillars: iterate from broad "shotgun" offers to targeted ones as it learns the player;
  **bargaining** (declining makes the next offer better); **random noise offers** so players
  cannot game it by declining everything.
- Drawbacks: huge transaction data (segment players into cohorts to analyse); revenue
  cannibalisation if discounts are too deep; hard to know play style (their signal: what the
  player crafts in the workshop).
- Tuning that worked: offers twice a day instead of once; faster jumps between price tiers
  (a $5 buyer may next see $40); first offer cap raised from $10 to $20, which raised revenue.
- Timers: one-hour offers did not work; now half a day. A bug started timers on app open, not
  on viewing the offer screen, so some offers were never seen.
- Discounts on a regular schedule devalue currency ("I'll wait for next month's sale");
  irregular ones do not.
- Personalised prices cause "why did my friend pay less" complaints; region pricing invites
  country spoofing.

## Results of switching to value growth
- With UX fixes players asked for, user rating reached its highest; revenue became stable and
  predictable; planning user acquisition and budgets got easier; team morale recovered.
- Lessons: long-term planning builds trust with investors; never underestimate the
  community, even when it does not show in metrics; uncontrolled spiky growth is hard to plan
  around. Gacha itself can be designed on value-growth principles, at the cost of a smaller
  spike.
- Most revenue comes from players who spend over $1,000; they treat the game as a hobby.

## What Bounce Beasts takes from this
Separate pull currency; every pull useful (shards + pity bar); rotate event tokens only with
compensation; one price for all; timers from first view, 12h+; ship monetization experiments
inside events first; track store rating and sentiment beside revenue.
