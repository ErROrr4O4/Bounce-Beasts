# Limited banner showcase

Status: proposal 2026-12-04, waiting for the owner's go. Skills: `gacha-economy` (honest odds, no
fake urgency), `mobile-meta-ui`, `game-feel`.

The limited banner plays a short hype loop of its beast inside the banner frame: its ability, then
each evolution, with zooms, flashes and big captions. Layout mockup:
`docs/design/banner_showcase_mock.png`.

## Live scene, not a video file
The "video" is a small Godot scene that plays the real sprites, poses and ability effects,
driven by a list of beats in data. Why not an MP4:
- **Crisp pixel art** at every phone size; video compression smears pixel art.
- **Tiny**: a few KB of data instead of several MB per banner (download size, Play Asset Delivery).
- **Honest**: it uses the game's own ability effects, so it never shows something the beast
  can't do (`gacha-economy`: shown odds and kit are the real ones).
- **Runs on web and Android**: Godot plays only Ogg Theora video, which is heavy on phones.
- **The same scene records to a clip** (`tools/clip/`) for ads, Discord and the store (Phase 4).

## Layout (limited banners only; the Standard Den stays as it is)
| Where | What |
|---|---|
| Inside the frame, full size (336x280) | The showcase loop on the event's backdrop |
| Top-left | Painted name sign, a purple "LIMITED LEGENDARY" badge under it |
| Top-right | **Timer** chip: "Ends in 11d 04h", counting to `EventData.end_date` (UTC). Under 24 h: "Ends in 5h 12m" in red. No flashing, no sound, never reset (`gacha-economy` rule 7: the real end, nothing fake) |
| Bottom-left | Caption of the current beat ("STRING OF LIGHTS", "EVOLVES!", "FINAL FORM") |
| Bottom-right | Form pips 1-2-3 (the form on screen lit gold) and a replay arrow |
| Under the frame | 1x / 10x summon buttons on the banner's own plates |
| Card under that | Pity, odds and the exact end time ("Event ends 4 Jan, 00:00 UTC") |

Tap the showcase: replay from the start. Tap a form pip: jump to that form. The banner keeps the
holly trim of the event skin.

## The loop (about 14 s, then a soft fade back to the start)
| Time | Beat | Camera and effects |
|---|---|---|
| 0.0-1.5 | **Intro**: snow falls, the beast (Form 1) hops in, idles | Zoom in from 0.8x to 1.2x, name sign slides in |
| 1.5-4.5 | **Ability**: it launches, bounces between 3-4 Gloom monsters, the light string links them, flashes and zaps them all | Camera follows, hit-stop on each hit, shake on the zap, damage numbers, caption "STRING OF LIGHTS" |
| 4.5-7.5 | **Evolve to Form 2**: glows white, silhouette pulses, flash, sparks burst, Form 2 stands there | Zoom in tight (2x), light rays behind, caption "EVOLVES!", pip 2 lights |
| 7.5-8.5 | Form 2 twist: the zap dazzles the monsters | Quick zoom out |
| 8.5-12.0 | **Evolve to Form 3**: bigger glow, golden rays, the final stag rears up with its light-strung antlers | Slow zoom out to show the whole beast, gold twinkles, caption "FINAL FORM", pip 3 |
| 12.0-14.0 | **Hero pose**: cheer pose, its rarity glow | Hold, then fade to the intro |

**Reduce flashing** (Settings) swaps every white flash for a soft tint and keeps flashes at or
under 3 per second (WCAG 2.3.1). The loop runs only while the Summon tab is on screen, and pauses
with the app.

## Data (a new limited beast needs only data and art)
- `ShowcaseData` (`data/showcase/<banner>.tres`) on `BannerData.showcase`: the backdrop, the
  monsters in the demo, and a list of beats (`kind`: intro / ability / evolve / pose, `form`,
  `duration`, `zoom_from`, `zoom_to`, `caption`). Timings and zooms live there, not in code (rule 1).
- `BannerData.name_art` and `button_art` as on the Standard Den.
- The timer reads `EventData.end_date`; nothing new.
- Tests: the timer text for 11 days, 5 hours and "ended"; the loop reaches every form and repeats;
  tap replays; the showcase stops processing when the tab is hidden; reduce-flash removes flashes.

## Art needed for Twinkle Night (PixelLab, read `STYLE.md` first)
| Piece | Est. generations |
|---|---|
| Twinkledeer Form 2 and Form 3 sprites with idle, ability and cheer poses (Form 3 matches the Christmas title) | ~30-45 |
| Snowy night showcase backdrop (336x280) | 10 |
| "TWINKLE NIGHT" name sign | 10 |
| Banner button plates (icy blue / gold) | 20 |
| Total | **~70-85** (2,742 left this month) |

Evolve flash, light rays and sparks are drawn in code or with pixelfx (`data/fx/`), no extra
generations.
