## One wave of monsters marching down the arena.
class_name WaveData
extends Resource

@export var display_name: String = "Wave"
@export var monster_count: int = 8
## Seconds between spawns.
@export var spawn_interval: float = 1.2
@export var monster_hp: int = 6
## Damage dealt to the player when a monster reaches the defence line.
@export var monster_attack: int = 3
## Pixels per second downward.
@export var monster_speed: float = 22.0
@export var monster_radius: float = 13.0
## Side-to-side flutter, in pixels.
@export var wobble: float = 10.0
## How the wave's monsters look (null = placeholder drawing).
@export var monster: MonsterData
## A boss wave spawns one big monster after the normal ones.
@export var boss: bool = false
@export var boss_hp: int = 120
@export var boss_attack: int = 15
@export var boss_speed: float = 9.0
@export var boss_radius: float = 30.0
## How the boss looks (null = placeholder drawing).
@export var boss_monster: MonsterData
