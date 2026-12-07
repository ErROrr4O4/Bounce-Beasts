## Headless test runner. Exit code is non-zero if any check fails.
##   godot --headless --path . --import
##   godot --headless --path . --script res://tests/test_runner.gd
extends SceneTree

const TESTS := [
	"test_save_system",
	"test_pc_build",
	"test_pc_layout",
	"test_mouse_aim_and_launch",
	"test_flight_look",
	"test_danger_zone",
	"test_title",
	"test_results_screen",
	"test_pause_menu",
	"test_monster_entrance",
	"test_fx_sheets",
	"test_monster_art",
	"test_creatures_load",
	"test_boot_scene_loads",
	"test_run_config_valid",
	"test_damage_formula",
	"test_run_scene_spawns_and_launches",
	"test_juice_returns_to_rest",
	"test_creature_art_and_sfx",
	"test_pose_animations",
	"test_evolution_forms",
	"test_fence_bounce",
	"test_skills",
	"test_combo_badge",
	"test_control_limit",
	"test_form_trails",
	"test_wave_mix",
	"test_monster_behaviours",
	"test_text_fits_font",
	"test_world_theme",
	"test_moving_battle",
	"test_decimal_damage",
	"test_fire_spread_flag",
	"test_auto_launch_and_aim",
	"test_boss_park_and_rage",
	"test_elites",
	"test_monsters_seek_heart",
	"test_fire_roster",
	"test_save_v3",
	"test_valor",
	"test_tree_data",
	"test_tree_buying",
	"test_tree_effects",
	"test_challenges",
	"test_ember_ward",
	"test_tree_layout",
	"test_time_limit",
	"test_tree_screen",
]

const RUN_SCENE := "res://scenes/run/run.tscn"
const TEST_SAVE := "user://test_save.json"
## Loaded at run time: the screen uses the GameData autoload, unknown when this script compiles.
const TREE_SCREEN := "res://scenes/chapter/tree_screen.gd"

var passed := 0
var failed := 0
var data: Node


func _initialize() -> void:
	data = load("res://systems/game_data.gd").new()
	# Tests play on their own save, never the player's.
	var gd: Node = root.get_node("GameData")
	gd.save_path = TEST_SAVE
	SaveGame.erase(TEST_SAVE)
	gd.load_game()
	for t: String in TESTS:
		var ok: Variant = await call(t)
		if ok != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	data.free()
	SaveGame.erase(TEST_SAVE)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func _run(seed_value := 3, wave := 0) -> Node:
	var run: Node = load(RUN_SCENE).instantiate()
	run.run_seed = seed_value
	run.start_wave = wave
	root.add_child(run)
	await physics_frame
	return run


## A run with every monster cleared and no more spawning, for tests that place their own.
func _empty_run(seed_value := 11) -> Node:
	var run: Node = await _run(seed_value)
	for m in run.monsters():
		m.free()
	run.spawned = 999
	return run


func _monster_at(run: Node, pos: Vector2) -> Enemy:
	var m: Enemy = run._spawn_monster(false)
	m.position = pos
	m._base_x = pos.x
	m.rush_until_y = -INF
	m.wobble = 0.0
	return m


func _new_state(seed_value := 5) -> RunState:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	return RunState.new(cfg, data.creatures[cfg.beast], seed_value)


func test_creatures_load() -> bool:
	# One hero per world (pivot brief): Fire is Emberhorn; the old roster lives on `mobile`.
	check(data.creatures.size() == 1 and data.creatures.has(&"emberhorn"), "only the world's beast loads (%s)" % [data.creatures.keys()])
	for c: CreatureData in data.creatures.values():
		check(c.display_name != "" and c.on_hit_ability != &"", "%s has a name and an on-hit ability" % c.id)
	return true


func test_boot_scene_loads() -> bool:
	var scene: PackedScene = load("res://scenes/boot/boot.tscn")
	check(scene != null and scene.can_instantiate(), "boot scene loads")
	return true


func test_run_config_valid() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	check(cfg.waves.size() >= 3, "run has at least 3 waves")
	check(cfg.waves[-1].boss, "last wave is a boss wave")
	check(data.creatures.has(cfg.beast), "the run's beast %s exists" % cfg.beast)
	check(cfg.biome != null and cfg.biome.id == &"fire", "the run takes place in the Fire world")
	check(cfg.wave_break > 0.0, "a short breath between waves, from data")
	return true


func test_damage_formula() -> bool:
	var r := _new_state()
	var c := r.beast
	var no_combo := r.compute_damage(0)
	check(no_combo == c.base_damage + c.form_damage_bonus(r.form), "no combo = base damage")
	check(r.compute_damage(10) > no_combo, "combo raises damage")
	check(r.compute_damage(0, 0.001) >= 0.1, "damage is at least 0.1")
	r.modifiers[&"damage_bonus"] = 1.0
	check(r.compute_damage(0) == no_combo + 1, "a tree bonus adds to the base")
	return true


## The PC build (owner 2026-12-07): mouse and keyboard, no touch emulation, no phone back button,
## Windows and Linux builds, no phone screens or event code left.
func test_pc_build() -> bool:
	check(not ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse"), "mouse clicks are not turned into touches")
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK, "export presets load")
	var platforms: Array[String] = []
	for s in presets.get_sections():
		if presets.has_section_key(s, "platform"):
			platforms.append(presets.get_value(s, "platform"))
	check(platforms.has("Windows Desktop") and platforms.has("Linux"), "Windows and Linux builds are set up (%s)" % [platforms])
	var files: Array[String] = []
	_collect_files("res://scenes", files)
	_collect_files("res://systems", files)
	var phone := ["InputEventScreenTouch", "InputEventScreenDrag", "NOTIFICATION_WM_GO_BACK_REQUEST", "active_event", "UiSkin"]
	for path in files:
		if not path.ends_with(".gd"):
			continue
		var src := FileAccess.get_file_as_string(path)
		for word in phone:
			check(not src.contains(word), "%s has no phone leftover %s" % [path.get_file(), word])
	for dir in ["res://scenes/meta", "res://data/banners", "res://data/events", "res://data/stages", "res://data/upgrades"]:
		check(not DirAccess.dir_exists_absolute(dir), "%s is gone" % dir)
	return true


func test_pc_layout() -> bool:
	var run: Node = load(RUN_SCENE).instantiate()
	run.run_seed = 4
	root.add_child(run)
	for i in 90:
		await physics_frame
		if not run.monsters().is_empty():
			break
	check(run.view == Vector2(640, 360), "the run sees the 640x360 landscape screen (%s)" % run.view)
	check(run.arena == Rect2(Vector2.ZERO, run.view), "the arena fills the screen, no HUD boards (%s)" % run.arena)
	var w: Ward = run.ward
	var mid: float = w.y_at(w.cx)
	check(is_equal_approx(mid, run.defend_y) and mid < run.launcher.y, "the ward peaks above the core (%s vs launcher %s)" % [mid, run.launcher.y])
	check(w.y_at(run.arena.position.x + 20) > mid + 30.0, "the ward curves down toward the walls")
	check(w.crossed(Vector2(w.cx, mid + 1)) and not w.crossed(Vector2(w.cx, mid - 1)), "crossing the ward is checked on the arc")
	check(w.normal_at(w.cx).is_equal_approx(Vector2.UP) and w.normal_at(run.arena.end.x - 30).x > 0.3, "the arc's normal points up and outward")
	var pause: Button = run._pause_button
	check(pause.position.x > run.view.x - 40 and pause.position.y < 10 and pause.size.x <= 24, "a small pause button in the top-right corner")
	check(run._wave_label.get_parent() == run._hud, "the wave text has no box behind it")
	check(run._wave_label.text == "WAVE 1", "the wave text says only which wave (%s)" % run._wave_label.text)
	# No wave meter or countdown (owner 2026-12-07): the player never sees when the next wave comes.
	check(not ("_wave_bar" in run), "no wave progress meter")
	var digits := RegEx.create_from_string("\\d")
	for l in run._hud.find_children("*", "Label", true, false):
		if l != run._wave_label and l != run._valor_label and l.visible and not l.get_parent() is HudBar:
			check(digits.search((l as Label).text) == null, "no countdown or wave number in %s (%s)" % [l.name, (l as Label).text])
	var bar: HudBar = run._hp_bar
	check(bar.name == "HeartBar" and bar.get_global_rect().position.y > run.view.y * 0.8, "the Heart's HP sits bottom left")
	var m: Enemy = run.monsters()[0] if not run.monsters().is_empty() else null
	check(m != null, "a monster has spawned")
	check(m != null and m.art_scale == run.cfg.monster_size and m.rush_until_y == -INF, "early monsters are smaller and march in without a rush")
	run.free()
	return true


## Mouse: press, drag and release launches the beast where the player aimed; it can't be
## launched again until it is home; Esc pauses.
func test_mouse_aim_and_launch() -> bool:
	var run: Node = await _run(6)
	check(run.beast_ready, "the beast waits at the launcher")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = run.launcher + Vector2(80, -160)
	run._unhandled_input(press)
	check(run.aiming, "a left press starts aiming")
	var move := InputEventMouseMotion.new()
	move.position = run.launcher + Vector2(-80, -160)
	run._unhandled_input(move)
	check(run.aim_dir.x < 0.0, "moving the mouse turns the aim (%s)" % run.aim_dir)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.position = move.position
	run._unhandled_input(release)
	check(not run.aiming and run.state.stats.shots == 1 and not run.beast_ready, "releasing launches the beast")
	check(run._balls.get_child_count() == 1, "one beast is in flight")
	run._unhandled_input(press)
	run._unhandled_input(release)
	check(run.state.stats.shots == 1, "no second launch while it is out")
	# Slingshot: pulling back below the launcher fires the other way.
	run._update_aim(run.launcher + Vector2(40, 20))
	check(run.aim_dir.x < 0.0 and run.aim_dir.y < 0.0, "pulling back below the launcher aims up and away (%s)" % run.aim_dir)
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	run._unhandled_input(esc)
	check(run.paused, "Esc pauses")
	run.resume()
	run.free()
	return true


