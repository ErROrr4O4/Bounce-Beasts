## Every tuning number for a run. One file: data/run/run_config.tres.
class_name RunConfig
extends Resource

## The world this run takes place in (colours now, tiles and music later).
@export var biome: BiomeData
## Shake, hit-stop and sparks.
@export var feel: FeelConfig
@export var squad: Array[StringName] = [&"ember_fox", &"jelly_slime", &"bolt_beetle"]
## Evolution form (1-3) of each squad slot. Until saves exist (Phase 3) this is how a run
## shows a form; keep it at 1 for balance checks.
@export var squad_forms: Array[int] = [1, 1, 1]
@export var waves: Array[WaveData] = []
## Multiplies every monster's and boss's HP in this stage (split pieces and summons too): the
## last trim the bot balance makes per stage, after the wave mix is right.
@export var hp_scale: float = 1.0
## Extra multiplier on the boss's HP only (on top of hp_scale): the boss must be beaten, not
## outlasted, so its HP is tuned on its own so the bot wins about 25-33 % of runs by a real KO.
@export var boss_hp_scale: float = 1.0
@export var upgrade_pool: Array[UpgradeData] = []
@export var upgrade_choices: int = 3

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
@export var player_max_hp: int = 40
## Tutorial only (> 0): a monster that reaches the line is thrown back up this far instead of
## hurting, so the run cannot be lost.
@export var no_defeat_pushback: float = 0.0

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

## Times a launched beast bounces off the fence on the way down before it goes home (a wall
## bounce). docs/design/skills.md
@export var fence_bounces: int = 1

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
## Bosses stop their entrance higher up (share of the arena height).
@export var boss_entrance_depth: float = 0.15

@export_group("Abilities")
## Emberkit (fire fox) sets monsters burning: burn_damage every burn_tick seconds for burn_time.
@export var burn_damage: int = 1
@export var burn_tick: float = 0.5
@export var burn_time: float = 3.0
## A burning monster that dies sets monsters within this radius on fire.
@export var burn_spread_radius: float = 60.0
## Sparkbug (spark beetle) zaps the nearest monster on every wall bounce.
@export var zap_damage: int = 2
## Dewdrop (dew slime) splits on its first monster hit.
@export var split_count: int = 1
@export_range(0.1, 1.0) var split_scale: float = 0.75

@export_group("Crowd control limit")
## Seconds of control (pulled, dazzled, knocked back) a monster takes before it shakes it off.
## Control fills a meter; free time drains it at control_decay per second.
@export var control_limit: float = 1.5
## Seconds a monster that shook off control cannot be pulled, dazzled or knocked back (it turns dark).
@export var control_immunity: float = 1.5
@export var control_decay: float = 0.5
## Control seconds one knockback counts as.
@export var knockback_control: float = 0.4

@export_group("Ability effects")
## Baked pixelfx sheets (see tools/fx). Null falls back to the greybox rings and lines.
@export var burn_fx: FxData
@export var spread_fx: FxData
@export var split_fx: FxData
@export var zap_fx: FxData
