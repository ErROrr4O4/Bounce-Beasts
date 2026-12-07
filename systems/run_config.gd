## Every tuning number for a run. One file: data/run/run_config.tres.
class_name RunConfig
extends Resource

## The world this run takes place in (colours now, tiles and music later).
@export var biome: BiomeData
## Shake, hit-stop and sparks.
@export var feel: FeelConfig
## The world's beast (one hero per world; Fire: Emberhorn) and its form (1-3).
@export var beast: StringName = &"emberhorn"
@export_range(1, 3) var beast_form: int = 1
@export var waves: Array[WaveData] = []
## Multiplies every monster's and boss's HP in this stage (split pieces and summons too): the
## last trim the bot balance makes per stage, after the wave mix is right.
@export var hp_scale: float = 1.0
## Extra multiplier on the boss's HP only (on top of hp_scale): the boss must be beaten, not
## outlasted, so its HP is tuned on its own so the bot wins about 25-33 % of runs by a real KO.
@export var boss_hp_scale: float = 1.0
## Seconds between the last monster of a wave going and the next wave starting. No timer or
## meter shows it: the player never sees when the next wave comes (owner, 2026-12-07).
@export var wave_break: float = 1.5

@export_group("Layout")
## Gaps between the screen edge and the arena walls (px at the 640x360 base). 0 = the arena
## fills the screen; the HUD floats over it (docs/design/fire_chapter_prototype.md §2).
@export var arena_side: float = 0.0
@export var arena_top: float = 0.0
@export var arena_bottom: float = 0.0
## The corner HUD (bars, squad, combo badge) is drawn at this share of its built size.
@export var hud_scale: float = 0.65
## The launcher sits this far above the arena's bottom edge.
@export var launcher_from_bottom: float = 28.0
## The Heart's ward (systems/ward.gd): its peak this far above the launcher, its ends this far
## above the arena's bottom at the side walls. Monsters that cross it hurt the Heart.
@export var ward_peak_above_launcher: float = 30.0
@export var ward_edge_from_bottom: float = 6.0
@export var ward_color: Color = Color(1.0, 0.62, 0.25)
@export var ward_width: float = 2.0
## Monster size on screen and for hits (1 = the art's own size). Later art is drawn small.
@export var monster_size: float = 0.75

@export_group("Player")
## The Elemental Heart's HP (monsters crossing the ward deal their attack to it).
@export var player_max_hp: int = 40

@export_group("Launch")
## Creatures fly at a constant speed with no gravity; they bounce off walls and monsters.
@export var launch_speed: float = 520.0
@export var creature_radius: float = 11.0
## After this many seconds a creature is recalled home.
@export var shot_timeout: float = 9.0
## Seconds a returned creature needs before it can launch again.
@export var return_cooldown: float = 0.35
## Stops near-horizontal bounces from ping-ponging forever (0..1 share of speed).
@export_range(0.05, 0.6) var min_vertical: float = 0.22

## Times a launched beast bounces back up on its way home (a wall bounce), off the ward arc when
## it is up, else off a flat line just above the launcher. 0 until the tree's Rebound node adds
## more (modifier "bounces"). docs/design/skills.md §1
@export var home_bounces: int = 0

@export_group("Skills")
## The skill moment (docs/design/skills.md): a hit-stop, the beast's ability pose drawn big
## over the hit for skill_pose_time seconds, its skill name shouted, a shake.
@export var skill_hit_stop: float = 0.12
@export var skill_pose_time: float = 0.7
@export var skill_pose_scale: float = 3.0
@export var skill_trauma: float = 0.6
@export var skill_shout_time: float = 0.9

@export_group("Damage")
## Damage multiplier added per bounce of the same launch: dmg = base * (1 + bounces * step).
@export var combo_step: float = 0.12
## Bounce counts where a launch's damage takes a bigger step, and the extra multiplier each one
## gives on top of combo_step. The combo badge appears at the first and turns gold, fire and
## rainbow at the next ones.
@export var combo_tiers: PackedInt32Array = PackedInt32Array([4, 8, 14, 20])
@export var combo_tier_mult: PackedFloat32Array = PackedFloat32Array([1.2, 1.4, 1.7, 2.0])


## Combo tier for a bounce count: 0 below the first threshold, then 1, 2, 3, 4.
func combo_tier(bounces: int) -> int:
	var k := 0
	for th in combo_tiers:
		if bounces >= th:
			k += 1
	return k


## Extra damage multiplier at that bounce count (1.0 below the first tier).
func combo_tier_bonus(bounces: int) -> float:
	var k := combo_tier(bounces)
	return combo_tier_mult[k - 1] if k > 0 else 1.0

