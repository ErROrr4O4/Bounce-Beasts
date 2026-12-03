## One run: real-time waves of monsters march down; the player taps a squad slot, drags to
## aim and launches creatures upward. Creatures bounce off walls and monsters only.
## Greybox shapes in the concept-art palette. Tuning lives in data/run/run_config.tres.
extends Node2D

signal run_ended(won: bool, stats: Dictionary)

enum Phase { PLAYING, UPGRADE, GAME_OVER }
enum Slot { READY, OUT, COOLDOWN }

const CONFIG_PATH := "res://data/run/run_config.tres"
const HUB_SCENE := "res://scenes/meta/hub.tscn"
const RUN_LOG := "user://runs.log"
## Grass margin each side of the arena.
const SIDE := 8.0
## Squad slot button size; the squad row sits bottom right, opposite the HP bar.
const SLOT := Vector2(44, 48)
const SLOT_GAP := 4.0
const BAR_W := 116.0
const TOP_Y := 44.0
const BOTTOM_UI := 70.0

# UI frame colours (shared by all worlds). Floor colours come from the world's BiomeData.
const C_UI := Color("1b2236")
const C_UI_BORDER := Color("4a5f8a")
const C_UI_TEXT := Color("dfe8f2")
const C_UI_GOLD := Color("c9a04a")
const C_DANGER := Color("d9534a")

## Bot mode plays by itself (used by tests and balance checks).
@export var bot := false
## With bot: the bot plays with every effect, sound and hit-stop on (for recording clips).
@export var showcase := false
## Start at this wave (0 = first); for clips and checks of later waves.
@export var start_wave := 0
## Bot runs without showcase skip effects, sound and hit-stop.
var quiet := false
@export var run_seed := 0
## Squad for this run (creature ids). Empty: the player's pick (GameData.squad), else the config.
@export var squad_ids: Array[StringName] = []

var cfg: RunConfig
var biome: BiomeData
var state: RunState
var phase := Phase.PLAYING
var view := Vector2(360, 640)
var launcher := Vector2.ZERO
var defend_y := 0.0
var arena := Rect2()
var aiming := false
var aim_dir := Vector2.UP
var aim_end := Vector2.ZERO
var selected := -1
var slot_state: Array[int] = []
var slot_cd: Array[float] = []
var run_time := 0.0
## Animation clock: keeps running between waves (run_time stops outside PLAYING).
var anim_t := 0.0
var spawned := 0
var resolved := 0
var spawn_timer := 0.0
var boss_spawned := false
var wave_clear_pending := false
var _bot_wait := 0.0
var _combo_hide_at := 0.0
var _tiles: Array[Vector2i] = []

var _balls: Node2D
var _monsters: Node2D
var _fx: Node2D
var _hud: CanvasLayer
var _hp_fill: ColorRect
var _hp_label: Label
var _wave_label: Label
var _wave_fill: ColorRect
var _combo_label: Label
var _debug_label: Label
var _slot_buttons: Array[Panel] = []
var _slot_art: Array[TextureRect] = []
var _slot_text: Array[Label] = []
var _overlay: Control
var _pause_button: Button
var _results_meter: Meter
## True while the pause menu is open (the tree is paused under it).
var paused := false
## True while a Restart/Quit confirm is open on top of the pause menu.
var confirming := false
var juice: Juice
var sfx: Sfx
## Glimbun's stored glow: the next launch deals this much more damage (0.2 = +20%).
var glow_bonus := 0.0
var _quills: Node2D
var _vortices: Node2D


func _ready() -> void:
	# The stage picked on the pre-battle screen, else the default run (tests, bot, clips).
	cfg = GameData.current_stage.config if GameData.current_stage else load(CONFIG_PATH)
	biome = cfg.biome
	var ids: Array[StringName] = squad_ids
	if ids.is_empty() and not bot:
		ids = GameData.squad
	state = RunState.new(cfg, GameData.creatures, run_seed, ids)
	if GameData.preview_form > 0 and not bot:
		state.forms.fill(GameData.preview_form)
	view = get_viewport_rect().size
	arena = Rect2(SIDE, TOP_Y, view.x - SIDE * 2.0, view.y - TOP_Y - BOTTOM_UI)
	launcher = Vector2(arena.get_center().x, arena.end.y - 40.0)
	defend_y = launcher.y - 34.0
	RenderingServer.set_default_clear_color(biome.edge)
	for i in state.squad.size():
		slot_state.append(Slot.READY)
		slot_cd.append(0.0)
	selected = 0
	for i in 60:
		_tiles.append(Vector2i(state.rng.randi_range(0, 30), state.rng.randi_range(0, 50)))
	_monsters = Node2D.new()
	_balls = Node2D.new()
	_fx = Node2D.new()
	add_child(_monsters)
	add_child(_balls)
	add_child(_fx)
	_quills = Node2D.new()
	_vortices = Node2D.new()
	add_child(_vortices)
	add_child(_quills)
	juice = Juice.new()
	juice.setup(cfg.feel, view / 2.0, _fx)
	add_child(juice)
	juice.make_current()
	sfx = Sfx.new()
	sfx.setup(cfg.feel)
	quiet = bot and not showcase
	sfx.muted = quiet
	add_child(sfx)
	_build_walls()
	_build_hud()
	state.wave_index = clampi(start_wave, 0, cfg.waves.size() - 1)
	_start_wave()


# ---------------------------------------------------------------- arena and waves

func _build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = CreatureBall.LAYER_ARENA
	var h := view.y * 3.0
	for rect: Rect2 in [Rect2(arena.position.x - 40, -h, 40, h * 3), Rect2(arena.end.x, -h, 40, h * 3),
			Rect2(arena.position.x - 40, arena.position.y - 40, arena.size.x + 80, 40)]:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var col := CollisionShape2D.new()
		col.shape = shape
		col.position = rect.position + rect.size / 2.0
		walls.add_child(col)
	add_child(walls)


func _start_wave() -> void:
	spawned = 0
	resolved = 0
	spawn_timer = 0.6
	boss_spawned = false
	wave_clear_pending = false
	phase = Phase.PLAYING
	selected = 0
	if _pause_button:
		_pause_button.visible = not bot and not showcase
	sfx.play(&"chime")
	_refresh_hud()