func test_run_scene_spawns_and_launches() -> bool:
	var run: Node = await _run(3)
	for i in 150:
		await physics_frame
	check(run.monsters().size() > 0, "monsters spawn (%d)" % run.monsters().size())
	run.aim_dir = Vector2(0.3, -1).normalized()
	run.launch()
	await physics_frame
	var ball: CreatureBall = run._balls.get_child(0)
	var start: Vector2 = ball.position
	for i in 10:
		await physics_frame
	check(ball.position.y < start.y, "the beast flies upward")
	check(is_equal_approx(ball.velocity.length(), ball.speed), "it keeps a constant speed")
	ball.finish()
	for i in roundi(run.cfg.return_cooldown * 60.0) + 5:
		await physics_frame
	check(run.beast_ready, "back home, it is ready again after its cooldown")
	run.free()
	return true


## Overlapping hit-stops restore time to 1.0; shake trauma decays to zero and the camera
## re-centres; the enemy squash tween ends at exactly scale 1.
func test_juice_returns_to_rest() -> bool:
	var feel: FeelConfig = load("res://data/run/feel.tres")
	check(feel.boss_kill_stop <= 0.15, "hit-stop stays under 0.15 s")
	var cam := Juice.new()
	cam.setup(feel, Vector2(320, 180), root)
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
	var c: CreatureData = data.creatures[&"emberhorn"]
	check(c.sprite != null and c.sprite.get_size() == Vector2(48, 48), "the beast's sprite is 48x48")
	check(c.ready_icon() != null and c.ready_icon() != c.icon(), "it has its own ready pose")
	for n: StringName in Sfx.NAMES:
		check(load("res://assets/audio/sfx/%s.wav" % n) is AudioStream, "sound %s loads" % n)
	return true


## The beast in flight: drawn bigger than its hit circle, leaving its trail; combo milestones
## shout, a boss KO flashes and slows time, and a boss breaking through ends the attempt.
func test_flight_look() -> bool:
	var run: Node = await _run(3)
	var f: FeelConfig = run.cfg.feel
	check(f.flight_art_scale > 1.0, "the beast is drawn bigger in flight")
	var c: CreatureData = run.state.beast
	var b: CreatureBall = run._spawn_ball(run.launcher, Vector2.UP)
	var shape: CircleShape2D = null
	for ch in b.get_children():
		if ch is CollisionShape2D:
			shape = (ch as CollisionShape2D).shape
	check(shape != null and is_equal_approx(shape.radius, run.cfg.creature_radius * c.form_radius_scale(run.state.form)), "the hit circle is unchanged by the bigger look")
	for i in 4:
		b.position += Vector2(0, -10)
		b._process(0.016)
	check(b._trail.size() >= 3, "it leaves a trail as it moves")
	check(c.trail != null and c.trail.ribbon == "flame", "Emberhorn's trail is flame")
	b.free()
	var tiers: PackedInt32Array = run.cfg.combo_tiers
	run._show_combo(tiers[f.combo_shout_tier])
	check(run._hud.find_child("Shout", true, false) != null, "a big combo milestone shouts in the arena")
	run._boss_ko()
	check(run._hud.find_child("KoFlash", true, false) != null and Engine.time_scale < 1.0, "a boss KO flashes and slows time")
	await create_timer(f.boss_ko_slowmo + 0.1, true, false, true).timeout
	check(is_equal_approx(Engine.time_scale, 1.0), "time comes back to normal after the KO")
	run.free()
	var run2: Node = await _run(3, _boss_wave(run2_cfg()))
	var boss: Enemy = null
	for i in 900:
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
	var run: Node = await _empty_run(3)
	run._process(0.016)
	check(run.danger == 0.0, "no glow with no monsters (%.2f)" % run.danger)
	var m: Enemy = run._spawn_monster(false, null, Vector2(320, run.heart_pos.y - run.cfg.feel.danger_warn - 80))
	await process_frame
	run._process(0.016)
	check(run.danger == 0.0, "a far monster leaves the Heart calm (%.2f)" % run.danger)
	m.position = run.heart_pos + Vector2(0, -(m.radius + run.cfg.heart_radius + 1.0))
	run._process(0.016)
	check(run.danger > 0.85, "a monster at the Heart makes it glow (%.2f)" % run.danger)
	var hp: int = run.state.hp
	run._on_monster_reached(m)
	check(run.danger_flash > 0.0 and run.state.hp == hp - m.attack, "a monster reaching the Heart flashes and hurts it")
	check(run._hp_bar.value < 1.0, "the Heart bar drops")
	run._process(run.cfg.feel.danger_flash_time + 0.1)
	check(run.danger_flash == 0.0, "the flash fades")
	run.free()
	return true


## The title shows the painted scene and drawn logo, never Christmas art, and a click or Enter
## anywhere starts.
func test_title() -> bool:
	var boot: Node = load("res://scenes/boot/boot.tscn").instantiate()
	root.add_child(boot)
	await process_frame
	var title: TitleData = boot.data
	check(title.resource_path == "res://data/title/title.tres", "the title is the normal one")
	check(title.backdrop != null and title.logo != null, "the title has its painted scene and drawn logo")
	check(boot.find_child("LogoArt", true, false) != null, "the logo is the drawn art")
	var plate: Control = boot.find_child("TapToStart", true, false)
	var logo: Control = boot.find_child("Logo", true, false)
	var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
	check(plate != null and screen.encloses(plate.get_global_rect()), "CLICK TO START sits on screen")
	check(plate != null and (plate.get_child(0) as Label).text == "CLICK TO START", "it says click, not tap")
	check(logo != null and screen.grow(8).encloses(logo.get_global_rect()), "the logo sits on screen")
	check(not logo.get_global_rect().intersects(plate.get_global_rect()), "the logo and CLICK TO START do not overlap")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(320, 300)
	boot._gui_input(click)
	check(boot.started and boot.find_child("Fade", true, false) != null, "a click anywhere starts the game")
	boot._gui_input(click)
	check(boot.find_children("Fade", "", true, false).size() == 1, "a second click does not start twice")
	boot.free()
	return true


## Results (prototype §4): won or lost, the wave reached, RETRY and TITLE; no rewards yet.
func test_results_screen() -> bool:
	var run: Node = await _run(8)
	var got := [null]
	run.run_ended.connect(func(w: bool, s: Dictionary) -> void: got[0] = [w, s])
	run._game_over(false)
	check(got[0] != null and got[0][0] == false and got[0][1].wave == 1, "the attempt ends in defeat on wave 1")
	var res: Node = run._hud.find_child("Results", true, false)
	check(res != null, "the results show")
	check(res and res.find_child("Retry", true, false) is Button and res.find_child("Title", true, false) is Button, "RETRY and TITLE")
	check(res and (res.find_child("WaveReached", true, false) as Label).text.contains("1 of %d" % run.cfg.waves.size()), "it says the wave reached")
	check(not run._pause_button.visible, "no pause button over the results")
	run._game_over(true)
	check(got[0][0] == false, "an attempt ends once")
	var panel := (res as Control).get_global_rect() if res else Rect2()
	check(Rect2(Vector2.ZERO, run.view).encloses(panel), "the results panel fits the screen (%s)" % panel)
	run.free()
	return true


## Pause freezes monsters and timers, the HUD still works, resume carries on, losing focus pauses,
## and bot runs never pause.
func test_pause_menu() -> bool:
	var run: Node = await _run(7)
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
	run.resume()
	check(not run.paused and not paused and run._overlay == null, "resume closes the menu")
	for i in 20:
		await physics_frame
	check(m.position.y > y, "monsters march again after resume")
	run._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(run.paused, "losing focus pauses")
	run._confirm("Quit to the title?", "Quit", func() -> void: pass)
	check(run.confirming and run.paused, "quit asks first and the attempt stays paused")
	run._show_pause_menu()
	check(not run.confirming and run.paused and run._overlay != null, "cancel returns to the pause menu")
	run.resume()
	check(not paused and Engine.time_scale == 1.0, "resume restores time")
	run.free()
	var botrun: Node = load(RUN_SCENE).instantiate()
	botrun.bot = true
	root.add_child(botrun)
	await physics_frame
	botrun._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not botrun.paused and not paused and not botrun._pause_button.visible, "bot runs never pause")
	botrun.free()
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


## Effect sheets match their data, every monster has a death effect, and an FxSprite frees
## itself when it ends.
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
	check(cfg.burn_fx != null and cfg.spread_fx != null, "burning and fire spread have effects")
	check(cfg.burn_fx.loop and cfg.burn_fx.frame_at(cfg.burn_fx.length() + 0.01) == 0, "burning loops back to its first frame")
	check(cfg.spread_fx.frame_at(99.0) == cfg.spread_fx.frames - 1, "a one-shot holds its last frame")
	var s := FxSprite.spawn(root, load("res://data/fx/monster_poof.tres"), Vector2.ZERO)
	s._process(s.fx.length() + 0.01)
	check(s.is_queued_for_deletion(), "an effect frees itself when it ends")
	return true


