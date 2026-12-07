## Headless test runner. Exit code is non-zero if any check fails.
##   godot --headless --path . --import
##   godot --headless --path . --script res://tests/test_runner.gd
extends SceneTree

const TESTS := [
	"test_save_system", "test_summon", "test_banner_showcase", "test_flight_look",
	"test_danger_zone",
	"test_pc_layout",
	"test_hub_tabs_and_back",
	"test_prebattle_and_world",
	"test_meter_fills",
	"test_results_screen",
	"test_meadow_and_title",
	"test_ui_skin",
	"test_upgrade_cards",
	"test_pause_menu",
	"test_monster_entrance",
	"test_fx_sheets",
	"test_monster_art",
	"test_creatures_load",
	"test_banners_valid",
	"test_soft_pity_curve",
	"test_hard_pity_always_triggers",
	"test_featured_guarantee",
	"test_seeded_pulls_repeat",
	"test_pity_state_round_trip",
	"test_boot_scene_loads",
	"test_run_config_valid",
	"test_damage_formula",
	"test_upgrades_apply",
	"test_upgrade_choices_distinct",
	"test_run_scene_spawns_and_launches",
	"test_juice_returns_to_rest",
	"test_creature_art_and_sfx",
	"test_launch_order_is_automatic",
	"test_pose_animations",
	"test_evolution_forms",
	"test_batch2_abilities",
	"test_fence_bounce",
	"test_skills",
	"test_chosen_squad",
	"test_combo_badge",
	"test_control_limit",
	"test_limited_events",
	"test_energy_rules",
	"test_string_of_lights",
	"test_twinkledeer_forms",
	"test_twinkledeer_sleigh_ride",
	"test_ticket_kinds",
	"test_practice_battle",
	"test_form_trails",
	"test_progression",
	"test_onboarding_rules",
	"test_guides",
	"test_tutorial_coach",
	"test_story",
	"test_beast_info",
	"test_wave_mix",
	"test_monster_behaviours",
	"test_screens_fit",
	"test_home_pet",
	"test_text_fits_font",
	"test_map_nothing_overlaps",
]

## Every ability the run implements and the ability_params keys it reads.
const ABILITY_PARAMS := {
	&"burn": [], &"split": [], &"wall_zap": [],
	&"knockback": ["knockback"],
	&"tailwind": ["per_wall", "max_bonus"],
	&"lucky_glow": ["per_hit", "max_bonus"],
	&"quill_burst": ["every", "bursts", "count", "speed", "damage_scale"],
	&"lamp_flash": ["radius", "dazzle_time"],
	&"phase_pounce": ["pierce", "weak_time", "weak_mult"],
	&"bubble_pop": ["every", "bubble_scale", "bubble_life", "bubble_damage", "pop_radius", "pop_damage"],
	&"star_whirl": ["radius", "pull_speed", "duration", "squad_speed_aura"],
	&"string_of_lights": ["share", "max_links", "relay_links", "sleigh_gap", "sleigh_hit_cooldown"],
}

var passed := 0
var failed := 0
var data: Node


const TEST_SAVE := "user://test_save.json"


func _initialize() -> void:
	data = load("res://systems/game_data.gd").new()
	# Tests play on their own save with everything unlocked, never the player's.
	var gd: Node = root.get_node("GameData")
	gd.save_path = TEST_SAVE
	gd.prefs_path = "user://test_prefs.cfg"
	SaveGame.erase(TEST_SAVE)
	gd.load_game()
	gd.unlock_all()
	gd.login["last"] = gd.today()   # today's gift taken: no gift popup over the screens under test
	gd.onboarding["guides"] = ["level_up", "summon"]   # guides done: none dims the screens under test
	gd.onboarding["stories"] = ["intro", "trapped", "brood"]   # and no comic plays first
	# The PC build has no limited events; the phone event tests below switch them on.
	gd.events_enabled = true
	for t: String in TESTS:
		var ok: Variant = await call(t)
		if ok != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	data.free()
	SaveGame.erase(TEST_SAVE)
	SaveGame.erase("user://test_prefs.cfg")
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func test_creatures_load() -> bool:
	check(data.creatures.size() >= 3, "at least 3 creatures load")
	var seen := {}
	for c: CreatureData in data.creatures.values():
		check(c.id != &"", "creature has id")
		check(c.display_name != "", "%s has a name" % c.id)
		check(c.on_hit_ability != &"", "%s has an on-hit ability" % c.id)
		check(not seen.has(c.id), "%s id is unique" % c.id)
		seen[c.id] = true
	return true


func test_banners_valid() -> bool:
	check(data.banners.has(&"standard"), "standard banner exists")
	for b: BannerData in data.banners.values():
		var total := 0.0
		for r in b.base_rates:
			total += r
		check(absf(total - 1.0) < 0.0001, "%s rates sum to 1 (got %f)" % [b.id, total])
		check(b.base_rates.size() == 4, "%s has 4 rarity rates" % b.id)
		check(b.soft_pity_start < b.hard_pity, "%s soft pity starts before hard pity" % b.id)
		# Owner rule: every banner has pity, so its creature is always reachable with enough pulls.
		check(b.hard_pity > 0 and Gacha.top_rate_for_pull(b, b.hard_pity) == 1.0, "%s has a working hard pity" % b.id)
		check(b.featured.is_empty() or b.featured_chance > 0.0, "%s featured creatures can be rolled" % b.id)
		for f in b.featured:
			check(data.creatures.has(f), "%s featured %s exists" % [b.id, f])
	return true


func test_soft_pity_curve() -> bool:
	var b: BannerData = data.banners[&"standard"]
	check(is_equal_approx(Gacha.top_rate_for_pull(b, 1), b.base_rates[3]), "pull 1 uses base rate")
	check(Gacha.top_rate_for_pull(b, b.soft_pity_start) > b.base_rates[3], "soft pity raises rate")
	check(Gacha.top_rate_for_pull(b, b.hard_pity) == 1.0, "hard pity is certain")
	return true


func test_hard_pity_always_triggers() -> bool:
	var b: BannerData = data.banners[&"standard"]
	var pool: Dictionary = data.pool_by_rarity().duplicate()
	var legend: CreatureData = data.creatures.values()[0].duplicate()
	legend.id = &"test_legend"
	legend.rarity = CreatureData.Rarity.LEGENDARY
	pool[CreatureData.Rarity.LEGENDARY] = [legend]
	var rng := RandomNumberGenerator.new()
	var worst := 0
	for s in 300:
		rng.seed = s
		var state := Gacha.PityState.new()
		var n := 0
		while n <= b.hard_pity:
			n += 1
			if Gacha.pull(b, pool, state, rng).rarity == CreatureData.Rarity.LEGENDARY:
				break
		worst = maxi(worst, n)
		check(state.pulls_since_top == 0, "pity counter resets on top rarity (seed %d)" % s)
	check(worst <= b.hard_pity, "top rarity within hard pity (worst %d)" % worst)
	return true


func test_featured_guarantee() -> bool:
	var b: BannerData = data.banners[&"standard"].duplicate(true)
	var fox: CreatureData = data.creatures[&"ember_fox"].duplicate()
	fox.id = &"test_featured"
	fox.rarity = CreatureData.Rarity.LEGENDARY
	var other: CreatureData = fox.duplicate()
	other.id = &"test_other"
	b.featured = [&"test_featured"]
	b.base_rates = PackedFloat32Array([0.0, 0.0, 0.0, 1.0])
	var pool := {CreatureData.Rarity.LEGENDARY: [fox, other]}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var state := Gacha.PityState.new()
	var ok := true
	for i in 200:
		var was_guaranteed := state.featured_guaranteed
		var c := Gacha.pull(b, pool, state, rng)
		if was_guaranteed and c.id != &"test_featured":
			ok = false
	check(ok, "a lost 50/50 guarantees the featured creature next")
	return true


func test_seeded_pulls_repeat() -> bool:
	var b: BannerData = data.banners[&"standard"]
	var pool: Dictionary = data.pool_by_rarity()
	var a := _pull_ids(b, pool, 42)
	check(a == _pull_ids(b, pool, 42), "same seed gives same pulls")
	check(a != _pull_ids(b, pool, 43), "different seed gives different pulls")
	return true


func _pull_ids(b: BannerData, pool: Dictionary, s: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var state := Gacha.PityState.new()
	var ids := []
	for i in 50:
		ids.append(Gacha.pull(b, pool, state, rng).id)
	return ids


func test_pity_state_round_trip() -> bool:
	var s := Gacha.PityState.new()
	s.pulls_since_top = 33
	s.featured_guaranteed = true
	var r := Gacha.PityState.from_dict(s.to_dict())
	check(r.pulls_since_top == 33 and r.featured_guaranteed, "pity state survives save/load")
	return true


func test_boot_scene_loads() -> bool:
	var scene: PackedScene = load("res://scenes/boot/boot.tscn")
	check(scene != null and scene.can_instantiate(), "boot scene loads")
	return true


func _new_run(seed_value := 5) -> RunState:
	return RunState.new(load("res://data/run/run_config.tres"), data.creatures, seed_value)


func test_run_config_valid() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	check(cfg.waves.size() >= 3, "run has at least 3 waves")
	check(cfg.waves[-1].boss, "last wave is a boss wave")
	check(cfg.upgrade_pool.size() >= cfg.upgrade_choices, "enough upgrades to offer a choice")
	for id in cfg.squad:
		check(data.creatures.has(id), "squad creature %s exists" % id)
	var known := [&"damage_bonus", &"combo_step_bonus", &"heal", &"max_hp", &"burn_damage_bonus",
		&"burn_spread_bonus", &"zap_damage_bonus", &"split_count_bonus", &"monster_speed_bonus",
		&"launch_speed_bonus"]
	var ids := {}
	for u in cfg.upgrade_pool:
		var parts := String(u.modifier).split(".")
		var reads := known.has(u.modifier)
		if parts.size() == 2:
			# "<creature>.<ability number>": the upgrade must name its own creature's number.
			reads = parts[0] == String(u.creature) and data.creatures.has(u.creature) \
					and data.creatures[u.creature].ability_params.has(parts[1])
		check(reads, "%s uses a modifier the run reads (%s)" % [u.id, u.modifier])
		check(not ids.has(u.id), "upgrade id %s unique" % u.id)
		ids[u.id] = true
	for c: CreatureData in data.creatures.values():
		check(ABILITY_PARAMS.has(c.on_hit_ability), "%s ability is implemented" % c.id)
		for key: String in ABILITY_PARAMS.get(c.on_hit_ability, []):
			check(c.ability_params.has(key), "%s has ability number %s in data" % [c.id, key])
	return true


func test_damage_formula() -> bool:
	var r := _new_run()
	var c: CreatureData = data.creatures[&"ember_fox"]
	var no_combo := r.compute_damage(c, 0)
	check(no_combo == c.base_damage, "no combo = base damage")
	check(r.compute_damage(c, 10) > no_combo, "combo raises damage")
	check(r.compute_damage(c, 0, 0.1) >= 1, "damage is at least 1")
	return true


func test_upgrades_apply() -> bool:
	var r := _new_run()
	var by_id := {}
	for u in r.config.upgrade_pool:
		by_id[u.id] = u
	r.damage_player(20)
	var hp_before := r.hp
	r.apply_upgrade(by_id[&"snack"])
	check(r.hp == mini(r.max_hp, hp_before + 15), "snack heals 15")
	var max_before := r.max_hp
	r.apply_upgrade(by_id[&"thick_hide"])
	check(r.max_hp == max_before + 10, "thick hide raises max hp")
	# Creature cards raise one ability number from data, and only that creature's.
	for u: UpgradeData in r.config.upgrade_pool:
		var parts := String(u.modifier).split(".")
		if parts.size() != 2:
			continue
		var c: CreatureData = data.creatures[u.creature]
		var before := r.ability(c, parts[1])
		r.apply_upgrade(u)
		check(is_equal_approx(r.ability(c, parts[1]), before + u.amount), "%s raises %s" % [u.id, u.modifier])
		check(is_equal_approx(c.param(parts[1]), before), "%s leaves the creature's data alone" % u.id)
	var c: CreatureData = data.creatures[&"ember_fox"]
	var dmg_before := r.compute_damage(c, 0)
	r.apply_upgrade(by_id[&"sharp_claws"])
	check(r.compute_damage(c, 0) == dmg_before + 1, "sharp claws adds 1 damage")
	return true


func test_upgrade_choices_distinct() -> bool:
	var r := _new_run()
	for i in 20:
		var ids := {}
		for u in r.roll_upgrade_choices():
			ids[u.id] = true
		check(ids.size() == r.config.upgrade_choices, "choices are distinct")
	return true


func test_run_scene_spawns_and_launches() -> bool:
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 3
	await process_frame
	root.add_child(run)
	check(run.slot_state.size() == 3, "three squad slots")
	for i in 150:
		await physics_frame
	check(run.monsters().size() > 0, "monsters spawn (%d)" % run.monsters().size())
	run.aim_dir = Vector2(0.3, -1).normalized()
	run.launch()
	check(run.slot_state[0] == 1, "launched creature's slot is out")
	check(run.selected == 1, "next ready creature is auto-selected")
	await physics_frame
	var ball: CreatureBall = run._balls.get_child(0)
	var start: Vector2 = ball.position
	for i in 10:
		await physics_frame
	check(ball.position.y < start.y, "creature flies upward")
	check(is_equal_approx(ball.velocity.length(), ball.speed), "creature keeps a constant speed")
	run.free()
	return true


## Overlapping hit-stops restore time to 1.0; shake trauma decays to zero and the camera
## re-centres; the enemy squash tween ends at exactly scale 1.
func test_juice_returns_to_rest() -> bool:
	var feel: FeelConfig = load("res://data/run/feel.tres")
	check(feel.boss_kill_stop <= 0.15, "hit-stop stays under 0.15 s")
	var cam := Juice.new()
	cam.setup(feel, Vector2(180, 320), root)
	root.add_child(cam)
	cam.hit_stop(0.06)
	await create_timer(0.03, true, false, true).timeout
	cam.hit_stop(0.1)
	check(Engine.time_scale < 1.0, "time slowed during hit-stop")
	await create_timer(0.08, true, false, true).timeout
	check(Engine.time_scale < 1.0, "first stop does not end the second one")
	await create_timer(0.1, true, false, true).timeout
	check(is_equal_approx(Engine.time_scale, 1.0), "time scale back to 1.0 after overlapping stops")
	cam.add_trauma(1.0)
	for i in 3:
		await process_frame
	check(cam.offset != Vector2.ZERO or cam.rotation != 0.0, "trauma shakes the camera")
	await create_timer(1.0 / feel.shake_decay + 0.1, true, false, true).timeout
	# Let the camera process once more: under load the timer can fire before that frame runs.
	for i in 2:
		await process_frame
	check(cam.trauma == 0.0 and cam.offset == Vector2.ZERO and cam.rotation == 0.0, "shake decays to rest")
	var e := Enemy.new()
	e.setup(10, 1, 10, 0, 0, false, 600, 0)
	root.add_child(e)
	e.take_damage(1)
	check(e.squash != Vector2.ONE and e.scale == Vector2.ONE, "hit squashes the drawing, not the body")
	await create_timer(0.3).timeout
	check(e.squash == Vector2.ONE, "squash springs back to exactly 1")
	e.free()
	cam.free()
	check(is_equal_approx(Engine.time_scale, 1.0), "freeing the camera leaves time at 1.0")
	return true


func test_creature_art_and_sfx() -> bool:
	var fox: CreatureData = load("res://data/creatures/ember_fox.tres")
	check(fox.sprite != null and fox.sprite.get_size() == Vector2(48, 48), "Emberkit sprite is 48x48")
	var ic := fox.icon()
	check(ic != null and ic.get_size().x <= 44.0 and ic.get_size().y <= 48.0, "fox icon fits a squad slot")
	check(fox.ready_icon() != null and fox.ready_icon() != ic, "fox has its own ready pose")
	for n: StringName in Sfx.NAMES:
		check(load("res://assets/audio/sfx/%s.wav" % n) is AudioStream, "sound %s loads" % n)
	return true


## Creatures launch in squad order with no choosing; the next one waits for its turn even
## when another is ready; each wave starts from the first slot. Launch stretch springs back.
func test_launch_order_is_automatic() -> bool:
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 5
	await process_frame
	root.add_child(run)
	for i in 30:
		await physics_frame
	# Headless runs (tests, bot balance) see the PC's landscape base screen, the arena filling it.
	check(run.view == Vector2(640, 360), "the run sees the 640x360 landscape screen (%s)" % run.view)
	check(run.arena == Rect2(Vector2.ZERO, run.view), "the arena fills the screen, no HUD boards (%s)" % run.arena)
	var order: Array[int] = []
	for k in 3:
		order.append(run.selected)
		run.aim_dir = Vector2(0.2 * (k - 1), -1).normalized()
		run.launch()
	check(order == [0, 1, 2], "launches go slot 1, 2, 3 (%s)" % [order])
	check(run.selected == 0, "after the last slot it is the first one's turn again")
	var shots: int = run.state.stats.shots
	run.launch()
	check(run.state.stats.shots == shots, "no launch while every creature is out")
	run.slot_state[1] = 0
	run._skip_busy_slot()
	check(run.selected == 1, "a creature still out is skipped for the next one home, in order")
	var ball: CreatureBall = run._balls.get_child(0)
	check(ball.pop != Vector2.ONE, "launch stretches the creature")
	await create_timer(0.5).timeout
	check(ball == null or not is_instance_valid(ball) or ball.pop == Vector2.ONE, "stretch springs back to 1")
	run.selected = 2
	run.slot_state = [0, 0, 0] as Array[int]
	run._start_wave()
	check(run.selected == 0, "a new wave starts from the first slot")
	run.free()
	return true


## Hub: Play is the default tab; back closes the top popup or screen first, then returns to
## Play from another tab, then asks before quitting. The Event tab is always there (stay tuned
## when no event runs); a running event's skin trims the UI.
func test_hub_tabs_and_back() -> bool:
	var gd := root.get_node("GameData")
	gd.hub_tab = &"play"
	check(not gd.new_player.events_always_on or gd.active_event() != null, "events_always_on (until launch): the event shows every day")
	gd.event_preview = false
	var ev: EventData = gd.events.values()[0]
	check(ev.is_running(ev.start_date) and ev.is_running(ev.end_date) and not ev.is_running("2026-12-14")
			and not ev.is_running("2027-01-05"), "an event runs from its first to its last day")
	var quiet := gd.active_event() == null
	if quiet:
		var plain: Node = load("res://scenes/meta/hub.tscn").instantiate()
		root.add_child(plain)
		await process_frame
		check(plain.tab_buttons.size() == 5 and plain.pages[&"event"].find_child("StayTuned", true, false) != null, "no event running: the Event tab stays and says stay tuned")
		check(UiKit.skin.corners == "none", "no event running: the plain wood look")
		plain.free()
	gd.event_preview = true
	var was_cleared: Dictionary = gd.cleared.duplicate()
	gd.cleared.clear()   # tests run with everything unlocked; the map checks want a fresh path
	gd.cleared[gd.new_player.tutorial.id] = true
	var keep_unlocks: UnlockRules = gd.unlocks
	gd.unlocks = UnlockRules.new()   # every tab open here; test_unlocks checks the locks
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	check(hub.current == &"play", "the hub opens on the Play tab")
	# Event trim (holly, snow) sits on its own panel and never over popups (owner 2026-12-04:
	# the PLAY button's holly showed through the Settings popup).
	await process_frame
	var trims := hub.find_children("Trim", "", true, false)
	check(not trims.is_empty() and trims.all(func(t: Control) -> bool: return t.z_index == 0 and t.get_index() == t.get_parent().get_child_count() - 1),
			"event trim draws as its panel's last child, with no z_index that lifts it over popups")
	check(hub.tab_buttons.size() == 5 and hub.pages.has(&"event"), "an event running: five tabs with Event")
	check(UiKit.skin.id == &"christmas", "the Christmas event trims the UI")
	for chip in ["Chip_coin", "Chip_gem", "Chip_energy"]:
		check(hub.find_child(chip, true, false) != null, "the top bar shows %s" % chip)
	hub.show_tab(&"beasts")
	check(hub.pages[&"beasts"].visible and not hub.pages[&"play"].visible, "a tab shows only its page")
	hub._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hub.current == &"play", "back from another tab goes to Play")
	hub.open_world_map()
	var map: Control = hub.stack[0]
	check(hub.stack.size() == 1 and map.find_child("Stage1", true, false) != null, "PLAY opens the stage map")
	check(map.find_child("Stage%d" % gd.world.planned_stages, true, false) != null, "the map shows every planned stage")
	check(map.find_child("Leader", true, false) != null, "the team leader stands on the current stage")
	var sc: ScrollContainer = map.find_child("MapScroll", true, false)
	var content: Control = map.find_child("MapContent", true, false)
	check(sc != null and content.custom_minimum_size.y > sc.size.y, "the stage map is taller than the screen and scrolls")
	check(gd.world.map_stops.size() == gd.world.planned_stages, "World 1 places every stage on its painted road")
	var spts: Array[Vector2] = hub.stage_points(gd.world, content.custom_minimum_size)
	check(spts[0].y > spts[spts.size() - 1].y and spts.all(func(p: Vector2) -> bool: return p.x >= 30.0 and p.x <= 330.0), "stage 1 at the bottom, stage 10 at the top, all on screen across")
	var s1: Control = map.find_child("Stage1", true, false)
	var s1_y := s1.position.y + 22.0 - sc.scroll_vertical
	check(s1_y > 0.0 and s1_y < sc.size.y, "the map opens scrolled to the current stage")
	gd.cleared.clear()
	check(hub.current_stage() == 0, "nothing cleared: stage 1 is current")
	gd.mark_cleared(gd.world.stages[0].id)
	check(hub.current_stage() == mini(1, gd.world.stages.size() - 1), "clearing stage 1 moves the current stage on")
	gd.load_game()
	check(gd.cleared.has(gd.world.stages[0].id) and gd.cleared.size() == 1, "cleared stages are kept in the save")
	gd.cleared = was_cleared
	gd.unlocks = keep_unlocks
	gd.save_now()
	hub.pop()
	hub.open_world_map()   # rebuilt now that World 1 is cleared again
	map = hub.stack[0]
	var w2_tab: Button = map.find_child("World2", true, false)
	check(map.find_child("World1", true, false) != null and w2_tab != null, "the map has a tab per world")
	w2_tab.pressed.emit()
	check(gd.world == gd.worlds[1] and hub.stack.size() == 1, "World 2's tab shows its map in place")
	check(hub.stack[0].find_child("Stage3", true, false) != null, "with its stages")
	var bd: TextureRect = hub.find_child("Backdrop", true, false)
	check(bd != null and bd.texture == gd.worlds[1].hub_art, "the home backdrop follows the world")
	var plate: Control = hub.pages[&"play"].find_child("WorldPlate", true, false)
	var named := false
	if plate:
		for l in plate.find_children("*", "Label", true, false):
			named = named or (l as Label).text.contains("MUSHROOM FOREST")
	check(named, "the Play page names World 2 on its plate")
	# The plate sits between the side buttons (owner 2026-12-04: it hid HOME BEAST).
	var clear := plate != null
	for side in ["Quests", "Favorite", "Settings", "Mail"]:
		var sb: Control = hub.pages[&"play"].find_child(side, true, false)
		if sb and plate:
			var parts: Array[Node] = [sb]
			parts.append_array(sb.find_children("*", "Label", true, false))
			for part: Control in parts:
				clear = clear and not part.get_global_rect().grow(-1).intersects(plate.get_global_rect())
	check(clear and plate.get_global_rect().size.x < 220.0, "the world plate is small and clear of the side buttons")
	check(plate != null and absf(plate.get_global_rect().get_center().x - 180.0) <= 1.0, "the world plate is centred")
	(hub.stack[0].find_child("World1", true, false) as Button).pressed.emit()
	check(gd.world == gd.worlds[0], "and back to World 1")
	map = hub.stack[0]
	var pts: Array[Vector2] = hub.map_points(5, Rect2(8, 120, 344, 450))
	check(pts[0].y > pts[4].y and pts.all(func(p: Vector2) -> bool: return p.x >= 8 and p.x <= 352), "stage 1 is at the bottom and the path stays on the map")
	hub.open_prebattle(gd.world.stages[0])
	check(hub.stack.size() == 2, "pre-battle is pushed on the stack")
	hub._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	hub._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hub.stack.is_empty() and hub.current == &"play", "back pops pre-battle, then the map")
	hub._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hub.stack.size() == 1, "back on Play asks before quitting")
	hub._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hub.stack.is_empty(), "back again closes the question, the game keeps running")
	var was: bool = gd.sound_on
	hub.open_settings()
	var sound: Button = hub.stack[0].find_child("Sound", true, false)
	sound.pressed.emit()
	check(gd.sound_on != was and AudioServer.is_bus_mute(0) == was, "the sound setting mutes and unmutes")
	sound.pressed.emit()
	hub.pop()
	check(not AudioServer.is_bus_mute(0) or not was, "sound is back on")
	await process_frame
	hub.free()
	gd.event_preview = false
	return true


