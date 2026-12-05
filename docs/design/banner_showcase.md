# Limited banner showcase

> **2026-12-05 (owner): the banner shows only the beast evolving** (intro, evolve to Form 2,
> evolve to Form 3, hero pose). Abilities moved to the **practice battle**: TRY IN BATTLE on any
> beast's info screen (FEATURED on a limited banner opens it) starts a real run
> (`data/run/practice.tres`) where that beast leads a squad of three against dummy monsters and a
> boss behind them that take every hit and effect but never die, march or summon, with FORM 1-2-3
> buttons 1-2-3 to switch forms (tap a team slot first to change a companion's form; every form
> works, a form without art flies in the art before it) and TEAM to pick its two companions from the owned beasts (GO restarts the
> practice with them); Sleigh Ride works on every launch there. Leaving reopens the info screen.
> Ability and twist beats below are history.

Status: owner said go 2026-12-04; fresh-eyes review (8 gaps) answered in "Decisions after review" below, which wins over the text above it. Skills: `gacha-economy` (honest odds, no
fake urgency), `mobile-meta-ui`, `game-feel`.

The limited banner plays a short hype loop of its beast inside the banner frame: its ability, then
each evolution, with flashes and big captions (no zooms, owner 2026-12-05: the whole stage always shows). Layout mockup:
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

## The loop (about 23 s, then a soft fade back to the start)
| Time | Beat | Camera and effects |
|---|---|---|
| 0.0-1.5 | **Intro**: snow falls, the beast (Form 1) hops in, idles | Name sign slides in |
| 1.5-4.5 | **Ability**: it launches, bounces between 3-4 Gloom monsters, the light string links them, flashes and zaps them all | Hit-stop on each hit, shake on the zap, damage numbers, caption "STRING OF LIGHTS" |
| 4.5-7.5 | **Evolve to Form 2**: glows white, silhouette pulses, flash, sparks burst, Form 2 stands there | Light rays behind, caption "EVOLVES!", pip 2 lights |
| 7.5-11.7 | **Relay Lights** (Form 2): it strings and zaps, then Emberkit flies through with a second string and zaps it | Caption "RELAY LIGHTS" |
| 11.7-15.1 | **Evolve to Form 3**: bigger glow, golden rays, the final stag rears up with its light-strung antlers | Gold twinkles, caption "FINAL FORM", pip 3 |
| 15.1-19.7 | **Sleigh Ride** (Form 3): the team crouches, then charges in a line (stag first) straight through every monster, knocking each back with sparks, turns short of the stage edge and charges back home (never off screen), and the string flashes | Speed lines, gold harness line, caption "SLEIGH RIDE" |
| 19.7-22.1 | **Hero pose**: cheer pose, its rarity glow | Hold, then fade to the intro |

**Reduce flashing** (Settings) swaps every white flash for a soft tint and keeps flashes at or
under 3 per second (WCAG 2.3.1). The loop runs only while the Summon tab is on screen, and pauses
with the app.

Captions (owner, 2026-12-05): a slim tag in the bottom-left corner; `ShowcaseData.home` keeps the
beast right of it (a test checks the longest caption stays clear). Banner buttons: FEATURED opens the
featured beast's info screen, INFO opens the banner's pool (`BannerPool`), like the Standard Den's.

## Data (a new limited beast needs only data and art)
- `ShowcaseData` (`data/showcase/<banner>.tres`) on `BannerData.showcase`: the backdrop, the
  monsters in the demo, and a list of beats (`kind`: intro / ability / evolve / pose, `form`,
  `duration`, `caption`, `twist`). Timings live there, not in code (rule 1).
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

## Decisions after review (2026-12-04)
1. **One clock, UTC.** `GameData.today()` returns the UTC date (as `save.md` already says). An
   event ends at `end_date + 1 day, 00:00 UTC` (`EventData.end_unix()`), so its last day is
   whole everywhere. The card says "Last day 4 Jan (ends 5 Jan, 00:00 UTC)".
2. **Preview.** While an event is shown only because of `events_always_on` / `-- event` (today is
   outside its dates), the chip says "PREVIEW" with the dates ("15 Dec - 4 Jan"), never a
   countdown. Running: "Ends in 11d 04h"; under 24 h "Ends in 5h 12m" in red.
3. **Effects.** The showcase is a re-enactment drawn by `scenes/meta/banner_showcase.gd`
   (`BannerShowcase`) with the run's own look: `CreatureBall.BULB_COLORS` and the same wire and
   bulb drawing, gold zap rings like `run.gd` `_string_flash`, the creature's pose strips and the
   Gloom monsters' sprites. No damage numbers (they depend on level and upgrades) and no sound
   (the Summon tab is silent).
4. **Only what exists.** Any beat whose form has no art (`has_form_art`) is skipped and its pip
   stays dark; a creature with only Form 1 shows intro, ability and pose. **Evolved abilities**
   (owner, 2026-12-05): an ability beat may carry `twist`, the same id as that form's
   `CreatureForm.twist`, and plays only when the form has it: `relay` (with
   `ShowcaseData.relay_ally`: the beast strings and zaps, then the squad mate, Emberkit, waiting
   at `ally_home`, flies through with a new string and zaps them, caption "RELAY LIGHTS") or
   `sleigh_ride` (with both allies: the team charges in a line through the monsters between
   `charge_start` and `charge_end`, each `sleigh_lag` behind the one ahead, caption "SLEIGH
   RIDE"). Both are built in the run first, so the showcase shows only what the beast does in
   battle. Twinkle Night loop: intro, String of Lights, evolve, Relay Lights, evolve, Sleigh
   Ride, hero pose (about 23 s); still at most 3 flashes a second.
5. **Size.** Limited banner block: frame 336x260, showcase area 320x244 inside it (the backdrop
   is cropped to that), buttons below. A Control with `clip_contents`, drawn in `_draw` with
   `draw_set_transform` only for the zap's shake (no zoom or pan); no SubViewport, no Camera2D.
6. **Reduce flashing** is a new saved setting (`settings.reduce_flashing`, default off, a
   Settings toggle). On: white flashes become a soft gold tint. The showcase flashes only on the
   zap and on each evolution (at most 3 in any second, a test counts them); hits make sparks,
   not flashes. The run and the summon reveal adopt it later.
7. **Stops when unseen.** It advances and redraws only while visible in the tree, on screen
   inside the Summon scroll, with nothing pushed on the hub stack and the app focused
   (`NOTIFICATION_APPLICATION_FOCUS_OUT/IN`). It redraws at most 30 times a second.
8. **Data.** `systems/showcase_data.gd` (`ShowcaseData`): `backdrop`, `monsters:
   Array[MonsterData]`, `monster_spots: PackedVector2Array` (0-1 of the area), `beats:
   Array[ShowcaseBeat]`, `fade_time`, `flash_time`, `hit_stop`, `shake`, `max_fps`.
   `systems/showcase_beat.gd` (`ShowcaseBeat`): `kind` (intro / ability / evolve / pose), `form`,
   `duration`, `pose`, `caption`, `twist`.
   `BannerData.showcase: ShowcaseData` (null: the plain banner). All timings live there.
