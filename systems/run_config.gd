## Every tuning number for a run. One file: data/run/run_config.tres.
class_name RunConfig
extends Resource

@export var squad: Array[StringName] = [&"ember_fox", &"jelly_slime", &"bolt_beetle"]
@export var floors: Array[FloorData] = []
@export var upgrade_pool: Array[UpgradeData] = []
@export var upgrade_choices: int = 3

@export_group("Player")
@export var player_max_hp: int = 60

@export_group("Launch")
@export var launch_speed: float = 560.0
@export var creature_radius: float = 11.0
@export var gravity_scale: float = 1.0
## A shot ends when every creature is gone, after this many seconds, or when a creature
## moves slower than stall_speed for stall_time seconds.
@export var shot_timeout: float = 12.0
@export var stall_speed: float = 20.0
@export var stall_time: float = 1.5

@export_group("Board")
@export var peg_radius: float = 5.0
## Godot ADDS both bodies' bounce (capped at 1), so keep board bounce at 0 and let each
## creature's bounciness decide.
@export var peg_bounce: float = 0.0

@export_group("Damage")
## Damage multiplier added per peg hit in the current shot: dmg = base * (1 + combo * step).
@export var combo_step: float = 0.25

@export_group("Abilities")
@export var ignite_explosion_damage: int = 3
@export var ignite_explosion_radius: float = 70.0
@export var zap_damage: int = 1
@export var split_count: int = 1
@export_range(0.1, 1.0) var split_scale: float = 0.75