## The world lists its stages; pre-battle shows every monster of the stage and its boss.
func test_prebattle_and_world() -> bool:
	var world: WorldData = load("res://data/stages/world_1.tres")
	check(world.stages.size() >= 1 and world.planned_stages >= world.stages.size(), "world 1 has playable and planned stages")
	for st in world.stages:
		check(st.config != null and st.display_name != "", "%s has a name and a run" % st.id)
	# Each world: 10 stages of 5 waves; a mini boss ends stage 5, the world boss stage 10, the
	# rest end on a big final wave; every monster and boss has a defeat tip.
	var w2: WorldData = load("res://data/stages/world_2.tres")
	var bosses := {1: [&"broodmother", &"gloom_king"], 2: [&"big_puffcap", &"old_rotcap"]}
	for wd: WorldData in [world, w2]:
		check(wd.stages.size() == 10 and wd.planned_stages == 10 and wd.map_stops.size() == 10, "world %d has 10 stages on its map" % wd.number)
		var ids := {}
		for i in wd.stages.size():
			var st: StageData = wd.stages[i]
			ids[st.id] = true
			var cfg := st.config
			var seen := PreBattle.monsters_of(cfg)
			check(cfg.waves.size() == 5 and cfg.biome == wd.biome, "%s: 5 waves on the world's floor" % st.id)
			var rank := 1 if i == 4 else (2 if i == 9 else 0)
			check(st.boss_rank == rank and (seen.boss != null) == (rank > 0), "%s: boss rank %d" % [st.id, rank])
			check(cfg.waves.slice(0, 4).all(func(w: WaveData) -> bool: return not w.boss), "%s: only the last wave can hold a boss" % st.id)
			if rank > 0:
				check(seen.boss.id == bosses[wd.number][rank - 1] and seen.boss.tip != "", "%s: %s with a tip" % [st.id, bosses[wd.number][rank - 1]])
				check(hub_boss_ok(st, seen.boss), "%s: the map badges the same boss" % st.id)
			for m: MonsterData in seen.monsters:
				check(m.tip != "", "%s has a defeat tip" % m.id)
		check(ids.size() == 10, "world %d stage ids are unique" % wd.number)
	# What each early stage teaches (stage-wave-design: one new thing per stage).
	var lessons := {&"w1_s2": &"murkbat", &"w1_s4": &"shadebeetle", &"w2_s1": &"puffcap", &"w2_s2": &"shellcap", &"w2_s3": &"hopspore"}
	for wd: WorldData in [world, w2]:
		for st in wd.stages:
			if lessons.has(st.id):
				var first: Array = PreBattle.monsters_of(st.config).monsters
				check(first.any(func(m: MonsterData) -> bool: return m.id == lessons[st.id]), "%s teaches %s" % [st.id, lessons[st.id]])
	var brood: MonsterData = PreBattle.monsters_of(world.stages[4].config).boss
	check(brood.summon != null and brood.summon.monster.id == &"gloomlet" and brood.summon_every > 0.0, "the Broodmother hatches Gloomlets")
	var rot: MonsterData = PreBattle.monsters_of(w2.stages[9].config).boss
	check(rot.summon != null and rot.summon_every > 0.0 and rot.shield_mult < 1.0, "Old Rotcap summons and has a cap shield")
	var base: RunConfig = load("res://data/run/run_config.tres")
	check(world.stages[9].config != base and world.stages[9].config.waves == base.waves, "World 1's last stage plays the default run's waves with its own tuning")
	for id in ["ember_fox", "jelly_slime", "bolt_beetle"]:
		var c: CreatureData = load("res://data/creatures/%s.tres" % id)
		check(c.role in [&"striker", &"splitter", &"controller", &"support"], "%s has a role" % id)
	return true


func hub_boss_ok(st: StageData, boss: MonsterData) -> bool:
	return load("res://scenes/meta/hub.gd").stage_boss(st) == boss


## The meter fills smoothly to its target in UI time, counts whole numbers and signals at max.
func test_meter_fills() -> bool:
	var m := Meter.make(5, Color.GOLD, "WAVES")
	root.add_child(m)
	await process_frame
	m.set_instant(1)
	check(m.value == 1.0, "set_instant shows a value at once")
	m.animate_to(3, 0.05)
	await create_timer(0.15).timeout
	check(m.value > 1.0 and m.value < 3.0, "the fill is part way after a moment (%.2f)" % m.value)
	await create_timer(0.8).timeout
	check(is_equal_approx(m.value, 3.0) and m._label.text.contains("3 / 5"), "it settles on the target and counts to it")
	var got := [false]
	m.filled.connect(func() -> void: got[0] = true)
	m.animate_to(5, 0.0)
	await create_timer(0.8).timeout
	check(got[0], "reaching max signals 'filled'")
	m.free()
	return true


## Results: Retry and Continue, a waves meter filling to what was cleared, a tip after a loss.
func test_results_screen() -> bool:
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	root.add_child(run)
	await physics_frame
	run.state.wave_index = 2
	run._game_over(false)
	var o: Control = run._overlay
	check(o.find_child("Retry", true, false) != null and o.find_child("Continue", true, false) != null, "results offer Retry and Continue")
	check(o.find_child("Tip", true, false) != null, "a loss shows a play tip")
	var r_btn: Button = o.find_child("Retry", true, false)
	var c_btn: Button = o.find_child("Continue", true, false)
	check(r_btn.text == "TRY AGAIN" and r_btn.get_theme_stylebox("normal") == r_btn.get_theme_stylebox("normal") and r_btn.size.y > c_btn.size.y, "after a loss, TRY AGAIN is the big button")
	check((r_btn.get_theme_stylebox("normal") as StyleBoxTexture).texture.resource_path.ends_with("green.png"), "and it is green, not gold")
	check(c_btn.text == "STAGES", "the other button goes back to the stages")
	var gd: Node = root.get_node("GameData")
	gd.open_stage_map = true
	var hub: Control = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	check(hub.stack.size() == 1 and hub.stack[0].find_child("MapScroll", true, false) != null and not gd.open_stage_map, "leaving the results opens the stage map")
	hub.free()
	await create_timer(1.6).timeout
	check(is_equal_approx(run._results_meter.value, 2.0), "the waves meter fills to the waves cleared (%.1f)" % run._results_meter.value)
	run.free()
	return true


## PC layout (owner, 2026-12-07): the Heart's ward is an arc over the core (highest in the
## middle, low at the walls), the HUD sits small in the corners with pause top right and no
## wave box, no limited event shows, and early monsters are smaller and do not rush in.
func test_pc_layout() -> bool:
	var gd: Node = root.get_node("GameData")
	check(load("res://systems/game_data.gd").new().events_enabled == false, "the PC build starts with events off")
	gd.events_enabled = false
	check(gd.active_event() == null and gd.ui_skin().resource_path == "" , "no limited event or event skin in the PC build")
	check(load("res://scenes/boot/boot.gd").current_title().resource_path == "res://data/title/title.tres", "the title is the normal one")
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 4
	root.add_child(run)
	for i in 90:
		await physics_frame
		if not run.monsters().is_empty():
			break
	var w: Ward = run.ward
	var mid: float = w.y_at(w.cx)
	check(is_equal_approx(mid, run.defend_y) and mid < run.launcher.y, "the ward peaks above the core (%s vs launcher %s)" % [mid, run.launcher.y])
	check(w.y_at(run.arena.position.x + 20) > mid + 30.0, "the ward curves down toward the walls")
	check(w.crossed(Vector2(w.cx, mid + 1)) and not w.crossed(Vector2(w.cx, mid - 1)), "crossing the ward is checked on the arc")
	check(w.normal_at(w.cx).is_equal_approx(Vector2.UP) and w.normal_at(run.arena.end.x - 30).x > 0.3, "the arc's normal points up and outward")
	var pause: Button = run._pause_button
	check(pause.position.x > run.view.x - 40 and pause.position.y < 10 and pause.size.x <= 24, "a small pause button in the top-right corner")
	check(run._wave_label.get_parent() == run._hud, "the wave text has no box behind it")
	var m: Enemy = run.monsters()[0] if not run.monsters().is_empty() else null
	check(m != null, "a monster has spawned")
	check(m != null and m.art_scale == run.cfg.monster_size and m.rush_until_y == -INF, "early monsters are smaller and march in without a rush")
	run.free()
	gd.events_enabled = true
	return true


## The meadow's painted floor is tiled at 1:1 over the whole arena, and the title screen shows the
## painted battle scene and drawn logo (the event's own at Christmas) and starts on a tap anywhere.
func test_meadow_and_title() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	var bg := cfg.biome.background
	check(bg != null, "the first world has floor art")
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	root.add_child(run)
	await physics_frame
	# The floor art is tiled at 1:1 over the screen-wide arena, so any arena size is covered.
	check(bg.get_width() > 0 and run.arena.size.x > bg.get_width(), "floor art tiles across the wide arena (%s vs %s)" % [bg.get_size(), run.arena.size])
	run.free()
	# Title (owner concept_13): one painted battle scene and a drawn logo, no game sprites and
	# no UI-font title; a tap anywhere starts. A running event brings its own title.
	var gd: Node = root.get_node("GameData")
	var was_preview: bool = gd.event_preview
	gd.event_preview = false
	var boot: Node = load("res://scenes/boot/boot.tscn").instantiate()
	root.add_child(boot)
	await process_frame
	var title: TitleData = boot.data
	check(title.backdrop != null and title.logo != null, "the title screen has its painted scene and drawn logo")
	check(boot.find_child("LogoArt", true, false) != null, "the logo is the drawn art")
	var font_words := boot.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text.to_upper().contains("BEASTS"))
	check(font_words.is_empty(), "the game's name is not typed in the UI font")
	check(boot.find_child("Play", true, false) == null, "no Play button: the whole screen is the start button")
	check(boot.find_child("Snow", true, false) == null, "no snow outside winter events")
	var plate: Control = boot.find_child("TapToStart", true, false)
	var logo: Control = boot.find_child("Logo", true, false)
	var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
	check(plate != null and screen.encloses(plate.get_global_rect()), "TAP TO START sits on screen")
	check(plate != null and (plate as PanelContainer).get_theme_stylebox("panel") is StyleBoxTexture, "TAP TO START wears the painted gold plate")
	check(logo != null and screen.grow(8).encloses(logo.get_global_rect()), "the logo sits on screen")
	check(not logo.get_global_rect().intersects(plate.get_global_rect()), "the logo and TAP TO START do not overlap")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(180, 300)
	boot._gui_input(tap)
	check(boot.started, "a tap anywhere starts the game")
	check(boot.find_child("Fade", true, false) != null, "starting fades out to the hub")
	boot._gui_input(tap)
	check(boot.find_children("Fade", "", true, false).size() == 1, "a second tap does not start twice")
	boot.free()
	# The Christmas event's own title: its snowy scene and falling snow.
	gd.event_preview = true
	var xmas: Node = load("res://scenes/boot/boot.tscn").instantiate()
	root.add_child(xmas)
	await process_frame
	var ev: EventData = gd.active_event()
	check(ev != null and ev.title != null and xmas.data == ev.title, "a running event shows its own title screen")
	check(xmas.data.backdrop != title.backdrop, "the event title has its own painted scene")
	check(xmas.find_child("Snow", true, false) != null, "snow falls on the Christmas title")
	xmas.free()
	gd.event_preview = was_preview
	return true


