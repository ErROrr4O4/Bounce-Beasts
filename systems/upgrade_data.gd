## A between-floor upgrade. Adds `amount` to the run modifier `modifier`.
class_name UpgradeData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Modifier key read by the run code, e.g. &"damage_bonus". &"heal" and &"max_hp" act at once.
@export var modifier: StringName = &""
@export var amount: float = 1.0
## The squad creature this upgrade boosts (its card takes that creature's colour and picture).
## Empty for squad-wide upgrades, which show `icon` instead.
@export var creature: StringName = &""
@export var icon: Texture2D


## The card text. "{creature}" becomes the boosted creature's name at its current form.
func card_text(creature_name: String) -> String:
	return description.replace("{creature}", creature_name)