## Every monster of the chapter (wave groups, split pieces, summons and bosses) is animated and
## about as wide as its collision circle.
func test_monster_art() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	var seen := {}
	for w in cfg.waves:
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
			check(m != null, "%s has a monster look" % w.display_name)
			if m == null or seen.has([m, e[1]]):
				continue
			seen[[m, e[1]]] = true
			# Greybox kinds (no sprite until the Fire art, concept_fit #4) draw their own colour.
			if m.sprite == null:
				check(m.placeholder_color.a > 0.0 and m.tip != "", "%s is a greybox body with a tip" % m.display_name)
				continue
			check(m.has_anim(&"idle") and m.has_anim(&"hit"), "%s has idle and hit poses" % m.display_name)
			var width := m.anim_frame(&"idle", 0.0).get_size().x
			check(width >= e[1] * 1.5 and width <= e[1] * 4.0, "%s (%d px) fits radius %d" % [m.display_name, width, e[1]])
	check(seen.size() >= 3, "the chapter's monsters are checked (%d)" % seen.size())
	return true


## Pose animations: every pose cuts into equal frames of one size, loops wrap, one-shots hold
## their last frame, and a missing pose falls back to the stills.
func test_pose_animations() -> bool:
	var c: CreatureData = data.creatures[&"emberhorn"]
	for pose: StringName in [&"idle", &"ready", &"hit", &"cheer", &"ability"]:
		check(c.has_anim(pose), "the beast has the %s pose" % pose)
		var a := c._find_anim(pose)
		check(a.sheet.get_width() == a.frames * 48 and a.sheet.get_height() == 48, "%s strip is %d frames of 48x48" % [pose, a.frames])
		var size0 := c.anim_frame(pose, 0.0).get_size()
		var same := true
		for i in a.frames:
			same = same and c.anim_frame(pose, (i + 0.5) / a.fps).get_size() == size0
		check(same, "%s frames share one crop" % pose)
	var idle := c._find_anim(&"idle")
	check(c.anim_frame(&"idle", idle.frames / idle.fps + 0.01) == c.anim_frame(&"idle", 0.01), "loops wrap around")
	var hit := c._find_anim(&"hit")
	check(c.anim_frame(&"hit", 99.0) == c.anim_frame(&"hit", (hit.frames - 0.5) / hit.fps), "one-shots hold the last frame")
	for form in [2, 3]:
		for pose: StringName in [&"idle", &"ready", &"hit", &"cheer", &"ability"]:
			check(c.art(form).has_anim(pose), "form %d has the %s pose" % [form, pose])
	var bare := CreatureData.new()
	check(not bare.has_anim(&"idle") and bare.anim_frame(&"idle", 0.0) == bare.icon(), "missing pose falls back")
	return true


## The beast is a line of three forms with distinct names that get stronger.
func test_evolution_forms() -> bool:
	var c: CreatureData = data.creatures[&"emberhorn"]
	check(c.evolutions.size() == 2, "forms 2 and 3")
	var prev_dmg := 0
	var prev_size := 1.0
	for f: CreatureForm in c.evolutions:
		check(f.display_name != "" and f.damage_bonus > prev_dmg and f.radius_scale > prev_size,
				"%s is stronger than the form before" % f.display_name)
		check(f.sprite != null, "%s has art" % f.display_name)
		prev_dmg = f.damage_bonus
		prev_size = f.radius_scale
	var names := {}
	for form in [1, 2, 3]:
		names[c.form_name(form)] = true
	check(names.size() == 3, "form names are distinct")
	return true


## docs/design/skills.md 1: no home bounce and no ward arc until the tree adds them (two
## separate nodes); with "bounces" 2 the beast bounces back up twice (wall bounces), then goes home.
func test_fence_bounce() -> bool:
	var run: Node = await _empty_run()
	check(run.cfg.home_bounces == 0 and not run.cfg.ward_on, "no bounce and no arc by default")
	var b0: CreatureBall = run._spawn_ball(Vector2(320, run.defend_y - 30), Vector2(0.3, 1).normalized())
	check(b0.fence_left == 0 and b0.ward == null and not run.ward_on(), "a default launch has neither")
	b0.free()
	run.state.modifiers[&"bounces"] = 2.0
	var b: CreatureBall = run._spawn_ball(Vector2(320, run.defend_y - 30), Vector2(0.3, 1).normalized())
	check(b.fence_left == 2 and b.ward == null, "Rebound adds bounces without the arc")
	var ups := 0
	var going_up := false
	var home := false
	for i in 900:
		await physics_frame
		if not is_instance_valid(b):
			home = true
			break
		if b.velocity.y < 0.0 and not going_up and b.position.y > run.defend_y - 4.0:
			ups += 1
			check(b.position.y <= run.defend_y + 0.5, "it turns at the bounce line (%s)" % b.position)
		going_up = b.velocity.y < 0.0
	check(ups == 2, "it bounced back up twice (%d)" % ups)
	check(home, "then it goes home")
	run.state.modifiers[&"ward"] = 1.0
	var w: CreatureBall = run._spawn_ball(Vector2(320, run.defend_y - 30), Vector2(0.3, 1).normalized())
	check(run.ward_on() and w.ward == run.ward, "Ember Ward puts the arc up, and bounces use it")
	w.free()
	run.free()
	return true


## docs/design/skills.md 2: hits charge the meter, a full meter fires the skill on the next hit
## and empties, the charge stays between waves, and Flare Burst hurts and burns.
func test_skills() -> bool:
	var c: CreatureData = data.creatures[&"emberhorn"]
	check(c.skill == &"flare_burst" and c.skill_name != "" and c.skill_text != "" and c.skill_charge > 0, "Emberhorn has Flare Burst")
	var run: Node = await _empty_run()
	check(not run.state.skill_on(), "the skill is locked until Flare Burst")
	run.state.modifiers[&"skill"] = 1.0  # Flare Burst
	run.set_physics_process(false)
	var m := _monster_at(run, Vector2(320, 200))
	m.hp = 9999
	m.stun(99.0)
	var b: CreatureBall = run._spawn_ball(Vector2(320, 230), Vector2(0.3, -1).normalized())
	b.set_physics_process(false)   # hits are sent by hand; its own flight must not add more
	for i in c.skill_charge:
		run._on_hit_monster(b, m)
	check(run.state.charge == c.skill_charge and run.state.skill_ready(), "%d hits fill the meter" % c.skill_charge)
	check(b.skill_ready, "a full beast glows in flight")
	run.state.wave_index = 1
	run._start_wave()
	check(run.state.charge == c.skill_charge, "the charge stays between waves")
	var hp0 := m.hp
	run._on_hit_monster(b, m)
	await process_frame
	check(run.state.stats.skills == 1 and run.state.charge == 0, "the next hit fires the skill and empties the meter")
	check(m.is_burning() and hp0 - m.hp > run.hit_damage(b), "Flare Burst hurts and burns (%d)" % (hp0 - m.hp))
	check(not b.skill_ready, "the glow goes out")
	b.free()
	run.state.charge = c.skill_charge
	run.beast_ready = true
	run.aim_dir = Vector2.UP
	run.launch()
	var launched: CreatureBall = run._balls.get_child(run._balls.get_child_count() - 1)
	check(launched.skill_ready, "a beast launched with a full meter glows")
	run.free()
	return true


func test_combo_badge() -> bool:
	var run: Node = await _run(11)
	var badge: ComboBadge = run._combo
	var f: FeelConfig = run.cfg.feel
	var rc: RunConfig = run.cfg
	check(badge.get_global_rect().position.x < 20 and badge.get_global_rect().position.y < 20, "combo badge is top left")
	check(badge.tier_of(rc.combo_tiers[0] - 1) == -1 and badge.tier_of(rc.combo_tiers[0]) == 0, "badge shows from the first combo tier")
	check(badge.tier_of(rc.combo_tiers[1]) == 1 and badge.tier_of(rc.combo_tiers[3] + 10) == 3, "higher combos unlock higher tiers")
	run._show_combo(rc.combo_tiers[3] + 5)
	check(badge.visible and badge.tier == 3, "a big combo shows the top tier")
	for i in 30:
		badge.step(1.0 / 60.0, run.run_time)
	check(badge.size == Vector2(ComboBadge.W, ComboBadge.H) and badge.scale.is_equal_approx(Vector2.ONE), "the badge pops back, it never grows")
	badge.step(0.016, run.run_time + f.combo_hold + 0.1)
	check(not badge.visible, "the badge hides after combo_hold")
	check(rc.combo_tier_mult.size() == rc.combo_tiers.size(), "one damage multiplier per combo tier")
	check(rc.combo_tier_bonus(rc.combo_tiers[0] - 1) == 1.0, "no tier bonus below the first tier")
	var last := 1.0
	for i in rc.combo_tiers.size():
		var b := rc.combo_tier_bonus(rc.combo_tiers[i])
		check(b > last and badge.tier_of(rc.combo_tiers[i]) == i, "tier %d raises damage (x%.2f) and the badge look" % [i + 1, b])
		last = b
	var st: RunState = run.state
	var n := rc.combo_tiers[0]
	var flat := (st.beast.base_damage + st.beast.form_damage_bonus(st.form)) * 100.0
	var below := st.compute_damage(n - 1, 100.0) / flat
	var at := st.compute_damage(n, 100.0) / flat
	var step := rc.combo_step + st.mod(&"combo_step_bonus")
	var expect := (1.0 + n * step) / (1.0 + (n - 1) * step) * rc.combo_tier_bonus(n)
	check(absf(at / below - expect) < 0.02, "reaching a tier multiplies damage (x%.2f, expected x%.2f)" % [at / below, expect])
	run.free()
	return true


