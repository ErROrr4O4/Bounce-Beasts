## One run: floors of pegs and enemies, aim-and-launch turns, upgrades between floors.
## Greybox: everything is drawn with shapes. Tuning lives in data/run/run_config.tres.
extends Node2D

signal run_ended(won: bool, stats: Dictionary)

enum Phase { AIMING, SHOOTING, ENEMY_TURN, UPGRADE, GAME_OVER }

const CONFIG_PATH := "res://data/run/run_config.tres"
const RUN_LOG := "user://runs.log"
const HUD_TOP := 64.0
const LAUNCHER_Y := 92.0
const PREVIEW_TIME := 0.45

## Bot mode plays by itself (used by tests and balance checks).
@export var bot := false
@export var run_seed := 0

var cfg: RunConfig
var state: RunState
var phase := Phase.AIMING
var view := Vector2(360, 640)
var launcher := Vector2.ZERO
var board_top := 150.0
var board_bottom := 560.0
var aiming := false
var aim_dir := Vector2.DOWN
var combo := 0
var shot_time := 0.0
var live_balls := 0
var floor_clear_pending := false
var run_time := 0.0
var _bot_wait := 0.0

var _board: Node2D
var _balls: Node2D
var _fx: Node2D
var _hud: CanvasLayer
var _hp_fill: ColorRect
var _hp_label: Label
var _floor_label: Label
var _combo_label: Label
var _next_label: RichTextLabel
var _debug_label: Label
var _overlay: Control


func _ready() -> void:
	cfg = load(CONFIG_PATH)
	state = RunState.new(cfg, GameData.creatures, run_seed)
	view = get_viewport_rect().size
	launcher = Vector2(view.x / 2.0, LAUNCHER_Y)
	board_bottom = view.y - 90.0
	RenderingServer.set_default_clear_color(Color(0.113, 0.106, 0.18))
	_board = Node2D.new()
	_balls = Node2D.new()
	_fx = Node2D.new()
	add_child(_board)
	add_child(_balls)
	add_child(_fx)
	_build_walls()
	_build_hud()
	_build_floor()


# ---------------------------------------------------------------- board

func _build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = CreatureBall.LAYER_BOARD
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.1
	mat.friction = 0.0
	walls.physics_material_override = mat
	var h := view.y * 2.0
	for rect: Rect2 in [Rect2(-40, -h / 2, 40, h * 2), Rect2(view.x, -h / 2, 40, h * 2),
			Rect2(0, HUD_TOP - 40, view.x, 40)]:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var col := CollisionShape2D.new()
		col.shape = shape
		col.position = rect.position + rect.size / 2.0
		walls.add_child(col)
	add_child(walls)


func _build_floor() -> void:
	for c in _board.get_children():
		c.queue_free()
	var f := state.current_floor()
	var rng := state.rng
	# Enemy positions first, so pegs can keep clear of them.
	var enemy_spots: Array[Vector2] = []
	if f.boss:
		enemy_spots.append(Vector2(view.x / 2.0, lerpf(board_top, board_bottom, 0.5)))
	else:
		var tries := 0
		while enemy_spots.size() < f.enemy_count and tries < 500:
			tries += 1
			var p := Vector2(rng.randf_range(40.0, view.x - 40.0),
					rng.randf_range(board_top + 60.0, board_bottom - 50.0))
			var ok := true
			for q in enemy_spots:
				if p.distance_to(q) < 80.0:
					ok = false
			if ok:
				enemy_spots.append(p)
	var enemy_r := f.boss_radius if f.boss else f.enemy_radius
	# Staggered peg grid with jitter.
	var cols := f.peg_cols
	var spacing_x := (view.x - 40.0) / cols
	var spacing_y: float = (board_bottom - board_top) / maxi(1, f.peg_rows - 1)
	for row in f.peg_rows:
		var offset := spacing_x / 2.0 if row % 2 == 1 else 0.0
		for col in cols + 1:
			var p := Vector2(20.0 + col * spacing_x + offset, board_top + row * spacing_y)
			p += Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * f.peg_jitter
			if p.x < 12.0 or p.x > view.x - 12.0:
				continue
			var blocked := false
			for q in enemy_spots:
				if p.distance_to(q) < enemy_r + cfg.peg_radius + 10.0:
					blocked = true
			if blocked:
				continue
			var peg := Peg.new()
			peg.position = p
			peg.setup(cfg.peg_radius, cfg.peg_bounce)
			_board.add_child(peg)
	for p in enemy_spots:
		var e := Enemy.new()
		e.position = p
		if f.boss:
			e.setup(f.boss_hp, f.boss_attack, f.boss_radius, true)
		else:
			e.setup(f.enemy_hp, f.enemy_attack, f.enemy_radius, false)
		_board.add_child(e)
	floor_clear_pending = false
	phase = Phase.AIMING
	_refresh_hud()
	queue_redraw()


