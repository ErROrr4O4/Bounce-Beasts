## Autoload "GameData": loads every creature and banner from data/ at startup, so adding a
## creature means adding a .tres file, not editing code.
extends Node

const CREATURE_DIR := "res://data/creatures"
const BANNER_DIR := "res://data/banners"

var creatures: Dictionary = {}  # StringName -> CreatureData
## Playtest only: when 1-3, every squad slot uses this evolution form (title screen button).
## 0 = use the run config. Replaced by saved forms in Phase 3.
var preview_form := 0
var banners: Dictionary = {}  # StringName -> BannerData


func _init() -> void:
	reload()


## Pixelify Sans is drawn on an 11 px grid: 11, 22 and 33 are pixel-exact, 16 is close.
const FONT_SIZES := [11, 16, 22, 33, 44]


func _ready() -> void:
	# Text drawn in code (draw_string) uses the fallback font; make it the project's pixel font.
	var font_path: String = ProjectSettings.get_setting("gui/theme/custom_font", "")
	if font_path != "":
		ThemeDB.fallback_font = load(font_path)
		ThemeDB.fallback_font_size = 11
	# Phones scale by whole numbers (a 1080 px wide screen is exactly 3x). A desktop browser
	# is usually under 1280 px tall, so whole numbers would leave the game at 1x and tiny;
	# there it scales to fit instead (pixels get slightly uneven, fine for playtests).
	if OS.has_feature("web") and not (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func reload() -> void:
	creatures.clear()
	banners.clear()
	for res in _load_dir(CREATURE_DIR):
		if res is CreatureData:
			creatures[res.id] = res
	for res in _load_dir(BANNER_DIR):
		if res is BannerData:
			banners[res.id] = res


func get_creature(id: StringName) -> CreatureData:
	return creatures.get(id)


## Creatures grouped by rarity, the shape Gacha.pull() expects.
func pool_by_rarity() -> Dictionary:
	var pool := {}
	for c: CreatureData in creatures.values():
		if not pool.has(c.rarity):
			pool[c.rarity] = []
		pool[c.rarity].append(c)
	return pool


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
