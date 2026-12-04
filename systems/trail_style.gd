## A flying beast's trail, matching its ability (owner 2026-12-04): Emberkit leaves fire, Sparkbug
## lightning, Dewdrop water, and so on. One file per style in data/fx/trails/; a creature points at
## one with CreatureData.trail. Drawn by CreatureBall: a ribbon along the path behind the body plus
## particles shed as it flies. The rarity layer (glow, bow wave on the front) is drawn on top of
## any style, so rarity still reads.
class_name TrailStyle
extends Resource

## Ribbon along the path: none; air (wind streaks round the body, the default); flame (flickering
## tongues, hot core); lightning (jagged bolts re-struck many times a second); water (a wavy
## ribbon with a highlight); wind (curling streaks).
@export_enum("none", "air", "flame", "lightning", "water", "wind") var ribbon: String = "air"
## Ribbon colours: outer, then inner/core.
@export var ribbon_color: Color = Color("fff4e0")
@export var ribbon_core: Color = Color.WHITE
@export var ribbon_alpha: float = 0.7
## Ribbon width as a share of the body's width (1 = as wide as the body).
@export var ribbon_width: float = 1.0

@export_group("Particles")
## Shape of each particle: dot, square, spark (a short streak), star (four points), leaf, bubble
## (a ring with a shine), smoke (a soft puff that grows), bulb (a twinkling light).
@export_enum("dot", "square", "spark", "star", "leaf", "bubble", "smoke", "bulb") var shape: String = "dot"
## Picked at random per particle.
@export var colors: PackedColorArray = PackedColorArray([Color.WHITE])
## Particles per 100 px flown, how long each lives (s) and its size range (px).
@export var rate: float = 6.0
@export var life: float = 0.5
@export var size_min: float = 2.0
@export var size_max: float = 4.0
## Where they appear across the body (share of its width) and how they move: drift is added in
## screen space (fire rises: negative y), back_speed pushes them away from the flight direction,
## jitter is a random speed in any direction.
@export var spread: float = 0.8
@export var drift: Vector2 = Vector2.ZERO
@export var back_speed: float = 20.0
@export var jitter: float = 15.0
## Shrink to nothing over their life (else fade only), and flicker.
@export var shrink: bool = true
@export var flicker: bool = false
