## Autoload "GameData": loads every creature and banner from data/ at startup, so adding a
## creature means adding a .tres file, not editing code.
extends Node

const CREATURE_DIR := "res://data/creatures"
const BANNER_DIR := "res://data/banners"
const EVENT_DIR := "res://data/events"

var creatures: Dictionary = {}  # StringName -> CreatureData
## Playtest only: when 1-3, every squad slot uses this evolution form (title screen button).
## 0 = use the run config. Replaced by saved forms in Phase 3.
var preview_form := 0
var banners: Dictionary = {}  # StringName -> BannerData
var events: Dictionary = {}  # StringName -> EventData
## Worlds in order (the stage map has a tab for each).
const WORLD_PATHS := ["res://data/stages/world_1.tres", "res://data/stages/world_2.tres"]
var worlds: Array[WorldData] = []
## The world shown on the Play tab and its stage map.
## shortcut: every world is open for playtests; save (Phase 3) unlocks World 2 after World 1.
var world: WorldData
## The stage the next run plays; set by the pre-battle screen. Null: the default run config.
var current_stage: StageData
## The player's squad in launch order (creature ids). Empty: the run config's squad.
## Kept for the session until saves exist (Phase 3).
var squad: Array[StringName] = []
## Creatures the player owns (the Beasts tab and the pre-battle team pick list only these).
## shortcut: every creature is owned for playtests; save (Phase 3) fills it from starters and pulls.
var owned: Array[StringName] = []
## The squad the next run uses: the player's pick, else the config's.
func squad_for(cfg: RunConfig) -> Array[StringName]:
	return squad if not squad.is_empty() else cfg.squad


## Hub tab to open when returning from a run.
var hub_tab := &"play"
## Set by the results screen: the hub opens straight on the stage map (then clears it).
var open_stage_map := false
## Playtest switch (settings): show the event as running whatever today's date is.
var event_preview := false
## Playtest switch: show the fps counter in runs ("-- fps" or "?fps"); players never see it.
var show_fps := false


## Today as "YYYY-MM-DD" (local time).
func today() -> String:
	return Time.get_date_string_from_system()


## The limited event running today, or null. With event_preview, the first event.
func active_event() -> EventData:
	for ev: EventData in events.values():
		if event_preview or ev.is_running(today()):
			return ev
	return null


## The UI trim to use now: the running event's skin, or the plain wood look.
func ui_skin() -> UiSkin:
	var ev := active_event()
	return ev.skin if ev and ev.skin else UiSkin.new()
## Settings (kept for the session until saves exist in Phase 3).
var sound_on := true:
	set(v):
		sound_on = v
		AudioServer.set_bus_mute(0, not v)


## Small local prefs until the full save (Phase 3): the favourite beast on the home screen,
## its form, and the stages cleared (the map's current stage is the first one not cleared).
var prefs_path := "user://prefs.cfg"
var favorite: StringName = &""
var favorite_form := 1
var cleared: Dictionary = {}  # stage id -> true


func load_prefs() -> void:
	favorite = &""
	favorite_form = 1
	cleared.clear()
	var cf := ConfigFile.new()
	if cf.load(prefs_path) != OK:
		return
	favorite = StringName(cf.get_value("home", "favorite", ""))
	favorite_form = int(cf.get_value("home", "favorite_form", 1))
	for id: String in cf.get_value("stages", "cleared", PackedStringArray()):
		cleared[StringName(id)] = true


func save_prefs() -> void:
	var cf := ConfigFile.new()
	cf.set_value("home", "favorite", String(favorite))
	cf.set_value("home", "favorite_form", favorite_form)
	var ids := PackedStringArray()
	for id: StringName in cleared:
		ids.append(String(id))
	cf.set_value("stages", "cleared", ids)
	cf.save(prefs_path)


func mark_cleared(id: StringName) -> void:
	cleared[id] = true
	save_prefs()


func set_favorite(id: StringName, form: int) -> void:
	favorite = id
	favorite_form = form
	save_prefs()


## The creature shown on the home screen: the favourite if still owned, else the squad leader.
func favorite_creature() -> CreatureData:
	if owned.has(favorite):
		return creatures.get(favorite)
	var sq := squad_for(world.stages[0].config)
	return creatures.get(sq[0]) if not sq.is_empty() else null


func _init() -> void:
	reload()
	for p in WORLD_PATHS:
		worlds.append(load(p))
	world = worlds[0]


## UI text sizes (Lilita One): small print, body, headings, big numbers, titles.
const FONT_SIZES := [11, 16, 22, 33, 44]


func _ready() -> void:
	load_prefs()
	# Playtest: "-- event" on the command line or "?event" in the web URL shows the event now.
	if "event" in OS.get_cmdline_user_args():
		event_preview = true
	show_fps = "fps" in OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("location.search", true)
		if q is String and (q as String).contains("event"):
			event_preview = true
		if q is String and (q as String).contains("fps"):
			show_fps = true
	# Text drawn in code (draw_string) uses the fallback font; make it the project's UI font.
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
	owned.assign(creatures.keys())
	for res in _load_dir(BANNER_DIR):
		if res is BannerData:
			banners[res.id] = res
	events.clear()
	for res in _load_dir(EVENT_DIR):
		if res is EventData:
			events[res.id] = res


func get_creature(id: StringName) -> CreatureData:
	return creatures.get(id)


## Creatures grouped by rarity, the shape Gacha.pull() expects. Limited event creatures are
## only in the pool of a banner that features them.
func pool_by_rarity(banner: BannerData = null) -> Dictionary:
	var pool := {}
	for c: CreatureData in creatures.values():
		if c.event_id != &"" and not (banner and banner.featured.has(c.id)):
			continue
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