func _wave_total() -> int:
	var w := state.current_wave()
	return w.monster_count + (1 if w.boss else 0)


func _spawn_monster(boss: bool) -> void:
	var w := state.current_wave()
	var r := w.boss_radius if boss else w.monster_radius
	var m := Enemy.new()
	var margin := r + w.wobble + 4.0
	m.position = Vector2(arena.get_center().x if boss else state.rng.randf_range(arena.position.x + margin,
			arena.end.x - margin), arena.position.y + r + 4.0)
	var speed_mult := maxf(0.2, 1.0 + state.mod(&"monster_speed_bonus"))
	if boss:
		m.setup(w.boss_hp, w.boss_attack, r, w.boss_speed * speed_mult, 6.0, true, defend_y, 0.0)
	else:
		m.setup(w.monster_hp, w.monster_attack, r, w.monster_speed * speed_mult, w.wobble, false, defend_y,
				state.rng.randf() * TAU)
	var depth := cfg.boss_entrance_depth if boss else state.rng.randf_range(cfg.entrance_depth_min, cfg.entrance_depth_max)
	m.rush_until_y = arena.position.y + arena.size.y * depth
	m.rush_speed = cfg.entrance_speed
	m.rush_ease = cfg.entrance_ease
	m.min_x = arena.position.x
	m.max_x = arena.end.x
	m.anim = cfg.feel
	m.burn_fx = cfg.burn_fx
	m.control_limit = cfg.control_limit
	m.control_immunity = cfg.control_immunity
	m.control_decay = cfg.control_decay
	m.art = w.boss_monster if boss else w.monster
	m.died.connect(_on_monster_died)
	m.reached_line.connect(_on_monster_reached)
	m.burn_ticked.connect(_on_burn_tick)
	_monsters.add_child(m)


func monsters() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for c in _monsters.get_children():
		if c is Enemy and not c.dead:
			out.append(c)
	return out


func _on_monster_died(m: Enemy) -> void:
	resolved += 1
	state.stats.kills += 1
	var f := cfg.feel
	juice.sparks(m.position, f.kill_sparks, Color(1, 0.6, 0.2))
	var look := m.art as MonsterData
	if look and look.death_fx and not quiet:
		FxSprite.spawn(_fx, look.death_fx, m.position + Vector2(0, m.radius * 0.9))
	juice.add_trauma(f.boss_kill_trauma if m.is_boss else f.kill_trauma)
	sfx.play(&"boss_kill" if m.is_boss else &"kill")
	if not juice.is_stopped() and not quiet:
		juice.hit_stop(f.boss_kill_stop if m.is_boss else f.kill_stop)
	if m.burn_left > 0.0:  # is_burning() is false once dead
		_spread_fire(m)
	_check_wave_clear()


func _on_monster_reached(m: Enemy) -> void:
	if m.dead:
		return
	m.leak()
	resolved += 1
	state.stats.leaks += 1
	state.damage_player(m.attack)
	juice.add_trauma(cfg.feel.leak_trauma)
	sfx.play(&"leak")
	_float_text(Vector2(m.position.x, defend_y), "-%d" % m.attack, Color(1, 0.35, 0.35), 22)
	Fx.ring(_fx, m.position, m.radius * 2.0, Color(1, 0.3, 0.3), 0.3)
	_refresh_hud()
	if state.is_dead():
		_game_over(false)
	else:
		_check_wave_clear()


func _check_wave_clear() -> void:
	if wave_clear_pending or phase != Phase.PLAYING or resolved < _wave_total():
		return
	wave_clear_pending = true
	state.stats.waves_cleared += 1
	await get_tree().create_timer(0.8).timeout
	if phase != Phase.PLAYING:
		return
	for b in _balls.get_children():
		if b is CreatureBall:
			b.finish()
	for i in slot_state.size():
		slot_state[i] = Slot.READY
	if state.is_last_wave():
		_game_over(true)
	else:
		_show_upgrades()


# ---------------------------------------------------------------- squad and launching

## Creatures launch automatically in squad order (no choosing). A creature still out from its
## last shot is skipped so nobody waits; every wave starts again from the first slot.
func _advance_slot() -> void:
	selected = (selected + 1) % slot_state.size()
	_skip_busy_slot()


## If the creature whose turn it is is still out, the next one in order that is home goes.
func _skip_busy_slot() -> void:
	if slot_state[selected] == Slot.READY:
		return
	for k in range(1, slot_state.size()):
		var i := (selected + k) % slot_state.size()
		if slot_state[i] == Slot.READY:
			selected = i
			return


func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.PLAYING or bot:
		return
	if event.is_action_pressed(&"ui_cancel"):
		pause()
		get_viewport().set_input_as_handled()
		return
	# A touch on the pause button is the button's, never the start of an aim.
	if (event is InputEventScreenTouch or event is InputEventScreenDrag) and not aiming \
			and _pause_button and _pause_button.get_global_rect().grow(6).has_point(event.position):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if selected >= 0 and slot_state[selected] == Slot.READY:
				aiming = true
				_update_aim(event.position)
		elif aiming:
			aiming = false
			_update_aim(event.position)
			launch()
		queue_redraw()
	elif event is InputEventScreenDrag and aiming:
		_update_aim(event.position)


## Touch above the launcher: aim at the finger. Touch below it: slingshot (pull back).
func _update_aim(p: Vector2) -> void:
	var d := p - launcher if p.y < launcher.y - 20.0 else launcher - p
	if d.length() < 4.0:
		d = Vector2.UP
	d = d.normalized()
	d.y = minf(d.y, -0.18)
	aim_dir = d.normalized()
	queue_redraw()


func launch_speed() -> float:
	return cfg.launch_speed * (1.0 + state.mod(&"launch_speed_bonus") + squad_speed_aura())


## Squad auras (Cometail): every creature launches this much faster while it is in the squad.
func squad_speed_aura() -> float:
	var a := 0.0
	for c in state.squad:
		a += float(c.ability_params.get("squad_speed_aura", 0.0))
	return a