func enemies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for c in _board.get_children():
		if c is Enemy and not c.dead:
			out.append(c)
	return out


func pegs() -> Array[Peg]:
	var out: Array[Peg] = []
	for c in _board.get_children():
		if c is Peg and not c.is_queued_for_deletion():
			out.append(c)
	return out


# ---------------------------------------------------------------- input and launch

func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.AIMING or bot:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			aiming = true
			_update_aim(event.position)
		elif aiming:
			aiming = false
			_update_aim(event.position)
			if event.position.distance_to(launcher) > 24.0:
				launch()
		queue_redraw()
	elif event is InputEventScreenDrag and aiming:
		_update_aim(event.position)


func _update_aim(p: Vector2) -> void:
	var d := p - launcher
	d.y = maxf(d.y, 12.0)  # always aim at least slightly downward
	aim_dir = d.normalized()
	queue_redraw()


func launch_speed() -> float:
	return cfg.launch_speed * (1.0 + state.mod(&"launch_speed_bonus"))


func launch() -> void:
	if phase != Phase.AIMING:
		return
	var c := state.next_creature()
	state.shots_taken += 1
	state.stats.shots += 1
	combo = 0
	shot_time = 0.0
	phase = Phase.SHOOTING
	_spawn_ball(c, launcher + aim_dir * 16.0, aim_dir * launch_speed(), 1.0, false)
	_refresh_hud()
	queue_redraw()


func _spawn_ball(c: CreatureData, pos: Vector2, vel: Vector2, scale_factor: float, child: bool) -> CreatureBall:
	var b := CreatureBall.new()
	b.position = pos
	b.setup(c, cfg.creature_radius * scale_factor, c.bounciness + state.mod(&"bounce_bonus"), cfg,
			view.y + 30.0)
	b.damage_scale = scale_factor
	b.is_split_child = child
	b.linear_velocity = vel
	b.hit.connect(_on_ball_hit)
	b.finished.connect(_on_ball_finished)
	_balls.add_child(b)
	live_balls += 1
	return b


# ---------------------------------------------------------------- shot resolution

func _on_ball_hit(ball: CreatureBall, body: Node) -> void:
	if phase != Phase.SHOOTING or not is_instance_valid(ball):
		return
	var ability := ball.creature.on_hit_ability
	if body is Peg:
		var peg: Peg = body
		combo += 1
		state.stats.peg_hits += 1
		state.record_combo(combo)
		peg.flash()
		ball.flash()
		if peg.burning:
			_explode(peg)
		elif ability == &"ignite_peg":
			peg.set_burning(true)
			state.stats.ignites += 1
		if ability == &"chain_zap":
			_zap(ball)
		_refresh_combo()
	elif body is Enemy:
		var e: Enemy = body
		state.stats.enemy_hits += 1
		ball.flash()
		_damage_enemy(e, state.compute_damage(ball.creature, combo, ball.damage_scale))
		if ability == &"split" and not ball.has_split and not ball.is_split_child:
			ball.has_split = true
			_split.call_deferred(ball)


func _explode(peg: Peg) -> void:
	if not is_instance_valid(peg) or not peg.burning:
		return
	peg.set_burning(false)
	state.stats.explosions += 1
	var r := cfg.ignite_explosion_radius * (1.0 + state.mod(&"explosion_radius_bonus"))
	var dmg := cfg.ignite_explosion_damage + int(state.mod(&"explosion_damage_bonus"))
	Fx.ring(_fx, peg.position, r, Color(1, 0.55, 0.2))
	for e in enemies():
		if e.position.distance_to(peg.position) <= r + e.radius:
			_damage_enemy(e, dmg)
	# Chain reaction: other burning pegs in range go off a moment later.
	for p in pegs():
		if p != peg and p.burning and p.position.distance_to(peg.position) <= r:
			get_tree().create_timer(0.08).timeout.connect(_explode.bind(p))


func _zap(ball: CreatureBall) -> void:
	var target: Enemy = null
	var best := INF
	for e in enemies():
		var d := e.position.distance_to(ball.position)
		if d < best:
			best = d
			target = e
	if target:
		state.stats.zaps += 1
		Fx.line(_fx, ball.position, target.position, Color(1, 0.95, 0.4))
		_damage_enemy(target, cfg.zap_damage + int(state.mod(&"zap_damage_bonus")))


func _split(ball: CreatureBall) -> void:
	if not is_instance_valid(ball) or phase != Phase.SHOOTING:
		return
	var n := cfg.split_count + int(state.mod(&"split_count_bonus"))
	state.stats.splits += 1
	var v := ball.linear_velocity
	for i in n:
		var angle := 0.45 * (1.0 if i % 2 == 0 else -1.0) * (1 + i / 2)
		_spawn_ball(ball.creature, ball.position, v.rotated(angle), cfg.split_scale, true)
	ball.linear_velocity = v.rotated(-0.2)
	Fx.ring(_fx, ball.position, 20.0, ball.creature.placeholder_color, 0.2)


