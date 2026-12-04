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
## Camera zoom at the start and end of the beat (1 = the whole stage).
@export var zoom_from: float = 1.0
@export var zoom_to: float = 1.0
## What the camera looks at, 0-1 of the stage (the view never leaves the backdrop).
@export var focus: Vector2 = Vector2(0.5, 0.6)
## Pose strip the beast plays (idle, ready, cheer, ...); falls back to its still.
@export var pose: StringName = &"idle"
## Big caption in the corner while the beat plays (empty: none).
@export var caption: String = ""
## Ability beats only: the evolved ability shown. dazzle (needs the form's ability tier 2): the
## zap dazzles the monsters instead of finishing them. relay (tier 3): after its zap the squad
## ally launches and carries a second string, which zaps when it comes home. A beat whose form
## has no art or too low a tier is skipped, so the showcase never shows what the beast can't do.
@export var twist: String = ""  # "", "dazzle" or "relay"