@export_group("Monster entrance")
## Monsters rush in from the top to a random depth in this range (share of the arena height),
## then ease into their normal march, so the field fills fast instead of staying empty.
@export var entrance_depth_min: float = 0.25
@export var entrance_depth_max: float = 0.5
## Rush speed (pixels per second) and how far before the stop it eases down to the march speed.
@export var entrance_speed: float = 140.0
## Waves before this one (1-based) skip the rush: monsters just march in from the top, so the
## early chapter is calm (owner, 2026-12-07). 0 = rush from the start.
@export var rush_from_wave: int = 10
@export var entrance_ease: float = 30.0

@export_group("Boss")
## The boss rushes in to this line (share of the arena height) and parks there, leaving a gap
## above it for wall bounces; it never marches to the ward (fire_chapter_prototype.md §3).
@export var boss_park: float = 0.18
## Seconds the boss may live after parking; then it smashes the Heart and the attempt ends.
@export var boss_rage_time: float = 90.0

@export_group("Corrupted elites")
## From this wave (1-based) each wave-queue spawn is an elite with chance elite_share: a dark
## aura, elite_hp_mult x HP and elite_attack_mult x attack. Split pieces, summons and bosses never.
@export var elite_from_wave: int = 6
@export_range(0.0, 1.0) var elite_share: float = 0.15
@export var elite_hp_mult: float = 2.5
@export var elite_attack_mult: float = 1.5

@export_group("Heart and launching")
## The Ember Heart drawn at the bottom centre under the launcher.
@export var heart_radius: float = 9.0
## Monsters head for the Heart and hurt it on touching it (world_look.md §3).
## The ward arc over the Heart: off until the tree's Ember Ward node (modifier "ward"); what it
## does beyond being drawn is designed with the tree (fire_chapter_prototype.md, arc branch).
@export var ward_on: bool = false
## Auto-Launch: home and ready, the beast waits auto_wait seconds, then launches at the monster
## nearest the launcher. On if this flag or the tree's "auto_launch" modifier is set.
@export var auto_launch: bool = false
@export var auto_wait: float = 1.0
## Burning monsters that die set their neighbours on fire. On if this flag or the tree's
## "fire_spread" modifier (Wildfire) is set; off by default.
@export var fire_spread: bool = false

@export_group("Valor")
## Valor comes from kills (fire_chapter_prototype.md §4): a kill in wave n pays
## kill_valor x wave_growth^(n-1) x its MonsterData.valor_share, at least 1; the boss pays the
## same by the share of its HP taken. The same numbers as tools/pacing/fire_chapter.json.
@export var kill_valor: float = 1.0
@export var wave_growth: float = 1.045
## Seconds between saves while earned Valor waits to be banked (quit and close bank at once).
@export var valor_save_every: float = 5.0

@export_group("Timer")
## The attempt's time limit (fire_chapter_prototype.md §3 "Time limit"): starts at time_start
## seconds, drains time_drain per second, each kill adds time_per_kill (an elite
## time_per_elite), never above time_max. At 0 every monster rushes the Heart over rush_time.
@export var time_start: float = 60.0
@export var time_max: float = 90.0
@export var time_drain: float = 1.0
@export var time_per_kill: float = 1.0
@export var time_per_elite: float = 2.0
@export var rush_time: float = 1.5

@export_group("Tree")
## The beast's skill works without the tree's Flare Burst node (tests; players need the node).
@export var skill_unlocked: bool = false
## Springy Hide speeds the beast up per bounce, up to this multiple of its launch speed.
@export var bounce_speed_cap: float = 2.0
## Twin Launch: every this-many launches also fires a second shot, twin_angle radians aside.
@export var twin_every: int = 5
@export var twin_angle: float = 0.15
## The Ember Ward's HP as a share of the Heart's max HP, and how often a monster at the arc
## claws it for its attack (world_look.md §3, Ember Ward barrier).
@export var ward_hp_share: float = 0.3
@export var ward_claw_every: float = 1.0

@export_group("Moving battle")
## The defence charges the corruption (world_look.md §2): the floor scrolls down at this speed
## (px/s, ground layer) and eases to a stop over travel_stop_time when the boss wave starts.
@export var travel_speed: float = 28.0
@export var travel_stop_time: float = 2.5

@export_group("Abilities")
## Emberhorn sets monsters burning: burn_damage every burn_tick seconds for burn_time.
@export var burn_damage: float = 1.0
@export var burn_tick: float = 0.5
@export var burn_time: float = 3.0
## A burning monster that dies sets monsters within this radius on fire.
@export var burn_spread_radius: float = 60.0

@export_group("Crowd control limit")
## Seconds of control (pulled, dazzled, knocked back) a monster takes before it shakes it off.
## Control fills a meter; free time drains it at control_decay per second.
@export var control_limit: float = 1.5
## Seconds a monster that shook off control cannot be pulled, dazzled or knocked back (it turns dark).
@export var control_immunity: float = 1.5
@export var control_decay: float = 0.5

@export_group("Ability effects")
## Baked pixelfx sheets (see tools/fx). Null falls back to the greybox rings and lines.
@export var burn_fx: FxData
@export var spread_fx: FxData