## The project theme and pixel font are in use everywhere, including text drawn in code, and
## the frame counter never shows in recorded clips.
func test_ui_skin() -> bool:
	# Upgrade cards speak in percentages, never pixels (owner 2026-12-04).
	var gd0: Node = root.get_node("GameData")
	for f in DirAccess.get_files_at("res://data/upgrades"):
		if f.ends_with(".tres"):
			var up: UpgradeData = load("res://data/upgrades/" + f)
			var cd: CreatureData = gd0.creatures.get(up.creature)
			var txt := up.card_text("X", up.base_value(cd))
			check(not txt.contains(" px") and not txt.contains("{"), "%s's card shows no raw pixels or placeholders: %s" % [up.id, txt])
	var bb: UpgradeData = load("res://data/upgrades/big_bubbles.tres")
	check(bb.card_text("Budhop", bb.base_value(gd0.creatures[&"budhop"])) == "Budhop's bubbles pop 50% wider.", "a size upgrade shows its share of the base")
	var theme_path: String = ProjectSettings.get_setting("gui/theme/custom", "")
	var theme: Theme = load(theme_path) if theme_path != "" else null
	check(theme != null and theme.default_font != null, "the project theme sets the pixel font")
	check(ThemeDB.fallback_font.resource_path == ProjectSettings.get_setting("gui/theme/custom_font"), "draw_string text uses the pixel font too")
	check(theme.default_font.resource_path.ends_with("LilitaOne-Regular.ttf"), "the UI font is Lilita One")
	check(theme.get_constant("outline_size", "Label") > 0, "labels get the dark outline of the casual mobile look")
	# Panels, cards, ribbons and counters wear painted 9-slices too.
	for k: StringName in [&"wood", &"cream", &"ribbon", &"well"]:
		var pb := UiKit.panel(k)
		check(pb.texture != null and pb.texture_margin_left * 2 < pb.texture.get_width(), "the %s panel art loads and its 9-slice margins fit" % k)
	check(UiKit.card() is StyleBoxTexture, "cream cards use the parchment art")
	# An event skin can bring its own panel art; missing files fall back to the base art.
	var keep_skin := UiKit.skin
	var sk := UiSkin.new()
	sk.panel_dir = "res://assets/ui"
	UiKit.skin = sk
	check(UiKit.panel(&"wood").texture.resource_path == "res://assets/ui/panels/wood.png", "a skin without a file falls back to the base panel")
	sk.panel_dir = "res://assets/ui/panels"
	check(UiKit.panel(&"cream").texture.resource_path == "res://assets/ui/panels/cream.png", "a skin's own panel folder is used")
	UiKit.skin = keep_skin
	var std: BannerData = load("res://data/banners/standard.tres")
	check(std.art != null and std.art.get_size() == Vector2(316, 186), "the standard banner has its painted scene at the summon frame's size")
	# Buttons wear the painted plates (owner 2026-12-04), not flat boxes.
	for fill: Color in [UiKit.WOOD, UiKit.GOLD_DARK, UiKit.GREEN, UiKit.RED]:
		var b := UiKit.button("x", 48, fill)
		check(b.get_theme_stylebox("normal") is StyleBoxTexture and b.get_theme_stylebox("pressed") is StyleBoxTexture, "%s button uses its painted plate" % fill.to_html(false))
		b.free()
	var gold := UiKit.primary("PLAY")
	check((gold.get_theme_stylebox("normal") as StyleBoxTexture).texture.resource_path.ends_with("gold.png"), "the main action is the gold plate")
	gold.free()
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.bot = true
	run.showcase = true
	root.add_child(run)
	await physics_frame
	check(not run._debug_label.visible, "no fps counter in showcase clips")
	run.free()
	return true


## The danger zone (owner 2026-12-04): every world draws its barricade art on the defence line,
## the red glow rises as monsters close in, and a monster breaking through flashes it.
## Flying beasts look bigger with a rarity trail (looks only: the hit circle stays the same), a
## combo milestone shouts, and a boss KO flashes and slows time.
func test_flight_look() -> bool:
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 3
	root.add_child(run)
	await physics_frame
	var f: FeelConfig = run.cfg.feel
	check(f.flight_art_scale > 1.0, "beasts are drawn bigger in flight")
	var c: CreatureData = run.state.squad[0]
	var b: CreatureBall = run._spawn_ball(c, run.launcher, Vector2.UP, 1.0, false)
	var shape := (b.get_child(0) as CollisionShape2D).shape as CircleShape2D if b.get_child(0) is CollisionShape2D else null
	for ch in b.get_children():
		if ch is CollisionShape2D:
			shape = (ch as CollisionShape2D).shape
	check(shape != null and is_equal_approx(shape.radius, run.cfg.creature_radius * c.form_radius_scale(run.state.form_of(c))), "the hit circle is unchanged by the bigger look")
	for i in 4:
		b.position += Vector2(0, -10)
		b._process(0.016)
	check(b._trail.size() >= 3, "it leaves an airflow trail as it moves")
	b._process(0.016)
	check(b._trail.size() <= 5, "the trail is sampled by distance, not by frame")
	var gd: Node = root.get_node("GameData")
	check(b.rarity_color() == (Color("fff4e0") if c.rarity == 0 else UiKit.RARITY_COLORS[c.rarity]), "the bow wave is in its rarity colour")
	for i in 10:
		b.position += Vector2(0, -10)
		b._process(0.016)
	check(b.trail_style().rate <= 0.0 or not b.bits.is_empty(), "it sheds its trail's particles as it flies")
	b.queue_redraw()
	b.free()
	# Every creature has a trail matching its ability (owner 2026-12-04).
	var gd_all: Node = root.get_node("GameData")
	for cr: CreatureData in gd_all.creatures.values():
		check(cr.trail != null and not cr.trail.colors.is_empty(), "%s has a trail style" % cr.id)
	var want := {&"ember_fox": "flame", &"bolt_beetle": "lightning", &"jelly_slime": "water"}
	for id in want:
		check((gd_all.creatures[id] as CreatureData).trail.ribbon == want[id], "%s's trail is %s" % [id, want[id]])
	var tiers: PackedInt32Array = run.cfg.combo_tiers
	run._show_combo(tiers[f.combo_shout_tier])
	check(run._hud.find_child("Shout", true, false) != null, "a big combo milestone shouts in the arena")
	run._boss_ko()
	check(run._hud.find_child("KoFlash", true, false) != null and Engine.time_scale < 1.0, "a boss KO flashes and slows time")
	await create_timer(f.boss_ko_slowmo + 0.1, true, false, true).timeout
	check(is_equal_approx(Engine.time_scale, 1.0), "time comes back to normal after the KO")
	run.free()
	# A boss that reaches the line ends the run in defeat, even with HP to spare.
	var run2: Node = load("res://scenes/run/run.tscn").instantiate()
	run2.run_seed = 3
	run2.start_wave = 4
	root.add_child(run2)
	await physics_frame
	var boss: Enemy = null
	for i in 600:
		for mm in run2.monsters():
			if mm.is_boss:
				boss = mm
		if boss:
			break
		await physics_frame
	check(boss != null, "the boss wave spawns its boss")
	if boss:
		var ended := [null]
		run2.run_ended.connect(func(w: bool, _s: Dictionary) -> void: ended[0] = w)
		run2._on_monster_reached(boss)
		check(ended[0] == false and run2.state.hp > 0, "a boss breaking through is a defeat even with HP left")
	run2.free()
	return true


func test_danger_zone() -> bool:
	for path in ["res://data/biomes/meadow.tres", "res://data/biomes/mushroom.tres"]:
		check((load(path) as BiomeData).danger_art != null, "%s has barricade art" % path.get_file())
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 3
	root.add_child(run)
	await physics_frame
	for m in run.monsters():
		m.free()
	run._process(0.016)
	check(run.danger == 0.0, "no glow with no monsters (%.2f)" % run.danger)
	var m: Enemy = run._spawn_monster(false, null, Vector2(180, run.defend_y - run.cfg.feel.danger_warn - 80))
	await process_frame
	run._process(0.016)
	check(run.danger == 0.0, "a far monster leaves the line calm (%.2f)" % run.danger)
	m.position.y = run.defend_y - m.radius - 10.0
	run._process(0.016)
	check(run.danger > 0.85, "a monster at the line makes it glow (%.2f)" % run.danger)
	run._on_monster_reached(m)
	check(run.danger_flash > 0.0, "a monster breaking through flashes the barricade")
	run._process(run.cfg.feel.danger_flash_time + 0.1)
	check(run.danger_flash == 0.0, "the flash fades")
	run.free()
	return true


## Every upgrade either boosts a squad creature (card in its colour, with its name) or is
## squad-wide with its own icon; no card shows a raw "{creature}" or an old creature name.
func test_upgrade_cards() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	for u: UpgradeData in cfg.upgrade_pool:
		# A creature's card only shows when it is in the squad, so test it in a squad with it.
		var run: Node = load("res://scenes/run/run.tscn").instantiate()
		run.run_seed = 2
		if u.creature != &"" and not cfg.squad.has(u.creature):
			run.squad_ids = [u.creature, &"jelly_slime", &"bolt_beetle"] as Array[StringName]
		root.add_child(run)
		await physics_frame
		var slot: int = run._upgrade_slot(u)
		if u.creature != &"":
			check(slot >= 0, "%s boosts a creature in the squad" % u.id)
		else:
			check(u.icon != null, "%s is squad-wide and has an icon" % u.id)
		var card: Button = run._upgrade_card(u)
		var texts := ""
		for c in card.find_children("*", "Label", true, false):
			texts += (c as Label).text + " "
		check(not texts.contains("{") and not texts.contains("Jelly") and not texts.contains("Bolt"), "%s card text is filled in (%s)" % [u.id, texts])
		if slot >= 0:
			var sb: StyleBoxFlat = card.get_theme_stylebox("normal")
			var accent: Color = run.state.squad[slot].placeholder_color
			check(sb.border_color.is_equal_approx(accent.darkened(0.25)), "%s card wears its creature's colour" % u.id)
			check(texts.contains(run.state.squad[slot].form_name(run.state.forms[slot]).to_upper()), "%s card names the creature" % u.id)
		card.free()
		run.free()
	return true


## Pause freezes monsters and timers, the HUD still works, resume carries on, the Android back
## button toggles it, and bot runs never pause.
func test_pause_menu() -> bool:
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 7
	root.add_child(run)
	for i in 150:
		await physics_frame
	check(run._pause_button.visible, "the pause button shows while playing")
	check(run._monsters.get_child_count() > 0, "monsters are out before pausing")
	run.pause()
	check(run.paused and paused, "pause stops the tree")
	check(run._overlay != null, "the pause menu opens")
	var m: Node2D = run._monsters.get_child(0)
	var y := m.position.y
	var t: float = run.run_time
	for i in 20:
		await physics_frame
	check(m.position.y == y and run.run_time == t, "nothing moves while paused")
	run._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not run.paused and not paused and run._overlay == null, "back closes the menu and resumes")
	for i in 20:
		await physics_frame
	check(m.position.y > y, "monsters march again after resume")
	run._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(run.paused, "losing focus pauses")
	run._confirm("Quit to the menu?", "Quit", func() -> void: pass)
	check(run.confirming and run.paused, "quit asks first and the run stays paused")
	run._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not run.confirming and run.paused and run._overlay != null, "back from a confirm returns to the pause menu, not the run")
	run.resume()
	check(not paused and Engine.time_scale == 1.0, "resume restores time")
	run.free()
	var botrun: Node = load("res://scenes/run/run.tscn").instantiate()
	botrun.bot = true
	root.add_child(botrun)
	await physics_frame
	botrun._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not botrun.paused and not paused and not botrun._pause_button.visible, "bot runs never pause")
	botrun.free()
	var proj_ok: bool = not ProjectSettings.get_setting("application/config/quit_on_go_back", true)
	check(proj_ok, "Android back does not quit the game mid-run")
	return true


## Pose animations: every pose cuts into equal frames of one size (no jitter), loops wrap,
## one-shots hold their last frame, and a missing pose falls back to the stills.
func test_pose_animations() -> bool:
	var fox: CreatureData = load("res://data/creatures/ember_fox.tres")
	for pose: StringName in [&"idle", &"ready", &"hit", &"cheer", &"ability"]:
		check(fox.has_anim(pose), "fox has the %s pose" % pose)
		var a := fox._find_anim(pose)
		check(a.sheet.get_width() == a.frames * 48 and a.sheet.get_height() == 48, "%s strip is %d frames of 48x48" % [pose, a.frames])
		var size0 := fox.anim_frame(pose, 0.0).get_size()
		var same := true
		for i in a.frames:
			same = same and fox.anim_frame(pose, (i + 0.5) / a.fps).get_size() == size0
		check(same, "%s frames share one crop" % pose)
	var idle := fox._find_anim(&"idle")
	check(fox.anim_frame(&"idle", idle.frames / idle.fps + 0.01) == fox.anim_frame(&"idle", 0.01), "loops wrap around")
	var hit := fox._find_anim(&"hit")
	check(fox.anim_frame(&"hit", 99.0) == fox.anim_frame(&"hit", (hit.frames - 0.5) / hit.fps), "one-shots hold the last frame")
	for c: CreatureData in data.creatures.values():
		for form in [1, 2, 3]:
			var look := c.art(form)
			var s := look.anim_frame(&"idle", 0.0).get_size() if look.sprite else Vector2.ZERO
			# A 44 px slot with 4 px gaps: art may spill into half the gap on each side, never a neighbour.
			check(s.x <= 48.0 and s.y <= 48.0, "%s form %d idle fits a squad slot (%s)" % [c.id, form, s])
			if look != c or form == 1:
				for pose: StringName in [&"idle", &"ready", &"hit", &"cheer", &"ability"]:
					check(look.has_anim(pose), "%s form %d has the %s pose" % [c.id, form, pose])
	var bare := CreatureData.new()
	check(not bare.has_anim(&"idle") and bare.anim_frame(&"idle", 0.0) == bare.icon(), "missing pose falls back")
	check(data.creatures[&"jelly_slime"].art(3) == data.creatures[&"jelly_slime"], "a form without art falls back to form 1")
	return true


## Monsters rush in fast, ease down near their stop depth, then march at their normal speed.
func test_monster_entrance() -> bool:
	var e := Enemy.new()
	e.speed = 15.0
	e.rush_speed = 140.0
	e.rush_ease = 30.0
	e.rush_until_y = 200.0
	e.position.y = 50.0
	check(is_equal_approx(e.current_speed(), 140.0), "rushes in far above the stop")
	e.position.y = 185.0
	var mid := e.current_speed()
	check(mid > 15.0 and mid < 140.0, "eases down close to the stop (%.1f)" % mid)
	e.position.y = 210.0
	check(is_equal_approx(e.current_speed(), 15.0), "marches at its own speed after the stop")
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	check(cfg.entrance_depth_min <= cfg.entrance_depth_max and cfg.entrance_depth_max < 1.0, "entrance depths are a range inside the arena")
	e.free()
	return true


## Effect sheets match their data (every frame inside the texture, the last frame not empty-
## sized), every monster has a death effect, and an FxSprite frees itself when it ends.
func test_fx_sheets() -> bool:
	for f in DirAccess.get_files_at("res://data/fx"):
		if not f.ends_with(".tres"):
			continue
		var path := "res://data/fx/" + f
		var fx: FxData = load(path)
		check(fx != null and fx.sheet != null, "%s loads" % path)
		var size := Vector2(fx.sheet.get_size())
		var last := fx.region(fx.frames - 1)
		check(last.end.x <= size.x and last.end.y <= size.y, "%s frames fit the sheet" % path)
		check(fx.pivot.x <= fx.frame_size.x and fx.pivot.y <= fx.frame_size.y, "%s pivot inside a frame" % path)
	for f in DirAccess.get_files_at("res://data/monsters"):
		if f.ends_with(".tres"):
			var m: MonsterData = load("res://data/monsters/" + f)
			check(m.death_fx != null, "%s has a death effect" % m.display_name)
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	for fx in [cfg.burn_fx, cfg.spread_fx, cfg.split_fx, cfg.zap_fx]:
		check(fx != null, "every ability has an effect")
	check(cfg.burn_fx.loop and cfg.burn_fx.frame_at(cfg.burn_fx.length() + 0.01) == 0, "burning loops back to its first frame")
	check(cfg.zap_fx.frame_at(99.0) == cfg.zap_fx.frames - 1, "a one-shot holds its last frame")
	var s := FxSprite.spawn(root, load("res://data/fx/gloom_poof.tres"), Vector2.ZERO)
	s._process(s.fx.length() + 0.01)
	check(s.is_queued_for_deletion(), "an effect frees itself when it ends")
	return true


## Every monster of every stage (wave groups, split pieces, summons and bosses) is animated
## (idle loop, hit flinch), and each body is about as wide as its collision circle so hits look
## right (wings may stick out).
func test_monster_art() -> bool:
	var seen := {}
	for world: WorldData in data.worlds:
		for st in world.stages:
			for w in st.config.waves:
				var list: Array = []  # [MonsterData, radius]
				for g in w.groups():
					list.append([g.monster, g.radius])
				if w.boss:
					list.append([w.boss_monster, w.boss_radius])
				var i := 0
				while i < list.size():
					var m: MonsterData = list[i][0]
					for g: WaveGroup in ([m.split, m.summon] if m else []):
						if g:
							list.append([g.monster, g.radius])
					i += 1
				for e in list:
					var m: MonsterData = e[0]
					check(m != null and m.sprite != null, "%s %s has monster art" % [st.id, w.display_name])
					if m == null or seen.has([m, e[1]]):
						continue
					seen[[m, e[1]]] = true
					check(m.has_anim(&"idle") and m.has_anim(&"hit"), "%s has idle and hit poses" % m.display_name)
					var width := m.anim_frame(&"idle", 0.0).get_size().x
					check(width >= e[1] * 1.5 and width <= e[1] * 4.0, "%s (%d px) fits radius %d" % [m.display_name, width, e[1]])
	check(seen.size() >= 11, "every World 1 and 2 monster is checked (%d)" % seen.size())
	return true


## Every creature is a line of three forms with distinct names that get stronger; evolution
## rules come from data and gate on level and Sunseeds.
func test_evolution_forms() -> bool:
	var names := {}
	for c: CreatureData in data.creatures.values():
		check(c.evolutions.size() == 2, "%s has forms 2 and 3" % c.id)
		var prev_dmg := 0
		var prev_size := 1.0
		for f: CreatureForm in c.evolutions:
			check(f.display_name != "" and f.damage_bonus > prev_dmg and f.radius_scale > prev_size,
					"%s %s is stronger than the form before" % [c.id, f.display_name])
			prev_dmg = f.damage_bonus
			prev_size = f.radius_scale
		for form in [1, 2, 3]:
			var n := c.form_name(form)
			check(not names.has(n), "form name %s is unique" % n)
			names[n] = true
	var fox: CreatureData = data.creatures[&"ember_fox"]
	check(fox.evolutions[0].sprite != null and fox.evolutions[1].sprite != null, "fox forms 2 and 3 have art")
	var rules: EvolutionRules = load("res://data/economy/evolution.tres")
	check(rules.forms() == 3 and rules.sunseed_cost.size() == 3, "three forms in the rules")
	check(rules.form_levels[1] < rules.form_levels[2] and rules.sunseed_cost[1] < rules.sunseed_cost[2], "later forms cost more")
	check(not rules.can_evolve(1, rules.form_levels[1] - 1, 999), "form 2 needs its level")
	check(not rules.can_evolve(1, 99, rules.sunseed_cost[1] - 1), "form 2 needs its Sunseeds")
	check(not rules.can_evolve(1, 99, 999, rules.star_gate[1] - 1), "form 2 needs its stars")
	check(rules.can_evolve(1, rules.form_levels[1], rules.sunseed_cost[1], rules.star_gate[1]), "form 2 reachable")
	check(not rules.can_evolve(3, 99, 999), "form 3 is the last")
	return true


## A run with the given squad and one monster parked at pos (marching stopped by a long stun
## only where a test wants it).
## Every limited event follows the recipe in docs/design/limited_events.md: its creature is only
## in its own banner (standard Legendaries drop there too), two hard pities always give it, and the
## free path fits inside the event.
## Energy (economy draft): refills over time up to the cap; a lost run gives it back.
func test_energy_rules() -> bool:
	var e: EnergyRules = load("res://data/economy/energy.tres")
	check(e.max_energy > 0 and e.run_cost > 0 and e.regen_minutes > 0.0, "energy numbers are set")
	check(e.refill(0, e.regen_minutes * 2.5) == 2, "one point per regen period")
	check(e.refill(e.max_energy - 1, 10000.0) == e.max_energy, "never above the cap")
	check(e.refill(e.max_energy + 2, 60.0) == e.max_energy + 2, "a gift above the cap is kept")
	check(e.refund_on_loss, "a lost run gives its energy back")
	return true


