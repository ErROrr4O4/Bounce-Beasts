# Marketing, launch and the business side

Research and owner decisions, 2026-12-07. Timing numbers come from third-party guides that
disagree; check Steamworks for the real rules and dates before acting. Not legal or tax advice:
for the company, tax and trademark steps, a local accountant or lawyer confirms before filing.

## 1. How incremental and indie games get noticed

In order of impact for small studios:

1. **YouTubers and streamers.** The biggest wishlist source (one dataset: YouTube about 35%,
   short video about 25%, Twitch about 10%). Small channels that already play incrementals beat
   big ones. Personal emails, a demo or key, timed with a Steam event. Keymailer lists creators
   and sends keys (paid).
2. **Steam festivals**, above all Next Fest: often the best single source (one game: about 100
   wishlists a day during a fest).
3. **Trailer, capsule and store page.** The trailer is the most important asset; a weak capsule
   wastes every visit.
4. **Communities:** the incremental games subreddit (players hunt new incrementals there),
   Discord, devlogs, GIFs. Bounce Beasts' bouncing makes very clippable GIFs.
5. **Press emails:** cheaper than ads, weaker than creators. Press early, streamers close to
   launch, in a casual tone.

### Market check: what recent incremental and bounce games did (2026-12-07)

Sales and wishlist numbers are third-party estimates, not the developers' own.