## Crowd control has a limit: a monster stunned again and again shakes it off and turns immune,
## and repeated pushes shrink.
func test_control_limit() -> bool:
	var run: Node = await _empty_run()
	var cfg: RunConfig = run.cfg
	check(cfg.control_limit > 0.0 and cfg.control_immunity > 0.0, "control limit numbers are in data")
	run.set_physics_process(false)
	var m := _monster_at(run, Vector2(320, 150))
	var was_immune := false
	for i in 20:
		if m.can_control():
			m.stun(0.5)
		m._physics_process(0.25)
		was_immune = was_immune or m.is_immune()
	check(was_immune, "a monster held too long becomes immune to control")
	m.immune_left = 99.0
	m.stun_left = 0.0
	m.stun(1.0)
	check(not m.is_stunned(), "an immune monster cannot be stunned")
	check(m.control_strength() == 0.0, "control does nothing on an immune monster")
	m.immune_left = 0.0
	m.control_meter = 0.0
	var fresh := m.control_strength()
	m.add_control(cfg.control_limit * 0.5)
	check(fresh == 1.0 and m.control_strength() < fresh, "repeated control works less and less (%.2f)" % m.control_strength())
	run.free()
	return true


## Form trails get richer per form, and a later form flies bigger.
func test_form_trails() -> bool:
	var c: CreatureData = data.creatures[&"emberhorn"]
	var t1 := c.trail_for(1)
	var t2 := c.trail_for(2)
	var t3 := c.trail_for(3)
	check(t1 == c.trail and t1.strands == 1 and t1.orbit_count == 0 and t1.afterimages == 0 and t1.aura == 0.0, "Form 1 has the plain trail")
	check(t2 != t1 and t2.strands >= 2 and t2.orbit_count > 0 and t2.bounce_burst > 0 and t2.rate > t1.rate, "Form 2's trail is richer")
	check(t3 != t2 and t3.strands > t2.strands and t3.afterimages > 0 and t3.aura > 0.0 and t3.aura_rays > 0 and t3.bounce_burst > t2.bounce_burst, "Form 3's trail is the complete one")
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	cfg.beast_form = 3
	var run: Node = await _run(3)
	run.aim_dir = Vector2(0.3, -1).normalized()
	run.launch()
	var b: CreatureBall = run._balls.get_child(0)
	check(b.trail_style() == t3, "a Form 3 beast flies with its Form 3 trail")
	check(is_equal_approx(b.art_scale, c.form_radius_scale(3)) and c.form_radius_scale(3) > c.form_radius_scale(2) and c.form_radius_scale(2) > 1.0, "each form flies a little bigger")
	var before := b.bits.size()
	b._burst()
	check(b.bits.size() - before == t3.bounce_burst, "a bounce throws out a burst")
	run.free()
	cfg.beast_form = 1
	return true


## A wave can mix monster kinds: lead groups walk in first and every monster spawns once.
func test_wave_mix() -> bool:
	var piece := MonsterData.new()
	var splitter := MonsterData.new()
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
	return true


func _group(m: MonsterData, count: int, hp: int) -> WaveGroup:
	var g := WaveGroup.new()
	g.monster = m
	g.count = count
	g.hp = hp
	g.radius = 8.0
	g.wobble = 0.0
	return g


## Monster behaviours: split, shield from below, hop with a crouch that control cancels, and
## boss summons; spawned monsters count toward clearing the wave.
func test_monster_behaviours() -> bool:
	var run: Node = await _empty_run()
	run.set_physics_process(false)
	await process_frame
	var dt := 1.0 / 60.0
	var piece := MonsterData.new()
	var look := MonsterData.new()
	look.split = _group(piece, 2, 3)
	var m := _monster_at(run, Vector2(320, 200))
	m.art = look
	var total: int = run._wave_total()
	m.take_damage(9999)
	check(run._wave_total() == total + 2, "a split adds its pieces to the wave (%d -> %d)" % [total, run._wave_total()])
	await process_frame
	var pieces: Array = run.monsters().filter(func(e: Enemy) -> bool: return e.art == piece)
	check(pieces.size() == 2, "it bursts into 2 pieces (%d)" % pieces.size())
	check(pieces.all(func(e: Enemy) -> bool: return e.hp == 3 and e.position.distance_to(Vector2(320, 200)) < 40.0),
			"pieces have their own HP and land where it died")
	for e in pieces:
		e.free()
	var shell := MonsterData.new()
	shell.shield_mult = 0.25
	m = _monster_at(run, Vector2(320, 200))
	m.art = shell
	m.max_hp = 9999
	m.hp = 9999
	check(is_equal_approx(m.shield_factor(Vector2(320, 230)), 0.25), "a hit from below is blocked to 25%")
	check(m.shield_factor(Vector2(290, 195)) == 1.0, "a hit from the side or above is full")
	var b: CreatureBall = run._spawn_ball(Vector2(320, 222), Vector2.UP)
	b.bounces = 0
	var full: float = run.hit_damage(b)
	run._on_hit_monster(b, m)
	check(is_equal_approx(9999 - m.hp, full * 0.25), "the run applies the shield (%s of %s)" % [9999 - m.hp, full])
	b.free()
	m.free()
	var hop := MonsterData.new()
	hop.hop_every = 1.0
	hop.hop_warning = 0.5
	hop.hop_distance = 48.0
	m = _monster_at(run, Vector2(320, 100))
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
	m.free()
	var boss := MonsterData.new()
	boss.summon = _group(piece, 3, 5)
	boss.summon_every = 1.0
	boss.summon_warning = 0.5
	m = _monster_at(run, Vector2(320, 120))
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


## The PC save (user://save_pc.json, the phone save untouched): atomic, falls back to its .bak,
## refuses a newer file, and keeps the settings.
func test_save_system() -> bool:
	var gd: Node = root.get_node("GameData")
	var path := "user://test_save_sys.json"
	SaveGame.erase(path)
	check(SaveGame.read(path).status == SaveGame.Status.NONE, "no file: a new player")
	check(SaveGame.write_atomic(path, {"version": SaveGame.VERSION, "n": 7}) == OK, "a save is written")
	SaveGame.write_atomic(path, {"version": SaveGame.VERSION, "n": 4})
	var r := SaveGame.read(path)
	check(r.status == SaveGame.Status.OK and int(r.data.n) == 4 and r.data.version is int, "it loads back, version as a whole number")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"n")
	f.close()
	check(int(SaveGame.read(path).data.get("n", 0)) == 7, "a broken save falls back to the .bak")
	SaveGame.write_atomic(path, {"version": SaveGame.VERSION + 1})
	check(SaveGame.read(path).status == SaveGame.Status.NEWER, "a save from a newer game is refused")
	check(load("res://systems/game_data.gd").new().save_path == "user://save_pc.json", "the PC game has its own save file")
	var keep_path: String = gd.save_path
	gd.save_path = path
	gd.load_game()
	check(not gd.saving_enabled and gd.save_error != "", "a newer save turns saving off and says why")
	var newer := FileAccess.get_file_as_string(path)
	gd.reduce_flashing = true
	check(FileAccess.get_file_as_string(path) == newer, "and is never overwritten")
	SaveGame.erase(path)
	gd.load_game()
	gd.reduce_flashing = true
	gd.sound_on = false
	gd.load_game()
	check(gd.reduce_flashing and not gd.sound_on, "settings are saved")
	gd.sound_on = true
	gd.reduce_flashing = false
	SaveGame.erase(path)
	gd.save_path = keep_path
	return true


## Every string the game draws exists in the UI font.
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
	check(files.size() > 20, "the scan reads the game's code and data (%d files)" % files.size())
	check(missing.is_empty(), "all game text is drawable in the UI font: %s" % ", ".join(missing.keys()))
	return true


func _collect_files(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".tres") or f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect_files(dir.path_join(d), out)


## Step 3 (docs/design/world_look.md §4) --------------------------------------------------------

func run2_cfg() -> RunConfig:
	return load("res://data/run/run_config.tres")


func _boss_wave(cfg: RunConfig) -> int:
	for i in cfg.waves.size():
		if cfg.waves[i].boss:
			return i
	return cfg.waves.size() - 1


func test_world_theme() -> bool:
	var t: WorldTheme = load("res://data/themes/fire.tres")
	UiKit.use(t)
	check(UiKit.tint(UiKit.WOOD) == t.neutral and UiKit.tint(UiKit.WOOD_DARK) == t.well_fill, "wood roles map to Fire")
	check(UiKit.tint(UiKit.GREEN) == t.good and UiKit.tint(UiKit.RED) == t.bad, "green and red map to good and bad")
	check(UiKit.tint(UiKit.OUTLINE) == t.panel_edge and UiKit.tint(UiKit.TEXT) == t.text, "outline and text map")
	check(UiKit.tint(UiKit.INK) == t.card_text and UiKit.tint(UiKit.CREAM) == t.card_fill, "card roles map")
	check(UiKit.tint(Color(UiKit.OUTLINE, 0.5)).a == 0.5, "tint keeps alpha")
	var other := Color(0.12, 0.34, 0.56)
	check(UiKit.tint(other) == other, "other colours pass through")
	var l := UiKit.label("Hi")
	check(l.get_theme_color("font_color") == t.text, "a label under Fire uses Fire text")
	l.free()
	var b := UiKit.button("Go")
	var sb := b.get_theme_stylebox("normal")
	check(sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color == t.neutral, "a button under Fire is a Fire plate")
	b.free()
	UiKit.use(null)
	check(UiKit.tint(UiKit.WOOD) == UiKit.WOOD, "use(null) restores the wood look")
	var run: Node = await _run(3)
	check(UiKit.theme == t, "the run wears its world's theme")
	run.pause()
	check(run._overlay != null and UiKit.theme == t, "the pause menu opens under Fire")
	run.resume()
	run.free()
	UiKit.use(null)
	return true


