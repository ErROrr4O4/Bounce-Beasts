---
name: mobile-meta-ui
description: >
  Bounce Beasts' out-of-run screens on phones, in Godot 4.7: the home hub with a bottom tab bar
  (Battle, Squad, Pulls, Shop, ...), title and loading flow, the Android back button per screen,
  smoothly filling meters (mission, pass, XP) with count-up numbers, reward claim popups and
  notification badges. Use when building or fixing the home screen, tabs, mission or pass
  progress, a claim or level-up moment, or anything the back button does outside a run. Pair with
  `game-ui-ux` (safe areas, screen stack, focus) and `godot-ui-control` (nodes, themes). Not for
  the run HUD (`scenes/run/`), button juice in general (`game-feel`) or what a pull, pass or offer
  may contain (`gacha-economy`, which must be loaded for any gacha or shop screen).
---

# Mobile meta UI (home hub, meters, claims)

The meta layer is what players see between runs: the hub, progress, rewards. On phones it
follows strong genre conventions (bottom tab bar, thumb-reach buttons, satisfying fills). Use
the conventions; the look is always Bounce Beasts' own (`STYLE.md`: navy panels, Lilita One
with a navy outline, creature colours). **Never copy another game's art, icons, layout pixel for
pixel, names or sounds**, even with a reference video open: take the pattern, not the skin.

## When to use

- Building the home hub, its tab bar or any screen reached from it (Squad, Collection, Pulls,
  Shop, Missions, Pass, Settings).
- A progress meter that should fill smoothly, a "claim" moment, a level-up, a badge dot.
- Deciding what the Android back button does on a screen.

## Workflow

1. **Place the screen in the map** below. Every screen is either a *tab* (lives in the hub,
   keeps its state, back goes to the Battle tab) or *pushed* (on the screen stack from
   `game-ui-ux`, back pops it).
2. **Lay it out for one thumb.** Primary action in the bottom third, at least 48 px tall
   (360-wide logical screen); nothing tappable in the top 44 px or bottom 24 px without the safe
   area inset (`game-ui-ux` pattern 3). Text sizes only 11/16/22/33/44.
3. **Drive it from data and signals.** Screens read `GameData` and listen to signals
   (`mission_progressed`, `currency_changed`); they never poll. Every number shown (costs,
   rewards, odds) comes from the same `.tres` the logic uses.
4. **Animate changes, not states.** A meter jumps to its true value on open; it *animates* only
   when progress happened since the player last saw it (store `last_seen` per meter).
5. **Wire back** per the table below and add a headless test that sends
   `NOTIFICATION_WM_GO_BACK_REQUEST` to the screen and checks where it lands.
6. **Check on the web build at phone size** (Playwright `devices['Pixel 7']`) and at a tall
   20:9 size; look at the screenshot before calling it done.

## Screen map and back button

| Screen | Kind | Back does |
|---|---|---|
| Title (`scenes/boot/`) | root | Quit (`get_tree().quit()`), after saving |
| Hub, Battle tab (default) | root of hub | Ask "Quit Bounce Beasts?" (Yes / No); save before quitting |
| Hub, any other tab | tab | Switch to the Battle tab |
| Pushed screen (creature detail, odds, stage list) | stack | Pop to the screen below |
| Popup (claim, confirm, level-up) | modal | Close it, same as its Close/OK button; a *claim* popup still grants the reward |
| Stage select, pre-battle | stack | Pop (pre-battle → stage select → hub) |
| Run (`scenes/run/`) | own | Pause menu / resume (built). Restart and Quit from the pause menu confirm first (built); back on a confirm returns to the pause menu |
| Results (win or loss) | stack root of the run | Back to stage select, same as its button; Retry is a separate one-tap button |
| Pull animation | modal | Skip to the results; never cancels or re-rolls a pull |

Set `application/config/quit_on_go_back=false` (done in this project) so the engine never quits
behind the game's back. Desktop and web map Esc (`ui_cancel`) to the same handler.

## Screen spec (write before code)

One block per screen in the design doc, so entry, exit and back are decided before wiring:

```
Screen: Pre-battle (pushed from Stage select)
Shows: stage name, monster mix icons (new ones marked NEW), boss rule, reward preview,
       squad with roles/elements, recommended squad level
Primary: START (bottom, 64 px)          Secondary: Edit squad (opens Squad as a pushed screen)
Back: pop to Stage select               Locked state: "Clear W1-3 to unlock"
Data: data/waves/*, stage .tres, GameData squad
```

## Patterns

### 1. Hub with a bottom tab bar

