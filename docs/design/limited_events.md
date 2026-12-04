# Limited events (recipe for every event) and the Christmas event

Decided by the owner on 2026-12-03. Every limited event follows this recipe; only the theme,
creature and numbers change. Rules come from `progression.md` (Limited tier) and the
`gacha-economy` skill.

## The recipe

| Piece | Rule |
|---|---|
| **Event creature** | Limited tier: Legendary power budget (130, never more), a signature mechanic with the event's theme and its own look. It is never in any other banner. |
| **Featured summon** | The only way to get the creature. Its own banner file in `data/banners/`. Every top-rarity result on a limited banner is the event creature (no 50/50), so hard pity always gives it. Odds and pity shown on screen from the same file. |
| **Event currency** | One per event (Christmas: **Snowflakes**). Earned only by playing (event runs, event daily goals), **never sold for money or Gems**, so it may expire under rule 5. |
| **Free path** | The event shop sells summon tickets for the event banner for Snowflakes. A daily free player earns enough tickets to reach hard pity before the event ends, without spending anything. |
| **Upgrades during the event** | The event creature's level-ups, skill-ups and shards are bought with Snowflakes. |
| **Upgrades after the event** | It upgrades like every creature: Coins, Element Crystals, its own shards, Wild Shards and Sunseeds. Owners are never stuck. |
| **Event end** | Leftover Snowflakes convert to Coins at the rate shown in the event screen from day 1 (no surprise). Paid items never expire. |
| **Reruns** | Every limited creature returns at least once a year (Christmas creatures next Christmas), with its currency and shop. |
| **Guarantee** | Owner rule: every summon banner has pity. Every player can get at least 1 copy of the event creature before the event ends: hard pity always gives it, and enough tickets for hard pity can be earned free within the event. Tests check this for every event. |
| **Pity** | One pity counter shared by all limited banners, carried from one event to the next, shown on screen. |

What a new event needs: one `CreatureData` (with `event_id`), one `BannerData`, one `EventData`,
art, an upgrade card, and a bot check. No new code unless the creature's ability is new.

## Christmas 2026: "Twinkle Night"

**Twinkledeer** (Limited, light, controller): a reindeer fawn with fairy lights strung on its
antlers. Our own design; no red nose and no named reindeer. Its final form (Form 3) is first seen on the
Christmas title screen (`assets/backgrounds/title_christmas.png`: a grown stag, light strings on
its antlers, red scarf); draw its Form 3 sprite to match that picture.

- **String of Lights:** every monster it hits this launch is strung on a light string (drawn
  between them, so the chain is visible and reads in a muted clip). When it comes home, the
  string flashes and zaps every monster on it at once for a share of its damage. Longer bounce
  chains mean a longer string: the sweet spot is visible.
- Form 2 twist (Phase 3): strung monsters are briefly Dazzled when the string flashes (through
  the control limit).
- Form 3 link (Phase 3): the next creature's first hit adds that monster to a new string.
- Upgrade card: **Brighter Bulbs**, the flash deals more damage.

| Number | Value | Why |
|---|---|---|
| Event length | 21 days (15 Dec - 4 Jan) | Room for a free player's worst case |
| Banner | Base 2% top, soft pity 50 (+6 pp/pull), hard pity 70, featured 100% | Same odds as every banner, no 50/50 on limited |
| Snowflakes earned | ≈ 200 a day for a daily player (event runs + daily goals) | Tune in Phase 3 with real run rewards |
| Summon ticket | 60 Snowflakes, at most 70 per event | 70 tickets in 21 days = hard pity, even without normal free tickets |
| Twinkledeer upgrades | Paid in Snowflakes during the event; normal currencies after | Owner decision |
| Leftover Snowflakes | Convert to Coins, 1 Snowflake = 5 Coins | Stated from day 1 |

Simulator (`simulate_pity.py --base 0.02 --soft 50 --hard 70 --step 0.06 --featured 1.0`):
effective top rate 3.02%; pulls to Twinkledeer mean 33, p90 55, worst 70 (the script prints 140
because its worst-case line assumes a 50/50). A daily free player with only Snowflake tickets
(≈ 3.3 a day) reaches 70 pulls on about day 21, and has Twinkledeer by day 10 on average and
day 17 when unlucky (p90). Normal free tickets (≈ 6 a day) make it sooner.

Balance (bot, fresh squad Twinkledeer + Jelly Slime + Bolt Beetle, 160 runs): base damage 3,
share 0.8, up to 8 links: **27% win rate** (target 25-33%).

## Built now (Phase 2) and later (Phase 3)

- Now: `EventData` resource and `data/events/christmas_2026.tres`, the Christmas banner, limited
  creatures kept out of every other banner, Twinkledeer as a playable creature (greybox, then
  art), its ability, upgrade card, tests and bot balance.
- Phase 3 (with save): event screen with timer and odds, Snowflakes wallet and shop, ticket and
  upgrade purchases, end-of-event conversion, the shared limited pity counter.

## Visibility (owner, 2026-12-04)
- The **Event tab is always in the tab bar**. With no event running it says "Stay tuned for upcoming
  events".
- **Until launch every event shows every day** (`data/economy/new_player.tres` `events_always_on`):
  its title screen, UI trim, banner on top of the Summon tab, Event tab and home button. Turn it
  off before the Phase 5 soft launch so events follow their dates.
