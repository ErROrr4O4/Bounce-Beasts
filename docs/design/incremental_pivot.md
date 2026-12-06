# Bounce Beasts as a Steam incremental (pivot brief)

Status: **decided** (owner, 2026-12-06; §8-9). Nothing here is built. Next: the prototype build
plan (§7 step 1), an `egm-lite` review, then code.

## 1. Pitch

Your beasts launch themselves and bounce through endless waves of Gloom monsters. Every kill
pays Coins. Spend them on levels, new beasts and upgrades so the bouncing gets faster, wider,
crazier, until the screen is a storm of ricochets. Prestige to dawn a new world with permanent
power, new forms and new beasts. A PC incremental with something to *watch*: physical, playful
bouncing, not a spreadsheet (the trend that wins on Steam now, research 2026-12-06).

Target: Steam, Windows first (Steam Deck friendly), **$5-8**, a real ending in about 15-25 hours,
a free demo for Next Fest.

## 2. What the research says wins (2026-12-06)

- Cheap ($5-8), a short playful loop on screen, idle progress, automation that removes the
  clicking, prestige that changes how you play (not only bigger numbers), a real ending, a demo.
  Gnorp Apologue (physical, watchable incremental, $7) sold 120k+ copies in about a month.
- Maths references: Pecorella's GDC talk "Quest for Progress" (slides and spreadsheets public),
  the "Math of Idle Games" series, skill `godot-genre-idle-clicker`.

## 3. What stays, what changes, what goes

| Today (mobile) | Incremental |
|---|---|
| Drag to aim each launch | Beasts launch **on their own** (automation). The player can still click to aim a launch: active play pays a bonus (e.g. ×2 damage for that shot), idling still progresses. |
| 3-5 min runs, 5 waves + boss, then results | **Endless waves** in one arena; a boss every 10 waves is a gate (beat it to go deeper; fail and you farm the waves before it). |
| Upgrade pick 1 of 3 between waves | Permanent **upgrade shop** bought with Coins (damage, speed, launch rate, fence bounces, bounces per launch...). The pick-1-of-3 could survive as a "boon" after each boss. |
| Beast abilities + charged skills | Stay: they are the build variety. Skill charge becomes a big moment to watch. |
| Levels, stars, forms (evolution) | Levels bought with Coins (cost ×1.15ish per level). **Forms unlock through prestige** (Form 2 after the first prestige, Form 3 later). Stars come from duplicates in today's game: replaced (see Gacha). |
| Gacha, pity, tickets, banners | **Gone.** Steam players pay once. New beasts unlock at wave milestones or are bought with a prestige currency. Nothing random for money. |
| Energy, login gift, event banners | Gone (mobile retention tools). Seasonal events could return as free content updates. |
| Worlds 1-2, 10 stages each | Worlds become **prestige layers**: Meadow → Mushroom Forest → ... Each world adds monsters, a boss and a new mechanic. |
| Onboarding tutorial, comic story | Stay (short): the comic intro and the first-run coach still teach the game. |
| Practice battle | Can go, or stay as a "beast lab" to try forms. |

## 4. The loops

- **Seconds:** bounces, kills, coins popping, combo counts, skills firing.
- **Minutes:** buy upgrades and levels, beat the next boss gate, unlock the next beast.
- **Hours (prestige "Dawn"):** progress stalls; reset Coins, levels and waves for **Sunseeds**
  (a permanent multiplier and a currency for lasting upgrades, forms and beasts). Each Dawn
  should add a mechanic, not only a multiplier.
- **Days:** new worlds (prestige layers), the full beast collection, the ending.
- **Offline:** progress while the game is closed: kill rate from the last minutes × time,
  capped (e.g. 8 h, raised by upgrades), with a "while you were away" summary.

## 5. PC screen

Landscape 16:9 (1920×1080 and Steam Deck 1280×800). The portrait arena stays as the centre
column; the side panels hold the upgrade shop, beasts and stats. Mouse first, keyboard and
controller for Steam Deck. Art scale doubles (integer scaling from the 360×640 arena).

## 6. Tech notes

- Numbers: Godot floats reach about 1e308. Either design the ending under that (simpler, and
  enough for a 15-25 h game) or use a mantissa/exponent BigNumber (needed past 1e308).
  Recommendation: floats, with the ending under 1e300.
- Simulation: kills while visible come from the real physics; offline gains from a formula
  (rate × time), checked against the bot (`tests/bot_runs.gd`) so they agree.
- Economy maths in data (`data/economy/`) and a Python pacing simulator like
  `tools/pacing/` so we can tune hours-to-prestige before playing.
- Save: today's `user://save.json` and its versioning carry over (save v3). Steam Cloud later.

## 7. Build order (each step ends with a go/no-go)

1. **Prototype (greybox, about 1 week):** auto-launch, endless waves, Coins, 6-8 shop upgrades,
   boss gate every 10 waves, offline gains, landscape layout. Gate: is it fun to watch and buy
   for 30 minutes?
2. **First prestige (Dawn), forms and beast unlocks**, pacing simulator. Gate: does a second run
   feel different from the first?
3. **World 2 as the second layer**, the ending, achievements, Steam Cloud and Steamworks.
4. **Demo and store page** (`steam-store-launch-ops`), Next Fest, launch (`steam-publish`).

## 8. Owner's decisions (2026-12-06)

1. **Name:** Bounce Beasts.
2. **Play: mixed.** Beasts launch on their own, so progress never stops. A launch the player
   aims gets a bonus (e.g. double damage or faster skill charge). Upgrades automate more over
   time. Progress continues at a lower rate while the game is closed.
3. **A world per beast, 7 at launch, one per element.** Clearing a world unlocks its beast,
   who protects it from then on. Beasts left out return as free updates (and Twinkledeer as a
   free Christmas world).
   Picks (Claude's, owner took the recommendations; easy to swap): Fire **Emberkit**,
   Water **Dewdrop**, Earth **Pebblepup**, Air **Zipwing**, Lightning **Sparkbug**,
   Light **Hootlet**, Shadow **Shadepip**. Later: Budhop, Cometail, Glimbun, Thornhog, Twinkledeer.
4. **Price and length:** $6.99, about 20 hours to the ending.
5. **Screen:** widescreen, runs on low-end PCs: GL Compatibility renderer, 1280×720 base
   resolution scaled to 1080p and the Steam Deck's 1280×800.
6. **Mobile code:** the full mobile game is kept on the `mobile` branch (2026-12-06). The Steam
   build reuses combat, beasts, art, save, UI and story; the gacha, energy, login gift and
   event banners leave it.

## 9. Story (owner, 2026-12-06)

The Gloom pours out of the **Shadow world**. The **Fire, Water, Earth and Air** worlds fight it,
helped by the **Light** world, whose beasts guide and heal them. When the Shadow world falls,
the twist: **it was evil Light all along**, and the true final world opens: the Light that
used the others to destroy its only rival.

Open questions for the story (to settle before world art):
- Where does **Lightning** (Sparkbug) fit: a fifth world fighting the Shadow, or part of Air's
  storm world?
- Is the Shadow world really evil, or was it holding the evil Light back (the shadow beast
  Shadepip joins you after its world falls)?
- Does Hootlet (Light) turn evil, or is it fooled too and helps you in the final world?
- The final world gets its own beast and boss (an 8th beast), or only a boss?
- World order. Proposal: Fire (Emberkit, the starter) → Water → Earth → Air → Lightning →
  Shadow → final Light world, with the Light world as the friendly hub between them.