```gdscript
# Godot 4.7. scenes/meta/hub.gd. Tabs are instanced once and hidden, so each keeps its scroll
# and state; only the visible one processes.
extends Control
const TABS := [   # id, label, scene. Order = left to right; Battle sits in the middle slot.
    [&"squad", "Squad", "res://scenes/meta/squad.tscn"],
    [&"pulls", "Pulls", "res://scenes/meta/pulls.tscn"],
    [&"battle", "Battle", "res://scenes/meta/battle.tscn"],
    [&"collection", "Beasts", "res://scenes/meta/collection.tscn"],
    [&"shop", "Shop", "res://scenes/meta/shop.tscn"],
]
@onready var _pages: Control = %Pages          # full rect above the bar
@onready var _bar: HBoxContainer = %TabBar      # bottom, inside the safe area
var _current := &""
var _buttons := {}

func _ready() -> void:
    for t in TABS:
        var page: Control = load(t[2]).instantiate()
        page.name = String(t[0])
        page.visible = false
        page.process_mode = Node.PROCESS_MODE_DISABLED
        _pages.add_child(page)
        var b := TabButton.make(t[0], t[1])     # icon + label + badge dot, see pattern 4
        b.pressed.connect(show_tab.bind(t[0]))
        _bar.add_child(b)
        _buttons[t[0]] = b
    show_tab(&"battle")

func show_tab(id: StringName) -> void:
    if id == _current:
        return
    for page in _pages.get_children():
        var on := page.name == String(id)
        page.visible = on
        page.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
    for k in _buttons:
        _buttons[k].set_selected(k == id)       # selected tab: taller, lit, label shown
    _current = id

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        if _current != &"battle":
            show_tab(&"battle")
        else:
            Popups.confirm("Quit Bounce Beasts?", func() -> void:
                SaveGame.save_now()
                get_tree().quit())
```

Bar rules: 5 tabs at most, equal widths (360 / 5 = 72 px), 56-64 px tall plus the bottom safe
inset. The selected tab grows (e.g. 72 → 80 px tall, raised 8 px) with a short ease-out
`TRANS_BACK` tween and shows its label; unselected tabs show the icon only or a dimmed label.
The Battle tab is the default and the biggest call to action on its page is **PLAY**.

### 2. A meter that fills smoothly

The satisfying fill has four parts: a short delay, an ease-out fill, a number that counts up
with it, and a pop when it reaches a threshold. A lighter "ghost" bar jumps to the new value
first so the player sees where it is heading.

```gdscript
# Godot 4.7. ui/meter.gd: background, ghost (pale) and fill (bright) ColorRects or NinePatches.
class_name Meter
extends Control
signal filled                 # reached max during an animation (claim time)
@export var max_value := 10.0
@export var fill_time := 0.6  # seconds for a full bar; partial fills take a share of it
@onready var _fill: Control = %Fill
@onready var _ghost: Control = %Ghost
@onready var _label: Label = %Value
var value := 0.0
var _tw: Tween

func set_instant(v: float) -> void:
    value = clampf(v, 0.0, max_value)
    _draw_bar(_fill, value)
    _draw_bar(_ghost, value)
    _label.text = "%d/%d" % [value, max_value]

func animate_to(v: float, delay := 0.25) -> void:
    v = clampf(v, 0.0, max_value)
    if _tw:
        _tw.kill()
    _draw_bar(_ghost, v)                               # ghost shows the target at once
    var dur := maxf(0.15, fill_time * absf(v - value) / max_value)
    _tw = create_tween().set_ignore_time_scale(true)   # UI ignores hit-stop/slow-mo
    _tw.tween_interval(delay)
    _tw.tween_method(_step, value, v, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    _tw.tween_callback(func() -> void:
        if v >= max_value:
            _pop()
            filled.emit())

func _step(x: float) -> void:
    value = x
    _draw_bar(_fill, x)
    _label.text = "%d/%d" % [floori(x), max_value]     # whole numbers tick up with the fill

func _draw_bar(bar: Control, x: float) -> void:
    bar.size.x = roundf(size.x * x / max_value)        # whole pixels: no blurry half-pixel edge

func _pop() -> void:
    pivot_offset = size / 2.0
    scale = Vector2(1.08, 1.25)
    create_tween().set_ignore_time_scale(true).tween_property(self, "scale", Vector2.ONE, 0.25) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
```

Rules: fill left to right; use a bright fill over a dark navy track with the ghost at about 40 %
alpha; a tick SFX at most every 80 ms while counting; when a meter overflows (XP past a level),
fill to max, pop, reset to 0 and continue with the remainder; never animate on first display
(set_instant from saved `last_seen`, then animate_to the real value).

### 3. Claim moment

Order: meter fills → `filled` → the reward chip on the meter wiggles and a "CLAIM" button
appears (gold, the only gold button on screen) → tap → popup with the reward icon scaling in
(0.0 → 1.1 → 1.0), count-up of the amount, currency icon flies to its counter in the top bar
which then pops. The reward is granted and saved **when the player taps Claim**, before any
animation, so quitting mid-animation never loses it. Back or tapping outside closes the popup;
it never cancels the grant.