func test_moving_battle() -> bool:
	var gd: Node = root.get_node("GameData")
	var run: Node = await _run(3)
	var cfg: RunConfig = run.cfg
	var t0: float = run.travel
	run._update_travel(1.0)
	check(is_equal_approx(run.travel - t0, cfg.travel_speed), "the floor scrolls while playing (%.1f)" % (run.travel - t0))
	run.paused = true
	var t: float = run.travel
	run._update_travel(1.0)
	check(run.travel == t, "no scroll while paused")
	run.paused = false
	gd.reduce_motion = true
	run._update_travel(1.0)
	check(is_equal_approx(run.travel - t, cfg.travel_speed * cfg.feel.reduced_motion_share), "reduce motion slows the floor")
	gd.load_game()
	check(gd.reduce_motion, "reduce motion saves and loads")
	gd.reduce_motion = false
	run.free()
	var boss: Node = await _run(3, _boss_wave(cfg))
	for i in 600:
		if boss._stop_t >= 0.0:
			break
		await physics_frame
	check(boss._stop_t >= 0.0, "the boss wave starts the stop")
	var steps := int((cfg.travel_stop_time + 0.5) / 0.1)
	for i in steps:
		boss._update_travel(0.1)
	var t2: float = boss.travel
	boss._update_travel(0.1)
	check(boss.travel_speed_now == 0.0 and boss.travel == t2, "the charge stops within travel_stop_time + 0.5 s")
	check(boss.boss_k() == 1.0, "the haze is at its boss strength")
	boss.free()
	return true


func test_decimal_damage() -> bool:
	var run: Node = await _empty_run()
	var m := _monster_at(run, Vector2(320, 150))
	m.max_hp = 10.0
	m.hp = 10.0
	run._damage(m, 2.5, 0)
	check(is_equal_approx(m.hp, 7.5), "a 2.5 hit leaves 7.5 of 10 (%s)" % m.hp)
	check(is_equal_approx(run.state.stats.damage, 2.5), "stats keep decimals")
	check(UiKit.num(7.5) == "7.5" and UiKit.num(12.0) == "12" and UiKit.num(3.0) == "3", "num shows 7.5, 12, 3")
	run.free()
	return true


func _burning_kill(on: bool) -> int:
	var run: Node = await _empty_run()
	if on:
		run.state.modifiers[&"fire_spread"] = 1.0
	var a := _monster_at(run, Vector2(320, 150))
	var b := _monster_at(run, Vector2(330, 150))
	a.ignite(3.0, 0.5)
	a.take_damage(a.hp + 1.0)
	await physics_frame
	var n: int = run.state.stats.spreads
	b.free()
	run.free()
	return n


func test_fire_spread_flag() -> bool:
	check(await _burning_kill(false) == 0, "fire does not spread with the flag off")
	check(await _burning_kill(true) > 0, "fire spreads with fire_spread on")
	return true


func test_auto_launch_and_aim() -> bool:
	var off: Node = await _run(3)
	for i in 180:
		await physics_frame
	check(off.state.stats.shots == 0, "no launch without input when Auto-Launch is off")
	off.free()
	var on: Node = await _run(3)
	on.state.modifiers[&"auto_launch"] = 1.0
	for i in 180:
		await physics_frame
	check(on.state.stats.shots > 0, "Auto-Launch launches with no input")
	on.free()
	var run: Node = await _run(3)
	run.state.modifiers[&"auto_launch"] = 1.0
	run.state.modifiers[&"aim_bonus"] = 0.25
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = run.launcher + Vector2(30, -80)
	run._unhandled_input(press)
	for i in 120:
		await physics_frame
	check(run.state.stats.shots == 0, "a press stops the auto timer")
	var release := press.duplicate()
	release.pressed = false
	run._unhandled_input(release)
	check(run.state.stats.shots == 1, "the release launches by hand")
	var ball: CreatureBall = run._balls.get_child(0)
	check(ball.aimed, "a hand launch is aimed")
	var plain: float = run.state.compute_damage(ball.bounces, ball.damage_scale)
	check(is_equal_approx(run.hit_damage(ball), plain * 1.25), "an aimed hit deals x1.25 with aim_bonus 0.25")
	run.free()
	return true


func test_boss_park_and_rage() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	var keep := cfg.boss_rage_time
	cfg.boss_rage_time = 999.0
	var run: Node = await _run(3, _boss_wave(cfg))
	for m in run.monsters():
		m.free()
	run.spawned = 999
	var boss: Enemy = run._spawn_monster(true)
	boss.max_hp = 1e6
	boss.hp = 1e6
	for i in 240:
		await physics_frame
	check(boss.parked_for >= 0.0, "the boss reaches its park line")
	var y := boss.position.y
	for i in 300:
		await physics_frame
	check(absf(boss.position.y - y) < 0.5 and boss.position.y < run.defend_y - 40.0, "the boss stays parked for 5 s")
	check(run._rage_bar.visible, "the rage bar shows")
	cfg.boss_rage_time = boss.parked_for + 0.5
	for i in 60:
		await physics_frame
	check(run.phase == run.Phase.GAME_OVER and run.state.is_dead(), "a full rage bar ends the attempt")
	cfg.boss_rage_time = keep
	run.free()
	return true


func test_elites() -> bool:
	var run: Node = await _empty_run()
	var cfg: RunConfig = run.cfg
	# The prototype chapter has 5 waves (elites from wave 6 arrive with step 4's chapter data), so
	# the test moves the start wave down for its rolls and restores it.
	var keep := cfg.elite_from_wave
	cfg.elite_from_wave = 2
	run.state.wave_index = 0
	var m: Enemy = run._spawn_monster(false)
	check(not m.is_elite and run.state.stats.elites == 0, "no elite before elite_from_wave")
	m.free()
	run.state.wave_index = 1
	run.state.rng.seed = 7
	var hp_plain := -1.0
	var hp_elite := -1.0
	for i in 1000:
		var e: Enemy = run._spawn_monster(false)
		if e.is_elite:
			hp_elite = e.max_hp
		else:
			hp_plain = e.max_hp
		e.free()
	var share: float = run.state.stats.elites / 1000.0
	check(absf(share - cfg.elite_share) <= 0.03, "elites roll %.1f%% (share %.0f%%)" % [share * 100.0, cfg.elite_share * 100.0])
	check(is_equal_approx(hp_elite, hp_plain * cfg.elite_hp_mult), "an elite has elite_hp_mult x the HP")
	var piece: Enemy = run._spawn_monster(false, null, Vector2(320, 150))
	check(not piece.is_elite, "split pieces and summons are never elite")
	piece.free()
	cfg.elite_from_wave = keep
	run.free()
	return true


## Monsters head for the Ember Heart and hurt it on touching it; the HP bar clears the ward arc.
func test_monsters_seek_heart() -> bool:
	var run: Node = await _empty_run()
	run.state.time_left = 1e6  # the walk takes longer than the attempt's timer
	var m: Enemy = run._spawn_monster(false, null, Vector2(80, 60))
	var d0: float = m.position.distance_to(run.heart_pos)
	var hp: int = run.state.hp
	var closer := true
	var last := d0
	for i in 1800:
		await physics_frame
		if m.dead or not is_instance_valid(m):
			break
		var d: float = m.position.distance_to(run.heart_pos)
		if d > last + 3.0:
			closer = false
		last = d
	check(closer, "a monster keeps closing in on the Heart")
	check(run.state.hp < hp and run.state.stats.leaks == 1, "touching the Heart hurts it")
	var bar: Control = run._hp_bar
	var r: Rect2 = bar.get_global_transform() * Rect2(Vector2.ZERO, bar.size)  # after the corner shrink
	for x in range(int(r.position.x), int(r.end.x)):
		if run.ward.y_at(x) > r.position.y and run.ward.y_at(x) < r.end.y:
			check(false, "the HP bar covers the ward arc at x %d" % x)
			break
	run.free()
	return true