func test_limited_events() -> bool:
	check(not data.events.is_empty(), "at least one limited event in data/events")
	var standard: BannerData = data.banners[&"standard"]
	for c: CreatureData in data.creatures.values():
		if c.event_id != &"":
			check(data.events.has(c.event_id), "%s belongs to a known event" % c.id)
			for r: Array in data.pool_by_rarity(standard).values():
				check(not r.has(c), "limited %s is not in the standard summon" % c.id)
			for r: Array in data.pool_by_rarity().values():
				check(not r.has(c), "limited %s is not in the default pool" % c.id)
	for ev: EventData in data.events.values():
		var c: CreatureData = data.creatures.get(ev.creature)
		check(c != null and c.event_id == ev.id, "%s creature %s is marked with the event" % [ev.id, ev.creature])
		check(c != null and c.rarity == CreatureData.Rarity.LEGENDARY, "%s creature has the Legendary budget" % ev.id)
		var b := ev.banner
		check(b != null and b.featured.size() == 1 and b.featured[0] == ev.creature, "%s banner features only its creature" % ev.id)
		check(b.featured_chance > 0.0 and b.featured_chance < 1.0, "%s banner: standard Legendaries can drop too" % ev.id)
		check(data.banners.has(b.id), "%s banner is loaded" % ev.id)
		check(ev.length_days() >= 14, "%s runs at least 2 weeks (%d days)" % [ev.id, ev.length_days()])
		# Free path: worst case is two hard pities (a standard Legendary, then the guaranteed one).
		var worst := b.hard_pity * 2
		check(ev.ticket_cap >= worst, "%s ticket cap reaches the worst case (%d)" % [ev.id, worst])
		check(ev.ticket_price * worst <= ev.daily_tokens * ev.length_days(),
				"%s: the worst case is affordable free in %d days" % [ev.id, ev.length_days()])
		check(ev.coins_per_token > 0, "%s leftover tokens convert to Coins" % ev.id)
		# The roll: the creature always arrives within two hard pities; other Legendaries drop too.
		var pool: Dictionary = data.pool_by_rarity(b)
		check(pool[CreatureData.Rarity.LEGENDARY].size() > 1, "%s pool has standard Legendaries too" % ev.id)
		var rng := RandomNumberGenerator.new()
		var others := 0
		for seed_value in 40:
			rng.seed = seed_value
			var st := Gacha.PityState.new()
			var got := false
			for i in worst:
				var p := Gacha.pull(b, pool, st, rng)
				if p.rarity == CreatureData.Rarity.LEGENDARY:
					if p == c:
						got = true
						break
					others += 1
			check(got, "%s seed %d: the creature within %d pulls" % [ev.id, seed_value, worst])
		check(others > 0, "%s: some runs get a standard Legendary first" % ev.id)
		rng.seed = 7
		var st2 := Gacha.PityState.new()
		var seen := false
		for i in 3000:
			seen = seen or Gacha.pull(standard, data.pool_by_rarity(standard), st2, rng).event_id != &""
		check(not seen, "3000 standard pulls never give a limited creature")
	return true


## Twinkledeer strings every monster it hits (once each, up to max_links) and zaps them all
## when it comes home.
func test_string_of_lights() -> bool:
	var run := await _ability_run([&"twinkledeer", &"jelly_slime", &"bolt_beetle"] as Array[StringName])
	var c: CreatureData = data.creatures[&"twinkledeer"]
	var b := _ball(run, c, Vector2(180, 500))
	var a := _monster_at(run, Vector2(100, 200))
	var d := _monster_at(run, Vector2(260, 200))
	a.hp = 999
	d.hp = 999
	run._batch2_on_hit(b, a)
	run._batch2_on_hit(b, d)
	run._batch2_on_hit(b, a)
	check(b.strung.size() == 2, "each monster is strung once (%d)" % b.strung.size())
	run._on_ball_returned(b)
	check(a.hp < 999 and d.hp < 999, "coming home zaps every strung monster")
	check(b.strung.is_empty() and run.state.stats.strings == 1, "the string is used up")
	var cap := int(c.param("max_links"))
	for i in cap + 3:
		var m := _monster_at(run, Vector2(40 + i * 25, 150))
		run._batch2_on_hit(b, m)
	check(b.strung.size() == cap, "the string holds at most %d monsters" % cap)
	run.free()
	return true


## Evolved String of Lights: Form 1 only zaps; Forms 2 and 3 hand a new string to the next
## beast launched (Relay).
func test_twinkledeer_forms() -> bool:
	var c: CreatureData = data.creatures[&"twinkledeer"]
	check(c.twists(1).is_empty() and c.twists(2) == ([&"relay"] as Array[StringName])
			and c.twists(3) == ([&"relay", &"sleigh_ride"] as Array[StringName]), "Form 2 Relay, Form 3 Relay + Sleigh Ride")
	for form in [1, 2, 3]:
		var run := await _ability_run([&"twinkledeer", &"jelly_slime", &"bolt_beetle"] as Array[StringName])
		run.state.forms[0] = form
		var m := _monster_at(run, Vector2(180, 200))
		m.hp = 999
		var b := _ball(run, c, Vector2(180, 500))
		run._batch2_on_hit(b, m)
		run._on_ball_returned(b)
		check(m.hp < 999, "form %d: the string flashes" % form)
		check((run.relay_string == c) == (form >= 2), "form %d: relay %s" % [form, "armed" if form >= 2 else "off"])
		if form == 2:
			run.selected = 1
			run.slot_state[1] = run.Slot.READY
			run.launch()
			var r: CreatureBall = run._balls.get_child(run._balls.get_child_count() - 1)
			check(r.creature.id == &"jelly_slime" and r.string_from == c, "the next beast carries the deer's string")
			check(run.relay_string == null, "the relay is used once")
			var cap := int(c.param("relay_links"))
			var hit: Array[Enemy] = []
			for i in cap + 2:
				var x := _monster_at(run, Vector2(40 + i * 40, 150))
				x.hp = 999
				hit.append(x)
				run._on_hit_monster(r, x)
			check(r.strung.size() == cap, "the relay string holds %d (%d)" % [cap, r.strung.size()])
			var strings: int = run.state.stats.strings
			run._on_ball_returned(r)
			check(run.state.stats.strings == strings + 1 and hit[0].hp < 999, "it flashes when that beast comes home")
			check(run.relay_string == null, "a relay flash does not arm another relay")
		run.free()
	return true


## Every beast's info screen: all three forms, the ability with every number from data, where
## to get it; "In battle" only on forms whose twist the run really does (Twinkledeer 2 and 3).
func test_beast_info() -> bool:
	var Hub: GDScript = load("res://scenes/meta/hub.gd")
	for c: CreatureData in data.creatures.values():
		var info := BeastInfo.make(c, 3, true, Hub.beast_source(c), func() -> void: pass)
		info.size = Vector2(360, 640)
		root.add_child(info)
		for f in range(1, 4):
			check(info.find_child("Form%d" % f, true, false) != null, "%s info shows form %d" % [c.id, f])
		var nums: GridContainer = info.find_child("Numbers", true, false)
		check((nums.get_child_count() / 2 if nums else 0) == c.ability_params.size(), "%s info lists every ability number" % c.id)
		var live := 0
		for f: CreatureForm in c.evolutions:
			live += int(f.twist_in_battle)
		var shown := info.find_children("Live", "Label", true, false).size()
		check(shown == live, "%s: %d forms marked in battle" % [c.id, live])
		info.show_form(3)
		check(info.form == (3 if c.has_form_art(3) else info.form), "%s form tab switches" % c.id)
		info.free()
	var deer: CreatureData = data.creatures[&"twinkledeer"]
	check(deer.evolutions.all(func(f: CreatureForm) -> bool: return f.twist_in_battle), "Twinkledeer's twists are in battle")
	check(Hub.beast_source(deer).contains("Limited") and Hub.beast_source(data.creatures[&"zipwing"]).contains("Standard Den"),
			"where-to-get text comes from the event and banner data")
	return true


## Sleigh Ride (Form 3): once per wave the ready squad flies behind Twinkledeer on its exact
## path, the whole team piercing every monster (only walls turn them), hits with its own
## abilities, and shares one string that flashes when the last of them is home.
func test_twinkledeer_sleigh_ride() -> bool:
	var c: CreatureData = data.creatures[&"twinkledeer"]
	var run := await _ability_run([&"twinkledeer", &"ember_fox", &"bolt_beetle"] as Array[StringName])
	run.state.forms[0] = 3
	run.selected = 0
	run.slot_state[0] = run.Slot.READY
	run.aim_dir = Vector2(0.4, -1).normalized()
	run.launch()
	var team: Array[CreatureBall] = []
	for n in run._balls.get_children():
		team.append(n as CreatureBall)
	check(team.size() == 3 and run.state.stats.sleighs == 1, "the whole ready squad launches with it (%d)" % team.size())
	check(run.slot_state.all(func(s: int) -> bool: return s == run.Slot.OUT), "every slot is out")
	var leader := team[0]
	var fox := team[1]
	check(fox.follow_delay > 0 and fox.strung == leader.strung and fox.string_from == c, "followers share its string")
	check(leader.pierce_all and team.slice(1).all(func(f: CreatureBall) -> bool: return f.collision_mask == 0),
			"the whole team pierces: the leader passes through monsters, followers never collide")
	for i in 40:
		await physics_frame
	check(fox.follow_delay >= 0 and fox.global_position.distance_to(leader.sleigh.pts[fox._follow_f - fox.follow_delay]) < 0.01,
			"a follower is exactly on the leader's path, %d frames behind" % fox.follow_delay)
	# A monster on the path: the fox passes over it, burns it and strings it.
	var m := _monster_at(run, fox.global_position)
	m.hp = 999
	run._sleigh_hits()
	check(m.is_burning() and leader.strung.has(m), "a follower hits with its own ability and strings the monster")
	var hp := m.hp
	run._sleigh_hits()
	check(m.hp == hp, "not again until its hit cooldown is over")
	# Home: the leader first (no flash yet), then the last follower flashes the shared string.
	var strings: int = run.state.stats.strings
	leader.finish()
	check(run.state.stats.strings == strings and not leader.strung.is_empty(), "the leader home first: no flash yet")
	team[1].finish()
	team[2].finish()
	check(run.state.stats.strings == strings + 1 and m.hp < hp, "the last one home flashes everything")
	# Once per wave.
	await physics_frame
	for i in 3:
		run.slot_state[i] = run.Slot.READY
	run.selected = 0
	run.launch()
	check(run.state.stats.sleighs == 1 and run.slot_state[1] == run.Slot.READY, "only once per wave")
	run.free()
	return true


func _ability_run(squad: Array[StringName]) -> Node:
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 11
	run.squad_ids = squad
	await process_frame
	root.add_child(run)
	await physics_frame
	return run


func _monster_at(run: Node, pos: Vector2) -> Enemy:
	run._spawn_monster(false)
	var m: Enemy = run._monsters.get_child(run._monsters.get_child_count() - 1)
	m.position = pos
	m._base_x = pos.x
	m.rush_until_y = -INF
	m.wobble = 0.0
	return m


func _ball(run: Node, c: CreatureData, pos: Vector2) -> CreatureBall:
	var b: CreatureBall = run._spawn_ball(c, pos, Vector2(0.3, -1).normalized(), 1.0, false)
	return b


## docs/design/skills.md 1: a beast coming down bounces off the fence once (a wall bounce),
## then goes home the next time it comes down.
func test_fence_bounce() -> bool:
	var cr: Dictionary = data.creatures
	var run: Node = await _ability_run([&"zipwing", &"pebblepup", &"glimbun"] as Array[StringName])
	check(run.cfg.fence_bounces == 1, "one fence bounce per launch")
	for m in run.monsters():
		m.free()
	run.spawned = 999   # no more monsters this test
	var b: CreatureBall = run._spawn_ball(cr[&"zipwing"], Vector2(180, run.defend_y - 30), Vector2(0.3, 1).normalized(), 1.0, false)
	check(b.fence_left == 1 and b.ward == run.ward, "a launched beast carries its ward bounce")
	var bounced := false
	var home := false
	for i in 400:
		await physics_frame
		if not is_instance_valid(b):
			home = true
			break
		if b.velocity.y < 0.0 and not bounced:
			bounced = true
			check(b.wall_bounces == 1 and b.fence_left == 0, "the fence bounce counts as a wall bounce (%d)" % b.wall_bounces)
			check(b.position.y <= run.ward.y_at(b.position.x) + 0.5, "it turns at the ward arc (%s)" % b.position)
	check(bounced, "it bounced off the fence")
	check(home, "the second time down it goes home")
	run.free()
	return true


## docs/design/skills.md 2: hits charge the slot's meter, a full meter fires the skill on the
## next hit and empties, the charge stays between waves, and every beast's skill does something.
func test_skills() -> bool:
	var cr: Dictionary = data.creatures
	for c: CreatureData in cr.values():
		check(c.skill != &"" and c.skill_name != "" and c.skill_text != "" and c.skill_charge > 0,
				"%s has a skill with a name, text and charge" % c.id)
	var run: Node = await _ability_run([&"ember_fox", &"jelly_slime", &"bolt_beetle"] as Array[StringName])
	var c: CreatureData = run.state.squad[0]
	var m := _monster_at(run, Vector2(180, 250))
	m.hp = 9999
	m.stun(99.0)
	var b := _ball(run, c, Vector2(180, 280))
	b.set_meta("slot", 0)
	for i in c.skill_charge:
		run._on_hit_monster(b, m)
	check(run.state.charge[0] == c.skill_charge and run.state.skill_ready(0), "%d hits fill the meter" % c.skill_charge)
	check(b.skill_ready, "a full beast glows in flight")
	run._refresh_slots()
	check(run._slot_meter[0].size.x == roundf(run.SLOT.x - 8), "the slot meter is full (%s)" % run._slot_meter[0].size.x)
	# Between waves the charge stays.
	run.state.wave_index = 1
	run._start_wave()
	check(run.state.charge[0] == c.skill_charge, "the charge stays between waves")
	var hp0 := m.hp
	run._on_hit_monster(b, m)
	await process_frame
	check(run.state.stats.skills == 1 and run.state.charge[0] == 0, "the next hit fires the skill and empties the meter")
	check(m.is_burning() and hp0 - m.hp > run.hit_damage(b), "Flare Burst hurts and burns (%d)" % (hp0 - m.hp))
	check(not b.skill_ready, "the glow goes out")
	# A launch with a full meter glows from the start.
	run.state.charge[run.selected] = run.state.squad[run.selected].skill_charge
	run.aim_dir = Vector2.UP
	run.launch()
	var launched: CreatureBall = run._balls.get_child(run._balls.get_child_count() - 1)
	check(launched.skill_ready, "a beast launched with a full meter glows")
	run.free()
	# Every skill has an effect.
	var squads := [[&"ember_fox", &"jelly_slime", &"bolt_beetle"], [&"budhop", &"cometail", &"glimbun"],
			[&"hootlet", &"pebblepup", &"shadepip"], [&"thornhog", &"zipwing", &"twinkledeer"]]
	for sq in squads:
		run = await _ability_run(Array(sq, TYPE_STRING_NAME, &"", null))
		for i in 3:
			var sc: CreatureData = run.state.squad[i]
			var t := _monster_at(run, Vector2(120 + i * 60, 260))
			t.hp = 9999
			var h0 := t.hp
			var ball := _ball(run, sc, Vector2(t.position.x, 290))
			var before := [run._balls.get_child_count(), run._quills.get_child_count(), run._vortices.get_child_count(),
					run.glow_bonus, ball.boost, ball.pierce_all]
			run._fire_skill(ball, i, t.position, t)
			var after := [run._balls.get_child_count(), run._quills.get_child_count(), run._vortices.get_child_count(),
					run.glow_bonus, ball.boost, ball.pierce_all]
			check(t.hp < h0 or before != after, "%s's %s does something" % [sc.id, sc.skill])
		check(run.state.stats.skills == 3, "skills are counted")
		run.free()
	return true


