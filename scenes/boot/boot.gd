## Start screen.
extends Control

const RUN_SCENE := "res://scenes/run/run.tscn"

@onready var _info: Label = %Info
@onready var _play: Button = %Play


const CONFIG_PATH := "res://data/run/run_config.tres"


func _ready() -> void:
	_info.text = "Playtest build - %d creature lines\n%s" % [GameData.creatures.size(), _build_id()]
	_play.pressed.connect(func() -> void: get_tree().change_scene_to_file(RUN_SCENE))
	# Playtest only (until the evolve screen exists): switch the squad between forms 1-3.
	var cfg: RunConfig = load(CONFIG_PATH)
	var forms := Button.new()
	forms.custom_minimum_size = Vector2(0, 36)
	_play.get_parent().add_child(forms)
	var show := func() -> void:
		var f: int = GameData.preview_form if GameData.preview_form > 0 else cfg.squad_forms[0]
		var names: PackedStringArray = []
		for id in cfg.squad:
			if GameData.creatures.has(id):
				names.append(GameData.creatures[id].form_name(f))
		forms.text = "Forms: %d  (%s)" % [f, ", ".join(names)]
	forms.pressed.connect(func() -> void:
		var cur: int = GameData.preview_form if GameData.preview_form > 0 else cfg.squad_forms[0]
		GameData.preview_form = cur % 3 + 1
		show.call())
	show.call()


## Android back on the title screen leaves the game (in a run it opens the pause menu).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


## The commit and time the web workflow wrote into build_id.txt, so playtesters can tell
## whether the browser loaded the newest build ("local build" when run from the editor).
func _build_id() -> String:
	var f := FileAccess.open("res://build_id.txt", FileAccess.READ)
	return f.get_as_text().strip_edges() if f else "local build"