## docs/design/monster_roster.md §2: the Fire chapter's waves and kinds.
func test_fire_roster() -> bool:
	var cfg: RunConfig = load("res://data/run/run_config.tres")
	check(cfg.waves.size() == 16 and cfg.waves[15].boss, "15 waves, then the boss wave")
	for i in 15:
		check(not cfg.waves[i].boss, "wave %d is not a boss wave" % (i + 1))
	var first := {"cinderling": 1, "ashwing": 3, "magmaback": 5, "flarepup": 7, "emberclump": 9}
	for id: String in first:
		var seen_at := 0
		for i in 15:
			for g in cfg.waves[i].groups():
				if seen_at == 0 and g.monster.id == StringName(id):
					seen_at = i + 1
		check(seen_at == first[id], "%s first comes in wave %d (%d)" % [id, first[id], seen_at])
		var w: WaveData = cfg.waves[first[id] - 1]
		var leads := w.groups().filter(func(g: WaveGroup) -> bool: return g.lead)
		if id != "cinderling":  # wave 1 needs no lead: it is all Cinderlings
			check(leads.size() > 0 and leads[0].monster.id == StringName(id), "%s walks in first as a lead group" % id)
	var hp1 := 0.0
	var hp15 := 0.0
	for g in cfg.waves[0].groups():
		hp1 += g.hp * g.count
	for g in cfg.waves[14].groups():
		hp15 += g.hp * g.count
	check(hp15 > hp1 * 10.0, "waves grow tougher (%d -> %d HP)" % [hp1, hp15])
	var pup: MonsterData = load("res://data/monsters/fire/flarepup.tres")
	check(pup.hop_every > 0.0 and pup.hop_warning > 0.0, "Flarepup hops after a crouch")
	var clump: MonsterData = load("res://data/monsters/fire/emberclump.tres")
	check(clump.split != null and clump.split.count == 3 and clump.split.monster.id == &"sparklet", "Emberclump bursts into 3 Sparklets")
	var tyrant: MonsterData = cfg.waves[15].boss_monster
	check(tyrant.id == &"cinder_tyrant" and tyrant.summon != null and tyrant.summon.monster.id == &"cinderling" \
			and tyrant.summon_every > 0.0, "the Cinder Tyrant summons Cinderlings")
	check(cfg.elite_from_wave == 6, "elites start in wave 6, inside the chapter")
	# Every monster is a new design (owner, 2026-12-07): no Gloom or meadow art, no old files.
	var looks: Array[MonsterData] = [tyrant, tyrant.summon.monster, clump.split.monster]
	for w in cfg.waves:
		for g in w.groups():
			looks.append(g.monster)
	for m in looks:
		var path := m.sprite.resource_path if m.sprite else ""
		check(not ("gloom" in path or "murkbat" in path or "shadebeetle" in path), "%s uses no old monster art" % m.display_name)
	check(DirAccess.get_files_at("res://data/monsters").is_empty(), "the old monster set is gone (only data/monsters/fire/)")
	# A hit during the crouch cancels the leap.
	var run: Node = await _empty_run()
	var m: Enemy = _monster_at(run, Vector2(320, 120))
	m.art = pup
	m.max_hp = 999.0
	m.hp = 999.0
	m._hop_t = pup.hop_every - pup.hop_warning * 0.5
	check(m.is_crouching(), "the Flarepup crouches before its leap")
	m.take_damage(1.0)
	check(not m.is_crouching() and m._hop_t == 0.0, "a hit in the crouch cancels the leap")
	run.free()
	return true


## Save v3 (fire_chapter_prototype.md §4): phone-era fields archived, Valor at 0, progress saved.
func test_save_v3() -> bool:
	var v2 := {"version": 2, "saved_at": 5, "settings": {"sound": false},
		"beasts": {"ember_fox": {"level": 3}}, "stages": {"cleared": ["w1_1"]}}
	var d := SaveGame.migrate(v2)
	check(int(d.version) == 3 and d.settings.sound == false, "a v2 save loads as v3 with its settings")
	check(d.has("mobile_archive") and d.mobile_archive.has("beasts") and d.mobile_archive.has("stages") \
		and not d.has("beasts"), "the phone fields move into mobile_archive")
	check(d.worlds.is_empty(), "and progress starts empty")
	check(int(SaveGame.migrate({"version": 1}).version) == 3, "a v1 save migrates all the way")
	var gd: Node = root.get_node("GameData")
	gd.apply(d)
	check(is_equal_approx(gd.progress(&"fire").valor, 0.0), "Valor starts at 0")
	var p: Dictionary = gd.progress(&"fire")
	p.valor = 12.5
	p.nodes["b_horns"] = 2
	p.challenges.append("c_boss")
	p.best_wave = 7
	gd.save_now()
	gd.load_game()
	var q: Dictionary = gd.progress(&"fire")
	check(is_equal_approx(q.valor, 12.5) and q.nodes.b_horns == 2 and q.nodes.b_horns is int \
		and q.challenges.has("c_boss") and q.best_wave == 7, "Valor, node levels, challenges and best wave save and load")
	check(gd.capture().has("mobile_archive"), "the archive is kept on later saves")
	check(is_equal_approx(gd.progress(&"earth").valor, 0.0), "each world has its own Valor")
	gd.apply({})
	gd.save_now()
	return true


## Valor (fire_chapter_prototype.md §4): kills pay, at least 1, more each wave; the boss by HP
## share; nothing for waves or leaks; banked on quit.
func test_valor() -> bool:
	var cfg := run2_cfg()
	var sim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/pacing/fire_chapter.json"))
	check(is_equal_approx(cfg.kill_valor, sim.kill_valor) and is_equal_approx(cfg.wave_growth, sim.wave_growth),
		"kill Valor numbers match the pacing model")
	var b := _boss_wave(cfg)
	check(is_equal_approx(cfg.waves[b].boss_monster.valor_share, sim.boss_valor_share), "boss Valor share matches the pacing model")
	# The model's full-clear Valor per wave equals the wave files (pieces included, elites not).
	var probe := RunState.new(cfg, null, 1)
	for i in b:
		var full := 0.0
		for g in cfg.waves[i].groups():
			full += g.count * probe.kill_valor(g.monster, i + 1)
			if g.monster.split:
				full += g.count * g.monster.split.count * probe.kill_valor(g.monster.split.monster, i + 1)
		check(absf(full - float(sim.wave_valor[i])) < 0.05, "wave %d full-clear Valor %.2f matches the model (%.2f)" % [i + 1, full, sim.wave_valor[i]])
	var cinder: MonsterData = load("res://data/monsters/fire/cinderling.tres")
	var ash: MonsterData = load("res://data/monsters/fire/ashwing.tres")
	var magma: MonsterData = load("res://data/monsters/fire/magmaback.tres")
	check(is_equal_approx(probe.kill_valor(cinder, 1), 1.0), "a wave-1 Cinderling pays exactly 1")
	check(is_equal_approx(probe.kill_valor(ash, 1), 1.0), "no kill pays under 1")
	check(probe.kill_valor(cinder, 10) > probe.kill_valor(cinder, 1), "later waves pay more per kill")
	check(is_equal_approx(probe.kill_valor(magma, 5), 4.0 * pow(cfg.wave_growth, 4)), "a Magmaback pays its share x 1.045^(n-1)")
	check(is_equal_approx(probe.kill_valor(cinder, 6, true), cfg.elite_hp_mult * pow(cfg.wave_growth, 5)), "an elite pays x elite_hp_mult")
	probe.modifiers[&"valor"] = 0.5
	probe.modifiers[&"kill_valor"] = 1.0
	check(is_equal_approx(probe.kill_valor(cinder, 1), 3.0), "valor and kill_valor multiply after the floor")
	var gd: Node = root.get_node("GameData")
	gd.apply({})
	var run: Node = await _empty_run()
	check(is_equal_approx(run.state.valor, 0.0) and gd.progress(&"fire").attempts == 1, "starting a wave pays nothing; the attempt counts")
	var m := _monster_at(run, run.arena.get_center())
	m.take_damage(m.max_hp * 2.0)
	await physics_frame
	check(is_equal_approx(run.state.valor, run.state.kill_valor(m.art as MonsterData, 1, m.is_elite)), "a kill pays Valor")
	var kept: float = run.state.valor
	var leak := _monster_at(run, run.heart_pos)
	run._on_monster_reached(leak)
	check(is_equal_approx(run.state.valor, kept), "a monster that reaches the Heart pays nothing")
	run.state.wave_index = 4
	run._start_wave()
	check(is_equal_approx(gd.progress(&"fire").valor, kept), "Valor is banked when a wave starts")
	run.state.valor += 2.0
	run.free()
	var p: Dictionary = gd.progress(&"fire")
	check(is_equal_approx(p.valor, kept + 2.0) and p.best_wave == 5, "quitting mid-attempt keeps the Valor earned and the wave reached")
	gd.load_game()
	check(is_equal_approx(gd.progress(&"fire").valor, p.valor), "and it is saved")
	# The boss pays per share of its HP taken; overkill pays nothing more.
	var boss_run: Node = await _run(3, b)
	var before: float = boss_run.state.valor
	var boss: Enemy = boss_run._spawn_monster(true)
	boss_run._damage(boss, boss.max_hp * 0.5, 0)
	var full_boss: float = boss_run.state.boss_valor(boss.art as MonsterData, b + 1)
	check(is_equal_approx(boss_run.state.valor - before, full_boss * 0.5), "half the boss's HP pays half its Valor")
	boss_run._damage(boss, boss.max_hp * 3.0, 0)
	await physics_frame
	check(is_equal_approx(boss_run.state.valor - before, full_boss), "overkill and the boss's death pay no more")
	check(is_equal_approx(full_boss, 100.0 * pow(cfg.wave_growth, b)), "boss Valor = 100 x 1.045^15")
	boss_run.free()
	# Bot runs never touch the player's progress.
	gd.apply({})
	var bot: Node = load(RUN_SCENE).instantiate()
	bot.bot = true
	root.add_child(bot)
	await physics_frame
	var bm := _monster_at(bot, bot.arena.get_center())
	bm.take_damage(bm.max_hp * 2.0)
	await physics_frame
	bot.free()
	check(gd.progress(&"fire").valor == 0.0, "bot runs bank no Valor")
	gd.apply({})
	gd.save_now()
	return true