## Creature batch 2: each ability does what its card says (docs/design/creatures_batch2.md).
func test_batch2_abilities() -> bool:
	var cr: Dictionary = data.creatures
	var run: Node = await _ability_run([&"pebblepup", &"zipwing", &"glimbun"] as Array[StringName])
	# Positions fit the 640x360 landscape arena (defence line near y 286).
	check(run.state.squad[0].id == &"pebblepup", "a chosen squad is used by the run")
	# Pebblepup: a hit pushes the monster back up the board.
	var m := _monster_at(run, Vector2(180, 200))
	var b := _ball(run, cr[&"pebblepup"], Vector2(180, 230))
	run._batch2_on_hit(b, m)
	check(is_equal_approx(m.position.y, 200.0 - cr[&"pebblepup"].param("knockback")), "Pebblepup knocks back (%s)" % m.position.y)
	# Zipwing: more damage per wall bounce, capped.
	var z := _ball(run, cr[&"zipwing"], Vector2(100, 240))
	var d0: int = run.hit_damage(z)
	z.wall_bounces = 3
	var per: float = cr[&"zipwing"].param("per_wall")
	check(run.hit_damage(z) == roundi(d0 + 3 * per), "Zipwing gains damage per wall bounce (%d vs %d)" % [run.hit_damage(z), d0])
	z.wall_bounces = 99
	check(run.hit_damage(z) == d0 + int(cr[&"zipwing"].param("max_bonus")), "Zipwing bonus is capped")
	# Glimbun: hits store a glow that the next launch spends.
	var g := _ball(run, cr[&"glimbun"], Vector2(200, 240))
	for i in 3:
		run._batch2_on_hit(g, m)
	check(is_equal_approx(run.glow_bonus, 3 * cr[&"glimbun"].param("per_hit")), "Glimbun stores glow (%s)" % run.glow_bonus)
	for i in 20:
		run._batch2_on_hit(g, m)
	check(is_equal_approx(run.glow_bonus, cr[&"glimbun"].param("max_bonus")), "glow is capped")
	run.aim_dir = Vector2(0, -1)
	run.launch()
	var launched: CreatureBall = run._balls.get_child(run._balls.get_child_count() - 1)
	check(launched.boost > 1.0 and run.glow_bonus == 0.0, "the next launch spends the glow (x%s)" % launched.boost)
	check(run.hit_damage(launched) > roundi(run.state.compute_damage(launched.creature, 0, 1.0)), "glow raises damage")
	run.free()

	run = await _ability_run([&"thornhog", &"hootlet", &"shadepip"] as Array[StringName])
	# Thornhog: quills on the Nth bounce, once per burst.
	var t := _ball(run, cr[&"thornhog"], Vector2(180, 160))
	var qdir := Vector2.RIGHT.rotated(TAU * 0.5 / cr[&"thornhog"].param("count"))
	var target := _monster_at(run, t.position + qdir * 50.0)
	target.stun(99.0)
	var hp0 := target.hp
	t.bounces = int(cr[&"thornhog"].param("every")) - 1
	run._after_bounce(t)
	await process_frame
	check(run._quills.get_child_count() == 0, "no quills before the Nth bounce")
	t.bounces += 1
	# The ball kept flying during the frame above (how far depends on how many physics steps
	# that frame held), and quills start where the ball is now: put the target in their path now.
	target.position = t.position + qdir * 50.0
	target._base_x = target.position.x
	run._after_bounce(t)
	run._after_bounce(t)
	await process_frame
	check(run._quills.get_child_count() == int(cr[&"thornhog"].param("count")), "one burst of quills (%d)" % run._quills.get_child_count())
	for i in 20:
		await physics_frame
	check(target.hp < hp0 or target.dead, "a quill hits a monster in its path (hp %d -> %d, dead %s, quills %d)" % [hp0, target.hp, target.dead, run._quills.get_child_count()])
	# Hootlet: a wall bounce dazzles monsters nearby; they stand still.
	var near := _monster_at(run, Vector2(60, 250))
	var far := _monster_at(run, Vector2(300, 250))
	var h := _ball(run, cr[&"hootlet"], Vector2(40, 250))
	run._on_hit_wall(h)
	check(near.is_stunned() and not far.is_stunned(), "Hootlet dazzles only nearby monsters")
	var y0 := near.position.y
	for i in 10:
		await physics_frame
	check(near.position.y == y0, "a dazzled monster stops moving")
	# Shadepip: passes through its first monster and weakens it.
	var s := _ball(run, cr[&"shadepip"], Vector2(180, 260))
	check(s.pierce_left == int(cr[&"shadepip"].param("pierce")), "Shadepip can pierce")
	var w := _monster_at(run, Vector2(250, 200))
	s.just_pierced = true
	run._on_hit_monster(s, w)
	check(w.is_weak() and is_equal_approx(w.damage_taken_mult(), cr[&"shadepip"].param("weak_mult")), "pierced monster is Weakened")
	var before := w.hp
	run._damage(w, 4, 0)
	check(before - w.hp == roundi(4 * cr[&"shadepip"].param("weak_mult")), "Weakened takes more damage")
	run.free()

	run = await _ability_run([&"budhop", &"cometail", &"ember_fox"] as Array[StringName])
	# Cometail: squad aura, and its first hit opens a vortex that pulls monsters in.
	var base_speed: float = run.cfg.launch_speed * (1.0 + run.state.mod(&"launch_speed_bonus"))
	check(run.launch_speed() > base_speed, "Cometail's aura speeds up launches")
	var pulled := _monster_at(run, Vector2(150, 200))
	pulled.stun(99.0)
	var cm := _ball(run, cr[&"cometail"], Vector2(180, 250))
	var centre := _monster_at(run, Vector2(180, 200))
	centre.stun(99.0)
	run._batch2_on_hit(cm, centre)
	run._batch2_on_hit(cm, centre)
	check(run._vortices.get_child_count() == 1, "one vortex per launch")
	var dist0 := pulled.position.distance_to(Vector2(180, 200))
	for i in 20:
		await physics_frame
	check(pulled.position.distance_to(Vector2(180, 200)) < dist0, "the vortex pulls monsters in")
	# Budhop: every Nth hit blows a bubble that pops for area damage.
	var bh := _ball(run, cr[&"budhop"], Vector2(180, 260))
	bh.monster_hits = int(cr[&"budhop"].param("every"))
	run._batch2_on_hit(bh, centre)
	await process_frame
	var bubble: CreatureBall = null
	for c in run._balls.get_children():
		if c is CreatureBall and c.is_bubble:
			bubble = c
	check(bubble != null and bubble.max_life > 0.0, "Budhop blows a bubble")
	var victim := _monster_at(run, Vector2(100, 200))
	victim.stun(99.0)
	var vhp := victim.hp
	bubble.position = Vector2(100, 210)
	bubble.finish()
	check(victim.hp < vhp, "a popping bubble hurts monsters around it")
	run.free()
	return true


## The Beasts tab lists the owned beasts (no team setting there); the team is picked on the
## pre-battle screen from owned beasts, and START uses and remembers it.
func test_chosen_squad() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	var s := RunState.new(cfg, data.creatures, 1, [&"zipwing", &"budhop", &"ember_fox"] as Array[StringName])
	check(s.squad.size() == 3 and s.squad[0].id == &"zipwing", "RunState takes a chosen squad")
	var d := RunState.new(cfg, data.creatures, 1)
	check(d.squad.size() == cfg.squad.size() and d.squad[0].id == cfg.squad[0], "empty choice uses the config squad")
	var gd := root.get_node("GameData")
	gd.squad = [] as Array[StringName]
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	hub.show_tab(&"beasts")
	var grid: GridContainer = hub.pages[&"beasts"].find_child("Grid", true, false)
	check(grid.get_child_count() == gd.owned.size(), "the Beasts tab lists every owned beast (%d)" % grid.get_child_count())
	# Cards (owner 2026-12-04): no stars, the rarity name on a badge with its tier's effects, and
	# nothing on the card covers the beast.
	await process_frame
	for card: Control in grid.get_children():
		var c: CreatureData = gd.creatures[StringName(card.name)]
		check(card.find_child("Stars", true, false) == null, "%s: no rarity stars" % card.name)
		var badge: RarityBadge = card.find_child("Rarity", true, false)
		check(badge != null and badge.rarity == c.rarity, "%s: shows its rarity badge" % card.name)
		var pic: TextureRect = card.find_child("Pic", true, false)
		var tex := pic.texture.get_size()
		var drawn := Rect2(pic.global_position + (pic.size - tex) / 2.0, tex)  # the sprite as drawn, centred
		for id in ["Rarity", "BeastName", "Level"]:
			var other: Control = card.find_child(id, true, false)
			check(not other.get_global_rect().intersects(drawn), "%s: %s does not cover the beast (%s vs %s)" % [card.name, id, other.get_global_rect(), drawn])
			check(card.get_global_rect().encloses(other.get_global_rect()), "%s: %s fits on the card" % [card.name, id])
	var tiers: Array = range(4).map(func(r: int) -> RarityBadge: return RarityBadge.make(r))
	check(not tiers[0].has_glow() and tiers[1].has_glow() and not tiers[1].has_sheen(), "Common is plain, Rare glows")
	check(tiers[2].has_sheen() and not tiers[2].has_twinkles() and tiers[3].has_twinkles(), "Epic adds a sheen, Legendary twinkles too")
	for tb: RarityBadge in tiers:
		var l: Label = tb.find_child("Name", true, false)
		check(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= tb.size.x - 4, "%s fits its badge" % l.text)
		tb.free()
	hub.open_beast(gd.creatures[&"zipwing"])
	check(hub.stack[0].find_child("LevelUp", true, false) != null and hub.stack[0].find_child("Evolve", true, false) != null,
			"a beast's page has level up and evolve")
	(hub.stack[0].find_child("Info", true, false) as Button).pressed.emit()
	check(hub.stack.size() == 2 and hub.stack[1] is BeastInfo, "INFO opens the beast's info screen")
	hub.pop()
	hub.pop()
	hub.free()
	# Pre-battle: only owned beasts, team in tap order, START needs a full team.
	var have: Array[StringName] = [&"ember_fox", &"zipwing", &"budhop", &"pebblepup"]
	var started := []
	var stage: StageData = gd.world.stages[5]   # a full team of three, no story guest
	var pre := PreBattle.make(stage, gd.world, gd.creatures, {}, func(team: Array[StringName]) -> void: started.append(team), func() -> void: pass,
			[&"jelly_slime", &"zipwing"] as Array[StringName], have)
	check(pre.squad_ids == ([&"zipwing"] as Array[StringName]), "a remembered team keeps only owned beasts (%s)" % [pre.squad_ids])
	root.add_child(pre)
	await process_frame
	await process_frame
	var beasts: GridContainer = pre.find_child("Beasts", true, false)
	check(beasts.get_child_count() == have.size(), "pre-battle lists only owned beasts")
	var start_btn: Button = pre.find_child("Start", true, false)
	check(start_btn.disabled, "START waits for a full team")
	pre.pick(&"budhop")
	pre.pick(&"ember_fox")
	check(pre.squad_ids == ([&"zipwing", &"budhop", &"ember_fox"] as Array[StringName]) and not start_btn.disabled,
			"tapped beasts fill the slots in order")
	pre.pick(&"pebblepup")
	check(pre.squad_ids.size() == 3, "a full team takes no fourth beast")
	pre.pick(&"budhop")
	check(pre.squad_ids == ([&"zipwing", &"ember_fox"] as Array[StringName]) and start_btn.disabled, "tapping a team beast takes it out")
	pre.pick(&"pebblepup")
	pre.start()
	check(started.size() == 1 and started[0] == ([&"zipwing", &"ember_fox", &"pebblepup"] as Array[StringName]), "START hands over the team")
	pre.free()
	gd.squad = [] as Array[StringName]
	return true


## The combo badge sits top left of the arena, unlocks effect tiers from data and never grows.
func test_combo_badge() -> bool:
	var run: Node = await _ability_run([&"ember_fox", &"jelly_slime", &"bolt_beetle"] as Array[StringName])
	var badge: ComboBadge = run._combo
	var f: FeelConfig = run.cfg.feel
	var rc: RunConfig = run.cfg
	check(badge.position.x < run.arena.position.x + 20 and badge.position.y < run.arena.position.y + 20, "combo badge is top left")
	check(badge.tier_of(rc.combo_tiers[0] - 1) == -1 and badge.tier_of(rc.combo_tiers[0]) == 0, "badge shows from the first combo tier")
	check(badge.tier_of(rc.combo_tiers[1]) == 1 and badge.tier_of(rc.combo_tiers[3] + 10) == 3, "higher combos unlock higher tiers")
	run._show_combo(rc.combo_tiers[3] + 5)
	check(badge.visible and badge.tier == 3, "a big combo shows the top tier")
	for i in 30:
		badge.step(1.0 / 60.0, run.run_time)
	check(badge.size == Vector2(ComboBadge.W, ComboBadge.H) and badge.scale.is_equal_approx(Vector2.ONE), "the badge pops back, it never grows")
	badge.step(0.016, run.run_time + f.combo_hold + 0.1)
	check(not badge.visible, "the badge hides after combo_hold")
	# Each badge tier is a damage step: bigger multiplier, same thresholds as the looks.
	check(rc.combo_tier_mult.size() == rc.combo_tiers.size(), "one damage multiplier per combo tier")
	check(rc.combo_tier_bonus(rc.combo_tiers[0] - 1) == 1.0, "no tier bonus below the first tier")
	var last := 1.0
	for i in rc.combo_tiers.size():
		var b := rc.combo_tier_bonus(rc.combo_tiers[i])
		check(b > last and badge.tier_of(rc.combo_tiers[i]) == i, "tier %d raises damage (x%.2f) and the badge look" % [i + 1, b])
		last = b
	var st: RunState = run.state
	var c: CreatureData = st.squad[0]
	var n := rc.combo_tiers[0]
	var flat := (c.base_damage + c.form_damage_bonus(st.form_of(c))) * 100.0
	var below := st.compute_damage(c, n - 1, 100.0) / flat
	var at := st.compute_damage(c, n, 100.0) / flat
	var step := rc.combo_step + st.mod(&"combo_step_bonus")
	var expect := (1.0 + n * step) / (1.0 + (n - 1) * step) * rc.combo_tier_bonus(n)
	check(absf(at / below - expect) < 0.02, "reaching a tier multiplies damage (x%.2f, expected x%.2f)" % [at / below, expect])
	run.free()
	return true


## Crowd control has a limit: a monster held by vortexes cast on it again and again shakes them
## off, turns immune (drawn dark) for a while and keeps walking; knockbacks shrink and stop too.
func test_control_limit() -> bool:
	var cr: Dictionary = data.creatures
	var run: Node = await _ability_run([&"cometail", &"pebblepup", &"jelly_slime"] as Array[StringName])
	var cfg: RunConfig = run.cfg
	check(cfg.control_limit > 0.0 and cfg.control_immunity > 0.0, "control limit numbers are in data")
	for m in run.monsters():
		m.queue_free()
	run.set_physics_process(false)
	var m := _monster_at(run, Vector2(180, 150))
	var c: CreatureData = cr[&"cometail"]
	var start := m.position.y
	var was_immune := false
	for f in 600:
		if f % 30 == 0 and m.can_control():
			run._vortices.add_child(Vortex.make(m.position, c.param("radius"), c.param("pull_speed"), c.param("duration")))
		await physics_frame
		run._step_ability_nodes(1.0 / 60.0)
		was_immune = was_immune or m.is_immune()
	check(was_immune, "a monster held too long becomes immune to control")
	check(m.position.y - start > m.speed * 10.0 * 0.3, "vortex spam cannot pin a monster (%.0f px)" % (m.position.y - start))
	m.immune_left = 99.0
	m.stun(1.0)
	check(not m.is_stunned(), "an immune monster cannot be dazzled")
	var y := m.position.y
	var p := _ball(run, cr[&"pebblepup"], Vector2(180, 300))
	run._batch2_on_hit(p, m)
	check(m.position.y == y, "an immune monster cannot be knocked back")
	m.immune_left = 0.0
	m.control_meter = 0.0
	run._batch2_on_hit(p, m)
	var first := y - m.position.y
	y = m.position.y
	run._batch2_on_hit(p, m)
	check(y - m.position.y < first, "repeated knockbacks push less (%.1f then %.1f)" % [first, y - m.position.y])
	run.free()
	return true


## A wave can mix monster kinds: lead groups walk in first, every monster is spawned once, and
## pre-battle lists each kind (and what it splits into).
func test_wave_mix() -> bool:
	var piece := MonsterData.new()
	piece.id = &"piece"
	var splitter := MonsterData.new()
	splitter.id = &"splitter"
	splitter.split = _group(piece, 2, 3)
	var w := WaveData.new()
	w.monster_count = 5
	var lead := _group(splitter, 2, 10)
	lead.lead = true
	w.mix = [lead, _group(piece, 3, 4)] as Array[WaveGroup]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var order := w.spawn_order(rng)
	check(order.size() == 10, "every monster of every group spawns (%d)" % order.size())
	check(order[0] == lead and order[1] == lead, "lead group walks in first")
	check(order.slice(2).count(lead) == 0, "and only first")
	var one := WaveData.new()
	one.monster_count = 4
	var before := rng.state
	check(one.spawn_order(rng).size() == 4 and rng.state == before, "a one-kind wave uses no random draws")
	var cfg := RunConfig.new()
	cfg.waves = [w] as Array[WaveData]
	var found := PreBattle.monsters_of(cfg)
	check(found.monsters.has(splitter) and found.monsters.has(piece) and found.monsters.size() == 2,
			"pre-battle lists the mix and split pieces once (%d)" % found.monsters.size())
	return true


func _group(m: MonsterData, count: int, hp: int) -> WaveGroup:
	var g := WaveGroup.new()
	g.monster = m
	g.count = count
	g.hp = hp
	g.radius = 8.0
	g.wobble = 0.0
	return g


## World 2 behaviours (docs/design/world_2.md): split, shield from below, hop with a crouch that
## control cancels, and boss summons; spawned monsters count toward clearing the wave.
func test_monster_behaviours() -> bool:
	var cr: Dictionary = data.creatures
	var run: Node = await _ability_run([&"ember_fox", &"pebblepup", &"jelly_slime"] as Array[StringName])
	for m in run.monsters():
		m.queue_free()
	run.set_physics_process(false)
	await process_frame
	var dt := 1.0 / 60.0
	# Splitter: dies into its pieces, which count toward the wave.
	var piece := MonsterData.new()
	var look := MonsterData.new()
	look.split = _group(piece, 2, 3)
	var m := _monster_at(run, Vector2(180, 200))
	m.art = look
	var total: int = run._wave_total()
	m.take_damage(9999)
	check(run._wave_total() == total + 2, "a split adds its pieces to the wave (%d -> %d)" % [total, run._wave_total()])
	await process_frame
	var pieces: Array = run.monsters().filter(func(e: Enemy) -> bool: return e.art == piece)
	check(pieces.size() == 2, "it bursts into 2 pieces (%d)" % pieces.size())
	check(pieces.all(func(e: Enemy) -> bool: return e.hp == 3 and e.position.distance_to(Vector2(180, 200)) < 40.0),
			"pieces have their own HP and land where it died")
	for e in pieces:
		e.free()
	# Shield: hits from below deal shield_mult, from the side or above full damage.
	var shell := MonsterData.new()
	shell.shield_mult = 0.25
	m = _monster_at(run, Vector2(180, 200))
	m.art = shell
	m.max_hp = 9999
	m.hp = 9999
	check(is_equal_approx(m.shield_factor(Vector2(180, 230)), 0.25), "a hit from below is blocked to 25%")
	check(m.shield_factor(Vector2(150, 195)) == 1.0, "a hit from the side or above is full")
	var b := _ball(run, cr[&"pebblepup"], Vector2(180, 222))
	b.bounces = 0
	var full: int = run.hit_damage(b)
	run._on_hit_monster(b, m)
	check(9999 - m.hp == maxi(1, roundi(full * 0.25)), "the run applies the shield (%d of %d)" % [9999 - m.hp, full])
	b.free()
	m.free()
	# Hopper: crouches (marker shown), then hops hop_distance; a stun in the crouch cancels it.
	var hop := MonsterData.new()
	hop.hop_every = 1.0
	hop.hop_warning = 0.5
	hop.hop_distance = 48.0
	m = _monster_at(run, Vector2(180, 100))
	m.art = hop
	m.speed = 0.0
	m.set_physics_process(false)
	for i in 36:
		m._physics_process(dt)
	check(m.is_crouching(), "it crouches before the hop")
	for i in 40:
		m._physics_process(dt)
	check(is_equal_approx(m.position.y, 148.0), "then hops 48 px (%.1f)" % m.position.y)
	for i in 36:
		m._physics_process(dt)
	check(m.is_crouching(), "crouching again")
	m.stun(0.2)
	for i in 30:
		m._physics_process(dt)
	check(is_equal_approx(m.position.y, 148.0) and not m.is_crouching(), "a stun in the crouch cancels the hop")
	m.immune_left = 99.0
	m._hop_t = 0.9
	m.push(Vector2(0, -10))
	check(m.is_crouching(), "an immune monster keeps its hop")
	m.free()
	# Summoner: its ring charges, then it plants its summons, which count toward the wave.
	var boss := MonsterData.new()
	boss.summon = _group(piece, 3, 5)
	boss.summon_every = 1.0
	boss.summon_warning = 0.5
	m = _monster_at(run, Vector2(180, 120))
	m.art = boss
	m.set_physics_process(false)
	total = run._wave_total()
	for i in 36:
		m._physics_process(dt)
	check(m.is_charging_summon(), "the summon ring glows first")
	for i in 30:
		m._physics_process(dt)
	await process_frame
	check(run._wave_total() == total + 3, "summons count toward the wave")
	check(run.monsters().filter(func(e: Enemy) -> bool: return e.art == piece).size() == 3, "it plants 3")
	run.free()
	return true


