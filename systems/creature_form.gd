## One evolution form of a creature line (form 2 or 3; form 1 is the CreatureData itself).
class_name CreatureForm
extends CreatureArt

@export var display_name: String = ""
@export_multiline var description: String = ""
## Added to the creature's base damage in this form.
@export var damage_bonus: int = 0
## Body size multiplier (art and hitbox).
@export var radius_scale: float = 1.0
## This form's flight trail; empty: the form before's (data/fx/trails/, docs in TrailStyle).
@export var trail: TrailStyle
