## A group of one monster kind in a wave, with its stats. Also used for what a monster splits
## into and what a boss summons (count = pieces per split or summon).
class_name WaveGroup
extends Resource

@export var monster: MonsterData
@export var count: int = 4
@export var hp: int = 10
## Damage dealt to the player when it reaches the defence line.
@export var attack: int = 3
## Pixels per second downward.
@export var speed: float = 16.0
@export var radius: float = 13.0
## Side-to-side flutter, in pixels.
@export var wobble: float = 10.0
## Lead groups walk in first, in list order, before the rest is shuffled in (the board teaches
## a new monster by showing it alone).
@export var lead: bool = false
