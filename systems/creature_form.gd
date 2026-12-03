## One evolution form of a creature line (form 2 or 3; form 1 is the CreatureData itself).
class_name CreatureForm
extends Resource

@export var display_name: String = ""
@export_multiline var description: String = ""
## Added to the creature's base damage in this form.
@export var damage_bonus: int = 0
## Body size multiplier (art and hitbox).
@export var radius_scale: float = 1.0
## Ability tier: 1 = base, 2 = stronger, 3 = relay link unlocked.
@export var ability_tier: int = 1
@export var sprite: Texture2D
@export var ready_sprite: Texture2D
@export var anims: Array[PoseAnim] = []