func launch() -> void:
	if phase != Phase.PLAYING or selected < 0 or slot_state[selected] != Slot.READY:
		return
	var c := state.squad[selected]
	state.stats.shots += 1
	slot_state[selected] = Slot.OUT
	var b := _spawn_ball(c, launcher, aim_dir, 1.0, false)
	b.set_meta("slot", selected)
	if glow_bonus > 0.0:
		b.boost = 1.0 + glow_bonus
		glow_bonus = 0.0
	sfx.play(&"launch")
	_advance_slot()
	_refresh_slots()
	queue_redraw()


func _spawn_ball(c: CreatureData, pos: Vector2, dir: Vector2, scale_factor: float, child: bool) -> CreatureBall:
	var b := CreatureBall.new()
	b.position = pos
	var form := state.form_of(c)
	b.setup(c, cfg.creature_radius * scale_factor * c.form_radius_scale(form), launch_speed(), cfg, launcher)
	b.art = c.art(form)
	b.art_scale = scale_factor
	b.damage_scale = scale_factor
	b.is_split_child = child
	if c.on_hit_ability == &"phase_pounce" and not child:
		b.pierce_left = int(state.ability(c, "pierce"))
	b.launch(dir)
	b.hit_monster.connect(_on_hit_monster)
	b.hit_wall.connect(_on_hit_wall)
	b.returned.connect(_on_ball_returned)
	_balls.add_child(b)
	return b


func _on_ball_returned(b: CreatureBall) -> void:
	if b.is_bubble:
		_bubble_pop(b)
	if not b.strung.is_empty():
		_string_flash(b)
	if b.is_split_child or not b.has_meta("slot"):
		return
	var i: int = b.get_meta("slot")
	slot_state[i] = Slot.COOLDOWN
	slot_cd[i] = cfg.return_cooldown


# ---------------------------------------------------------------- hits and abilities

func _on_hit_monster(ball: CreatureBall, m: Enemy) -> void:
	if phase != Phase.PLAYING:
		return
	state.stats.bounces += 1
	state.stats.monster_hits += 1
	state.record_combo(ball.bounces)
	ball.flash()
	var ability := ball.creature.on_hit_ability
	if ability == &"burn" and not m.dead:
		if not m.is_burning():
			state.stats.burns += 1
		m.ignite(cfg.burn_time, cfg.burn_tick)
	juice.sparks(ball.position.lerp(m.position, 0.5), cfg.feel.hit_sparks, ball.creature.placeholder_color)
	juice.add_trauma(cfg.feel.boss_hit_trauma if m.is_boss else cfg.feel.hit_trauma)
	sfx.play(&"hit", minf(ball.bounces * cfg.feel.combo_pitch_step, cfg.feel.combo_pitch_max))
	if ability == &"phase_pounce" and ball.just_pierced:
		state.stats.pierces += 1
		m.weaken(state.ability(ball.creature, "weak_time"), state.ability(ball.creature, "weak_mult"))
	_damage(m, hit_damage(ball), ball.bounces)
	if ability == &"split" and not ball.has_split and not ball.is_split_child:
		ball.has_split = true
		_split.call_deferred(ball)
	if not ball.is_split_child:
		ball.monster_hits += 1
		_batch2_on_hit(ball, m)
	_after_bounce(ball)
	_show_combo(ball.bounces)


func _on_hit_wall(ball: CreatureBall) -> void:
	if phase != Phase.PLAYING:
		return
	state.stats.bounces += 1
	state.record_combo(ball.bounces)
	sfx.play(&"wall")
	ball.wall_bounces += 1
	if ball.creature.on_hit_ability == &"lamp_flash" and not ball.is_split_child:
		_lamp_flash(ball)
	_after_bounce(ball)
	if ball.creature.on_hit_ability == &"wall_zap":
		var target: Enemy = null
		var best := INF
		for m in monsters():
			var d := m.position.distance_to(ball.position)
			if d < best:
				best = d
				target = m
		if target:
			state.stats.zaps += 1
			Fx.line(_fx, ball.position, target.position, Color(1, 0.95, 0.45))
			if cfg.zap_fx and not quiet:
				FxSprite.spawn(_fx, cfg.zap_fx, target.position)
			sfx.play(&"zap")
			_damage(target, cfg.zap_damage + int(state.mod(&"zap_damage_bonus")), 0)
	_show_combo(ball.bounces)


## Damage of one creature hit: base and combo, Zipwing's wall-bounce bonus, Glimbun's glow.
func hit_damage(ball: CreatureBall) -> int:
	var c := ball.creature
	var dmg := float(state.compute_damage(c, ball.bounces, ball.damage_scale))
	if c.on_hit_ability == &"tailwind":
		dmg += minf(ball.wall_bounces * state.ability(c, "per_wall"), state.ability(c, "max_bonus")) * ball.damage_scale
	return maxi(1, roundi(dmg * ball.boost))


## On-hit abilities of creature batch 2 (numbers in each creature's ability_params).
func _batch2_on_hit(ball: CreatureBall, m: Enemy) -> void:
	var c := ball.creature
	match c.on_hit_ability:
		&"knockback":
			if m.can_control() and not m.is_boss:
				state.stats.knockbacks += 1
				m.push(Vector2(0, -state.ability(c, "knockback") * m.control_strength()))
				m.add_control(cfg.knockback_control)
		&"lucky_glow":
			glow_bonus = minf(glow_bonus + state.ability(c, "per_hit"), state.ability(c, "max_bonus"))
			state.stats.glows += 1
			Fx.ring(_fx, ball.position, 10.0, Color(1, 0.85, 0.3), 0.2)
		&"bubble_pop":
			if ball.monster_hits % int(state.ability(c, "every")) == 0:
				_blow_bubble.call_deferred(ball)
		&"star_whirl":
			if not ball.whirl_done:
				ball.whirl_done = true
				state.stats.whirls += 1
				_vortices.add_child(Vortex.make(m.position, state.ability(c, "radius"), state.ability(c, "pull_speed"),
						state.ability(c, "duration")))
				sfx.play(&"chime")
		&"string_of_lights":
			if not ball.strung.has(m) and ball.strung.size() < int(state.ability(c, "max_links")):
				ball.strung.append(m)


