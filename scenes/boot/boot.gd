## Placeholder start screen. Phase 1 replaces the button target with the run scene.
extends Control

@onready var _info: Label = %Info


func _ready() -> void:
	_info.text = "%d creatures loaded" % GameData.creatures.size()
