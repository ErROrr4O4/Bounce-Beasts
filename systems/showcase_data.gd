## A limited banner's showcase: a short loop of its beast's ability and evolutions played inside
## the banner frame (docs/design/banner_showcase.md). All timings and spots live here.
class_name ShowcaseData
extends Resource

## The stage behind the action, shown 1:1 (320x244, the size of the showcase area).
@export var backdrop: Texture2D
## Gloom monsters the ability is shown on, and where they stand (0-1 of the stage).
@export var monsters: Array[MonsterData] = []
@export var monster_spots: PackedVector2Array = PackedVector2Array()
## Where the beast stands between beats (0-1 of the stage).
@export var home: Vector2 = Vector2(0.5, 0.78)
## The squad mate in relay beats and where it stands (0-1 of the area).
@export var relay_ally: CreatureData
@export var ally_home: Vector2 = Vector2(0.16, 0.93)
## The second squad mate (the sleigh's last member) and where it stands.
@export var second_ally: CreatureData
@export var second_home: Vector2 = Vector2(0.58, 0.92)
## Sleigh Ride beats (0-1 of the beat): the charge runs from charge_start (after the crouch)
## to charge_end (the leader back home after turning on the stage); each member trails the one ahead by sleigh_lag;
## the string flashes at fly_share.
@export var charge_start: float = 0.15
@export var charge_end: float = 0.45
@export var sleigh_lag: float = 0.05
@export var beats: Array[ShowcaseBeat] = []
## Pixel scale of the beast and monsters (whole numbers keep pixels crisp).
@export var creature_scale: int = 2
@export var monster_scale: int = 1
## Dark fade between loops (seconds, out and in each).
@export var fade_time: float = 0.35
## Length of a white flash (zap, evolution); a soft gold tint with Reduce flashing.
@export var flash_time: float = 0.18
## Freeze on each hit, and screen shake on the zap (pixels).
@export var hit_stop: float = 0.06
@export var shake: float = 4.0
## Share of an ability beat spent flying; the rest is the zap.
@export_range(0.3, 0.95) var fly_share: float = 0.7
## Light rays behind an evolution.
@export var ray_count: int = 12
## Redraws per second at most (low-end phones).
@export var max_fps: float = 30.0