## Bounce-count abilities (wall or monster): Thornhog's quills on its Nth bounce.
func _after_bounce(ball: CreatureBall) -> void:
	var c := ball.creature
	if c.on_hit_ability != &"quill_burst" or ball.is_split_child:
		return
	var every := int(state.ability(c, "every"))
	if ball.quills_fired < int(state.ability(c, "bursts")) and ball.bounces >= every * (ball.quills_fired + 1):
		ball.quills_fired += 1
		_fire_quills.call_deferred(ball.position, c, ball.damage_scale)


func _fire_quills(pos: Vector2, c: CreatureData, scale_factor: float) -> void:
	if phase != Phase.PLAYING:
		return
	state.stats.quills += 1
	var dmg := maxi(1, roundi(state.compute_damage(c, 0, scale_factor) * state.ability(c, "damage_scale")))
	var n := int(state.ability(c, "count"))
	for i in n:
		var dir := Vector2.RIGHT.rotated(TAU * (i + 0.5) / n)
		_quills.add_child(Quill.make(pos, dir * state.ability(c, "speed"), dmg))
	sfx.play(&"wall", 0.3)


## Twinkledeer comes home: the light string flashes and zaps every monster still on it.
func _string_flash(ball: CreatureBall) -> void:
	var c := ball.creature
	var dmg := maxi(1, roundi(state.compute_damage(c, 0, ball.damage_scale) * state.ability(c, "share")))
	state.stats.strings += 1
	sfx.play(&"chime", 0.1)
	for m in ball.strung:
		if is_instance_valid(m) and not m.dead:
			Fx.ring(_fx, m.position, m.radius + 6.0, Color(1, 0.9, 0.45), 0.25)
			_damage(m, dmg, 0, Color(1, 0.9, 0.45))
	ball.strung.clear()


func _lamp_flash(ball: CreatureBall) -> void:
	var c := ball.creature
	var r := state.ability(c, "radius")
	state.stats.flashes += 1
	Fx.ring(_fx, ball.position, r, Color(1, 0.92, 0.5), 0.25)
	sfx.play(&"chime", 0.2)
	for m in monsters():
		if m.position.distance_to(ball.position) <= r + m.radius:
			m.stun(state.ability(c, "dazzle_time"))


func _blow_bubble(ball: CreatureBall) -> void:
	if not is_instance_valid(ball) or phase != Phase.PLAYING:
		return
	var c := ball.creature
	state.stats.bubbles += 1
	var b := _spawn_ball(c, ball.position, ball.velocity.rotated(PI * 0.5), state.ability(c, "bubble_scale"), true)
	b.is_bubble = true
	b.max_life = state.ability(c, "bubble_life")
	b.damage_scale *= state.ability(c, "bubble_damage")


func _bubble_pop(b: CreatureBall) -> void:
	if phase != Phase.PLAYING:
		return
	var c := b.creature
	var r := state.ability(c, "pop_radius")
	Fx.ring(_fx, b.position, r, Color(0.7, 0.95, 1.0), 0.25)
	sfx.play(&"hit", 0.5)
	var dmg := maxi(1, roundi(state.compute_damage(c, 0, 1.0) * state.ability(c, "pop_damage")))
	for m in monsters():
		if m.position.distance_to(b.position) <= r + m.radius:
			_damage(m, dmg, 0, Color(0.7, 0.95, 1.0))


func _step_ability_nodes(delta: float) -> void:
	var ms := monsters()
	for q: Quill in _quills.get_children():
		if q.done:
			continue
		var hit := q.step(delta, ms, arena)
		if hit:
			_damage(hit, q.damage, 0, Color(0.6, 0.9, 0.4))
		if q.done:
			q.queue_free()
	for v: Vortex in _vortices.get_children():
		if not v.pull(delta, ms):
			v.queue_free()


func _on_burn_tick(m: Enemy) -> void:
	if phase == Phase.PLAYING:
		_damage(m, cfg.burn_damage + int(state.mod(&"burn_damage_bonus")), 0, Color(1, 0.6, 0.25))


func _spread_fire(from: Enemy) -> void:
	var r := cfg.burn_spread_radius * (1.0 + state.mod(&"burn_spread_bonus"))
	if cfg.spread_fx and not quiet:
		FxSprite.spawn(_fx, cfg.spread_fx, from.position)
	else:
		Fx.ring(_fx, from.position, r, Color(1, 0.5, 0.15), 0.3)
	juice.add_trauma(cfg.feel.spread_trauma)
	sfx.play(&"fire")
	for m in monsters():
		if m != from and not m.is_burning() and m.position.distance_to(from.position) <= r + m.radius:
			state.stats.spreads += 1
			m.ignite(cfg.burn_time, cfg.burn_tick)


func _split(ball: CreatureBall) -> void:
	if not is_instance_valid(ball) or phase != Phase.PLAYING:
		return
	state.stats.splits += 1
	var n := cfg.split_count + int(state.mod(&"split_count_bonus"))
	for i in n:
		var angle := 0.5 * (1.0 if i % 2 == 0 else -1.0) * (1 + i / 2)
		_spawn_ball(ball.creature, ball.position, ball.velocity.rotated(angle), cfg.split_scale, true)
	if cfg.split_fx and not quiet:
		FxSprite.spawn(_fx, cfg.split_fx, ball.position)
	else:
		Fx.ring(_fx, ball.position, 18.0, ball.creature.placeholder_color, 0.2)


func _damage(m: Enemy, dmg: int, combo: int, color := Color.WHITE) -> void:
	if not is_instance_valid(m) or m.dead:
		return
	dmg = maxi(1, roundi(dmg * m.damage_taken_mult()))
	state.stats.damage += dmg
	var c := color
	if combo >= 4:
		c = Color(1, 0.9, 0.4)
	_float_text(m.position + Vector2(randf_range(-6, 6), -m.radius), str(dmg), c, 22 if dmg < 12 else 33)
	m.take_damage(dmg)


