## Autoload "GameData": loads every creature and banner from data/ at startup, so adding a
## creature means adding a .tres file, not editing code.
extends Node

const CREATURE_DIR := "res://data/creatures"
const BANNER_DIR := "res://data/banners"
const EVENT_DIR := "res://data/events"

var creatures: Dictionary = {}  # StringName -> CreatureData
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
## Saved; empty when the player never picked one.
var squad: Array[StringName] = []:
	set(v):
		squad = v
		save_now()
## Creatures the player owns (the Beasts tab and the pre-battle team pick list only these).
## Filled from the save: owned beasts plus the starters on loan (_refresh_owned).
var owned: Array[StringName] = []
## The squad the next run uses: the player's pick, else the config's.
func squad_for(cfg: RunConfig) -> Array[StringName]:
	return squad if not squad.is_empty() else cfg.squad


## Hub tab to open when returning from a run.
var hub_tab := &"play"
## Set by the results screen: the hub opens straight on the stage map (then clears it).
var open_stage_map := false
## Practice battle to start ({creature, form}), and the beast info to reopen after it.
var practice: Dictionary = {}
var reopen_info: Dictionary = {}
## Playtest switch (settings): show the event as running whatever today's date is.
var event_preview := false
## Playtest switch: show the fps counter in runs ("-- fps" or "?fps"); players never see it.
var show_fps := false


## Today as "YYYY-MM-DD" in UTC: the one clock for everything saved and every event
## (docs/design/save.md "Time and energy").
func today() -> String:
	return Time.get_date_string_from_system(true)


## True while an event is shown only as a preview (events_always_on / "-- event") outside its dates.
func event_is_preview(ev: EventData) -> bool:
	return ev != null and not ev.is_running(today())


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
## Settings (saved).
var sound_on := true:
	set(v):
		sound_on = v
		AudioServer.set_bus_mute(0, not v)
		save_now()


## Reduce flashing (saved): white flashes become a soft tint (WCAG 2.3.1). Used by the banner
## showcase; the run and the summon reveal adopt it later.
var reduce_flashing := false:
	set(v):
		reduce_flashing = v
		save_now()


## The save (docs/design/save.md): one JSON file in user://, written after every change.
var save_path := "user://save.json"
## Old playtest prefs (stage clears, home beast), imported once into the first save (owner, Q2).
var prefs_path := "user://prefs.cfg"
var new_player: NewPlayer = preload("res://data/economy/new_player.tres")
var progression: ProgressionRules = preload("res://data/economy/progression.tres")
var evolution: EvolutionRules = preload("res://data/economy/evolution.tres")
## False after loading a save from a newer game: nothing may overwrite it.
var saving_enabled := true
## Why the last load or save failed ("" = fine); the hub shows it.
var save_error := ""
var _loading := false
var account: Dictionary = {}     # player_id, provider (guest/google/apple), linked_id
var beasts: Dictionary = {}      # creature id -> {level, form, stars, shards, skill}
var wallet: Dictionary = {}      # currency id -> amount
var pity: Dictionary = {}        # pity group -> Gacha.PityState.to_dict()
var energy: Dictionary = {}      # value, last_refill (UTC s), run_open (stage id)
var stats: Dictionary = {}
var created := 0
var favorite: StringName = &""
var favorite_form := 1
var cleared: Dictionary = {}  # stage id -> true
var event_state: Dictionary = {}  # event id -> {tickets_bought}


## Loads the save; a new player when there is none (importing old playtest prefs).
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
			apply(_new_player_state(""))
		_:
			if r.status == SaveGame.Status.CORRUPT:
				save_error = "The save could not be read; starting fresh. (%s)" % r.error
			apply(_new_player_state(""))
			_import_prefs()
	# A run that was paid for and never finished (app killed) is refunded like a loss.
	if String(energy.get("run_open", "")) != "":
		energy["run_open"] = ""
	_loading = false
	save_now()


