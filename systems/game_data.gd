## Autoload "GameData": loads the beasts from data/ at startup (adding one means adding a .tres
## file, not editing code) and keeps the player's settings. Valor, the upgrade tree and chapter
## progress join in step 4 (docs/design/fire_chapter_prototype.md), with save v3.
extends Node

const CREATURE_DIR := "res://data/creatures"
## UI text sizes (Lilita One): small print, body, headings, big numbers, titles.
const FONT_SIZES := [11, 16, 22, 33, 44]

var creatures: Dictionary = {}  # StringName -> CreatureData
## Playtest switch: show the fps counter in runs ("-- fps" or "?fps"); players never see it.
var show_fps := false

## The PC save: its own file, so a phone save (user://save.json) stays untouched for the step 4
## migration. Written atomically (SaveGame) after every change.
var save_path := "user://save_pc.json"
## False after loading a save from a newer game: nothing may overwrite it.
var saving_enabled := true
## Why the last load or save failed ("" = fine).
var save_error := ""
var _loading := false

## Settings (saved).
var sound_on := true:
	set(v):
		sound_on = v
		AudioServer.set_bus_mute(0, not v)
		save_now()
## Reduce motion (saved): the moving battle floor slows and the streaking sparks hide
## (docs/design/world_look.md §2).
var reduce_motion := false:
	set(v):
		reduce_motion = v
		save_now()
## Reduce flashing (saved): white flashes become a soft tint (WCAG 2.3.1).
var reduce_flashing := false:
	set(v):
		reduce_flashing = v
		save_now()


func _init() -> void:
	reload()


func _ready() -> void:
	load_game()
	show_fps = "fps" in OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("location.search", true)
		if q is String and (q as String).contains("fps"):
			show_fps = true
	# Text drawn in code (draw_string) uses the fallback font; make it the project's UI font.
	var font_path: String = ProjectSettings.get_setting("gui/theme/custom_font", "")
	if font_path != "":
		ThemeDB.fallback_font = load(font_path)
		ThemeDB.fallback_font_size = 11
	# A desktop browser window is rarely a whole multiple of 360 px tall, so whole-number scaling
	# would leave the web build tiny; there it scales to fit (the web build is for quick tries).
	if OS.has_feature("web"):
		get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func reload() -> void:
	creatures.clear()
	for res in _load_dir(CREATURE_DIR):
		if res is CreatureData:
			creatures[res.id] = res


func get_creature(id: StringName) -> CreatureData:
	return creatures.get(id)


## Loads the settings; defaults when there is no save.
func load_game() -> void:
	_loading = true
	saving_enabled = true
	save_error = ""
	var r := SaveGame.read(save_path)
	match r.status:
		SaveGame.Status.OK:
			apply(r.data)
		SaveGame.Status.NEWER:
			saving_enabled = false
			save_error = "Update the game to continue: this save is from a newer version."
			apply({})
		_:
			if r.status == SaveGame.Status.CORRUPT:
				save_error = "The save could not be read; starting fresh. (%s)" % r.error
			apply({})
	_loading = false


## Everything that is saved, as plain data.
func capture() -> Dictionary:
	return {"version": SaveGame.VERSION, "saved_at": SaveGame.now(),
		"settings": {"sound": sound_on, "reduce_flashing": reduce_flashing, "reduce_motion": reduce_motion}}


func apply(d: Dictionary) -> void:
	var was := _loading
	_loading = true
	var s: Dictionary = d.get("settings", {})
	sound_on = bool(s.get("sound", true))
	reduce_flashing = bool(s.get("reduce_flashing", false))
	reduce_motion = bool(s.get("reduce_motion", false))
	_loading = was


## Writes the save now (after every change). Failing keeps the game running and says why.
func save_now() -> void:
	if _loading or not saving_enabled:
		return
	var err := SaveGame.write_atomic(save_path, capture())
	save_error = "" if err == OK else "Couldn't save (error %d). Check free disk space." % err


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()


static func _load_dir(path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for file in DirAccess.get_files_at(path):
		# Exported builds list "x.tres.remap"; load() resolves the remap itself.
		file = file.trim_suffix(".remap")
		if file.ends_with(".tres") or file.ends_with(".res"):
			var res := load(path.path_join(file))
			if res:
				out.append(res)
	return out
