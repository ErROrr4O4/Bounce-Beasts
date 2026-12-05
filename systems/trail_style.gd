## A flying beast's trail, matching its ability (owner 2026-12-04): Emberkit leaves fire, Sparkbug
## lightning, Dewdrop water, and so on. One file per style in data/fx/trails/; a creature points at
## one with CreatureData.trail. Drawn by CreatureBall: a ribbon along the path behind the body plus
## particles shed as it flies. The rarity layer (glow, bow wave on the front) is drawn on top of
## any style, so rarity still reads.
## Forms (owner 2026-12-05): Form 1 uses CreatureData.trail; CreatureForm.trail gives Form 2 a
## richer one and Form 3 the complete one (data/fx/trails/<name>_2.tres, _3.tres). The layers in
## "Form flourishes" are off by default, so a Form 1 trail never shows them.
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

@export_group("Form flourishes")
## Copies of the ribbon twisting round the path like a braid (1 = the plain ribbon).
@export_range(1, 4) var strands: int = 1
## How far a strand swings out (share of the body's width) and how fast the braid turns.
@export var strand_swing: float = 0.55
@export var strand_twist: float = 9.0
## Particles circling the body, in the particle shape and colours, at this distance (share of the
## body's width) and speed (turns per second).
@export var orbit_count: int = 0
@export var orbit_radius: float = 1.5
@export var orbit_speed: float = 1.2
## Particles thrown out at once when it bounces off a wall or a monster.
@export var bounce_burst: int = 0
## Fading copies of the beast along its path, tinted the ribbon colour.
@export var afterimages: int = 0
@export var afterimage_alpha: float = 0.35
## A pulsing glow and ring round the body in the ribbon colours (0 = none).
@export var aura: float = 0.0
## Rays turning round the body like a crown (Form 3's finishing touch; 0 = none).
@export var aura_rays: int = 0
