## How the evolution moment on the beast page plays (scenes/meta/evolve_moment.gd). One file:
## data/economy/evolve_look.tres.
class_name EvolveLook
extends Resource

## Seconds the old form glows and pulses before it changes.
@export var glow_time: float = 1.2
## Seconds of the white flash as it changes (a gold tint with Reduce flashing on).
@export var flash_time: float = 0.35
## Seconds the new form pops in (overshoots, then settles).
@export var reveal_time: float = 0.5
## Sparkles thrown out when the new form appears.
@export var sparkles: int = 24
## The beast is drawn this many times its pixels.
@export var art_scale: int = 4
