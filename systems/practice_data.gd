## The practice battle (TRY IN BATTLE on a beast's info screen): a real run with dummy monsters
## that never die or march, to try a beast's abilities in each form. One file:
## data/run/practice.tres.
class_name PracticeData
extends Resource

## The run it borrows its arena, feel and monsters from (the last wave's boss stands behind).
@export var config: RunConfig
## Where the monsters stand, 0-1 of the arena; the first ones get the config's distinct monster
## kinds in wave order.
@export var monster_spots: PackedVector2Array = PackedVector2Array([Vector2(0.2, 0.5), Vector2(0.5, 0.45), Vector2(0.8, 0.5)])
@export var boss_spot: Vector2 = Vector2(0.5, 0.16)
## How fast a knocked-back or pulled dummy drifts back to its spot (share per second, eased).
@export var home_pull: float = 3.0
