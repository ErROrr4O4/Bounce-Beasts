## One beat of a limited banner's showcase loop (docs/design/banner_showcase.md).
class_name ShowcaseBeat
extends Resource

## intro: the beast hops in and idles. ability: it bounces through the monsters, strings them
## and zaps them all. evolve: it glows, flashes and becomes `form`. pose: a hero pose.
@export_enum("intro", "ability", "evolve", "pose") var kind: String = "intro"
## The form shown at the end of the beat (an evolve beat evolves into it). An evolve beat whose
## form has no art is skipped.
@export_range(1, 3) var form: int = 1
@export var duration: float = 2.0
## Pose strip the beast plays (idle, ready, cheer, ...); falls back to its still.
@export var pose: StringName = &"idle"
## Big caption in the corner while the beat plays (empty: none).
@export var caption: String = ""
## Ability beats only: the evolved ability shown, the same id as that form's
## CreatureForm.twist. relay: after its zap the squad mate flies with a second string.
## sleigh_ride: the whole team charges in a line through the monsters. A beat whose form has no
## art, or whose form doesn't have that twist, is skipped: the showcase never shows what the
## beast can't do.
@export var twist: String = ""