## Everything that is saved, as plain data.
func capture() -> Dictionary:
	var sq: Array[String] = []
	for id in squad:
		sq.append(String(id))
	var done: Array[String] = []
	for id: StringName in cleared:
		done.append(String(id))
	return {
		"version": SaveGame.VERSION,
		"created": created,
		"saved_at": SaveGame.now(),
		"account": account,
		"beasts": beasts,
		"squad": sq,
		"wallet": wallet,
		"pity": pity,
		"energy": energy,
		"stages": {"cleared": done},
		"home": {"favorite": String(favorite), "favorite_form": favorite_form, "hub_tab": String(hub_tab)},
		"settings": {"sound": sound_on, "reduce_flashing": reduce_flashing},
		"stats": stats,
		"events": event_state,
	}


## Rebuilds the state from saved data, checking every value (numbers load as floats).
func apply(d: Dictionary) -> void:
	var was := _loading
	_loading = true
	created = int(d.get("created", SaveGame.now()))
	account = (d.get("account", {}) as Dictionary).duplicate()
	if String(account.get("player_id", "")) == "":
		account["player_id"] = SaveGame.new_player_id()
	account["provider"] = String(account.get("provider", "guest"))
	beasts.clear()
	var saved_beasts: Dictionary = d.get("beasts", {})
	for id: String in saved_beasts:
		if not creatures.has(StringName(id)):
			continue   # a creature no longer in the game (refunds come with the shards step)
		var b: Dictionary = saved_beasts[id]
		beasts[StringName(id)] = {"level": maxi(1, int(b.get("level", 1))), "form": clampi(int(b.get("form", 1)), 1, 3),
				"stars": maxi(1, int(b.get("stars", 1))), "shards": maxi(0, int(b.get("shards", 0))), "skill": maxi(1, int(b.get("skill", 1)))}
	wallet.clear()
	var w: Dictionary = d.get("wallet", {})
	for k: String in w:
		wallet[k] = maxi(0, int(w[k]))
	pity = (d.get("pity", {}) as Dictionary).duplicate(true)
	var e: Dictionary = d.get("energy", {})
	energy = {"value": int(e.get("value", 0)), "last_refill": int(e.get("last_refill", SaveGame.now())), "run_open": String(e.get("run_open", ""))}
	stats = (d.get("stats", {}) as Dictionary).duplicate(true)
	event_state.clear()
	var evs: Dictionary = d.get("events", {})
	for id: String in evs:
		event_state[StringName(id)] = {"tickets_bought": maxi(0, int((evs[id] as Dictionary).get("tickets_bought", 0)))}
	cleared.clear()
	for id: String in (d.get("stages", {}) as Dictionary).get("cleared", []):
		cleared[StringName(id)] = true
	var home: Dictionary = d.get("home", {})
	favorite = StringName(home.get("favorite", ""))
	favorite_form = clampi(int(home.get("favorite_form", 1)), 1, 3)
	sound_on = bool((d.get("settings", {}) as Dictionary).get("sound", true))
	reduce_flashing = bool((d.get("settings", {}) as Dictionary).get("reduce_flashing", false))
	_refresh_owned()
	var sq: Array[StringName] = []
	for id: String in d.get("squad", []):
		if owned.has(StringName(id)):
			sq.append(StringName(id))
	squad = sq
	_loading = was


func _new_player_state(player_id: String) -> Dictionary:
	var e := preload("res://data/economy/energy.tres") as EnergyRules
	return {"version": SaveGame.VERSION, "created": SaveGame.now(),
		"account": {"player_id": player_id, "provider": "guest"},
		"wallet": new_player.wallet.duplicate(),
		"energy": {"value": e.max_energy, "last_refill": SaveGame.now(), "run_open": ""}}


## Owned = beasts in the save, plus the starters on loan until their story stage is cleared.
func _refresh_owned() -> void:
	var o: Array[StringName] = []
	for id: StringName in beasts:
		o.append(id)
	for id in new_player.starters:
		if creatures.has(id) and not o.has(id):
			o.append(id)
	owned = o


## Gives a creature for good (pull, story, UNLOCK ALL). Already owned: nothing yet (shards
## come with the shards step).
func grant_beast(id: StringName) -> void:
	if creatures.has(id) and not beasts.has(id):
		beasts[id] = {"level": 1, "form": 1, "stars": 1, "shards": 0, "skill": 1}
		_refresh_owned()


# ---------------------------------------------------------------- growing beasts (progression.md)