| Game | Demo, devlog, trailer | Result |
|---|---|---|
| [BALL x PIT](https://www.gamesradar.com/games/roguelike/a-late-contender-for-my-favorite-roguelike-of-steam-next-fest-combines-vampire-survivors-with-an-arcade-classic-and-its-sticking-around-for-a-few-more-days) (Devolver; bounce roguelite with base upgrades, our closest neighbour) | Demo in June 2025 Next Fest (12th most-played); reveal trailer in Devolver's show | [About 67,500 wishlists in the fest, 88,800 total](https://gameworldobserver.com/2025/06/19/gamediscoverco-named-the-games-with-the-most-wishlists-following-the-june-2025s-steam-next-fest); [100,000 sold in 24 h, 300,000+ in 5 days](https://insider-gaming.com/ball-x-pit-reaches-a-major-sales-milestone-days-after-launch/) |
| [Nodebuster](https://store.steampowered.com/app/3107330) ($2.99 incremental) | Release trailer; demo history unconfirmed | [About 338,000 copies, ~14,000 reviews at 97 %](https://raijin.gg/app/3107330/Nodebuster) |
| Deadline: Afterlife Processing (incremental) | Demo in October 2026 Next Fest | [#15 by wishlists gained](https://newsletter.gamediscover.co/p/who-won-october-2026s-steam-next); ranks 11-30 gained about 30k-50k each |
| [Most-followed upcoming incrementals](https://nextwishlist.com/tools/top-upcoming-games/incremental-and-idle) | Nearly all have a demo up | - |
| Small developers | Devlogs around the demo ([Incremental Orbits](https://itch.io/devlog/1554301/steam-next-fest.amp), [Increlemental](https://gatatruko-studio.itch.io/increlemental/devlog/1819458/increlemental-demo-is-out-now)) | [0 to 10,000 wishlists in three weeks after a demo](https://greenpixels.itch.io/gamblers-table/devlog/945763/wishlists-0-to-10000-in-just-three-weeks-); [500 wishlists in two months, then Trending Free after the demo](https://howtomarketagame.com/2026/08/20/part-2-the-week-of-the-golden-age/) |

Lessons:
- **The demo is the big lever**; Next Fest is usually where it takes off. Devlogs build a
  following but bring no spikes, and help only when they show how the game is made, not ads
  ([guide](https://gamemaker8.com/business/indie-game-marketing-zero-budget-what-works-2026/)).
- **Press is hard for incrementals** ([one developer: "an absolute nightmare"](https://itch.io/post/15791480)); streamers and short clips work better.
- **A one-glance hook matters most**, and the trailer and capsule must promise the real game
  ([MMO98 post-mortem](https://gamedevreport.beehiiv.com/p/lessons-from-a-hit-incremental-game-and-john-carmack-s-advice)); late-game depth matters even in a short game.

For us:
1. Upload the demo well before Next Fest, not on the day
   ([Next Fest post-mortem](https://gamedeveloper.com/business/freerunners-steam-next-fest-postmortem)).
2. Make the moving charge toward the corruption (`docs/design/world_look.md` §2) the one-glance hook.
3. Keep the trailer and capsule from reading as a BALL x PIT clone: lead with the Heart, the
   ward, the tree and the elemental worlds.
4. Plan late-game depth (the six worlds and their trees).

## 2. From making to launch and after

1. **Make it:** prototype → vertical slice (one world at final quality: the source of store
   art and trailer).
2. **Coming Soon page, 6-12 months before launch.** Needs the Steamworks account and app fee
   (§4). Valve reviews the page (a few business days). Wishlists count from here. The page must
   be live at least two weeks before release.
3. **Build wishlists:** devlogs, GIFs, Reddit, creator emails. Rough targets: about 2,000 going
   into Next Fest, about 7,000 at launch for the "Popular Upcoming" list.
4. **Demo and Next Fest:** one Next Fest per game. A buggy demo hurts more than none.
   June 14-21, 2027 (sign-up by April 25) is ours.
5. **Launch:** 2-4 months after Next Fest, away from big Steam sales and big genre launches.
   Valve reviews the build first. A launch discount.
6. **After launch:** patches, content updates (each gets a visibility round), seasonal sales,
   a mobile port later.

## 3. Owner decisions (2026-12-07)

- **Steam AI disclosure:** yes. PixelLab art is declared in Steam's content survey; the store
  page shows the note. Text: "Sprites and backgrounds were made with the help of AI pixel-art
  tools and then edited by hand by the developer." (Keep it true: only claim edits we make.)
- **Art:** PixelLab stays; no hand-made or hired art. Generated art goes through a cleanup
  pass that makes it closer to hand-made (§7).
- **Translations, accessibility, real playtesters:** yes (roadmap phases 2, 5, 8).
- **Studio name:** Claude's pick (§5).

## 4. How to do the business side (step by step)

1. **Decide the seller:** you as an individual (simplest) or a company (protects personal
   assets, costs fees). Many solo devs start as individuals and form a company before launch.
2. **Steamworks account** (partner.steamgames.com): legal name or company name, address,
   bank account for payouts, a government ID check.
3. **Tax interview** inside Steamworks: non-US sellers fill the US form W-8BEN (individual) or
   W-8BEN-E (company) to use a tax treaty and cut US withholding. Income is also taxed where
   you live: ask a local accountant.
4. **Steam Direct fee:** $100 per game, paid back once the game earns $1,000. After paying,
   there is a waiting period (about 30 days) before the game can release.
5. **Store page:** capsule images, screenshots, trailer, description, AI disclosure, content
   survey → submit for review.
6. **Build:** upload with SteamPipe (`steam-publish` skill) → build review → release.
7. **Money:** Valve keeps 30% (less above big revenue thresholds). Players can refund within
   2 hours of play / 14 days: a short game must be worth more than its first 2 hours.
8. **Trademark the studio name** (§5) before printing it on the store page.

## 5. Studio name: Tickbloom

**Tickbloom**: a *tick* is one update of an idle game, *bloom* is growth. Short, unusual, easy
to spell, fits any future incremental.

Checks done (2026-12-07): web searches found no game, studio or app using Tickbloom.
Rejected: Numbloom (an existing number puzzle game), Next Tick Games (close to "Next Games"
and "Tick Games"), Snowball Forge (close to Snowball Games/Studios), Little Exponent (close to
"Exponent Studio LLC"), Tallyforge (taken on itch.io).

A web search is not a legal clearance. Before using the name publicly:
1. Search the trademark databases, free: **WIPO Global Brand Database** (worldwide), **USPTO**
   trademark search (US), **EUIPO eSearch** (EU), and the owner's own country's office. Look for
   identical or similar names in **class 9** (downloadable games) and **class 41** (online
   games, entertainment).
2. Check the domain (tickbloom.com / .games / .studio), Steam developer and publisher names,
   itch.io, and the handles on YouTube, X, Bluesky, TikTok, Reddit, Discord.
3. If clear: register the domain and handles the same day, then file a trademark in the home
   country (or US/EU), classes 9 and 41; the Madrid system extends it to other countries
   later. A lawyer's clearance search before filing is worth the cost.
4. If anything conflicts, the backups in order: a fresh name round (Claude proposes 5 more).

## 6. Music (open item: licence)

Options, best first:
1. **Code-made music** like our sound effects: a local MIDI composer and a SoundFont with a
   free licence (FluidR3 is MIT). We own the result. Skills found: `sirruf/music-gen-skill`
   (algorithmic MIDI + SoundFont, local), `KaleLjl/music-skill` (edit MIDI with mido, render
   with FluidSynth), a numpy chiptune skill (`j-greig/wibandwob-dos`), `chiptune-composer`
   (tracker JSON). Read each before installing; check every SoundFont's licence.
2. **CC0 music** (no credit needed, commercial use fine): CC0 packs on OpenGameArt and itch.io.
   Read each track's own licence; "royalty free" without a named licence does not count.
3. **CC-BY music** (credit required), e.g. Bitrate Royalty's pack: fine with a credit line in
   `assets/CREDITS.md` and the game's credits.
4. **AI music services** (paid APIs): avoid for now; licence terms vary and they need keys.

Every track goes in `assets/CREDITS.md` with its source and licence, like the font.

## 7. Making PixelLab art closer to hand-made

Tools found (2026-12-07):
- **pixel-art-studio** skill (AnastasiyaW, in the `claude-code-config` repo): quality checks
  for orphan pixels, doubles, banding and pillow shading, palette caps, dithering, a review
  loop.
- **pxl-cleanup** (Python, pip): snaps AI pixel art to a clean grid, removes gradients and
  uneven blocks, limits the palette.
- **unfake.js** and **PixelRefiner**: the same idea in the browser (anti-alias removal, grid
  detection, palette quantisation, jaggy cleanup).
- Already ours: PixelLab's free `pixelart_workbench` (exact pixel edits by Claude),
  `reduce_colors` and `correct_pixelart`.

What "AI look" means in our art (to audit sprite by sprite): stray single pixels, soft
anti-aliased edges, too many near-identical colours, pillow shading (light from the centre),
inconsistent outline colour and light direction between sprites, mixed pixel sizes.
Plan: an art audit of the current sprites, then a cleanup pipeline (grid snap → palette lock to
`STYLE.md` → orphan/banding check → a hand pass in the workbench) run on every new sprite.

## 8. Skills in this project for marketing, music and art

- `steam-store-launch-ops`: store page, wishlists, demo, Next Fest.
- `steam-publish`: builds and releases.
- `press-kit-trailer` (ours): press kit, trailer, GIFs, creator emails.
- `game-marketer` (claudskills.com, owner upload): positioning, store pages, trailer briefs,
  community and launch comms. Only its main file: the reference and template files it links
  to were not included, and its mobile/web3 parts do not apply to us.
- `game-marketing` (playdrop, owner paste): a short "is it ready to promote" gate.
- `marketing-automation` (akillness): broad marketing planning.
- `music-gen` (sirruf, MIT): compose music as MIDI and render it with a SoundFont.
- `music-skill` (KaleLjl, no licence file): analyse and edit MIDI, render with FluidSynth.
- `pixel-art-studio` (AnastasiyaW, no licence file): pixel-art quality checks, palettes,
  dithering. Read its rules; do not ship its scripts in the game.
- `pxl-cleanup` (pip, MIT): not a skill but a CLI; `pip install -r tools/art/requirements.txt`
  in each fresh session (installed 2026-12-07).