func _damage_enemy(e: Enemy, dmg: int) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	state.stats.damage += dmg
	_float_text(e.position + Vector2(randf_range(-8, 8), -e.radius), str(dmg),
			Color(1, 0.95, 0.5) if dmg >= 10 else Color.WHITE, 12 + mini(dmg, 20))
	if e.take_damage(dmg):
		state.stats.kills += 1
		_check_floor_clear()


func _on_ball_finished(_ball: CreatureBall) -> void:
	live_balls -= 1


func _physics_process(delta: float) -> void:
	if phase == Phase.GAME_OVER:
		return
	run_time += delta
	if phase == Phase.SHOOTING:
		shot_time += delta
		if live_balls <= 0 and not floor_clear_pending:
			_end_shot()


func _end_shot() -> void:
	phase = Phase.ENEMY_TURN
	_combo_label.visible = false
	var attackers := enemies()
	var total := 0
	for e in attackers:
		total += e.attack
		e.play_attack()
	if total > 0:
		state.damage_player(total)
		_float_text(Vector2(70, HUD_TOP - 10), "-%d" % total, Color(1, 0.35, 0.35), 18)
	_refresh_hud()
	await get_tree().create_timer(0.45).timeout
	if phase != Phase.ENEMY_TURN:
		return
	if state.is_dead():
		_game_over(false)
	else:
		phase = Phase.AIMING
		queue_redraw()


func _check_floor_clear() -> void:
	if floor_clear_pending or not enemies().is_empty():
		return
	floor_clear_pending = true
	state.stats.floors_cleared += 1
	await get_tree().create_timer(0.9).timeout
	for b in _balls.get_children():
		if b is CreatureBall:
			b.finish()
	live_balls = 0
	if state.is_last_floor():
		_game_over(true)
	else:
		_show_upgrades()


# ---------------------------------------------------------------- upgrades and game over

func _show_upgrades() -> void:
	phase = Phase.UPGRADE
	_combo_label.visible = false
	var choices := state.roll_upgrade_choices()
	if bot:
		_pick_upgrade(choices[state.rng.randi_range(0, choices.size() - 1)])
		return
	var box := _open_overlay("Floor cleared! Pick one:")
	for u in choices:
		var b := Button.new()
		b.text = "%s\n%s" % [u.display_name, u.description]
		b.custom_minimum_size = Vector2(0, 64)
		b.add_theme_font_size_override("font_size", 13)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(_pick_upgrade.bind(u))
		box.add_child(b)


func _pick_upgrade(u: UpgradeData) -> void:
	state.apply_upgrade(u)
	_close_overlay()
	state.floor_index += 1
	_build_floor()


func _game_over(won: bool) -> void:
	phase = Phase.GAME_OVER
	aiming = false
	var s: Dictionary = state.stats.duplicate()
	s.won = won
	s.floor = state.floor_index + 1
	s.time_s = snappedf(run_time, 0.1)
	s.upgrades = state.picked_upgrades
	_log_run(s)
	run_ended.emit(won, s)
	if bot:
		return
	var title := "VICTORY!" if won else "Defeated on %s" % state.current_floor().display_name
	var box := _open_overlay(title)
	var info := Label.new()
	info.text = "Time %ds   Shots %d\nBest combo %d   Damage %d   Kills %d" % [
			int(run_time), s.shots, s.best_combo, s.damage, s.kills]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 12)
	box.add_child(info)
	var again := Button.new()
	again.text = "Run again"
	again.custom_minimum_size = Vector2(0, 56)
	again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	box.add_child(again)
	var menu := Button.new()
	menu.text = "Menu"
	menu.custom_minimum_size = Vector2(0, 40)
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/boot/boot.tscn"))
	box.add_child(menu)


