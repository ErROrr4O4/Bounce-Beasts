## One floor of a run: board layout and enemies.
class_name FloorData
extends Resource

@export var display_name: String = "Floor"
@export var peg_rows: int = 7
@export var peg_cols: int = 7
## Random offset applied to each peg, in pixels, so boards are not perfect grids.
@export var peg_jitter: float = 6.0
@export var enemy_count: int = 3
@export var enemy_hp: int = 12
@export var enemy_attack: int = 3
@export var enemy_radius: float = 16.0
## A boss floor spawns one big enemy instead of enemy_count normal ones.
@export var boss: bool = false
@export var boss_hp: int = 80
@export var boss_attack: int = 6
@export var boss_radius: float = 30.0