# ---------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	run_time += delta
	var w := state.current_wave()
	if spawned < w.monster_count:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = w.spawn_interval
			spawned += 1
			_spawn_monster(false)
	elif w.boss and not boss_spawned:
		boss_spawned = true
		_spawn_monster(true)
	for i in slot_state.size():
		if slot_state[i] == Slot.COOLDOWN:
			slot_cd[i] -= delta
			if slot_cd[i] <= 0.0:
				slot_state[i] = Slot.READY
				_skip_busy_slot()
	_step_ability_nodes(delta)
	if _combo_label.visible and run_time > _combo_hide_at:
		_combo_label.visible = false
	_update_aim_end()
	_refresh_slots()
	_refresh_wave_bar()
	queue_redraw()


## Where the aim line first hits a wall or monster.
func _update_aim_end() -> void:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(launcher, launcher + aim_dir * 1500.0, CreatureBall.LAYER_ARENA)
	var hit := space.intersect_ray(q)
	aim_end = hit.position if hit else launcher + aim_dir * 600.0


func _process(delta: float) -> void:
	anim_t += delta
	if _slot_art.size() > 0:
		_refresh_slots()
	if _debug_label:
		_debug_label.text = "fps %d" % Engine.get_frames_per_second()
	if bot and phase == Phase.PLAYING:
		_bot_wait += delta
		if _bot_wait > 0.3:
			_bot_wait = 0.0
			_bot_turn()


func _bot_turn() -> void:
	var targets := monsters()
	if targets.is_empty():
		return
	if slot_state[selected] != Slot.READY:
		return
	# Aim at the lowest monster (the most dangerous one) with some error.
	targets.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.position.y > b.position.y)
	var t := targets[mini(state.rng.randi_range(0, 2), targets.size() - 1)]
	var d := (t.position - launcher).normalized().rotated(state.rng.randf_range(-0.2, 0.2))
	d.y = minf(d.y, -0.18)
	aim_dir = d.normalized()
	launch()


# ---------------------------------------------------------------- pause

## Opens the pause menu and freezes the run (monsters, balls, timers). Only while playing,
## never in bot or showcase runs.
func pause() -> void:
	if paused or phase != Phase.PLAYING or bot or showcase or _pause_button == null:
		return
	paused = true
	aiming = false
	queue_redraw()
	get_tree().paused = true
	_pause_button.visible = false
	_show_pause_menu()


func _show_pause_menu() -> void:
	confirming = false
	var box := _open_overlay("Paused")
	var resume_b := _button("Resume", 56)
	resume_b.pressed.connect(resume)
	_esc_presses(resume_b)
	box.add_child(resume_b)
	var restart := _button("Restart run", 44)
	restart.pressed.connect(_confirm.bind("Restart this run?", "Restart", restart_run))
	box.add_child(restart)
	var quit := _button("Quit to menu", 44)
	quit.pressed.connect(_confirm.bind("Quit to the menu?", "Quit", quit_to_menu))
	box.add_child(quit)
	resume_b.grab_focus.call_deferred()


## Restart and Quit throw the run away, so they ask first. Back, Esc or Cancel returns to the
## pause menu; the safe choice has the focus.
func _confirm(title: String, yes_text: String, on_yes: Callable) -> void:
	confirming = true
	var box := _open_overlay(title)
	var note := Label.new()
	note.text = "This run's progress will be lost."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var cancel := _button("Cancel", 56)
	cancel.pressed.connect(_show_pause_menu)
	_esc_presses(cancel)
	box.add_child(cancel)
	var yes := _button(yes_text, 44)
	yes.add_theme_stylebox_override("normal", _box_style(C_UI.lerp(C_DANGER, 0.25), C_DANGER))
	yes.add_theme_stylebox_override("hover", _box_style(C_UI.lerp(C_DANGER, 0.4), C_DANGER.lightened(0.2)))
	yes.pressed.connect(on_yes)
	box.add_child(yes)
	cancel.grab_focus.call_deferred()


## Esc (or the gamepad's back) presses this button.
func _esc_presses(b: Button) -> void:
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	b.shortcut = Shortcut.new()
	b.shortcut.events = [esc]


func restart_run() -> void:
	_unpause_tree()
	get_tree().reload_current_scene()


func resume() -> void:
	if not paused:
		return
	paused = false
	_close_overlay()
	_unpause_tree()
	_pause_button.visible = true


func quit_to_menu() -> void:
	_unpause_tree()
	get_tree().change_scene_to_file(HUB_SCENE)


func _unpause_tree() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0


func _notification(what: int) -> void:
	match what:
		# Phone call, app switch, browser tab hidden: stop the run under the player's thumb.
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			pause()
		# Android back: pause; back again resumes, or leaves a confirm for the pause menu.
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if phase == Phase.GAME_OVER and not bot:
				quit_to_menu()
			elif confirming:
				_show_pause_menu()
			elif paused:
				resume()
			else:
				pause()


# ---------------------------------------------------------------- upgrades and game over

func _show_upgrades() -> void:
	phase = Phase.UPGRADE
	_combo_label.visible = false
	_pause_button.visible = false
	var choices := state.roll_upgrade_choices()
	if bot:
		_pick_upgrade(choices[state.rng.randi_range(0, choices.size() - 1)])
		return
	var box := _open_overlay("%s cleared!\nPick one:" % state.current_wave().display_name)
	for u in choices:
		var b := _upgrade_card(u)
		b.pressed.connect(_pick_upgrade.bind(u))
		box.add_child(b)


## The squad slot an upgrade boosts, or -1 for squad-wide upgrades.
func _upgrade_slot(u: UpgradeData) -> int:
	for i in state.squad.size():
		if state.squad[i].id == u.creature:
			return i
	return -1


