## One upgrade-tree node (docs/design/fire_chapter_prototype.md §4 "Tree data and buying").
## Written from tools/pacing/fire_chapter.json by tools/pacing/make_tree.py.
class_name TreeNodeData
extends Resource

@export var id: StringName
@export var display_name: String = ""
## beast, launch, heart, skill, valor or challenge.
@export var branch: StringName
@export_multiline var text: String = ""
@export var max_level: int = 1
## Cost of the first level; level n+1 costs round(cost x growth^n).
@export var cost: float = 10.0
@export var growth: float = 1.5
## Nodes that must be owned (level 1+) first.
@export var requires: Array[StringName] = []
## Best wave that must have been reached first (0 = none).
@export var needs_wave: int = 0
## One level, a new mechanic (drawn with a star icon).
@export var keystone: bool = false
## False: shown locked as "Coming later" and never bought.
@export var built: bool = true
## What one level adds to the attempt: modifier key (StringName) -> amount.
@export var effects: Dictionary = {}
## Where the tree screen draws it: offset from the Heart in pixels at zoom 1 (make_tree.py).
@export var pos: Vector2 = Vector2.ZERO

@export_group("Challenge")
## A goal to meet in one attempt before it can be bought ("" = none): unhurt, aimed_hits,
## launch_bounces, reach_boss, swift.
@export var goal: StringName = &""
@export var goal_count: int = 0
@export var goal_wave: int = 0
@export var goal_time: float = 0.0


## Valor for the next level when `level` are owned.
func cost_at(level: int) -> float:
	return roundf(cost * pow(growth, level))
