# Save system (Phase 3, step 1)

Status: draft 2026-12-04, revised after a fresh-eyes review (8 gaps fixed); waiting for owner
decisions (end of this doc). Skill: `save-systems`.

Everything in Phase 3 sits on this: owned beasts, levels, stars, forms, currencies, pity, energy,
stage clears. Today only the home beast and stage clears survive a restart (`user://prefs.cfg`);
the squad, settings and "everything owned" are playtest shortcuts.

## Goals
1. **Nothing the player earned is ever lost**: not by a crash mid-save, a full disk, an update or
   a corrupt file. Paid things (Gems, later) get the same care as everything else.
2. **Offline-first** (CLAUDE.md rule 6): the game saves on the phone and plays with no network.
3. **Updates never break saves**: every save has a version; old ones are upgraded step by step.
4. **Plain data only**: ids and numbers, never Godot objects (a shared or edited save must not
   run code).

## What is saved
One JSON file, `user://save.json`, built by `SaveGame.capture()` from `GameData` and applied by
`SaveGame.apply()`. Ids are creature/stage/banner ids from `data/`, so renaming a `.tres` file is
safe; renaming an **id** needs a migration.

| Section | Contents |
|---|---|
| `version`, `created`, `saved_at` | schema version (int), first launch and last save (UTC unix seconds) |
| `beasts` | per owned creature id: `level`, `xp`, `form`, `stars`, `shards`, `skill` |
| `squad` | creature ids in launch order |
| `wallet` | `coins`, `gems_free`, `gems_paid` (kept apart for refunds and store rules), `tickets`, `sunseeds`, `wild_shards`, `crystals` per element, `event_tokens` per event |
| `pity` | per **pity group** (`BannerData.pity_group`, new field: `standard` or `limited`): `Gacha.PityState.to_dict()`, plus total pulls. Both the pull count and the 50/50 guarantee carry over between banners of the same group (economy draft: shared by all limited banners); a test pins this |
| `events` | per event id: `tokens`, `tickets_bought` (the shop's `ticket_cap`), `converted` (leftover tokens already turned into Coins) |
| `energy` | `value`, `last_refill` (UTC seconds) and `run_open` (stage id of a run that was paid for and has no result yet, else empty) |
| `stages` | cleared stage ids, first-clear rewards claimed, best result per stage |
| `home` | favourite beast and form, hub tab, pet mood |
| `settings` | sound, music, shake strength, reduce flashing, language |
| `daily` | daily quest progress and the UTC day it belongs to (Phase 3 quests) |
| `stats` | runs, wins, pulls, play time (also feeds analytics) |

Not saved: anything inside a run, the current stage pick, playtest switches. A run that is quit or
killed is lost and its energy refunded like a loss: `run_open` is saved when the run is paid for
and cleared with its result, and a load that finds it still set refunds the energy and clears it.

## How it is written
- **Atomic writes** (`save-systems` pattern 2): write `save.json.tmp`, move the old file to
  `save.json.bak`, rename the temp into place. A crash at any point leaves a loadable file.
- **When**: after anything is granted or spent (run results, pull, level-up, evolve, claim),
  plus on app pause/quit (`NOTIFICATION_APPLICATION_PAUSED`, `WM_CLOSE_REQUEST`).
- **One action, one write**: an action applies *all* its changes first (a pull: tickets spent,
  pity, the creature or its shards, stats), then calls `save_now()` once, synchronously, and only
  then starts its animation (`mobile-meta-ui` claim rule). A 10-pull is one action. Writes are a few
  KB, so no throttling.
- **Failure** (disk full, no permission): the game keeps running, shows a toast "Couldn't save -
  free some space", and retries on the next save point.
- **Web build**: `user://` lives in the browser's IndexedDB and Godot copies it there in the
  background, so the save is flushed explicitly after each write, and a test reloads the page and
  checks the save is there. **One tab at a time**: a second tab of the playtest page finds the
  first tab's lock (a localStorage heartbeat) and opens read-only with a "playing in another tab"
  note, so two tabs never overwrite each other's pulls.

## How it is loaded
1. Try `save.json`, then `save.json.bak`. Parse with a `JSON` instance (keeps the error).
2. `version` newer than the game (in `save.json` *or* `.bak`): stop, never fall back to the
   other file or a new player, show "Update the game to continue", and turn saving off for the
   session, so the newer file is never overwritten.
3. Older: run migrations `v1 -> v2 -> ...` (pure functions, kept forever, each with a fixture
   test in `tests/save_fixtures/`).
4. Validate and clamp: numbers clamped to their caps, missing sections get defaults, every
   number read with `int()` (Godot JSON loads numbers as floats). An **unknown creature id**
   (a creature removed from the game) is removed everywhere (beasts, squad, home favourite) and
   refunded in full: Coins spent on its levels and skills back as Coins, every shard it held or
   spent on stars back as Wild Shards (outside the weekly cap), Sunseeds spent on evolving back
   as Sunseeds. Removing a creature should never happen after launch; this is the safety net.
5. **Events that have ended** and are not `converted`: leftover tokens turn into Coins at the
   event's rate, `converted` is set, then saved. Runs on load, so a player who was away on the
   last day still gets the Coins, and only once.
6. No file at all: new player (see "New player" below).
- **Old playtest prefs**: the first launch with the new save imports `prefs.cfg` (favourite,
  cleared stages) into it, then leaves `prefs.cfg` alone.

## New player
Owns the three starters as the story gives them (Emberkit after W1-1, Dewdrop after W1-2,
Sparkbug after W1-3; `progression.md` section 1), squad = owned starters, full energy, the free
starting wallet from the economy draft (`data/economy/`). Until W1-1 is cleared the squad is
Emberkit alone (or the three starters on loan; owner decision Q3).

Playtests keep "own everything": a **playtest switch** (`-- all` / `?all`, like `?event`) fills
the collection in memory only and never writes it to the save.

## Time and energy
**One clock: UTC** for everything saved (energy, daily quests, event start and end;
`GameData.today()` moves from local time to UTC with this step). Energy refills from
`last_refill`: each refilled point moves `last_refill` forward by `regen_minutes` (not to "now"),
so partial progress is kept; spending from a full bar sets `last_refill` to now. If the clock moves backwards, the
refill stops until the clock passes `last_refill` again (no free energy, no lost energy). Daily
quests reset at a fixed UTC hour. Offline-first means a player *can* move the clock forward for
energy; we accept that for a single-player game (no leaderboard reads energy).

## Code
- `systems/save_game.gd` (`class_name SaveGame`, pure logic: `capture`, `apply`, `migrate`,
  `validate`, `write_atomic`, `read`), no UI, fully tested headless.
- `GameData` keeps the state it already has and gains `wallet`, `beasts`, `pity`, `energy`; it
  calls `SaveGame.save_now()` at the save points. `prefs.cfg` code is removed after the import.
- Every new section: defaults in data (`data/economy/new_player.tres`), not in code (rule 1).

## Tests
Round trip (save, load, compare field by field); truncated primary falls back to `.bak`; newer
version in either file refused, untouched, saving off; killed mid-run refunds energy once; pity and
the 50/50 guarantee carry between two limited banners; ended event converts tokens once, even after
days away; energy keeps partial refill time; a pull is one write before its reveal; each fixture version loads through the migration chain; unknown creature
dropped with shards refunded; clock-backwards energy; prefs.cfg import; playtest switch never
written; a grant is on disk before its animation starts.

## Later (not in this step)
- **Cloud save** (owner decision Q1): Google Play Games Saved Games (Android) or our own server.
  Local first; the JSON is already the cloud payload.
- **Paid purchases** need a receipt check and a server; out of scope until the shop is built.

## Found while writing
`BannerData.duplicate_shards` is 5/10/25/60, `progression.md` says 5/10/20/40. One of them is
stale; fixed with the shards step (the pacing simulation used the doc's numbers).

## Decisions for the owner
- **Q1 Cloud save.** Local only now, add Play Games Saved Games in Phase 5 (recommended), or
  decide a server now?
- **Q2 Playtesters' progress.** Keep their stage clears and home beast when the save arrives
  (recommended), or start everyone fresh?
- **Q3 First run.** A brand-new player's first stage: Emberkit alone (story says it is found at
  W1-1) or the three starters on loan for W1-1 to W1-3 (recommended: 3 beasts teach the relay)?
- **Q4 Clock changes.** Accept that moving the phone clock forward gives energy (recommended for
  offline-first), or block it?
