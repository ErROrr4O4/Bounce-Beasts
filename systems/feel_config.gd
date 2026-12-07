## Juice tuning: screen shake (trauma), hit-stop and hit sparks. One file: data/run/feel.tres.
class_name FeelConfig
extends Resource

@export_group("Shake")
## Trauma lost per real second. Shake strength = trauma^2.
@export var shake_decay: float = 1.6
@export var shake_max_offset: Vector2 = Vector2(6, 5)
@export var shake_max_roll: float = 0.03
## Player setting 0..1 (accessibility).
@export_range(0.0, 1.0) var shake_strength: float = 1.0

@export_group("Trauma per event")
@export var hit_trauma: float = 0.08
@export var kill_trauma: float = 0.22
@export var leak_trauma: float = 0.55
@export var spread_trauma: float = 0.25
@export var boss_hit_trauma: float = 0.2
@export var boss_kill_trauma: float = 1.0

@export_group("Hit-stop (seconds of near-freeze)")
@export var kill_stop: float = 0.035
@export var boss_kill_stop: float = 0.15
@export var stop_time_scale: float = 0.05

@export_group("Sparks")
@export var hit_sparks: int = 5
@export var kill_sparks: int = 12

@export_group("Creature poses")
## Clockwise turns per second while a creature flies.
@export var spin_turns_per_sec: float = 2.0
## Ready pose at the launcher: idle bob height (px) and speed, and squash while aiming.
@export var ready_bob: float = 1.0
@export var ready_bob_speed: float = 4.0
@export var aim_squash: Vector2 = Vector2(1.12, 0.88)
## While aiming the creature trembles: squash pulses by this much at this speed.
@export var aim_tremble: float = 0.04
@export var aim_tremble_speed: float = 30.0

@export_group("Flight look")
## Beasts are drawn this much bigger while they fly (their hit circle stays the same, so this is
## looks only and never changes balance).
@export var flight_art_scale: float = 1.5
## The beast waiting at the launcher, drawn at this size (1 = the art's own pixels). Both sizes
## also grow with the form (CreatureForm.radius_scale), so an evolved beast looks bigger.
@export var ready_art_scale: float = 1.0
## Airflow trail in the beast's rarity colour (owner 2026-12-04): wind streaks start at its front,
## wrap round its whole body and stream out behind it, spreading into a wake wider than the body.
## The path is sampled every trail_step px, trail_points samples long.
@export var trail_points: int = 14
@export var trail_step: float = 7.0
## Streaks across the body, their line width (px), and how much wider the wake is at its tail
## than the body (1 = body width).
@export var trail_streaks: int = 5
@export var trail_width: float = 3.0
@export var trail_spread: float = 1.6
@export var trail_alpha: float = 0.8
## The bow wave on the front of the body: half-angle of its arc in degrees.
@export var trail_bow_angle: float = 70.0
## Dashes flow backward along the streaks at this speed (cycles per second); a faint filled wake
## behind them at trail_wake_alpha.
@export var trail_flow_speed: float = 3.0
@export var trail_wake_alpha: float = 0.2
## A soft glow behind Rare and better beasts while they fly (alpha per rarity step).
@export var rarity_glow_alpha: float = 0.16

@export_group("Big moments")
## From this combo badge tier on (0 = 4 bounces, 1 = 8, 2 = 14, 3 = 20 with RunConfig's
## combo_tiers) a big "xN COMBO!" shout pops in the middle of the arena when the tier is reached.
@export var combo_shout_tier: int = 2
@export var combo_shout_time: float = 0.9
## Boss KO: a white flash and slow motion.
@export var boss_ko_flash: float = 0.7
@export var boss_ko_slowmo: float = 0.9
@export var boss_ko_time_scale: float = 0.3

@export_group("Alive (idle animation)")
## Breathing: vertical scale +- this at this speed (squad slots, launcher, monsters).
@export var breathe: float = 0.05
@export var breathe_speed: float = 3.0
## Squad slot: the creature that launches next does a small hop every hop_every seconds.
@export var slot_hop: float = 3.0
@export var slot_hop_every: float = 1.6
## In flight: scale pulses +- this; launch stretch and hit squash spring back over pop_time.
@export var flight_pulse: float = 0.06
@export var flight_pulse_speed: float = 14.0
@export var launch_stretch: Vector2 = Vector2(0.7, 1.3)
@export var hit_squash: Vector2 = Vector2(1.25, 0.8)
@export var pop_time: float = 0.18
## Monsters hover over their shadow and blink now and then.
@export var monster_hover: float = 2.0
@export var monster_hover_speed: float = 3.5
@export var blink_every: float = 3.0
@export var blink_time: float = 0.12

@export_group("Danger zone")
## The red glow around the Ember Heart (and the ward arc when the tree adds it). It rises when the
## closest monster is danger_warn px from the Ember Heart and is full when it touches it.
@export var danger_warn: float = 140.0
@export var danger_glow_height: float = 72.0
@export var danger_alpha_idle: float = 0.2
@export var danger_alpha_max: float = 0.75
@export var danger_pulse_speed: float = 6.0
## A monster breaking through flashes the barricade red for this long.
@export var danger_flash_time: float = 0.45

@export_group("Combo badge")
## The "xN BOUNCE" badge shows from the first combo tier (RunConfig) for this long after the last.
@export var combo_hold: float = 1.0

@export_group("Sound")
@export var sfx_volume_db: float = -6.0
@export var sfx_voices: int = 8
## Random pitch +- this on every play.
@export var sfx_pitch_jitter: float = 0.06
## Monster-hit pitch rises this much per combo bounce, up to combo_pitch_max.
@export var combo_pitch_step: float = 0.04
@export var combo_pitch_max: float = 0.6

@export_group("Moving battle")
## Layer speeds as shares of RunConfig.travel_speed (docs/design/world_look.md §2).
@export var parallax_deep: float = 0.4
@export var parallax_near: float = 1.8
## Sparks and ash streaking past on the near layer.
@export var near_sparks: int = 26
## The corruption haze at the top is this much stronger in the boss wave.
@export var haze_boss_mult: float = 2.0
## With reduce motion on, the floor moves at this share of its speed (near layer hidden).
@export var reduced_motion_share: float = 0.25
