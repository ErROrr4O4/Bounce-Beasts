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


## The card text. "{creature}" becomes the boosted creature's name at its current form, "{pct}"
## the amount as a share of the ability number it raises (e.g. +24 on a 48 radius = "50%"), so
## cards never show raw pixels (owner 2026-12-04).
func card_text(creature_name: String, base := 0.0) -> String:
	var t := description.replace("{creature}", creature_name)
	if t.contains("{pct}"):
		t = t.replace("{pct}", "%d%%" % roundi(amount / base * 100.0) if base > 0.0 else "more")
	return t


## The ability number this upgrade raises on creature c (0 when it isn't an ability number).
func base_value(c: CreatureData) -> float:
	var key := String(modifier).get_slice(".", 1)
	return float(c.ability_params.get(key, 0.0)) if c and key != "" else 0.0