## An upgrade card in the colour of the creature it boosts, with that creature's picture
## (or the upgrade's own icon for squad-wide ones).
func _upgrade_card(u: UpgradeData) -> Button:
	var slot := _upgrade_slot(u)
	var accent := state.squad[slot].placeholder_color if slot >= 0 else C_UI_GOLD
	var b := _button("", 72)
	b.add_theme_stylebox_override("normal", _box_style(C_UI.lerp(accent, 0.12), accent.darkened(0.15)))
	b.add_theme_stylebox_override("hover", _box_style(C_UI.lerp(accent, 0.22), accent))
	b.add_theme_stylebox_override("pressed", _box_style(C_UI.lerp(accent, 0.3), accent.lightened(0.3)))
	b.add_theme_stylebox_override("focus", _box_style(Color.TRANSPARENT, accent.lightened(0.3)))
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", _box_style(accent.darkened(0.6), accent.darkened(0.2)))
	frame.position = Vector2(8, 8)
	frame.size = Vector2(56, 56)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = state.art(slot).icon() if slot >= 0 else u.icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Creature art is 48 px (shown 1:1); 16 px icons are doubled.
	var side := 48.0 if slot >= 0 else 32.0
	pic.size = Vector2(side, side)
	pic.position = (frame.size - pic.size) / 2.0
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	var cname := state.squad[slot].form_name(state.forms[slot]) if slot >= 0 else ""
	var tag := _label(Vector2(74, 6), 11, b)
	tag.text = cname.to_upper() if slot >= 0 else "WHOLE SQUAD"
	tag.add_theme_color_override("font_color", accent.lightened(0.2))
	var title := _label(Vector2(74, 18), 16, b)
	title.text = u.display_name
	var info := _label(Vector2(74, 38), 11, b)
	info.text = u.card_text(cname)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size = Vector2(view.x - 60 - 82, 30)
	info.add_theme_color_override("font_color", C_UI_TEXT.darkened(0.15))
	return b


func _pick_upgrade(u: UpgradeData) -> void:
	state.apply_upgrade(u)
	_close_overlay()
	state.wave_index += 1
	_start_wave()


func _game_over(won: bool) -> void:
	if phase == Phase.GAME_OVER:
		return
	phase = Phase.GAME_OVER
	aiming = false
	if _pause_button:
		_pause_button.visible = false
	var s: Dictionary = state.stats.duplicate()
	s.won = won
	s.wave = state.wave_index + 1
	s.time_s = snappedf(run_time, 0.1)
	s.upgrades = state.picked_upgrades
	_log_run(s)
	run_ended.emit(won, s)
	if bot:
		return
	_show_results(won, s)


## Results (mobile-meta-ui pattern 6): win/loss, a meter filling to the waves cleared, the
## run's numbers, a play tip after a loss, then Retry and Continue (back = Continue).
func _show_results(won: bool, s: Dictionary) -> void:
	_close_overlay()
	_pause_button.visible = false
	_overlay = Control.new()
	_overlay.size = view
	var dim := ColorRect.new()
	dim.color = Color(UiKit.NAVY_DARK, 0.82)
	dim.size = view
	_overlay.add_child(dim)
	_hud.add_child(_overlay)
	var col := VBoxContainer.new()
	col.position = Vector2(24, view.y * 0.16)
	col.size = Vector2(view.x - 48, 0)
	col.add_theme_constant_override("separation", 12)
	_overlay.add_child(col)
	var head := UiKit.title("VICTORY!" if won else "DEFEAT", 44)
	if not won:
		head.add_theme_color_override("font_color", Color("ff7a6b"))
	col.add_child(head)
	var stage_name := GameData.current_stage.display_name if GameData.current_stage else "Sunny Meadow"
	var sub := UiKit.label(stage_name, 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	# Waves cleared: on a win every wave, on a loss the waves before the one that broke through.
	var total := cfg.waves.size()
	var cleared := total if won else state.wave_index
	var meter := Meter.make(total, UiKit.GOLD, "WAVES", view.x - 48, 26)
	meter.name = "WaveMeter"
	col.add_child(meter)
	meter.animate_to.call_deferred(cleared, 0.4)
	_results_meter = meter
	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NAVY, 0.95), UiKit.BORDER, 2, 8))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	for pair in [["Time", "%d:%02d" % [int(run_time) / 60, int(run_time) % 60]], ["Best combo", "x%d" % s.best_combo],
			["Damage", str(s.damage)], ["Kills", str(s.kills)]]:
		var k := UiKit.label(pair[0], 16, Color("c9d6ea"))
		k.custom_minimum_size = Vector2(140, 0)
		grid.add_child(k)
		var v := UiKit.label(pair[1], 16, UiKit.GOLD)
		grid.add_child(v)
	stats.add_child(grid)
	col.add_child(stats)
	if not won:
		var w := state.current_wave()
		var m: MonsterData = w.boss_monster if w.boss and w.boss_monster else w.monster
		if m and m.tip != "":
			var tip := UiKit.label("TIP: " + m.tip, 16, Color("dfe8f2"))
			tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tip.custom_minimum_size = Vector2(view.x - 48, 0)
			tip.name = "Tip"
			col.add_child(tip)
	var retry := UiKit.primary("RETRY", 60)
	retry.name = "Retry"
	retry.position = Vector2(40, view.y - 150)
	retry.size = Vector2(view.x - 80, 60)
	retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_overlay.add_child(retry)
	var cont := UiKit.button("CONTINUE", 48)
	cont.name = "Continue"
	cont.position = Vector2(40, view.y - 80)
	cont.size = Vector2(view.x - 80, 48)
	cont.pressed.connect(quit_to_menu)
	_overlay.add_child(cont)
	retry.grab_focus.call_deferred()


