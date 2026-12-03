## A between-floor upgrade. Adds `amount` to the run modifier `modifier`.
class_name UpgradeData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Modifier key read by the run code, e.g. &"damage_bonus". &"heal" and &"max_hp" act at once.
@export var modifier: StringName = &""
@export var amount: float = 1.0
