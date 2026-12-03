## Start screen.
extends Control

const RUN_SCENE := "res://scenes/run/run.tscn"

@onready var _info: Label = %Info
@onready var _play: Button = %Play


func _ready() -> void:
	_info.text = "Greybox build - %d creatures" % GameData.creatures.size()
	_play.pressed.connect(func() -> void: get_tree().change_scene_to_file(RUN_SCENE))