func _log_run(s: Dictionary) -> void:
	var line := JSON.stringify(s)
	print("RUN ", line)
	var f := FileAccess.open(RUN_LOG, FileAccess.READ_WRITE if FileAccess.file_exists(RUN_LOG) else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(line)


# ---------------------------------------------------------------- HUD

func _box_style(fill: Color, border: Color, width := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_content_margin_all(4)
	return sb


func _button(text: String, height: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", 16)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_stylebox_override("normal", _box_style(C_UI, C_UI_BORDER))
	b.add_theme_stylebox_override("hover", _box_style(C_UI.lightened(0.08), C_UI_BORDER.lightened(0.2)))
	b.add_theme_stylebox_override("pressed", _box_style(C_UI.darkened(0.2), C_UI_BORDER))
	return b


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	# The HUD keeps working while the run is paused, so the pause menu can be used.
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)
	# Pause button, top left (two bars, drawn so it needs no font or icon).
	_pause_button = _button("", 30)
	_pause_button.custom_minimum_size = Vector2(30, 30)
	_pause_button.position = Vector2(SIDE, 4)
	_pause_button.size = Vector2(30, 30)
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.visible = not bot and not showcase
	_pause_button.pressed.connect(pause)
	for x in [10, 17]:
		var bar := ColorRect.new()
		bar.color = C_UI_TEXT
		bar.position = Vector2(x, 9)
		bar.size = Vector2(4, 12)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pause_button.add_child(bar)
	_hud.add_child(_pause_button)
	# Wave banner, top centre.
	var banner := Panel.new()
	banner.add_theme_stylebox_override("panel", _box_style(C_UI, C_UI_BORDER))
	banner.position = Vector2(arena.get_center().x - 60, 4)
	banner.size = Vector2(120, 30)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(banner)
	_wave_label = _label(Vector2.ZERO, 16, banner)
	_wave_label.size = banner.size
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Squad row, bottom right.
	var n := state.squad.size()
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box_style(Color(C_UI, 0.92), C_UI_BORDER))
	panel.size = Vector2(n * SLOT.x + (n - 1) * SLOT_GAP + 8.0, SLOT.y + 8.0)
	panel.position = Vector2(view.x - SIDE - panel.size.x, view.y - BOTTOM_UI + (BOTTOM_UI - panel.size.y) / 2.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(panel)
	for i in n:
		# Display only: the launch order is automatic.
		var b := Panel.new()
		b.position = panel.position + Vector2(4.0 + i * (SLOT.x + SLOT_GAP), 4.0)
		b.size = SLOT
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.add_child(b)
		var art := TextureRect.new()
		art.texture = state.art(i).icon()
		art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		art.size = SLOT
		art.pivot_offset = Vector2(SLOT.x / 2.0, SLOT.y - 5.0)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(art)
		var t := _label(Vector2.ZERO, 16, b)
		t.size = SLOT
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_slot_buttons.append(b)
		_slot_art.append(art)
		_slot_text.append(t)
	# HP and wave progress, bottom left.
	var y := view.y - BOTTOM_UI + 12
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.2, 0.08, 0.1)
	hp_bg.position = Vector2(SIDE + 4, y)
	hp_bg.size = Vector2(BAR_W, 10)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hp_bg)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.4, 0.85, 0.45)
	_hp_fill.position = hp_bg.position
	_hp_fill.size = hp_bg.size
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_hp_fill)
	_hp_label = _label(Vector2(SIDE + 4, y + 11), 11)
	var bar_bg := Panel.new()
	bar_bg.add_theme_stylebox_override("panel", _box_style(C_UI, C_UI_BORDER))
	bar_bg.position = Vector2(SIDE + 4, y + 28)
	bar_bg.size = Vector2(BAR_W, 12)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(bar_bg)
	_wave_fill = ColorRect.new()
	_wave_fill.color = C_UI_GOLD
	_wave_fill.position = bar_bg.position + Vector2(3, 3)
	_wave_fill.size = Vector2(0, 6)
	_wave_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_wave_fill)
	var cap := _label(bar_bg.position + Vector2(0, 13), 11)
	cap.text = "WAVE PROGRESS"
	_combo_label = _label(Vector2(arena.position.x, view.y * 0.42), 22)
	_combo_label.size = Vector2(arena.size.x, 40)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_label.add_theme_color_override("font_color", Color("ffd84a"))
	_combo_label.add_theme_color_override("font_outline_color", C_UI)
	_combo_label.add_theme_constant_override("outline_size", 6)
	_combo_label.modulate = Color(1, 1, 1, 0.85)
	_combo_label.visible = false
	_debug_label = _label(Vector2(view.x - 60, 10), 11)
	# Frame counter only in editor/debug runs, never in release builds or recorded clips.
	_debug_label.visible = OS.is_debug_build() and not showcase
	_debug_label.modulate = Color(1, 1, 1, 0.4)
	_refresh_slots()


func _label(pos: Vector2, font_size: int, parent: Node = null) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", C_UI_TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else _hud).add_child(l)
	return l


func _refresh_hud() -> void:
	if _hp_label == null:
		return
	_hp_fill.size.x = BAR_W * float(state.hp) / state.max_hp
	_hp_label.text = "HP %d / %d" % [state.hp, state.max_hp]
	_wave_label.text = "WAVE %d" % (state.wave_index + 1) if not state.current_wave().boss else "BOSS WAVE"
	_refresh_wave_bar()


func _refresh_wave_bar() -> void:
	if _wave_fill:
		_wave_fill.size.x = (BAR_W - 6.0) * float(resolved) / maxi(1, _wave_total())


func _refresh_slots() -> void:
	for i in _slot_buttons.size():
		var b := _slot_buttons[i]
		var c := state.squad[i]
		var ready := slot_state[i] == Slot.READY
		var border := c.placeholder_color if i == selected and ready else C_UI_BORDER.darkened(0.3)
		b.add_theme_stylebox_override("panel", _box_style(c.placeholder_color.darkened(0.55 if ready else 0.8),
				border, 3 if i == selected else 2))
		var look := state.art(i)
		_slot_text[i].text = "" if look.icon() else (c.form_name(state.forms[i]).left(1) if ready else "...")
		b.modulate = Color.WHITE if ready else Color(1, 1, 1, 0.5)
		# Alive: everyone breathes; the creature up next hops now and then.
		var f := cfg.feel
		var art := _slot_art[i]
		var t := anim_t + i * 0.37
		# Between waves and after a win the squad cheers; otherwise it idles.
		var pose := &"cheer" if phase != Phase.PLAYING and not state.is_dead() and look.has_anim(&"cheer") else &"idle"
		art.texture = look.anim_frame(pose, t) if ready else look.icon()
		var br := sin(t * f.breathe_speed + i * 2.1) * f.breathe if ready and not look.has_anim(&"idle") else 0.0
		art.scale = Vector2(1.0 - br * 0.5, 1.0 + br)
		var hop := 0.0
		if i == selected and ready and phase == Phase.PLAYING:
			var k := fposmod(anim_t, f.slot_hop_every) / 0.3
			if k < 1.0:
				hop = roundf(sin(k * PI) * f.slot_hop)
		art.position.y = -hop