## Nothing on the stage map or pre-battle runs off the 360-wide screen, for every world and
## stage (a TextureRect keeps its texture's size unless told not to; long monster rows wrap).
func test_screens_fit() -> bool:
	var gd: Node = root.get_node("GameData")
	var was: WorldData = gd.world
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	for w: WorldData in gd.worlds:
		gd.world = w
		hub.open_world_map()
		await process_frame
		for c in hub.stack[0].find_children("*", "Control", true, false):
			var r: Rect2 = (c as Control).get_global_rect()
			if (c as Control).is_visible_in_tree() and r.size.x > 0.0:
				check(r.position.x >= -0.5 and r.end.x <= 360.5, "map %d: %s fits the width (%.0f..%.0f)" % [w.number, c.name, r.position.x, r.end.x])
		hub.pop()
		for st in w.stages:
			hub.open_prebattle(st)
			await process_frame
			await process_frame
			var row: Control = hub.stack[0].find_child("Monsters", true, false)
			var r := row.get_global_rect()
			check(r.position.x >= 0.0 and r.end.x <= 360.0, "%s: monster row fits (%.0f..%.0f)" % [st.id, r.position.x, r.end.x])
			hub.pop()
	gd.world = was
	hub.free()
	return true


## The home beast: head pats give hearts, too many annoy it until it calms down, body taps boop.
## The picker saves the beast and a form that has art.
func test_home_pet() -> bool:
	var gd: Node = root.get_node("GameData")
	var fox: CreatureData = gd.creatures[&"ember_fox"]
	var pet := PetBeast.make(fox.art(1), 192)
	root.add_child(pet)
	await process_frame
	var cfg := pet.cfg
	pet.tap(Vector2(96, 192 * cfg.head_share * 0.5))
	check(pet.mood == &"happy" and pet.pose == &"cheer", "a pat on the head makes it cheer")
	check(pet.emote() == &"love", "a pat shows a heart bubble, not words")
	check(pet.find_children("Heart*", "", false, false).size() == cfg.hearts_per_pat, "and hearts float up")
	pet.tap(Vector2(96, 180))
	check(pet.mood == &"happy" and pet.pats.size() == 1, "a tap on the body is a boop, not a pat")
	for i in cfg.annoy_pats:
		pet.pat()
	check(pet.mood == &"annoyed" and pet.pose == &"hit", "too many pats in a row annoy it")
	check(pet.emote() == &"grumpy", "an annoyed beast puffs, it doesn't talk")
	check((pet.find_child("AngerMark", false, false) as Control).visible, "with an anger mark")
	for i in 20:
		pet.pat()
	check(pet._sulk <= cfg.sulk_max + 0.001, "more pats make it sulk longer, never forever")
	pet._process(cfg.sulk_max + 0.1)
	check(pet.mood == &"calm" and not (pet.find_child("AngerMark", false, false) as Control).visible, "then it calms down")
	pet._process(cfg.annoy_window + 0.1)
	pet.pat()
	check(pet.mood == &"happy", "and enjoys a pat again after a rest")
	await create_timer(0.5).timeout
	pet.pat()
	await create_timer(minf(1.2, cfg.bubble_time * 0.6)).timeout
	check(pet.emote() in [&"love", &"purr"], "the bubble stays up well after a second pat (an old fade can't hide it)")
	pet.free()
	# The picker: only forms with art that the beast has reached; the choice is saved.
	gd.beasts[&"ember_fox"]["form"] = 2
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	check(hub.pages[&"play"].find_child("Pet", true, false) != null, "the home screen has a beast to pet")
	hub.open_favorite_picker()
	var pick: Control = hub.stack[0]
	var no_forms: CreatureData = null
	for c: CreatureData in gd.creatures.values():
		if gd.owned.has(c.id) and not c.has_form_art(2):
			no_forms = c
	if no_forms:
		(pick.find_child(String(no_forms.id), true, false) as Button).pressed.emit()
		check((pick.find_child("Form2", true, false) as Button).disabled, "%s has no Form 2 art: it cannot be picked" % no_forms.id)
	(pick.find_child("ember_fox", true, false) as Button).pressed.emit()
	var f2: Button = pick.find_child("Form2", true, false)
	check(not f2.disabled and f2.text == fox.form_name(2), "Emberkit's Form 2 can be picked")
	check((pick.find_child("Form3", true, false) as Button).disabled, "a form it hasn't reached can't be picked")
	f2.pressed.emit()
	(pick.find_child("Set", true, false) as Button).pressed.emit()
	check(gd.favorite == &"ember_fox" and gd.favorite_form == 2 and hub.stack.is_empty(), "SET picks the home beast")
	var home_pet: PetBeast = hub.pages[&"play"].find_child("Pet", true, false)
	check(home_pet != null and home_pet.art == fox.art(2), "the home screen shows it in that form")
	gd.beasts[&"ember_fox"]["form"] = 1
	gd.load_game()
	check(gd.favorite == &"ember_fox" and gd.favorite_form == 2, "the choice is kept in the save")
	gd.set_favorite(&"", 1)
	hub.free()
	return true


## Every text the game can show is drawable in the UI font: a missing glyph (★, ✔, ♥ ...) shows
## as empty boxes. Scans the string literals in game code and data; use icons for symbols.
func test_text_fits_font() -> bool:
	var font: Font = load(ProjectSettings.get_setting("gui/theme/custom_font"))
	var strings := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var files: Array[String] = []
	for dir in ["res://scenes", "res://systems", "res://data"]:
		_collect_files(dir, files)
	var missing := {}
	for path in files:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var line := lines[i]
			if path.ends_with(".gd") and line.strip_edges().begins_with("#"):
				continue
			for m in strings.search_all(line):
				for ch in m.get_string(1):
					var code := ch.unicode_at(0)
					if code > 126 and not font.has_char(code):
						missing["%s (U+%04X) at %s:%d" % [ch, code, path, i + 1]] = true
	check(files.size() > 50, "the scan reads the game's code and data (%d files)" % files.size())
	check(missing.is_empty(), "all game text is drawable in the UI font: %s" % ", ".join(missing.keys()))
	return true


func _collect_files(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tres") or f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect_files(dir.path_join(d), out)


## On every world's map, with the team standing on each stage in turn, no stage's disc, name
## tag, boss plate or boss picture touches another stage's, a boss never hides its own disc or
## labels, and the standing beast touches nothing.
func test_map_nothing_overlaps() -> bool:
	var gd: Node = root.get_node("GameData")
	var was_world: WorldData = gd.world
	var was_cleared: Dictionary = gd.cleared.duplicate()
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	for w: WorldData in gd.worlds:
		gd.world = w
		var bad := []
		for cur in w.stages.size():
			gd.cleared.clear()
			for k in cur:
				gd.cleared[w.stages[k].id] = true
			hub.open_world_map()
			await process_frame  # containers settle to their real sizes
			var map: Control = hub.stack[0]
			var items := []  # [owner, part, Rect2]
			for i in w.planned_stages:
				var disc: Control = map.find_child("Stage%d" % (i + 1), true, false)
				items.append([i, "disc", disc.get_global_rect()])
				for part in ["Tag", "BossPlate", "Boss"]:
					var c: Control = disc.find_child(part, false, false)
					if c:
						items.append([i, part, c.get_global_rect()])
			var leader: Control = map.find_child("Leader", true, false)
			if leader:
				items.append([-1, "beast", leader.get_global_rect()])
			for a in items.size():
				for b in range(a + 1, items.size()):
					var x: Array = items[a]
					var y: Array = items[b]
					var same: bool = x[0] == y[0]
					if same and x[1] != "Boss" and y[1] != "Boss":
						continue  # a disc and its own labels are laid out together
					if (x[2] as Rect2).grow(-1.0).intersects((y[2] as Rect2).grow(-1.0)):
						bad.append("%s of stage %d %s / %s of stage %d %s (beast on %d)" % [x[1], x[0] + 1, x[2], y[1], y[0] + 1, y[2], cur + 1])
			hub.pop()
		check(bad.is_empty(), "world %d map: nothing overlaps %s" % [w.number, bad])
	gd.world = was_world
	gd.cleared = was_cleared
	hub.free()
	return true


## The save (docs/design/save.md): atomic writes with a .bak, newer saves refused untouched,
## new player with the starters on loan, story joins, old prefs imported, UNLOCK/RESET ALL.
func test_save_system() -> bool:
	var gd: Node = root.get_node("GameData")
	var path := "user://test_save_sys.json"
	# Atomic write and fallback.
	SaveGame.erase(path)
	check(SaveGame.read(path).status == SaveGame.Status.NONE, "no file: a new player")
	check(SaveGame.write_atomic(path, {"version": 1, "n": 7}) == OK, "a save is written")
	SaveGame.write_atomic(path, {"version": 1, "n": 4})
	var r := SaveGame.read(path)
	check(r.status == SaveGame.Status.OK and int(r.data.n) == 4 and r.data.version is int, "it loads back, version as a whole number")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"n")
	f.close()
	check(int(SaveGame.read(path).data.get("n", 0)) == 7, "a broken save falls back to the .bak")
	SaveGame.write_atomic(path, {"version": SaveGame.VERSION + 1})
	check(SaveGame.read(path).status == SaveGame.Status.NEWER, "a save from a newer game is refused")
	# GameData on its own file.
	var keep_path: String = gd.save_path
	var keep_prefs: String = gd.prefs_path
	var keep := (gd.capture() as Dictionary).duplicate(true)
	gd.save_path = path
	gd.load_game()
	check(not gd.saving_enabled and gd.save_error != "", "a newer save turns saving off and says why")
	var newer := FileAccess.get_file_as_string(path)
	gd.set_favorite(&"ember_fox", 1)
	check(FileAccess.get_file_as_string(path) == newer, "and is never overwritten")
	SaveGame.erase(path)
	gd.prefs_path = "user://test_prefs_import.cfg"
	var cf := ConfigFile.new()
	cf.set_value("home", "favorite", "jelly_slime")
	cf.set_value("stages", "cleared", PackedStringArray(["w1_s1"]))
	cf.save(gd.prefs_path)
	gd.load_game()
	check(gd.saving_enabled and FileAccess.file_exists(path), "a new player is saved at once")
	var np: NewPlayer = gd.new_player
	check(np.starters == ([&"ember_fox"] as Array[StringName]) and gd.owned.has(&"ember_fox") and not gd.owned.has(&"bolt_beetle"), "a new player starts with Emberkit only")
	check(gd.beasts.has(&"ember_fox") and int(gd.beast(&"ember_fox").level) == 1, "and Emberkit is a real beast that can level up")
	check(gd.favorite == &"jelly_slime" and gd.cleared.has(&"w1_s1"), "old playtest prefs are imported")
	check(gd.beasts.has(&"jelly_slime") and not gd.beasts.has(&"bolt_beetle"), "Dewdrop joins for good when 1-1 is cleared (StageData.joins)")
	var pid := String(gd.account.player_id)
	check(pid.length() == 32 and gd.account.provider == "guest", "every player gets a guest account id")
	gd.squad = [&"jelly_slime", &"ember_fox"] as Array[StringName]
	gd.energy["value"] = 3
	gd.energy["run_open"] = "w1_s2"
	gd.energy["run_cost"] = 1
	gd.save_now()
	gd.load_game()
	check(gd.squad == ([&"jelly_slime", &"ember_fox"] as Array[StringName]), "the squad is saved")
	check(String(gd.energy.run_open) == "" and int(gd.energy.value) >= 4, "a run left open by a killed app is closed and refunded on load")
	check(String(gd.account.player_id) == pid, "the account id never changes")
	gd.unlock_all()
	gd.load_game()
	check(gd.owned.size() == gd.creatures.size() and gd.cleared.size() >= gd.world.stages.size() and int(gd.wallet.coins) == int(np.unlock_wallet.coins), "UNLOCK ALL owns every beast, clears every stage and fills the wallet, and is saved")
	gd.reset_all()
	gd.load_game()
	check(gd.owned.size() == np.starters.size() and gd.cleared.is_empty() and String(gd.account.player_id) == pid, "RESET ALL starts a new player with the same account")
	gd.cleared[np.tutorial.id] = true   # else the hub sends the new player into the tutorial
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	hub.open_settings()
	check(hub.stack[0].find_child("UnlockAll", true, false) != null and hub.stack[0].find_child("ResetAll", true, false) != null, "Settings has UNLOCK ALL and RESET ALL while testing")
	(hub.stack[0].find_child("ResetAll", true, false) as Button).pressed.emit()
	check(hub.stack.size() == 2 and hub.stack[1].find_child("Erase", true, false) != null, "RESET ALL asks first")
	hub.free()
	# Back to the test save.
	SaveGame.erase(path)
	SaveGame.erase(gd.prefs_path)
	gd.save_path = keep_path
	gd.prefs_path = keep_prefs
	gd.apply(keep)
	gd.save_now()
	return true


## Summons (gacha-economy): tickets spent, pity saved and shared by banners of one group,
## duplicates give shards, the screen shows the real overall rate, the reveal can be skipped.
func test_summon() -> bool:
	var gd: Node = root.get_node("GameData")
	var std: BannerData = gd.banners[&"standard"]
	var eff := Gacha.effective_top_rate(std)
	check(eff > std.base_rates[3] and absf(eff - 0.0302) < 0.002, "the overall Legendary rate with pity is shown (%.2f%%, simulation 3.02%%)" % (eff * 100.0))
	var keep := (gd.capture() as Dictionary).duplicate(true)
	gd.wallet["tickets"] = 5
	check(gd.summon(std, 10).is_empty() and gd.tickets() == 5, "too few tickets: nothing is spent or rolled")
	gd.wallet["tickets"] = 20
	gd.pity.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var res: Array[Dictionary] = gd.summon(std, 10, rng)
	check(res.size() == 10 and gd.tickets() == 10, "a 10x summon costs 10 tickets and gives 10 beasts")
	check(int(gd.pity.standard.pulls_since_top) <= 10, "the pity count is kept per group")
	var dup := res.filter(func(r: Dictionary) -> bool: return not r.new)
	check(not dup.is_empty() and dup.all(func(r: Dictionary) -> bool: return int(r.shards) == std.duplicate_shards[int(r.rarity)]), "beasts already owned give shards by rarity")
	gd.load_game()
	check(gd.tickets() == 10 and gd.pity.has("standard"), "the pull is saved before any reveal")
	# Pity carries between banners of the same group, never to another group.
	var lim: BannerData = gd.banners[&"christmas_2026"]
	var other := lim.duplicate() as BannerData
	other.id = &"next_limited"
	gd.pity["limited"] = {"pulls_since_top": 40, "featured_guaranteed": true}
	check(gd.pity_for(other).pulls_since_top == 40 and gd.pity_for(other).featured_guaranteed, "the next limited banner keeps the pity count and the featured guarantee")
	check(gd.pity_for(std).pulls_since_top != 40, "and the standard banner's count is separate")
	# The tab and the reveal.
	gd.wallet["tickets"] = 11
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	var page: Control = hub.pages[&"summon"]
	var chip: Control = page.find_child("Chip_tickets", true, false)
	check(chip != null and (chip.get_node("Value") as Label).text == "11", "the Summon tab shows the Pull Tickets with their icon")
	check((page.find_child("Pity", true, false) as Label).text.contains("Legendary certain within"), "and the pity counter")
	check(page.find_child("SummonScroll", true, false) is ScrollContainer, "the Summon tab scrolls, so more banners fit")
	var den: Control = page.find_child("Banner_standard", true, false)
	check(den != null and den.find_child("BannerName", true, false) != null and den.find_child("Border", true, false) != null, "the Standard Den shows its painted name inside its frame")
	check(den != null and (den.find_child("Summon1", true, false) as Button).icon != null, "its summon buttons have their own plates and the ticket icon")
	if hub.event:
		var blocks := page.find_child("Banners", true, false).get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Banner_"))
		check(blocks.size() == 2 and blocks[0].name == "Banner_%s" % hub.event.banner.id, "a running event's banner sits above the standard one")
	(den.find_child("Summon10", true, false) as Button).pressed.emit()
	var rev: SummonReveal = hub.stack[0] if not hub.stack.is_empty() else null
	check(rev != null and gd.tickets() == 1, "10x SUMMON spends the tickets and opens the reveal")
	check(rev != null and rev.shown == 0, "the reveal starts with the orb, cards hidden")
	if rev:
		rev.skip()
		check(rev.shown == 10, "a tap shows every card at once")
		await process_frame
		check((rev.find_child("Ok", true, false) as Button).visible, "then OK closes it")
		(rev.find_child("Ok", true, false) as Button).pressed.emit()
	check(hub.stack.is_empty(), "OK goes back to the Summon tab")
	(den.find_child("Summon10", true, false) as Button).pressed.emit()
	check(hub.stack.is_empty() and gd.tickets() == 1, "too few tickets: no reveal, nothing spent")
	hub.free()
	gd.apply(keep)
	gd.save_now()
	return true

