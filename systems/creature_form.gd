## One evolution form of a creature line (form 2 or 3; form 1 is the CreatureData itself).
class_name CreatureForm
extends CreatureArt

@export var display_name: String = ""
@export_multiline var description: String = ""
## Added to the creature's base damage in this form.
@export var damage_bonus: int = 0
## Body size multiplier (art and hitbox).
@export var radius_scale: float = 1.0
## Ability tier: 1 = base, 2 = stronger, 3 = relay link unlocked.
@export var ability_tier: int = 1
## True once this form's twist or relay link works in a run (the info screen says "In battle";
## otherwise "Coming with evolution"). Never set it for something the run doesn't do.
@export var twist_in_battle: bool = false
## This form's flight trail; empty: the form before's (data/fx/trails/, docs in TrailStyle).
@export var trail: TrailStyle
## Id of what this form adds in a run (empty: only numbers). The run looks it up by id.
@export var twist: StringName = &""