func _log_run(s: Dictionary) -> void:
	var line := JSON.stringify(s)
	print("RUN ", line)
	var f := FileAccess.open(RUN_LOG, FileAccess.READ_WRITE if FileAccess.file_exists(RUN_LOG) else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(line)


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	var top := ColorRect.new()
	top.color = Color(0.07, 0.06, 0.12)
	top.size = Vector2(view.x, HUD_TOP - 20)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(top)
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.25, 0.1, 0.12)
	hp_bg.position = Vector2(10, 10)
	hp_bg.size = Vector2(130, 14)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hp_bg)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.35, 0.9, 0.45)
	_hp_fill.position = hp_bg.position
	_hp_fill.size = hp_bg.size
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_hp_fill)
	_hp_label = _label(Vector2(10, 24), 11)
	_floor_label = _label(Vector2(150, 8), 13)
	_floor_label.size = Vector2(view.x - 160, 20)
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label = _label(Vector2(0, view.y * 0.5 - 140), 28)
	_combo_label.size = Vector2(view.x, 40)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_label.modulate = Color(1, 1, 1, 0.55)
	_combo_label.visible = false
	_next_label = RichTextLabel.new()
	_next_label.bbcode_enabled = true
	_next_label.fit_content = true
	_next_label.scroll_active = false
	_next_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_next_label.position = Vector2(10, view.y - 34)
	_next_label.size = Vector2(view.x - 20, 30)
	_next_label.add_theme_font_size_override("normal_font_size", 12)
	_hud.add_child(_next_label)
	_debug_label = _label(Vector2(150, 28), 9)
	_debug_label.size = Vector2(view.x - 160, 14)
	_debug_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_debug_label.modulate = Color(1, 1, 1, 0.5)


func _label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(l)
	return l


func _refresh_hud() -> void:
	if _hp_label == null:
		return
	_hp_fill.size.x = 130.0 * float(state.hp) / state.max_hp
	_hp_label.text = "HP %d / %d" % [state.hp, state.max_hp]
	_floor_label.text = "%s  (%d/%d)" % [state.current_floor().display_name, state.floor_index + 1,
			cfg.floors.size()]
	var parts: Array[String] = []
	var up := state.upcoming(3)
	for i in up.size():
		var c := up[i]
		var txt := "[color=#%s]%s%s[/color]" % [c.placeholder_color.to_html(false),
				"> " if i == 0 else "", c.display_name]
		parts.append(("[b]%s[/b]" % txt) if i == 0 else txt)
	_next_label.text = "Next: " + "   ".join(parts)


func _refresh_combo() -> void:
	if combo >= 3:
		_combo_label.visible = true
		_combo_label.text = "x%d COMBO" % combo
		_combo_label.add_theme_font_size_override("font_size", mini(18 + combo, 44))


func _float_text(pos: Vector2, text: String, color: Color, font_size: int) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos - Vector2(20, 10)
	l.size = Vector2(40, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	l.add_theme_constant_override("outline_size", 4)
	l.z_index = 10
	_fx.add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 26.0, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)


func _open_overlay(title: String) -> VBoxContainer:
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.size = view
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.size = view
	_overlay.add_child(dim)
	var box := VBoxContainer.new()
	box.position = Vector2(30, view.y * 0.28)
	box.size = Vector2(view.x - 60, 0)
	box.add_theme_constant_override("separation", 10)
	_overlay.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size", 20)
	box.add_child(t)
	_hud.add_child(_overlay)
	return box


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


# ---------------------------------------------------------------- per-frame

func _process(delta: float) -> void:
	if _debug_label:
		_debug_label.text = "fps %d  combo %d  t %.1f  balls %d" % [Engine.get_frames_per_second(), combo,
				shot_time, live_balls]
	if bot and phase == Phase.AIMING:
		_bot_wait += delta
		if _bot_wait > 0.25:
			_bot_wait = 0.0
			_bot_aim()
			launch()


func _bot_aim() -> void:
	var targets := enemies()
	var target := targets[state.rng.randi_range(0, targets.size() - 1)].position if not targets.is_empty() \
			else Vector2(view.x / 2.0, board_bottom)
	aim_dir = (target - launcher).normalized().rotated(state.rng.randf_range(-0.25, 0.25))
	aim_dir.y = maxf(aim_dir.y, 0.05)
	aim_dir = aim_dir.normalized()


func _draw() -> void:
	# Launcher with the next creature loaded.
	var next := state.next_creature() if state else null
	draw_circle(launcher, 16.0, Color(0.2, 0.18, 0.3))
	if next and phase == Phase.AIMING:
		draw_circle(launcher, cfg.creature_radius, next.placeholder_color)
	# Aim guide: ballistic preview dots.
	if phase == Phase.AIMING and (aiming or bot):
		var g := Vector2(0, float(ProjectSettings.get_setting("physics/2d/default_gravity")) * cfg.gravity_scale)
		var p := launcher
		var v := aim_dir * launch_speed()
		var dt := PREVIEW_TIME / 14.0
		for i in 14:
			p += v * dt
			v += g * dt
			draw_circle(p, 2.5 - i * 0.12, Color(1, 1, 1, 0.8 - i * 0.05))
	elif phase == Phase.AIMING:
		draw_string(ThemeDB.fallback_font, Vector2(0, LAUNCHER_Y + 40), "drag to aim, release to launch",
				HORIZONTAL_ALIGNMENT_CENTER, view.x, 11, Color(1, 1, 1, 0.45))
