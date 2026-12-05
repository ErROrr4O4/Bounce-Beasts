## One beat of a limited banner's showcase loop (docs/design/banner_showcase.md).
class_name ShowcaseBeat
extends Resource

## intro: the beast hops in and idles. evolve: it glows, flashes and becomes `form`. pose: a
## hero pose. (Abilities are shown in the practice battle, not the banner.)
@export_enum("intro", "evolve", "pose") var kind: String = "intro"
## The form shown at the end of the beat (an evolve beat evolves into it). An evolve beat whose
## form has no art is skipped.
@export_range(1, 3) var form: int = 1
@export var duration: float = 2.0
## Pose strip the beast plays (idle, ready, cheer, ...); falls back to its still.
@export var pose: StringName = &"idle"
## Big caption in the corner while the beat plays (empty: none).
@export var caption: String = ""
