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
## Playtest comparison (owner, 2026-12-04/05): other ideas for the same form. twist and
## description are set A; alt_twists[i] and alt_descriptions[i] are set B, C, ... Settings
## picks the set (twist_set); a form with no entry for that set keeps set A.
@export var alt_twists: Array[StringName] = []
@export var alt_descriptions: PackedStringArray = PackedStringArray()
## Set by GameData from the saved setting: 0 = set A, 1 = set B, ...
static var twist_set := 0


func active_twist() -> StringName:
	return alt_twists[twist_set - 1] if twist_set > 0 and twist_set <= alt_twists.size() else twist


func active_description() -> String:
	var i := twist_set - 1
	return alt_descriptions[i] if i >= 0 and i < alt_twists.size() and i < alt_descriptions.size() else description