func _fire_tree() -> UpgradeTree:
	return UpgradeTree.load_dir("res://data/tree/fire")


## Every node of the pacing model has a .tres with the same numbers (fire_chapter_prototype.md §4).
func test_tree_data() -> bool:
	var sim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/pacing/fire_chapter.json"))
	var tree := _fire_tree()
	check(tree.nodes.size() == sim.nodes.size(), "one .tres per node (%d)" % tree.nodes.size())
	var built := 0
	for id: String in sim.nodes:
		var j: Dictionary = sim.nodes[id]
		var n: TreeNodeData = tree.nodes.get(StringName(id))
		if n == null:
			check(false, "%s has a .tres" % id)
			continue
		var reqs: Array = []
		for r in n.requires:
			reqs.append(String(r))
		check(n.display_name == j.name and String(n.branch) == j.branch and n.max_level == int(j.max)
			and is_equal_approx(n.cost, j.cost) and is_equal_approx(n.growth, j.growth) and reqs == j.requires
			and n.built == bool(j.get("built", true)), "%s matches the pacing model" % id)
		if n.built:
			built += 1
			check(not n.effects.is_empty(), "%s does something in the game" % id)
		if n.keystone:
			check(n.max_level == 1, "%s: a keystone has one level" % id)
	check(built == 31, "31 nodes are built (%d)" % built)
	return true


## Cost, locks with their reason, and buying (fire_chapter_prototype.md §4).
func test_tree_buying() -> bool:
	var tree := _fire_tree()
	var p := {"valor": 0.0, "nodes": {}, "challenges": [], "best_wave": 0}
	var horns: TreeNodeData = tree.nodes[&"b_horns"]
	check(tree.cost(p, &"b_horns") == roundf(horns.cost), "level 1 costs the first cost")
	check(not tree.buy(p, &"b_horns") and p.nodes.is_empty(), "too little Valor: nothing bought")
	p.valor = 1000.0
	check(tree.buy(p, &"b_horns") and p.nodes.b_horns == 1 and is_equal_approx(p.valor, 1000.0 - roundf(horns.cost)), "buying spends exactly the cost")
	var v: float = p.valor
	var c2 := tree.cost(p, &"b_horns")
	check(c2 == roundf(horns.cost * horns.growth), "level 2 costs cost x growth")
	tree.buy(p, &"b_horns")
	check(is_equal_approx(p.valor, v - c2), "and spends that")
	check(tree.why_locked(p, &"h_arc") == "Needs Ember Heart", "a requirement not owned locks it (%s)" % tree.why_locked(p, &"h_arc"))
	check(tree.why_locked(p, &"b_magma") == "Coming later" and not tree.buy(p, &"b_magma"), "later nodes are never bought")
	p.nodes["b_burn"] = 1
	p.nodes["b_wild"] = 1
	check(tree.why_locked(p, &"b_evolve") == "Reach wave 12", "Evolve needs wave 12 reached")
	p.best_wave = 12
	check(tree.why_locked(p, &"b_evolve") == "", "then it opens")
	check(tree.why_locked(p, &"c_brave").begins_with("Goal:"), "a challenge is locked until its goal is met")
	p.challenges.append("c_brave")
	check(tree.buy(p, &"c_brave"), "then it can be bought")
	check(tree.why_locked(p, &"c_brave") == "Max level", "and a one-level node is then maxed")
	var mods := tree.modifiers(p)
	check(is_equal_approx(mods[&"damage_pct"], 0.4) and is_equal_approx(mods[&"valor"], 0.2), "modifiers sum level x effect")
	return true


## What the nodes do in an attempt.
func test_tree_effects() -> bool:
	var cfg := run2_cfg()
	var st := RunState.new(cfg, data.get_creature(cfg.beast), 5)
	var plain := st.compute_damage(0)
	st.apply_tree({&"damage_pct": 0.4, &"heart_hp_pct": 0.2, &"form": 1.0})
	check(is_equal_approx(st.compute_damage(0) / plain, 1.4 * (st.beast.base_damage + st.beast.form_damage_bonus(2)) / (st.beast.base_damage + st.beast.form_damage_bonus(1))),
		"Sharp Horns: damage x (1 + damage_pct)")
	check(st.form == 2, "Evolve: Form 2")
	check(st.max_hp == roundi(cfg.player_max_hp * 1.2) and st.hp == st.max_hp, "Ember Heart: +20% Heart HP")
	st.modifiers[&"last_ember"] = 1.0
	st.damage_player(st.hp + 5)
	check(st.hp == 1 and st.heart_hit, "Last Ember leaves 1 HP once")
	st.damage_player(5)
	check(st.hp == 0, "only once")
	# Player attempts take the saved node levels.
	var gd: Node = root.get_node("GameData")
	gd.apply({})
	gd.progress(&"fire").nodes = {"b_horns": 2, "s_flare": 1, "l_auto": 1}
	var run: Node = await _empty_run()
	check(is_equal_approx(run.state.mod(&"damage_pct"), 0.4) and run.state.skill_on() and run.auto_launch_on(), "a player's attempt uses the saved nodes")
	var ball: CreatureBall = run._spawn_ball(run.launcher, Vector2.UP)
	run.state.modifiers[&"double_hit"] = 1.0
	var d1: float = run.hit_damage(ball)
	run.state.modifiers[&"double_hit"] = 0.0
	check(is_equal_approx(d1, 2.0 * run.hit_damage(ball)), "Lucky Horn doubles a hit")
	run.state.modifiers[&"bounce_speedup"] = 0.5
	for i in 5:
		run._bounce_speedup(ball)
	check(is_equal_approx(ball.speed, run.launch_speed() * cfg.bounce_speed_cap), "Springy Hide speeds up to the cap")
	ball.queue_free()
	run.state.modifiers[&"twin_launch"] = 1.0
	await physics_frame
	run.state.stats.shots = cfg.twin_every - 1
	run.beast_ready = true
	run.launch(false)
	check(run._balls.get_child_count() == 2 and run.state.stats.twins == 1, "Twin Launch fires a second shot on the 5th launch")
	run.state.modifiers[&"heart_heal"] = 0.1
	run.state.hp = 10
	run.resolved = 999
	run._check_wave_clear()
	check(run.state.hp == 10 + ceili(run.state.max_hp * 0.1), "Heart Glow heals after a cleared wave")
	run.free()
	gd.apply({})
	gd.save_now()
	return true


## Challenges are met during a player's attempt and saved at once.
func test_challenges() -> bool:
	var gd: Node = root.get_node("GameData")
	gd.apply({})
	var run: Node = await _empty_run()
	var ids: Array = []
	for n: TreeNodeData in run._goals:
		ids.append(String(n.id))
	check(ids.has("c_sharp") and ids.has("c_brave") and not ids.has("c_flare"), "open goals are the built challenges")
	run._check_goal(&"aimed_hits", 19)
	check(not gd.progress(&"fire").challenges.has("c_sharp"), "19 aimed hits are not enough")
	run._check_goal(&"aimed_hits", 20)
	check(gd.progress(&"fire").challenges.has("c_sharp"), "20 aimed hits meet Sharpshooter")
	run._check_goal(&"launch_bounces", 10)
	check(gd.progress(&"fire").challenges.has("c_ricochet"), "10 bounces in a launch meet Ricochet")
	run.state.wave_index = 7
	run._start_wave()
	check(gd.progress(&"fire").challenges.has("c_untouched"), "reaching wave 8 unhurt meets Untouched")
	run.state.heart_hit = true
	run.state.wave_index = _boss_wave(run.cfg)
	run._start_wave()
	check(gd.progress(&"fire").challenges.has("c_brave"), "reaching the boss meets Face the Boss")
	run.free()
	gd.load_game()
	check(gd.progress(&"fire").challenges.size() == 4, "met challenges are saved")
	var run2: Node = await _empty_run()
	run2.state.heart_hit = true
	run2.state.wave_index = 7
	run2._start_wave()
	check(run2._goals.size() == 1, "a hurt Heart does not meet Untouched; only Swift is left")
	run2.state.wave_index = 9
	run2.state.challenge_time = 200.0
	run2.resolved = 999
	run2._check_wave_clear()
	check(run2._goals.size() == 1, "wave 10 cleared too slowly does not meet Swift")
	run2.wave_clear_pending = false
	run2.state.challenge_time = 150.0
	run2._check_wave_clear()
	check(run2._goals.is_empty(), "under 3 minutes meets Swift")
	run2.free()
	gd.apply({})
	gd.save_now()
	return true