## A wallet amount (a currency id: coins, sunseeds, tickets, ...).
func currency(id: String) -> int:
	return int(wallet.get(id, 0))


## An owned beast's saved progress ({} when not owned).
func beast(id: StringName) -> Dictionary:
	return beasts.get(id, {})


## Coins for its next level; 0 when at its form's cap or not owned.
func level_cost(id: StringName) -> int:
	var b := beast(id)
	if b.is_empty() or int(b.level) >= progression.level_cap(int(b.form)):
		return 0
	return progression.level_cost(int(b.level))


## One level for Coins. False (nothing spent) when capped, not owned or short of Coins.
func level_up(id: StringName) -> bool:
	var cost := level_cost(id)
	if cost <= 0 or currency("coins") < cost:
		return false
	wallet["coins"] = currency("coins") - cost
	beasts[id]["level"] = int(beasts[id]["level"]) + 1
	save_now()
	return true


## Shards for its next star; 0 at the top star or not owned.
func star_cost(id: StringName) -> int:
	var b := beast(id)
	return 0 if b.is_empty() else progression.star_cost(int(b.stars))


## One star for the beast's own shards.
func star_up(id: StringName) -> bool:
	var cost := star_cost(id)
	if cost <= 0 or int(beasts[id]["shards"]) < cost:
		return false
	beasts[id]["shards"] = int(beasts[id]["shards"]) - cost
	beasts[id]["stars"] = int(beasts[id]["stars"]) + 1
	save_now()
	return true


## What it still needs to evolve (empty: ready), from EvolutionRules.
func evolve_missing(id: StringName) -> Array[String]:
	var b := beast(id)
	if b.is_empty():
		var none: Array[String] = ["Not owned"]
		return none
	return evolution.missing(int(b.form), int(b.level), currency("sunseeds"), int(b.stars))


## Evolves to the next form, spending its Sunseeds. The level stays; the cap rises.
func evolve(id: StringName) -> bool:
	if not evolve_missing(id).is_empty():
		return false
	var next := int(beasts[id]["form"]) + 1
	wallet["sunseeds"] = currency("sunseeds") - evolution.sunseed_cost[next - 1]
	beasts[id]["form"] = next
	save_now()
	return true


## Its saved form (1 when not owned).
func beast_form(id: StringName) -> int:
	return clampi(int(beast(id).get("form", 1)), 1, 3)


## Damage multiplier from its level and stars (1.0 when not owned).
func beast_power(id: StringName) -> float:
	var b := beast(id)
	return 1.0 if b.is_empty() else progression.power(int(b.level), int(b.stars))


## A finished run's pay: Coins for the waves cleared (and a win), Sunseeds for a stage's first
## clear. Call before mark_cleared. Saves once. Returns {coins, sunseeds}.
func reward_run(won: bool, waves_cleared: int, stage: StageData) -> Dictionary:
	var coins := waves_cleared * progression.coins_per_wave + (progression.coins_win_bonus if won else 0)
	var seeds := 0
	if won and stage and not cleared.has(stage.id):
		seeds = progression.first_clear_sunseeds[clampi(stage.boss_rank, 0, progression.first_clear_sunseeds.size() - 1)]
	wallet["coins"] = currency("coins") + coins
	wallet["sunseeds"] = currency("sunseeds") + seeds
	save_now()
	return {"coins": coins, "sunseeds": seeds}


## Pity state of a banner's group (saved).
func pity_for(banner: BannerData) -> Gacha.PityState:
	return Gacha.PityState.from_dict(pity.get(String(banner.pity_group), {}))


## Tickets of one kind in the wallet (a TicketData.id).
func tickets(kind: StringName = &"tickets") -> int:
	return int(wallet.get(String(kind), 0))


func event_tokens(ev: EventData) -> int:
	return int(wallet.get(String(ev.currency_id), 0))


func tickets_bought(ev: EventData) -> int:
	return int((event_state.get(ev.id, {}) as Dictionary).get("tickets_bought", 0))


