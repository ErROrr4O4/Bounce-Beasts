## Timing and size of the summon reveal (scenes/meta/summon_reveal.gd). One file:
## data/economy/summon_look.tres.
class_name SummonLook
extends Resource

## The glowing orb before the cards: how long it builds, and when it takes the colour of the
## best rarity in the pull (a share of orb_time).
@export var orb_time: float = 1.1
@export var orb_color_at: float = 0.55
@export var orb_radius: float = 46.0
## White flash when the orb bursts.
@export var flash_time: float = 0.35
## Seconds between cards of a multi-summon, and each card's pop-in time.
@export var card_interval: float = 0.14
@export var card_pop: float = 0.3
## A Legendary in the pull: extra seconds the orb holds, and its burst is bigger.
@export var legendary_hold: float = 0.5