### 4. Badges and nudges

A red dot (8×8 px, outlined) on a tab or button means "something here is ready to claim or new"
and nothing else. Badges come from one function per tab that reads data (`has_claimable()`),
re-checked on the `changed` signals; never a timer. No badges for offers or anything paid
(`gacha-economy`: no pressure tricks).

### 5. Top bar (currencies)

Top strip inside the safe area: player level, then currencies (Coins, Gems, Pull Tickets) as
icon + number chips. Tapping a chip explains where it comes from (free sources first) instead
of jumping straight to the shop. Numbers above 9,999 shorten (12.3K).

### 6. Stage flow

Hub (Battle tab) → Stage select (world map or list of nodes) → Pre-battle → Run → Results.
- **Stage nodes** have four states: locked (dim, padlock, says what unlocks it), open, cleared
  (stars or a tick), and current (bigger, pulsing gently). Tapping a locked node explains, it
  never does nothing.
- **Pre-battle** shows what the player will face and win *before* they commit: monster icons
  (new ones tagged), the boss rule in one line, the reward preview from the same data the reward
  code uses.
- **Results** first shows win/loss and rewards (meters fill, pattern 2), then **Retry** and
  **Continue** at the bottom. Victory/defeat animations are skippable by a tap. A loss shows one
  actionable hint (`stage-wave-design`).

### 7. Component states

Every reusable widget (tab button, stage node, card, primary button, currency chip, confirm
dialog) defines **idle, pressed, disabled, locked** and, where it applies, **selected** and
**new/badged**, in `assets/ui/theme.tres` or one scene per widget. Tappable things look tappable
(border, bevel, press offset); static counters and badges have no border or press state, so no
one taps a number expecting a menu.

### 8. Edge-to-edge art, inset controls

Backgrounds, world art and effects run to the screen edges (behind notches and the gesture
bar); tappable widgets, the top bar, the tab bar and critical text stay inside the safe area
(`game-ui-ux` pattern 3). Test at 360x640, a tall 20:9 phone (360x800) and a tablet-ish 4:3.

### 9. The "5-second, one-hand" audit

Before calling a screen done: in a screenshot, can someone tell within 5 seconds what is
tappable and what the main action is? Can every frequent action be reached by the right thumb
holding the phone one-handed (bottom 40 % of the screen)? Rare or destructive actions (quit,
reset, spend premium currency) go up top or behind a confirm.

## Gotchas

- **Tabs rebuilt on every switch** lose scroll position and stutter on low-end phones. Instance
  once, hide, disable processing.
- **Tweens under a paused tree stop.** Popups shown while paused need
  `process_mode = PROCESS_MODE_ALWAYS` on their branch.
- **Meters that animate every time a screen opens** feel fake. Animate only new progress.
- **Half-pixel bar widths** blur under integer scaling; round sizes and positions.
- **Text without its outline** disappears on the bright meadow; keep the theme's outline on
  every label over art.
- **The engine's default back behaviour quits the app.** Keep `quit_on_go_back=false` and handle
  `NOTIFICATION_WM_GO_BACK_REQUEST` on every root screen.
- **Leaving a run, a pull or a purchase in one tap** by mistake (back or a stray tap). Confirm
  anything that throws away progress or spends currency; never confirm harmless actions.
- **Locked things that do nothing when tapped** feel broken. Always say how to unlock.
- **Granting a reward at the end of its animation** loses it if the app is killed. Grant and save
  first, animate second.
- **Copying a reference game's look.** Using another game's art, icons, exact layout or names is
  infringement whatever permission someone gives; only its owner can license it. Extract the
  pattern (what goes where, timing, order of feedback) and redraw it in `STYLE.md`'s style.

## Related skills

- `stage-wave-design`: what a stage contains, monster archetypes, loss hints, side modes.
- `game-ui-ux`: safe-area inset code, screen stack, focus, accessibility.
- `godot-ui-control`: Control nodes, containers, Theme (`assets/ui/theme.tres`).
- `game-feel`: tween easing, squash, flash for the pops above.
- `gacha-economy`: rules for pull, shop, pass and offer screens (shown odds, no pressure).
- `save-systems`: the save that claims and quitting rely on.

## Version notes

Last verified: 2026-12-03, Godot 4.7.2 in this project.

- `NOTIFICATION_WM_GO_BACK_REQUEST`, `application/config/quit_on_go_back`,
  `Tween.set_ignore_time_scale()`, `DisplayServer.get_display_safe_area()`: Godot 4.7 class
  reference (https://docs.godotengine.org/en/4.7/). The run's pause menu
  (`scenes/run/run.gd`) and `test_pause_menu` exercise the back notification headlessly.