## The Ember Ward barrier (world_look.md §3).
func test_ember_ward() -> bool:
	var run: Node = await _empty_run()
	var off := _monster_at(run, Vector2(run.ward.cx, run.ward.y_at(run.ward.cx) - 4.0))
	check(off.ward == null, "without Ember Ward nothing claws")
	off.free()
	run.state.modifiers[&"ward"] = 1.0
	check(run.ward_max() == roundi(run.state.max_hp * run.cfg.ward_hp_share), "ward HP = 30% of the Heart's")
	run.state.modifiers[&"ward_hp_pct"] = 0.2
	check(run.ward_max() == roundi(run.state.max_hp * run.cfg.ward_hp_share * 1.2), "Thick Ward adds 20%")
	var m := _monster_at(run, Vector2(run.ward.cx, run.ward.y_at(run.ward.cx) - m_radius_guess()))
	m.speed = 30.0
	await physics_frame
	await physics_frame
	check(m.clawing and run.ward_damage == m.attack, "a monster at the arc claws its attack at once (%d)" % run.ward_damage)
	var y := m.position.y
	for i in 65:
		await physics_frame
	check(run.ward_damage == 2 * m.attack and is_equal_approx(m.position.y, y), "it stands and claws again after a second")
	check(run.state.hp == run.state.max_hp and not run.state.heart_hit, "the Heart is not hurt")
	var below := _monster_at(run, Vector2(run.ward.cx + 40, run.ward.y_at(run.ward.cx + 40) + 20.0))
	await physics_frame
	await physics_frame
	check(below.position.y <= run.ward.y_at(below.position.x) - below.radius + 0.5, "a monster below the arc is held on its outer side")
	run.ward_damage = run.ward_max() - 1
	run._on_clawed(m)
	check(run.ward_broken and not run.ward_up() and m.ward == null and below.ward == null, "at 0 the ward breaks and monsters walk on")
	var b: CreatureBall = run._spawn_ball(run.launcher, Vector2.UP)
	check(b.ward == null, "the next shot bounces off the flat line")
	b.free()
	await physics_frame
	await physics_frame
	check(m.position.y > y, "the monster walks on to the Heart")
	run.free()
	return true


func m_radius_guess() -> float:
	return 10.0


## Tree screen layout (prototype §4 "Tree screen"): every node placed, names, levels and costs
## clear of each other and of other squares at zoom 1.
func test_tree_layout() -> bool:
	var gd: Node = root.get_node("GameData")
	gd.apply({})
	var ts: Node = load(TREE_SCREEN).make(&"fire", load("res://data/themes/fire.tres"))
	root.add_child(ts)
	await process_frame
	var seen := {}
	for n: TreeNodeData in ts.tree.nodes.values():
		check(not seen.has(n.pos), "%s has its own place" % n.id)
		seen[n.pos] = true
	var rects: Array = ts.label_rects()
	for n: TreeNodeData in ts.tree.nodes.values():
		var s: float = ts.KEY_SIZE if n.keystone else ts.NODE_SIZE
		rects.append(Rect2(n.pos - Vector2(s, s) / 2.0, Vector2(s, s)))
	var clashes: Array[String] = []
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				clashes.append("%s / %s" % [rects[i], rects[j]])
	check(clashes.is_empty(), "no labels or squares overlap (%d): %s" % [clashes.size(), ", ".join(clashes.slice(0, 4))])
	ts.free()
	return true


## Tree screen: states, buying (one and max), hover box text, path, view moves, opening from
## the results and closing back to them.
func test_tree_screen() -> bool:
	var gd: Node = root.get_node("GameData")
	gd.apply({})
	gd.tree_view.clear()
	var p: Dictionary = gd.progress(&"fire")
	p.valor = 100.0
	var ts: Node = load(TREE_SCREEN).make(&"fire", load("res://data/themes/fire.tres"))
	root.add_child(ts)
	await process_frame
	check(ts.state(&"b_horns") == &"buy" and ts.state(&"b_burn") == &"locked", "a first node can be bought, its child is locked")
	check(ts.state(&"b_magma") == &"later" and ts.state(&"c_brave") == &"goal", "later and goal states")
	check(ts.state(&"v_market") == &"later", "later wins over locked")
	check(ts.why(&"b_burn") == "Needs Sharp Horns", "the hover box says what is missing")
	check(ts.path_to(&"b_wild").keys().size() == 2, "the path to Wildfire lights Hot Hooves and Sharp Horns")
	check(ts.buy(&"b_horns") == 1 and p.nodes.b_horns == 1 and is_equal_approx(p.valor, 81.0), "BUY buys one level and spends its cost")
	check(ts.state(&"b_horns") == &"owned", "then it is owned")
	var v: float = p.valor
	var n: int = ts.buy(&"b_horns", true)
	var spent := 0.0
	for i in n:
		spent += (ts.tree.nodes[&"b_horns"] as TreeNodeData).cost_at(1 + i)
	check(n >= 2 and is_equal_approx(p.valor, v - spent) and not ts.tree.can_buy(p, &"b_horns"), "Shift buys as many levels as the Valor allows (%d)" % n)
	p.valor = 0.0
	check(ts.buy(&"l_legs", true) == 0 and ts.why(&"l_legs") == "Need 24 more Valor", "no Valor: nothing bought, says how much is missing")
	var saved := SaveGame.read(TEST_SAVE)
	check(int(saved.data.worlds.fire.nodes.b_horns) == p.nodes.b_horns, "each buy is saved at once")
	# View: zoom keeps the point under the pointer, Space goes home, the view is remembered.
	var at := Vector2(500, 100)
	var w: Vector2 = ts.to_world(at)
	ts.zoom_step(1, at)
	check(ts.zoom == 1.5 and ts.to_world(at).distance_to(w) < 0.01, "wheel zooms around the pointer")
	ts.center = Vector2(99999, 0)
	ts._clamp_view()
	check(ts.center.x <= ts._bounds.end.x + ts.MARGIN, "the view stays near the tree")
	ts.close()
	await process_frame
	check(gd.tree_view.fire.zoom == 1.5, "the last view is kept for the next open")
	# From the results and back.
	var run: Node = await _empty_run()
	run._game_over(false)
	var res: Node = run._overlay
	var up: Button = res.find_child("UpgradeTree", true, false)
	check(up != null, "results have an UPGRADE TREE button")
	up.pressed.emit()
	var tree_screen: Node = run.get_node_or_null("TreeScreen")
	check(tree_screen != null and not res.visible, "it opens the tree and hides the results")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	tree_screen._input(esc)
	await process_frame
	check(not is_instance_valid(tree_screen) and res.visible and run.phase == run.Phase.GAME_OVER, "Esc closes it back to the results")
	run.free()
	p.valor = 0.0
	p.nodes.clear()
	gd.save_now()
	return true


## The time limit (prototype §3): drains, kills refill it (capped), the tree adds to it, and at
## 0 the monsters rush the Heart and the attempt ends as TIME'S UP with the Valor kept.
func test_time_limit() -> bool:
	var cfg := run2_cfg()
	var sim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/pacing/fire_chapter.json"))
	check(is_equal_approx(cfg.time_start, sim.time_start) and is_equal_approx(cfg.time_max, sim.time_max)
		and is_equal_approx(cfg.time_per_kill, sim.time_per_kill), "timer numbers match the pacing model")
	for i in _boss_wave(cfg):
		var k := 0
		for g in cfg.waves[i].groups():
			k += g.count * (1 + (g.monster.split.count if g.monster.split else 0))
		check(k == int(sim.wave_kills[i]), "wave %d kills %d match the model (%d)" % [i + 1, k, sim.wave_kills[i]])
	var st := RunState.new(cfg, null, 1)
	check(is_equal_approx(st.time_left, cfg.time_start), "the timer starts at time_start")
	check(not st.tick_time(10.0) and is_equal_approx(st.time_left, cfg.time_start - 10.0 * cfg.time_drain), "it drains per second")
	st.add_kill_time(false)
	st.add_kill_time(true)
	check(is_equal_approx(st.time_left, cfg.time_start - 10.0 + cfg.time_per_kill + cfg.time_per_elite), "a kill and an elite kill add their seconds")
	for i in 200:
		st.add_kill_time(false)
	check(is_equal_approx(st.time_left, cfg.time_max), "never above time_max")
	st.apply_tree({&"time_bonus": 20.0, &"kill_time_bonus": 0.4})
	check(is_equal_approx(st.time_left, cfg.time_start + 20.0) and is_equal_approx(st.time_cap(), cfg.time_max + 20.0), "Long Fuse adds to the start and the cap")
	st.add_kill_time(false)
	check(is_equal_approx(st.time_left, cfg.time_start + 20.0 + cfg.time_per_kill + 0.4), "Kindling adds per kill")
	check(st.tick_time(999.0) and is_equal_approx(st.time_left, 0.0) and not st.tick_time(1.0), "running out reports once")
	# In a run.
	var gd: Node = root.get_node("GameData")
	gd.apply({})
	var run: Node = await _empty_run()
	var m := _monster_at(run, run.arena.get_center())
	var before: float = run.state.time_left
	m.take_damage(m.max_hp * 2.0)
	await physics_frame
	check(run.state.time_left > before, "a kill puts time back")
	var far := _monster_at(run, run.arena.get_center() + Vector2(0, -60))
	var d0: float = far.position.distance_to(run.heart_pos)
	var valor: float = run.state.valor
	run.state.time_left = 0.001
	await physics_frame
	await physics_frame
	check(run.phase == run.Phase.RUSH and run.state.stats.time_up, "at 0 the monsters rush the Heart")
	for i in 10:
		await physics_frame
	check(far.position.distance_to(run.heart_pos) < d0, "they move toward the Heart")
	for i in int(run.cfg.rush_time * 60) + 10:
		await physics_frame
	check(run.phase == run.Phase.GAME_OVER and run.state.hp <= 0, "then the Heart breaks and the attempt ends")
	var texts := []
	for l in run._overlay.find_children("*", "Label", true, false):
		texts.append(l.text)
	check("TIME'S UP" in texts, "the results say TIME'S UP (%s)" % [texts])
	check(gd.progress(&"fire").valor >= valor and valor > 0.0, "the Valor earned is kept")
	run.free()
	return true