## Practice battle (TRY IN BATTLE on a beast's info): the beast leads, dummy monsters and a boss
## behind them take hits and effects but never die or march, the form can be switched, Sleigh
## Ride works every time and pulls its sleigh; leaving reopens the info screen.
func test_practice_battle() -> bool:
	var gd: Node = root.get_node("GameData")
	var deer: CreatureData = gd.creatures[&"twinkledeer"]
	var Hub: GDScript = load("res://scenes/meta/hub.gd")
	var info := BeastInfo.make(deer, 3, true, Hub.beast_source(deer), func() -> void: pass)
	var asked := []
	info.on_try = func(f: int) -> void: asked.append(f)
	info.size = Vector2(360, 640)
	root.add_child(info)
	var tr: Button = info.find_child("Try", true, false)
	check(tr != null, "a beast's info screen has TRY IN BATTLE")
	if tr:
		tr.pressed.emit()
	check(asked == [3], "it starts the practice in the form shown")
	info.free()
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 3
	run.practice = {"creature": &"twinkledeer", "form": 3}
	root.add_child(run)
	await process_frame
	check(run.state.squad[0] == deer and run.state.forms[0] == 3 and run.state.squad.size() == 3, "the beast leads a squad of three, in that form")
	var ms: Array[Enemy] = run.monsters()
	var bosses := ms.filter(func(m: Enemy) -> bool: return m.is_boss)
	check(ms.size() == 4 and bosses.size() == 1, "three monsters and a boss (%d)" % ms.size())
	check(bosses.size() == 1 and ms.all(func(m: Enemy) -> bool: return m.is_boss or m.position.y > bosses[0].position.y), "the boss stands behind them")
	var m: Enemy = ms.filter(func(e: Enemy) -> bool: return not e.is_boss)[0]
	var spot := m.position
	for i in 60:
		await physics_frame
	check(m.position.distance_to(spot) < 0.5, "they don't march")
	m.take_damage(m.max_hp * 3)
	check(not m.dead and m.hp == m.max_hp, "a killing hit leaves it standing, HP refilled")
	m.ignite(2.0, 0.2)
	m.push(Vector2(0, -40))
	for i in 90:
		await physics_frame
	check(m.is_burning() or m.hp < m.max_hp, "effects still work on it")
	check(m.position.distance_to(spot) < 4.0, "knocked back, it drifts home")
	run.set_practice_form(1)
	check(run.state.forms[0] == 1 and (run.find_child("PracticeForm1", true, false) as Button) != null, "form tabs switch the form")
	# Companions: tap a team slot, then a form button.
	(run.find_child("PracticeSlot1", true, false) as Button).pressed.emit()
	run.set_practice_form(3)
	var mate_id := String(run.state.squad[1].id)
	check(run.state.forms[1] == 3 and run.state.forms[0] == 1 and run.practice.mate_forms.get(mate_id) == 3, "a tapped companion changes form, the lead keeps its own")
	check((run.find_child("PracticeFormLabel", true, false) as Label).text.contains(run.state.squad[1].form_name(3)), "the label names the beast being changed, in its form")
	run.set_practice_form(1)
	run.set_form_target(0)
	# The bar's buttons never overlap each other or the team slots.
	var rects: Array[Rect2] = []
	for nm in ["PracticeForm1", "PracticeForm2", "PracticeForm3", "PracticeTeam"]:
		rects.append((run.find_child(nm, true, false) as Control).get_rect())
	rects.append(Rect2(run._slot_buttons[0].position - Vector2(4, 4), Vector2(1, 1)))
	var apart := true
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].grow(1.0).intersects(rects[j]) or rects[i].end.x > rects[-1].position.x:
				apart = false
	check(apart, "practice buttons sit apart, clear of the team slots")
	# TEAM: pick the two companions from the owned beasts.
	check(run.find_child("PracticeTeam", true, false) != null, "practice has a TEAM button")
	run.open_practice_team()
	var grid: Node = run.find_child("TeamGrid", true, false)
	var mates: Array = gd.owned.filter(func(id: StringName) -> bool: return id != &"twinkledeer" and gd.creatures.has(id))
	check(grid != null and grid.get_child_count() == mates.size(), "it lists every owned beast but the lead")
	if mates.size() >= 3:
		run._team_pick.clear()
		for id in mates.slice(0, 3):
			run._toggle_mate(id)
		check(run._team_pick == [mates[1], mates[2]], "at most two companions; a third pick replaces the oldest")
	run.resume()
	check(not paused and run._overlay == null, "Cancel goes back to the battle")
	run.practice.mates = [String(mates[0]), String(mates[1])]
	var none: Array[StringName] = []
	var sq: Array[StringName] = run._practice_squad(none)
	check(sq == [&"twinkledeer", mates[0], mates[1]], "picked companions join the lead (%s)" % [sq])
	run.practice.erase("mates")
	run.set_practice_form(3)
	# Sleigh Ride every launch, with its sleigh.
	for k in 2:
		for i in 3:
			for b in run._balls.get_children():
				b.free()
			run.slot_state[i] = run.Slot.READY
		run.selected = 0
		run.aim_dir = Vector2(0.3, -1).normalized()
		run.launch()
		await physics_frame
		check(run.state.stats.sleighs == k + 1, "Sleigh Ride works on launch %d in practice" % (k + 1))
	var cart: SleighCart = run.find_child("Sleigh", false, false)
	check(cart != null and cart.members.size() == 3, "the team pulls a sleigh")
	if cart:
		for i in 30:
			await physics_frame
		check(cart.at != Vector2.INF and not cart._snow.is_empty(), "it rides their path and leaves snow")
		var body: Node2D = run.find_child("SleighBody", false, false)
		check(body != null and body.get_index() > run._balls.get_index(), "the sleigh draws above the beasts' trails")
		for i in 900:
			if not is_instance_valid(cart):
				break
			await physics_frame
		check(not is_instance_valid(cart) and not is_instance_valid(body), "when the ride ends, the sleigh goes too")
	run.quit_to_menu.call_deferred()  # practice leaves for the hub
	await process_frame
	check(gd.reopen_info.get("creature") == &"twinkledeer" and gd.practice.is_empty(), "leaving reopens its info screen")
	await process_frame
	await process_frame
	var hub := current_scene_or_null()
	check(hub != null and hub.has_method("open_beast_info") and not hub.stack.is_empty() and hub.stack[-1] is BeastInfo, "the hub opens with the info screen on top")
	gd.reopen_info = {}
	return true


## Trails grow with the forms (owner 2026-12-05): Form 1 the plain trail, Form 2 a braided one
## with orbiting sparks and bursts on bounce, Form 3 the complete one with afterimages and an aura.
func test_form_trails() -> bool:
	var gd: Node = root.get_node("GameData")
	for c: CreatureData in gd.creatures.values():
		var t1 := c.trail_for(1)
		var t2 := c.trail_for(2)
		var t3 := c.trail_for(3)
		check(t1 == c.trail and t1.strands == 1 and t1.orbit_count == 0 and t1.afterimages == 0 and t1.aura == 0.0, "%s: Form 1 has the plain trail" % c.id)
		check(t2 != t1 and t2.strands >= 2 and t2.orbit_count > 0 and t2.bounce_burst > 0 and t2.rate > t1.rate, "%s: Form 2's trail is richer" % c.id)
		check(t3 != t2 and t3.strands > t2.strands and t3.afterimages > 0 and t3.aura > 0.0 and t3.aura_rays > 0 and t3.bounce_burst > t2.bounce_burst, "%s: Form 3's trail is the complete one" % c.id)
		check(t3.ribbon == t1.ribbon or t1.ribbon == "none", "%s: its forms keep the same element" % c.id)
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 3
	run.practice = {"creature": &"ember_fox", "form": 3}
	root.add_child(run)
	await process_frame
	run.selected = 0
	run.aim_dir = Vector2(0.3, -1).normalized()
	run.launch()
	var b: CreatureBall = run._balls.get_child(0)
	var fox: CreatureData = gd.creatures[&"ember_fox"]
	check(b.trail_style() == fox.trail_for(3), "a Form 3 beast flies with its Form 3 trail")
	check(is_equal_approx(b.art_scale, fox.form_radius_scale(3)) and fox.form_radius_scale(3) > fox.form_radius_scale(2) and fox.form_radius_scale(2) > 1.0, "each form flies a little bigger")
	var before := b.bits.size()
	b._burst()
	check(b.bits.size() - before == fox.trail_for(3).bounce_burst, "a bounce throws out a burst")
	for i in 30:
		await physics_frame
	run.free()
	return true


## Growing beasts (progression.md section 3): levels for Coins up to the form's cap, stars for
## shards, evolving needs level + stars + Sunseeds; runs pay Coins and first-clear Sunseeds, and a
## real run uses the saved form, level and stars. The beast page does all of it.
func test_progression() -> bool:
	var gd: Node = root.get_node("GameData")
	var keep := (gd.capture() as Dictionary).duplicate(true)
	var rules: ProgressionRules = gd.progression
	var id := &"ember_fox"
	gd.beasts[id] = {"level": 1, "form": 1, "stars": 1, "shards": 0, "skill": 1}
	gd.wallet["coins"] = 0
	gd.wallet["treats"] = 0
	gd.wallet["sunseeds"] = 0
	check(gd.level_cost(id) == rules.level_cost(1) and rules.level_cost(5) > rules.level_cost(1), "levels cost Coins, more each level")
	check(gd.level_treats(id) == rules.treat_cost(1) and rules.treat_cost(5) > rules.treat_cost(1), "and Treats, more each level")
	check(not gd.level_up(id) and gd.beast(id).level == 1, "no Coins, no level")
	gd.wallet["coins"] = 100000
	check(not gd.level_up(id) and gd.currency("coins") == 100000, "Coins but no Treats: no level, nothing spent")
	gd.wallet["treats"] = 100000
	for i in 40:
		gd.level_up(id)
	check(gd.beast(id).level == rules.level_cap(1), "levels stop at Form 1's cap (%d)" % gd.beast(id).level)
	check(gd.level_cost(id) == 0, "nothing to pay at the cap")
	check(gd.evolve_missing(id).size() == 2, "at the cap it still needs stars and Sunseeds: %s" % [gd.evolve_missing(id)])
	check(not gd.star_up(id), "no shards, no star")
	gd.beasts[id]["shards"] = rules.star_cost(1) + 3
	check(gd.star_up(id) and gd.beast(id).stars == 2 and gd.beast(id).shards == 3, "a star costs its shards")
	gd.wallet["sunseeds"] = gd.evolution.sunseed_cost[1] - 1
	check(not gd.evolve(id), "one Sunseed short: no evolution")
	gd.wallet["sunseeds"] = gd.evolution.sunseed_cost[1]
	var power_before: float = gd.beast_power(id)
	check(gd.evolve(id) and gd.beast(id).form == 2 and gd.currency("sunseeds") == 0, "evolves to Form 2, spending its Sunseeds")
	check(gd.level_cost(id) > 0, "Form 2 raises the level cap")
	check(power_before > 1.0, "levels and stars add damage (x%.2f)" % power_before)
	var saved: Dictionary = SaveGame.read(gd.save_path).data
	check(int(saved.beasts["ember_fox"].form) == 2 and int(saved.beasts["ember_fox"].level) == rules.level_cap(1), "it is saved at once")
	# Runs pay Coins and Treats per wave (a loss too), more on a first clear, plus Gems; never
	# Sunseeds or shards (owner 2026-12-05). Pay grows with the stage.
	var w1: WorldData = gd.worlds[0]
	var stage: StageData = w1.stages[4]
	gd.cleared.erase(stage.id)
	gd.wallet["sunseeds"] = 0
	var m := rules.stage_mult(4)
	var lost: Dictionary = gd.reward_run(false, 2, stage)
	check(lost.coins == roundi(2 * rules.coins_per_wave * m) and lost.treats == roundi(2 * rules.treats_per_wave * m) and lost.gems == 0, "a loss pays for the waves it cleared")
	var won: Dictionary = gd.reward_run(true, 5, stage)
	check(won.coins == roundi((5 * rules.coins_per_wave + rules.coins_win_bonus + rules.first_clear_coins) * m) and won.gems == rules.first_clear_gems[stage.boss_rank], "a first clear pays extra Coins and Gems (%s)" % [won])
	check(gd.currency("sunseeds") == 0, "stages never pay Sunseeds")
	gd.mark_cleared(stage.id)
	var again: Dictionary = gd.reward_run(true, 5, stage)
	check(again.gems == 0 and again.coins < won.coins, "a repeat clear pays less and no Gems")
	check(rules.run_pay(true, 5, 0, 0, false).coins == 100 and rules.run_pay(true, 5, 19, 0, false).coins == 157, "a win pays 100 Coins on 1-1 and 157 on 2-10 (onboarding.md 2.2)")
	check(gd.stage_index(w1.stages[0]) == 0 and gd.stage_index(gd.worlds[1].stages[9]) == 19 and gd.stage_index(gd.new_player.tutorial) == -1, "stage index: 1-1 is 0, 2-10 is 19, the tutorial is in no world")
	# A real run uses the saved form and power.
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.squad_ids = [id, &"jelly_slime", &"bolt_beetle"] as Array[StringName]
	run.run_seed = 5
	root.add_child(run)
	await process_frame
	var fox: CreatureData = gd.creatures[id]
	check(run.state.forms[0] == 2 and is_equal_approx(run.state.power[0], gd.beast_power(id)), "the run uses its saved form and power")
	var fresh := RunState.new(run.cfg, gd.creatures, 5, run.squad_ids)
	fresh.forms[0] = 2
	check(run.state.compute_damage(fox, 0) >= fresh.compute_damage(fox, 0), "a grown beast hits at least as hard")
	run.free()
	# The beast page: buttons do the actions; EVOLVE plays the moment.
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	gd.wallet["coins"] = 100000
	hub.open_beast(fox)
	var lv_before: int = gd.beast(id).level
	(hub.stack[-1].find_child("LevelUp", true, false) as Button).pressed.emit()
	check(gd.beast(id).level == lv_before + 1, "LEVEL UP on the page levels it")
	check((hub.find_child("Chip_coin", false, false).get_node("Value") as Label).text == str(gd.currency("coins")), "the Coins counter follows")
	gd.beasts[id]["level"] = rules.level_cap(2)
	gd.beasts[id]["stars"] = gd.evolution.star_gate[2]
	gd.wallet["sunseeds"] = gd.evolution.sunseed_cost[2]
	hub.pop()
	hub.open_beast(fox)
	(hub.stack[-1].find_child("Evolve", true, false) as Button).pressed.emit()
	check(gd.beast(id).form == 3 and hub.stack[-1] is EvolveMoment, "EVOLVE on the page evolves it and plays the moment")
	var moment: EvolveMoment = hub.stack[-1]
	moment._process(10.0)
	check(moment._revealed and moment._pic.texture == fox.art(3).icon(), "the moment ends on the new form")
	(moment.find_child("Ok", true, false) as Button).pressed.emit()
	check(not (hub.stack[-1] is EvolveMoment), "OK closes it")
	hub.free()
	gd.apply(keep)
	gd.save_now()
	return true


func current_scene_or_null() -> Node:
	return current_scene


## Two ticket kinds: Pull Tickets for the Standard Den, Limited Tickets for limited banners,
## traded for event currency (won runs pay it) within the event's cap; the Summon tab shows
## both with their icons; the standard banner's INFO lists its whole pool.
func test_ticket_kinds() -> bool:
	var gd: Node = root.get_node("GameData")
	var keep := (gd.capture() as Dictionary).duplicate(true)
	var was_preview: bool = gd.event_preview
	gd.event_preview = true
	var std: BannerData = gd.banners[&"standard"]
	var ev: EventData = gd.events.values()[0]
	var lim := ev.banner
	check(std.ticket.id == &"tickets" and lim.ticket.id == &"limited_tickets", "standard takes Pull Tickets, limited takes Limited Tickets")
	check(std.ticket.icon() != null and lim.ticket.icon() != null and std.ticket.icon() != lim.ticket.icon(), "each kind has its own icon")
	gd.wallet["tickets"] = 50
	gd.wallet["limited_tickets"] = 0
	check(gd.summon(lim, 1).is_empty() and gd.tickets() == 50, "Pull Tickets don't summon on a limited banner")
	gd.wallet["limited_tickets"] = 1
	check(gd.summon(lim, 1).size() == 1 and gd.tickets(&"limited_tickets") == 0 and gd.tickets() == 50, "a limited summon spends a Limited Ticket")
	# Event currency: won runs pay it; the exchange spends it within the cap.
	gd.wallet[String(ev.currency_id)] = 0
	gd.event_state.clear()
	check(gd.reward_event_win() == ev.tokens_per_win and gd.event_tokens(ev) == ev.tokens_per_win, "a won run during the event pays %s" % ev.currency_name)
	check(not gd.exchange_tickets(ev, 10) and gd.tickets(&"limited_tickets") == 0, "too few %s: nothing traded" % ev.currency_name)
	gd.wallet[String(ev.currency_id)] = ev.ticket_price * (ev.ticket_cap + 5)
	check(gd.exchange_tickets(ev, 10) and gd.tickets(&"limited_tickets") == 10 and gd.tickets_bought(ev) == 10
			and gd.event_tokens(ev) == ev.ticket_price * (ev.ticket_cap - 5), "trading spends %d each and gives Limited Tickets" % ev.ticket_price)
	check(not gd.exchange_tickets(ev, ev.ticket_cap - 9) and gd.exchange_tickets(ev, ev.ticket_cap - 10), "never past the event's cap")
	gd.load_game()
	check(gd.tickets_bought(ev) == ev.ticket_cap and gd.tickets(&"limited_tickets") == ev.ticket_cap, "trades are saved")
	# Screens.
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	var page: Control = hub.pages[&"summon"]
	var lc: Control = page.find_child("Chip_limited_tickets", true, false)
	check(page.find_child("Chip_tickets", true, false) != null and lc != null and (lc.get_node("Value") as Label).text == str(ev.ticket_cap),
			"the Summon tab shows both kinds with their icons")
	var lb: Control = page.find_child("Banner_%s" % lim.id, true, false)
	check((lb.find_child("Summon1", true, false) as Button).icon == lim.ticket.icon(), "a limited banner's buttons show the Limited Ticket")
	var den: Control = page.find_child("Banner_standard", true, false)
	(den.find_child("Info", true, false) as Button).pressed.emit()
	var pool: BannerPool = hub.stack[-1] if not hub.stack.is_empty() else null
	check(pool != null, "the Standard Den's INFO opens its pool")
	if pool:
		var want := 0
		for r in gd.pool_by_rarity(std):
			want += (gd.pool_by_rarity(std)[r] as Array).size()
		var tiles := pool.find_children("Beast_*", "Button", true, false)
		check(tiles.size() == want and want > 0, "every beast it can give is listed (%d)" % tiles.size())
		check(not tiles.any(func(t: Node) -> bool: return t.name == "Beast_%s" % ev.creature), "limited beasts are not in the standard pool")
		var top: Label = pool.find_child("Rarity3", true, false).find_child("Rate", true, false)
		check(top.text.begins_with("%.1f%%" % (std.base_rates[3] * 100.0)), "with the rates the roll uses (%s)" % top.text)
		(tiles[0] as Button).pressed.emit()
		check(hub.stack[-1] is BeastInfo, "a beast opens its info screen")
	hub.free()
	gd.event_preview = was_preview
	gd.apply(keep)
	gd.save_now()
	return true


