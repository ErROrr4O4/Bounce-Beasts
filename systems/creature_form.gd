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
## Id of what this form adds in a run (empty: only numbers). The run looks it up by id.
@export var twist: StringName = &""
## Playtest comparison (owner, 2026-12-04): a second idea for the same form. Settings switches
## every form to its alt_twist and alt_description (where one exists) with use_alt.
@export var alt_twist: StringName = &""
@export_multiline var alt_description: String = ""
## Set by GameData from the saved setting; true shows and plays set B.
static var use_alt := false


func active_twist() -> StringName:
	return alt_twist if use_alt and alt_twist != &"" else twist


func active_description() -> String:
	return alt_description if use_alt and alt_twist != &"" else description
