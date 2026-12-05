## A limited banner's showcase: a short loop of its beast evolving, played inside
## the banner frame (docs/design/banner_showcase.md). All timings and spots live here.
class_name ShowcaseData
extends Resource

## The stage behind the action, shown 1:1 (320x244, the size of the showcase area).
@export var backdrop: Texture2D
## Where the beast stands between beats (0-1 of the stage).
@export var home: Vector2 = Vector2(0.5, 0.78)
@export var beats: Array[ShowcaseBeat] = []
## Pixel scale of the beast (whole numbers keep pixels crisp).
@export var creature_scale: int = 2
## Dark fade between loops (seconds, out and in each).
@export var fade_time: float = 0.35
## Length of a white flash (an evolution); a soft gold tint with Reduce flashing.
@export var flash_time: float = 0.18
## Light rays behind an evolution.
@export var ray_count: int = 12
## Redraws per second at most (low-end phones).
@export var max_fps: float = 30.0