## Limited banner showcase (docs/design/banner_showcase.md): honest timer, only existing forms,
## at most 3 flashes a second, stops when unseen, Reduce flashing saved.
func test_banner_showcase() -> bool:
	var gd := root.get_node("GameData")
	var ev: EventData = gd.events.values()[0]
	check(gd.today() == Time.get_date_string_from_system(true), "one clock: today is the UTC date")
	var end := ev.end_unix()
	check(Time.get_datetime_string_from_unix_time(end).begins_with("2027-01-05T00:00"), "the event ends the day after its last day, 00:00 UTC")
	check(ev.timer_text(end - 11 * 86400 - 4 * 3600, false) == ["Ends in 11d 04h", false], "timer: days and hours")
	check(ev.timer_text(end - 5 * 3600 - 12 * 60, false) == ["Ends in 5h 12m", true], "timer: under a day it is urgent")
	check(ev.timer_text(end + 10, false)[0] == "Ended", "timer: ended")
	check(ev.timer_text(0, true)[0] == "PREVIEW  15 Dec - 4 Jan", "outside its dates the chip says PREVIEW, never a countdown")
	var banner: BannerData = ev.banner
	var deer: CreatureData = gd.creatures[ev.creature]
	check(banner.showcase != null and deer.has_form_art(2) and deer.has_form_art(3), "Twinkle Night has its showcase and all three forms")
	var sc := BannerShowcase.make(banner.showcase, deer, Vector2(320, 244))
	root.add_child(sc)
	check(sc.beats.size() == banner.showcase.beats.size(), "every beat plays when every form has art")
	check(sc.beats.all(func(bt: ShowcaseBeat) -> bool: return bt.kind in ["intro", "evolve", "pose"])
			and sc.beats.filter(func(bt: ShowcaseBeat) -> bool: return bt.kind == "evolve").size() == 2,
			"the banner shows only the beast evolving (abilities are in the practice battle)")
	var seen := {}
	var dt := 1.0 / 60.0
	var steps := int((sc.loop_len + 2.0) / dt)  # + hit-stops
	var wrapped := false
	var all_flashes: Array[float] = []
	var clock := 0.0
	var known := 0
	for i in steps:
		var before := sc.t
		sc.step(dt)
		clock += dt
		if sc.flashes.size() > known:
			for k in range(known, sc.flashes.size()):
				all_flashes.append(clock)
		known = sc.flashes.size()
		if sc.t < before:
			wrapped = true
			known = 0
		seen[sc.form_at(sc.t)] = true
	check(seen.has(1) and seen.has(2) and seen.has(3), "the loop shows forms 1, 2 and 3")
	check(wrapped, "and starts again")
	var worst := 0
	for f in all_flashes:
		worst = maxi(worst, all_flashes.filter(func(g: float) -> bool: return g >= f and g < f + 1.0).size())
	check(all_flashes.size() >= 2 and worst <= 3, "at most 3 flashes in any second (%d flashes, worst %d)" % [all_flashes.size(), worst])
	sc.t = 5.0
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	sc._gui_input(tap)
	check(sc.t == 0.0, "a tap replays from the start")
	sc.jump_to_form(3)
	check(sc.form_at(sc.t + 2.0) == 3, "a pip jumps to its form")
	sc.uncovered = func() -> bool: return false
	check(not sc.active(), "covered by a pushed screen: it stops")
	sc.free()
	# A beast with only Form 1 art: the evolve beats are skipped and pips 2-3 stay dark.
	var plain := deer.duplicate() as CreatureData
	plain.evolutions = []
	var sc2 := BannerShowcase.make(banner.showcase, plain, Vector2(320, 244))
	check(sc2.beats.all(func(b: ShowcaseBeat) -> bool: return b.form == 1), "no Form 2/3 art: no evolution is shown")
	check((sc2.find_child("Pip2", true, false) as Button).disabled, "and its pips stay dark")
	sc2.free()
	# On the Summon tab.
	var was_preview: bool = gd.event_preview
	gd.event_preview = true
	var hub: Node = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	var page: Control = hub.pages[&"summon"]
	var block: Control = page.find_child("Banner_%s" % banner.id, true, false)
	check(block != null and block.find_child("Showcase", true, false) is BannerShowcase, "the limited banner plays its showcase")
	var timer: Label = block.find_child("Timer", true, false) if block else null
	var expect: String = ev.timer_text(int(Time.get_unix_time_from_system()), gd.event_is_preview(ev))[0]
	check(timer != null and timer.text == expect, "with its timer (%s)" % expect)
	check(block != null and block.find_child("LimitedBadge", true, false) != null and block.find_child("BannerName", true, false) != null, "its painted name and LIMITED badge")
	var bfeat: Button = block.find_child("Featured", true, false)
	check(bfeat != null, "the limited banner has a FEATURED button")
	if bfeat:
		bfeat.pressed.emit()
		check(not hub.stack.is_empty() and hub.stack[-1] is BeastInfo and (hub.stack[-1] as BeastInfo).creature == deer, "it opens the featured beast's info")
		hub.pop()
	var binfo: Button = block.find_child("Info", true, false)
	check(binfo != null and bfeat != null and bfeat.position.x + bfeat.size.x <= binfo.position.x, "INFO sits next to it")
	if binfo:
		binfo.pressed.emit()
		var bp: BannerPool = hub.stack[-1] if not hub.stack.is_empty() else null
		check(bp != null and bp.banner == banner, "INFO lists what the limited banner can give")
		check(bp != null and bp.find_child("Beast_%s" % deer.id, true, false) != null and bp.find_child("FeaturedNote", true, false) != null,
				"with the featured beast marked and its share")
		hub.pop()
	var sc_on: BannerShowcase = block.find_child("Showcase", true, false)
	sc_on._caption.text = "STRING OF LIGHTS"
	sc_on._caption_box.size = Vector2.ZERO
	await process_frame
	var beast_left: float = sc_on.data.home.x * sc_on.size.x - 30.0
	check(sc_on._caption_box.position.x + sc_on._caption_box.size.x < beast_left, "the caption tag stays clear of the beast (%.0f < %.0f)" % [
			sc_on._caption_box.position.x + sc_on._caption_box.size.x, beast_left])
	hub.open_settings()
	var flash: Button = hub.stack[0].find_child("Flashing", true, false)
	var was_flash: bool = gd.reduce_flashing
	flash.pressed.emit()
	check(gd.reduce_flashing != was_flash and gd.capture()["settings"]["reduce_flashing"] == gd.reduce_flashing, "Reduce flashing is a saved setting")
	gd.reduce_flashing = was_flash
	hub.free()
	gd.event_preview = was_preview
	return true


## Energy, stage and world locks, feature unlocks, the login gift, story teams and the v1 -> v2
## save migration (docs/design/onboarding.md).
func test_onboarding_rules() -> bool:
	var RUN_SCRIPT: GDScript = load("res://scenes/run/run.gd")
	var gd: Node = root.get_node("GameData")
	var keep := (gd.capture() as Dictionary).duplicate(true)
	var w1: WorldData = gd.worlds[0]
	var w2: WorldData = gd.worlds[1]
	var er: EnergyRules = gd.energy_rules
	var per := int(er.regen_minutes * 60.0)
	# Energy: refills one point per regen period up to the cap; the clock waits when full.
	gd.energy = {"value": 2, "last_refill": 1000, "run_open": "", "run_cost": 0}
	gd.refresh_energy(1000 + per * 3 + 5)
	check(int(gd.energy.value) == 5 and int(gd.energy.last_refill) == 1000 + per * 3, "energy refills one point per %d min" % int(er.regen_minutes))
	gd.refresh_energy(1000 + per * 100)
	check(int(gd.energy.value) == er.max_energy, "and stops at the cap")
	# World 1 first clears and the tutorial are free; replays and World 2 cost energy.
	gd.cleared.clear()
	check(gd.run_cost(w1.stages[0]) == 0 and gd.run_cost(gd.new_player.tutorial) == 0, "World 1 first clears and the tutorial cost no energy")
	gd.cleared[w1.stages[0].id] = true
	check(gd.run_cost(w1.stages[0]) == er.run_cost and gd.run_cost(w2.stages[0]) == er.run_cost, "replays and World 2 cost energy")
	gd.energy["value"] = er.max_energy
	gd.energy["last_refill"] = SaveGame.now()
	check(gd.start_run(w2.stages[0]) and int(gd.energy.value) == er.max_energy - er.run_cost, "starting a run pays for it")
	gd.end_run(false)
	check(int(gd.energy.value) == er.max_energy and String(gd.energy.run_open) == "", "a loss gives the energy back")
	gd.start_run(w2.stages[0])
	gd.end_run(true)
	check(int(gd.energy.value) == er.max_energy - er.run_cost, "a win keeps it spent")
	gd.energy["value"] = 0
	check(not gd.start_run(w2.stages[0]) and gd.energy_wait() > 0, "no energy: no run, and the wait is known")
	# Locks: the tutorial opens World 1, each stage opens the next, 1-10 opens World 2.
	gd.cleared.clear()
	check(not gd.world_open(w1) and not gd.stage_open(w1.stages[0]), "before the tutorial the stage map is shut")
	gd.cleared[gd.new_player.tutorial.id] = true
	check(gd.stage_open(w1.stages[0]) and not gd.stage_open(w1.stages[1]), "the tutorial opens 1-1 only")
	gd.cleared[w1.stages[0].id] = true
	check(gd.stage_open(w1.stages[1]) and not gd.world_open(w2), "clearing 1-1 opens 1-2, World 2 stays shut")
	for st in w1.stages:
		gd.cleared[st.id] = true
	check(gd.world_open(w2) and gd.stage_open(w2.stages[0]) and not gd.stage_open(w2.stages[1]), "clearing 1-10 opens World 2 at 2-1")
	# Recommended levels never fall and every stage has one.
	var last := 0
	var rising := true
	for w in gd.worlds:
		for st in w.stages:
			rising = rising and st.rec_level >= maxi(last, 1)
			last = st.rec_level
	check(rising and last >= 20, "every stage has a recommended level and it never falls (%d at the end)" % last)
	# Feature unlocks read one rule for the lock and its text.
	gd.cleared.clear()
	check(not gd.is_unlocked(&"summon") and gd.unlock_text(&"summon") == "Clear 1-5 Brood Hollow to unlock Summon", "Summon is locked with its reason")
	check(not gd.is_unlocked(&"event") and gd.unlock_text(&"event").begins_with("Clear 2-10"), "the event waits for World 2")
	check(gd.is_unlocked(&"settings"), "a feature with no rule is open")
	gd.cleared[&"w1_s5"] = true
	check(gd.is_unlocked(&"summon") and gd.unlocked_by(&"w1_s5").has(&"summon"), "clearing 1-5 unlocks Summon")
	# Story teams: Dewdrop guests at 1-1 and joins; Sparkbug guests at 1-5.
	var t11: Array[StringName] = RUN_SCRIPT.stage_team(w1.stages[0], [&"ember_fox", &"jelly_slime", &"bolt_beetle"] as Array[StringName])
	check(t11 == ([&"ember_fox", &"jelly_slime"] as Array[StringName]), "1-1: Emberkit with Dewdrop as guest (%s)" % [t11])
	var t15: Array[StringName] = RUN_SCRIPT.stage_team(w1.stages[4], [&"ember_fox", &"jelly_slime", &"zipwing"] as Array[StringName])
	check(t15 == ([&"ember_fox", &"jelly_slime", &"bolt_beetle"] as Array[StringName]), "1-5: Sparkbug fights in the last slot (%s)" % [t15])
	var t12: Array[StringName] = RUN_SCRIPT.stage_team(w1.stages[1], [&"ember_fox", &"jelly_slime", &"zipwing"] as Array[StringName])
	check(t12.size() == 2, "1-2 to 1-4 field two beasts")
	gd.beasts.erase(&"jelly_slime")
	gd.beasts.erase(&"bolt_beetle")
	gd.mark_cleared(w1.stages[0].id)
	check(gd.beasts.has(&"jelly_slime"), "clearing 1-1 gives Dewdrop for good")
	var pre := PreBattle.make(w1.stages[4], w1, gd.creatures, {}, func(_t: Array[StringName]) -> void: pass, func() -> void: pass,
			[] as Array[StringName], [&"ember_fox", &"jelly_slime"] as Array[StringName])
	root.add_child(pre)
	await process_frame
	check(pre.pick_count() == 2 and pre.find_child("Guest", true, false) != null, "pre-battle locks the guest in the last slot")
	check((pre.find_child("RecLevel", true, false) as Label).text.contains("Recommended Lv 5"), "and shows the recommended level")
	pre.free()
	# Login gift: one a day in order; shards for a beast not met yet wait for it.
	gd.login = {"day": 0, "last": ""}
	gd.wallet["sunseeds"] = 0
	check(gd.login_claimable("2026-12-05"), "day 1's gift is ready")
	gd.claim_login("2026-12-05")
	check(gd.currency("sunseeds") == 10 and not gd.login_claimable("2026-12-05"), "it gives Sunseeds and only once a day")
	check(gd.login_claimable("2026-12-06"), "the next day brings the next gift")
	gd.claim_login("2026-12-06")
	gd.claim_login("2026-12-07")
	check(gd.currency("shards:bolt_beetle") == 10, "Sparkbug's shards wait until it joins")
	gd.grant_beast(&"bolt_beetle")
	check(int(gd.beast(&"bolt_beetle").shards) == 10 and gd.currency("shards:bolt_beetle") == 0, "and are its own when it joins")
	# v1 saves keep all three starters and skip the story.
	var old := {"version": 1, "beasts": {"ember_fox": {"level": 4}}, "stages": {"cleared": ["w1_s1"]}}
	var up := SaveGame.migrate(old)
	check(int(up.version) == SaveGame.VERSION and (up.beasts as Dictionary).has("bolt_beetle") and (up.stages.cleared as Array).has("w1_t"), "a v1 save keeps the three starters and skips the tutorial")
	check(int(up.beasts.ember_fox.level) == 4 and (up.onboarding.stories as Array).has("intro"), "keeps its levels and has seen the stories")
	gd.apply(keep)
	gd.save_now()
	return true


## The tutorial run (w1_t): a coach shows the drag until two launches, then points at the first
## upgrade card once; other stages have no coach.
func test_tutorial_coach() -> bool:
	var gd: Node = root.get_node("GameData")
	var keep_stage: StageData = gd.current_stage
	gd.current_stage = gd.new_player.tutorial
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.run_seed = 3
	root.add_child(run)
	await process_frame
	await process_frame
	var coach: TutorialCoach = run._hud.find_child("*", true, false) as TutorialCoach
	for c in run._hud.get_children():
		if c is TutorialCoach:
			coach = c
	check(coach != null and coach._hint.visible and coach.learning(), "the tutorial shows how to drag")
	check(run.state.squad.size() == 1 and run.state.squad[0].id == &"ember_fox", "Emberkit fights the tutorial alone")
	run.state.stats.shots = 2
	await process_frame
	check(not coach._hint.visible, "the drag hint goes after two launches")
	run._show_upgrades()
	await process_frame
	await process_frame
	check(coach._hint.visible and Guide.find_target(run._hud, "Upgrade0") != null, "the first upgrade pick is pointed at")
	(Guide.find_target(run._hud, "Upgrade0") as Button).pressed.emit()
	await process_frame
	await process_frame
	check(not coach._hint.visible, "and only the first time")
	run.free()
	gd.current_stage = gd.world.stages[0]
	var plain: Node = load("res://scenes/run/run.tscn").instantiate()
	root.add_child(plain)
	await process_frame
	check(not plain._hud.get_children().any(func(c: Node) -> bool: return c is TutorialCoach), "other stages have no coach")
	plain.free()
	gd.current_stage = keep_stage
	return true


## Comic scenes (onboarding.md 3.2): taps reveal panels and turn pages, the end is saved, SKIP
## and back end it, a stage's scene plays once before its pre-battle, Settings replays it.
func test_story() -> bool:
	var gd: Node = root.get_node("GameData")
	var keep := (gd.capture() as Dictionary).duplicate(true)
	var intro: StoryData = gd.new_player.intro
	check(intro != null and intro.pages().size() == 2 and gd.world.stages[0].story_before != null and gd.world.stages[4].story_before != null, "the intro, 1-1 and 1-5 have comic scenes")
	for st: StoryData in [intro, gd.world.stages[0].story_before, gd.world.stages[4].story_before]:
		for p: StoryPanel in st.panels:
			check(p.caption != "" or p.speech != "", "%s: every panel says something" % st.id)
			check(p.speaker == &"" or gd.creatures.has(p.speaker), "%s: speakers are beasts" % st.id)
	gd.onboarding["stories"] = []
	var hub: Control = load("res://scenes/meta/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	hub.play_story(intro)
	await process_frame
	var v: StoryView = hub.find_child("Story", false, false)
	check(v._page_node.get_child_count() == 1, "the first panel shows")
	var ended := [false]
	v.finished.connect(func() -> void: ended[0] = true)
	var taps := 0
	while not ended[0] and taps < 20:
		v.advance()
		taps += 1
	check(ended[0] and taps == intro.panels.size(), "each tap shows a panel or turns the page, then it ends")
	check(gd.seen("stories", &"intro"), "a finished scene is saved")
	await process_frame
	hub.play_story(gd.world.stages[0].story_before)
	await process_frame
	var v2: StoryView = hub.find_child("Story", false, false)
	v2.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check(gd.seen("stories", &"trapped") and not is_instance_valid(v2), "back skips a scene")
	gd.onboarding["stories"] = ["intro", "trapped"]
	hub.open_prebattle(gd.world.stages[4])
	await process_frame
	var story: Node = hub.find_child("Story", false, false)
	check(story is StoryView and hub.stack.is_empty(), "1-5's scene plays before its pre-battle the first time")
	(story as StoryView).end()
	await process_frame
	await process_frame
	check(hub.stack.size() == 1 and hub.stack[0] is PreBattle, "then the pre-battle opens")
	hub.pop()
	hub.open_prebattle(gd.world.stages[4])
	await process_frame
	check(hub.find_child("Story", false, false) == null and hub.stack.size() == 1, "and never again")
	hub.pop()
	hub.open_story_list()
	check(hub.stack[0].find_child("Story_brood", true, false) != null and hub.stack[0].find_child("Story_intro", true, false) != null, "Settings > Story lists the scenes seen")
	hub.free()
	gd.apply(keep)
	gd.save_now()
	return true


## Guides (onboarding.md 3.3): the level-up guide walks Beasts tab -> Emberkit -> LEVEL UP, is
## saved when done, back ends one, and the event stays shut until World 2 is cleared.
func test_guides() -> bool:
	var gd: Node = root.get_node("GameData")
	var keep := (gd.capture() as Dictionary).duplicate(true)
	gd.onboarding["guides"] = []
	gd.cleared.erase(&"w2_s10")
	gd.wallet["coins"] = 999
	gd.wallet["treats"] = 99
	var lv0 := int(gd.beast(&"ember_fox").get("level", 1))
	var hub: Control = load("res://scenes/meta/hub.tscn").instantiate()
	# The hub is a phone screen (portrait 360x640); the PC build is landscape, so it gets its own.
	var phone := SubViewport.new()
	phone.size = Vector2i(360, 640)
	root.add_child(phone)
	phone.add_child(hub)
	await process_frame
	await process_frame
	check(hub.event == null and hub.find_child("Banner_christmas*", true, false) == null, "no event or limited banner before 2-10 is cleared")
	check(hub.guide != null and hub.guide.data.id == &"level_up", "the level-up guide starts on the hub once Beasts is open")
	var g: Guide = hub.guide
	for i in 3:
		await process_frame
	check(g._shades[0].size.y > 0.0 and g._arrow.visible, "it dims the screen and points at the target")
	(Guide.find_target(hub, "Tab_beasts") as Button).pressed.emit()
	await process_frame
	await process_frame
	check(g.step == 1, "tapping BEASTS moves to the next step")
	(Guide.find_target(hub, "Beasts/ember_fox") as Button).pressed.emit()
	await process_frame
	await process_frame
	check(g.step == 2 and hub.stack.size() == 1, "tapping Emberkit opens its page")
	(Guide.find_target(hub, "LevelUp") as Button).pressed.emit()
	await process_frame
	await process_frame
	check(g.step == 3 and int(gd.beast(&"ember_fox").level) == lv0 + 1, "LEVEL UP works inside the guide")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = false
	g._on_shade_input(click)
	await process_frame
	await process_frame
	check(gd.seen("guides", &"level_up") and hub.guide == null, "the last tap finishes it and it is saved")
	hub.pop()
	await process_frame
	await process_frame
	check(hub.guide != null and hub.guide.data.id == &"summon", "the next open guide (summon) follows on a clear hub")
	hub.guide.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check(gd.seen("guides", &"summon") and hub.guide == null, "back ends a guide, and it is not shown again")
	phone.free()
	gd.apply(keep)
	gd.save_now()
	return true