func _show_combo(combo: int) -> void:
	if combo >= 4:
		_combo_label.visible = true
		_combo_label.text = "x%d BOUNCE" % combo
		_combo_label.add_theme_font_size_override("font_size", 22 if combo < 8 else (33 if combo < 14 else 44))
		_combo_hide_at = run_time + 1.0


func _float_text(pos: Vector2, text: String, color: Color, font_size: int) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos - Vector2(30, font_size * 0.6)
	l.size = Vector2(60, font_size * 1.2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	l.add_theme_constant_override("outline_size", 4)
	l.z_index = 10
	_fx.add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 22.0, 0.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.15)
	tw.chain().tween_callback(l.queue_free)


func _open_overlay(title: String) -> VBoxContainer:
	_close_overlay()
	_overlay = Control.new()
	_overlay.size = view
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.size = view
	_overlay.add_child(dim)
	var box := VBoxContainer.new()
	box.position = Vector2(30, view.y * 0.26)
	box.size = Vector2(view.x - 60, 0)
	box.add_theme_constant_override("separation", 10)
	_overlay.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size", 22)
	box.add_child(t)
	_hud.add_child(_overlay)
	return box


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# Floor from the world's theme: painted art if the world has it, else greybox colours.
	if biome.background:
		# Art at 1:1 from the top; on a 20:9 phone the arena is taller, the floor colour fills below.
		draw_rect(arena, biome.floor)
		var art := Vector2(minf(arena.size.x, biome.background.get_width()), minf(arena.size.y, biome.background.get_height()))
		draw_texture_rect_region(biome.background, Rect2(arena.position, art), Rect2(Vector2.ZERO, art))
	else:
		_draw_greybox_floor()
	draw_polygon(PackedVector2Array([arena.position, Vector2(arena.end.x, arena.position.y),
			Vector2(arena.end.x, arena.position.y + 90), Vector2(arena.position.x, arena.position.y + 90)]),
			PackedColorArray([biome.haze, biome.haze, Color(biome.haze, 0.0), Color(biome.haze, 0.0)]))
	_draw_play()


func _draw_greybox_floor() -> void:
	draw_rect(arena, biome.floor)
	var tile := biome.tile_size
	for t in _tiles:
		var r := Rect2(arena.position + Vector2(t.x, t.y) * tile, Vector2(tile, tile)).intersection(arena)
		if r.has_area():
			draw_rect(r, biome.floor_alt)
	# Little tufts so a grass floor reads as grass even in greybox.
	for i in _tiles.size():
		var t := _tiles[i]
		var p := arena.position + Vector2(t.x * 37 % int(arena.size.x), t.y * 53 % int(arena.size.y))
		if arena.has_point(p):
			draw_line(p, p + Vector2(-2, -4), biome.detail, 1.0)
			draw_line(p, p + Vector2(0, -5), biome.detail, 1.0)
			draw_line(p, p + Vector2(2, -4), biome.detail, 1.0)
	if biome.grid.a > 0.0:
		var x := arena.position.x
		while x < arena.end.x:
			draw_line(Vector2(x, arena.position.y), Vector2(x, arena.end.y), biome.grid, 1.0)
			x += tile
		var y := arena.position.y
		while y < arena.end.y:
			draw_line(Vector2(arena.position.x, y), Vector2(arena.end.x, y), biome.grid, 1.0)
			y += tile


func _draw_play() -> void:
	# Defence line.
	var dash := arena.position.x
	while dash < arena.end.x:
		draw_line(Vector2(dash, defend_y), Vector2(dash + 6, defend_y), Color(0.9, 0.35, 0.35, 0.35), 1.0)
		dash += 12.0
	# Active creature waiting at the launcher.
	if phase == Phase.PLAYING and selected >= 0 and slot_state[selected] == Slot.READY:
		var c := state.squad[selected]
		draw_circle(launcher + Vector2(0, 8), cfg.creature_radius * 0.9, Color(0, 0, 0, 0.3))
		var look := state.art(selected)
		var tex := look.anim_frame(&"ready", anim_t)
		if tex:
			# Ready-to-pounce pose: gentle bob, crouches lower while the player aims.
			var f := cfg.feel
			var br := 0.0 if look.has_anim(&"ready") else sin(anim_t * f.breathe_speed) * f.breathe
			var sq := Vector2(1.0 - br * 0.5, 1.0 + br)
			if aiming:
				var tr := sin(anim_t * f.aim_tremble_speed) * f.aim_tremble
				sq = f.aim_squash * Vector2(1.0 + tr, 1.0 - tr)
			var bob := 0.0 if aiming else roundf(sin(anim_t * f.ready_bob_speed) * f.ready_bob)
			var feet := launcher + Vector2(0, tex.get_size().y / 2.0)
			draw_set_transform(feet, 0.0, sq)
			draw_texture(tex, Vector2(-tex.get_size().x / 2.0, -tex.get_size().y + bob).round())
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(launcher, cfg.creature_radius, c.placeholder_color)
			draw_arc(launcher, cfg.creature_radius, 0.0, TAU, 20, Color(0.08, 0.06, 0.1), 1.5)
		if aiming or bot:
			# Dashed aim line to the first thing it will hit, with a spark there.
			var len := launcher.distance_to(aim_end)
			var d := 14.0
			while d < len:
				draw_line(launcher + aim_dir * d, launcher + aim_dir * minf(d + 5.0, len),
						Color(1, 1, 1, 0.75), 1.0)
				d += 10.0
			draw_circle(aim_end, 3.0, Color(1, 0.9, 0.5))
		else:
			draw_string(ThemeDB.fallback_font, Vector2(arena.position.x, launcher.y + 36),
					"drag to aim, release to launch", HORIZONTAL_ALIGNMENT_CENTER, arena.size.x, 11,
					Color(1, 1, 1, 0.4))