## A won run while an event is on pays its currency. Returns the amount (0: no event).
func reward_event_win() -> int:
	var ev := active_event()
	if ev == null or ev.tokens_per_win <= 0:
		return 0
	wallet[String(ev.currency_id)] = event_tokens(ev) + ev.tokens_per_win
	save_now()
	return ev.tokens_per_win


## The event's ticket exchange: count of its banner's tickets for its currency, within the
## per-event cap. Spends and saves in one write; false (and nothing changes) when it can't.
func exchange_tickets(ev: EventData, count: int) -> bool:
	var cost := ev.ticket_price * count
	if count <= 0 or event_tokens(ev) < cost or tickets_bought(ev) + count > ev.ticket_cap:
		return false
	var kind := String(ev.banner.ticket.id)
	wallet[String(ev.currency_id)] = event_tokens(ev) - cost
	wallet[kind] = tickets(ev.banner.ticket.id) + count
	event_state[ev.id] = {"tickets_bought": tickets_bought(ev) + count}
	save_now()
	return true


## Summons `count` times on a banner: spends the tickets, rolls with the saved pity, gives new
## beasts or shards for ones already owned, and saves once, before any animation plays
## (save.md "one action, one write"). Returns one {id, rarity, new, shards} per pull, or [] when
## there are not enough tickets.
func summon(banner: BannerData, count: int, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cost := banner.ticket_cost * count
	var kind := banner.ticket.id
	if count <= 0 or tickets(kind) < cost:
		return out
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	wallet[String(kind)] = tickets(kind) - cost
	var state := pity_for(banner)
	var pool := pool_by_rarity(banner)
	for i in count:
		var c: CreatureData = Gacha.pull(banner, pool, state, rng)
		if c == null:
			continue
		var is_new := not beasts.has(c.id)
		var shards := 0
		if is_new:
			grant_beast(c.id)
		else:
			shards = banner.duplicate_shards[clampi(c.rarity, 0, banner.duplicate_shards.size() - 1)]
			beasts[c.id]["shards"] = int(beasts[c.id]["shards"]) + shards
		out.append({"id": c.id, "rarity": c.rarity, "new": is_new, "shards": shards})
	pity[String(banner.pity_group)] = state.to_dict()
	stats["pulls"] = int(stats.get("pulls", 0)) + count
	save_now()
	return out


## Writes the save now (after every change). Failing keeps the game running and says why.
func save_now() -> void:
	if _loading or not saving_enabled:
		return
	var err := SaveGame.write_atomic(save_path, capture())
	save_error = "" if err == OK else "Couldn't save (error %d). Free some space on the phone." % err


func _import_prefs() -> void:
	var cf := ConfigFile.new()
	if cf.load(prefs_path) != OK:
		return
	favorite = StringName(cf.get_value("home", "favorite", ""))
	favorite_form = int(cf.get_value("home", "favorite_form", 1))
	for id: String in cf.get_value("stages", "cleared", PackedStringArray()):
		mark_cleared(StringName(id))


func mark_cleared(id: StringName) -> void:
	cleared[id] = true
	var i := new_player.join_stages.find(id)
	if i >= 0 and i < new_player.starters.size():
		grant_beast(new_player.starters[i])   # the story starter joins for good
	save_now()


func set_favorite(id: StringName, form: int) -> void:
	favorite = id
	favorite_form = form
	save_now()


## Testing (Settings, until launch): every creature, every stage, a full wallet.
func unlock_all() -> void:
	for id: StringName in creatures:
		grant_beast(id)
	for w: WorldData in worlds:
		for st in w.stages:
			cleared[st.id] = true
	for k: String in new_player.unlock_wallet:
		wallet[k] = int(new_player.unlock_wallet[k])
	save_now()


## Testing: erase all progress and start as a new player, keeping the account id.
func reset_all() -> void:
	var id := String(account.get("player_id", ""))
	SaveGame.erase(save_path)
	_loading = true
	apply(_new_player_state(id))
	_loading = false
	save_now()


func testing_tools_shown() -> bool:
	return OS.is_debug_build() or new_player.testing_tools


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()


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
	load_game()
	# Playtest: "-- event" on the command line or "?event" in the web URL shows the event now;
	# new_player.events_always_on shows it always until launch.
	if new_player.events_always_on or "event" in OS.get_cmdline_user_args():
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
