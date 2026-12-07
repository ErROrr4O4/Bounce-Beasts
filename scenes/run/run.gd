## One attempt at a chapter (docs/design/fire_chapter_prototype.md): real-time waves of monsters
## march down toward the Elemental Heart; the world's beast (Fire: Emberhorn) is aimed with the
## mouse and launched up. It bounces off walls, monsters and the Heart's ward. A PC game: mouse
## and keyboard, Esc pauses. Tuning lives in data/run/run_config.tres.
extends Node2D

signal run_ended(won: bool, stats: Dictionary)

## RUSH: the time ran out and the monsters charge the Heart (prototype §3 "Time limit").
enum Phase { PLAYING, RUSH, GAME_OVER }

const CONFIG_PATH := "res://data/run/run_config.tres"
## Quitting an attempt returns to the title (the chapter screens come in step 4).
const TITLE_SCENE := "res://scenes/boot/boot.tscn"
const RUN_LOG := "user://runs.log"
## Margin of the corner HUD from the screen edges.
const SIDE := 8.0
const BAR_W := 184.0

## Bot mode plays by itself (used by tests and balance checks).
@export var bot := false
## With bot: the bot plays with every effect, sound and hit-stop on (for recording clips).
@export var showcase := false
## Start at this wave (0 = first); for clips and checks of later waves.
@export var start_wave := 0
## Bot runs without showcase skip effects, sound and hit-stop.
var quiet := false
@export var run_seed := 0
## Bot only: node levels to play with ({id: level}, bot_runs.gd `nodes=`); the save is never read.
var bot_nodes: Dictionary = {}

var cfg: RunConfig
var biome: BiomeData
var state: RunState
var phase := Phase.PLAYING
var view := Vector2(640, 360)
var launcher := Vector2.ZERO
var defend_y := 0.0
## The Heart's ward (systems/ward.gd); defend_y is its peak, above the core.
var ward: Ward
## The Ember Heart, under the launcher: monsters head for it.
var heart_pos := Vector2.ZERO
## 0..1: how close the closest monster is to the ward (drives the red glow).
var danger := 0.0
## Seconds left of the red flash after a monster broke through.
var danger_flash := 0.0
var arena := Rect2()
var aiming := false
var aim_dir := Vector2.UP
var aim_end := Vector2.ZERO
## The beast is home and can be launched (false while it flies and during its cooldown).
var beast_ready := true
var _cooldown := 0.0
var run_time := 0.0
## Animation clock: keeps running between waves (run_time stops outside PLAYING).
var anim_t := 0.0
var spawned := 0
var resolved := 0
var spawn_timer := 0.0
var boss_spawned := false
## This wave's monsters in spawn order (WaveData.spawn_order).
var _spawn_queue: Array[WaveGroup] = []
## Monsters added mid-wave (split pieces, summons); the wave clears when they are gone too.
var _extra := 0
var wave_clear_pending := false
var _bot_wait := 0.0
var _tiles: Array[Vector2i] = []
## The moving battle (docs/design/world_look.md §2): pixels the ground layer has scrolled, its
## speed now, and seconds into the boss-wave stop (-1 = still charging).
var travel := 0.0
var travel_speed_now := 0.0
var _stop_t := -1.0
## Auto-Launch: seconds left of the home wait.
var _auto_left := 0.0
## Valor already added to the world's progress (the rest is banked by _bank()).
var _banked := 0.0
## The world's upgrade tree and its challenge nodes not met yet (checked during the attempt).
var tree: UpgradeTree
var _goals: Array[TreeNodeData] = []
## Damage the Ember Ward has taken; it breaks at its max (world_look.md §3).
var ward_damage := 0
var ward_broken := false
var _ward_bar: HudBar
var _bank_t := 0.0
var _valor_label: Label
var _time_bar: HudBar
## Time's up: seconds of the rush left, where each monster started it, and the flag for results.
var _rush_left := 0.0
var _rush_from: Dictionary = {}
var time_up := false

var _balls: Node2D
var _monsters: Node2D
var _fx: Node2D
var _hud: CanvasLayer
var _hp_bar: HudBar
var _wave_label: Label
var _rage_bar: HudBar
var _combo: ComboBadge
var _debug_label: Label
var _overlay: Control
var _pause_button: Button
## True while the pause menu is open (the tree is paused under it).
var paused := false
## True while a Restart/Quit confirm is open on top of the pause menu.
var confirming := false
var juice: Juice
var sfx: Sfx


func _ready() -> void:
	cfg = load(CONFIG_PATH)
	biome = cfg.biome
	state = RunState.new(cfg, GameData.get_creature(cfg.beast), run_seed)
	tree = GameData.tree(cfg.biome.id)
	if banks_valor():
		state.apply_tree(tree.modifiers(GameData.progress(cfg.biome.id)))
		_goals = tree.open_goals(GameData.progress(cfg.biome.id))
	elif not bot_nodes.is_empty():
		state.apply_tree(tree.modifiers({"nodes": bot_nodes}))
	view = get_viewport_rect().size
	arena = Rect2(cfg.arena_side, cfg.arena_top, view.x - cfg.arena_side * 2.0, view.y - cfg.arena_top - cfg.arena_bottom)
	launcher = Vector2(arena.get_center().x, arena.end.y - cfg.launcher_from_bottom)
	defend_y = launcher.y - cfg.ward_peak_above_launcher
	ward = Ward.make(arena, defend_y, arena.end.y - cfg.ward_edge_from_bottom)
	heart_pos = Vector2(launcher.x, minf(arena.end.y - cfg.heart_radius - 2.0, launcher.y + cfg.heart_radius + 6.0))
	RenderingServer.set_default_clear_color(biome.edge)
	UiKit.use(biome.theme)
	for i in 60:
		_tiles.append(Vector2i(state.rng.randi_range(0, 30), state.rng.randi_range(0, 50)))
	_monsters = Node2D.new()
	_balls = Node2D.new()
	_fx = Node2D.new()
	add_child(_monsters)
	add_child(_balls)
	add_child(_fx)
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
	_auto_left = auto_wait()
	state.wave_index = clampi(start_wave, 0, cfg.waves.size() - 1)
	if banks_valor():
		GameData.progress(biome.id).attempts += 1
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
	_extra = 0
	_spawn_queue = state.current_wave().spawn_order(state.rng)
	wave_clear_pending = false
	phase = Phase.PLAYING
	_bank()
	_check_goal(&"reach_boss", 1 if state.current_wave().boss else 0)
	if not state.heart_hit:
		_check_goal(&"unhurt", state.wave_index + 1)
	# The boss wave: the charge slows to a stop, the defence has reached the corruption's source.
	if state.current_wave().boss and _stop_t < 0.0:
		_stop_t = 0.0
	if _pause_button:
		_pause_button.visible = not bot and not showcase
	sfx.play(&"chime")
	_refresh_hud()


func _wave_total() -> int:
	var w := state.current_wave()
	return _spawn_queue.size() + (1 if w.boss else 0) + _extra


## Spawns the wave's boss, or one monster of group g (default: the wave's first group) at the
## top, or at `at` without the entrance rush (split pieces, summons).
func _spawn_monster(boss: bool, g: WaveGroup = null, at := Vector2.INF) -> Enemy:
	var w := state.current_wave()
	if not boss and g == null:
		g = w.groups()[0]
	var r := (w.boss_radius if boss else g.radius) * cfg.monster_size
	var wob := 6.0 if boss else g.wobble
	var m := Enemy.new()
	var margin := r + wob + 4.0
	if at != Vector2.INF:
		m.position = Vector2(clampf(at.x, arena.position.x + r, arena.end.x - r), clampf(at.y, arena.position.y + r, heart_pos.y - cfg.heart_radius - r * 2.0))
	else:
		m.position = Vector2(arena.get_center().x if boss else state.rng.randf_range(arena.position.x + margin,
				arena.end.x - margin), arena.position.y + r + 4.0)
	var speed_mult := maxf(0.2, 1.0 + state.mod(&"monster_speed_bonus"))
	# Corrupted elites: wave-queue spawns from elite_from_wave on (never pieces, summons or bosses;
	# earlier waves draw no random number, so seeded runs before then are unchanged).
	var elite := not boss and at == Vector2.INF and state.wave_index + 1 >= cfg.elite_from_wave \
			and state.rng.randf() < cfg.elite_share
	if boss:
		m.setup(w.boss_hp * cfg.hp_scale * cfg.boss_hp_scale, w.boss_attack, r, w.boss_speed * speed_mult, wob, true, defend_y, 0.0)
		m.park_y = arena.position.y + arena.size.y * cfg.boss_park
	else:
		var hp := maxf(1.0, g.hp * cfg.hp_scale) * (cfg.elite_hp_mult if elite else 1.0)
		var atk := roundi(g.attack * (cfg.elite_attack_mult if elite else 1.0))
		m.setup(hp, atk, r, g.speed * speed_mult, wob, false, defend_y, state.rng.randf() * TAU)
	m.is_elite = elite
	if elite:
		state.stats.elites += 1
	m.heart_pos = heart_pos
	m.heart_reach = cfg.heart_radius
	m.ward = ward if ward_up() else null
	m.claw_every = cfg.ward_claw_every
	m.art_scale = cfg.monster_size
	var depth := cfg.boss_park if boss else state.rng.randf_range(cfg.entrance_depth_min, cfg.entrance_depth_max)
	# Early waves march in calmly; the rush starts at rush_from_wave (bosses always park).
	var rush := boss or state.wave_index + 1 >= cfg.rush_from_wave
	m.rush_until_y = arena.position.y + arena.size.y * depth if at == Vector2.INF and rush else -INF
	m.rush_speed = cfg.entrance_speed
	m.rush_ease = cfg.entrance_ease
	m.min_x = arena.position.x
	m.max_x = arena.end.x
	m.anim = cfg.feel
	m.burn_fx = cfg.burn_fx
	m.control_limit = cfg.control_limit
	m.control_immunity = cfg.control_immunity
	m.control_decay = cfg.control_decay
	m.art = w.boss_monster if boss else g.monster
	m.died.connect(_on_monster_died)
	m.reached_line.connect(_on_monster_reached)
	m.burn_ticked.connect(_on_burn_tick)
	m.summoned.connect(_on_summon)
	m.clawed.connect(_on_clawed)
	_monsters.add_child(m)
	return m


## Adds count monsters of g on a fan around `center` mid-wave; they count toward the wave.
func _spawn_around(g: WaveGroup, center: Vector2, dist: float) -> void:
	_extra += g.count
	for p in Enemy.fan(g.count, dist):
		# Deferred: deaths arrive inside physics callbacks, where bodies can't be added.
		(func() -> void:
			if phase == Phase.PLAYING:
				_spawn_monster(false, g, center + p)).call_deferred()


## A boss's summon ring has charged: plant its monsters.
func _on_summon(m: Enemy) -> void:
	if phase != Phase.PLAYING:
		return
	var l := m.look()
	state.stats.summons += 1
	Fx.ring(_fx, m.position, m.radius + l.summon_spread, Color(0.85, 1.0, 0.6), 0.3)
	sfx.play(&"chime", 0.3)
	_spawn_around(l.summon, m.position, m.radius + l.summon_spread)


func monsters() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for c in _monsters.get_children():
		if c is Enemy and not c.dead:
			out.append(c)
	return out


func _on_monster_died(m: Enemy) -> void:
	resolved += 1
	state.stats.kills += 1
	if phase == Phase.PLAYING:
		state.add_kill_time(m.is_elite)
	if not m.is_boss:  # kills pay Valor (the boss paid per hit)
		var v := state.kill_valor(m.art as MonsterData, state.wave_index + 1, m.is_elite)
		state.valor += v
		_update_valor_label()
		if not quiet:
			_float_text(m.position + Vector2(0, -m.radius - 8), "+%s" % UiKit.num(v), UiKit.tint(UiKit.GOLD), 11)
	var f := cfg.feel
	juice.sparks(m.position, f.kill_sparks, Color(1, 0.6, 0.2))
	var look := m.art as MonsterData
	if look and look.death_fx and not quiet:
		FxSprite.spawn(_fx, look.death_fx, m.position + Vector2(0, m.radius * 0.9))
	juice.add_trauma(f.boss_kill_trauma if m.is_boss else f.kill_trauma)
	sfx.play(&"boss_kill" if m.is_boss else &"kill")
	if m.is_boss and not quiet:
		_boss_ko()
	elif not juice.is_stopped() and not quiet:
		juice.hit_stop(f.kill_stop)
	if m.burn_left > 0.0 and state.flag(&"fire_spread", cfg.fire_spread):  # is_burning() is false once dead
		_spread_fire(m)
	if look and look.split and phase == Phase.PLAYING:
		state.stats.monster_splits += 1
		_spawn_around(look.split, m.position, m.radius * 0.6 + look.split.radius)
	_check_wave_clear()


## A monster reached the Heart: it hurts it.
func _on_monster_reached(m: Enemy) -> void:
	if m.dead:
		return
	m.leak()
	resolved += 1
	state.stats.leaks += 1
	state.damage_player(m.attack)
	danger_flash = cfg.feel.danger_flash_time
	juice.add_trauma(cfg.feel.leak_trauma)
	sfx.play(&"leak")
	_float_text(m.position, "-%d" % m.attack, Color(1, 0.35, 0.35), 22)
	Fx.ring(_fx, m.position, m.radius * 2.0, Color(1, 0.3, 0.3), 0.3)
	_refresh_hud()
	# A boss that breaks through ends the attempt (owner 2026-12-04): it must be beaten.
	if state.is_dead() or m.is_boss:
		_game_over(false)
	else:
		_check_wave_clear()


## A wave ends when all its monsters are gone; the next starts after a short breath, with no
## menu and no timer shown (the player never sees when the next wave comes).
func _check_wave_clear() -> void:
	if wave_clear_pending or phase != Phase.PLAYING or resolved < _wave_total():
		return
	wave_clear_pending = true
	state.stats.waves_cleared += 1
	var heal := state.mod(&"heart_heal")
	if heal > 0.0 and state.hp > 0:
		state.hp = mini(state.max_hp, state.hp + ceili(state.max_hp * heal))
		_refresh_hud()
	for n in _goals.duplicate():
		if n.goal == &"swift" and start_wave == 0 and state.wave_index + 1 == n.goal_wave and state.challenge_time <= n.goal_time:
			_meet(n)
	await get_tree().create_timer(cfg.wave_break).timeout
	if phase != Phase.PLAYING:
		return
	if state.is_last_wave():
		_game_over(true)
	else:
		state.wave_index += 1
		_start_wave()


# ---------------------------------------------------------------- aiming and launching

## Mouse: press anywhere to aim, drag, release to launch. Esc pauses.
func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.PLAYING or bot:
		return
	if event.is_action_pressed(&"ui_cancel"):
		pause()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if beast_ready:
				aiming = true
				_update_aim(event.position)
		elif aiming:
			aiming = false
			_update_aim(event.position)
			launch(true)
		queue_redraw()
	elif event is InputEventMouseMotion and aiming:
		_update_aim(event.position)


## Pointer above the launcher: aim at it. Below it: slingshot (pull back).
func _update_aim(p: Vector2) -> void:
	var d := p - launcher if p.y < launcher.y - 20.0 else launcher - p
	if d.length() < 4.0:
		d = Vector2.UP
	d = d.normalized()
	d.y = minf(d.y, -0.18)
	aim_dir = d.normalized()
	queue_redraw()


func launch_speed() -> float:
	return cfg.launch_speed * (1.0 + state.mod(&"launch_speed_bonus"))


## The attempt has the ward arc over the Heart (the config's flag or the tree's "ward").
func ward_on() -> bool:
	return state.flag(&"ward", cfg.ward_on)


## The ward stands: on and not broken yet.
func ward_up() -> bool:
	return ward_on() and not ward_broken


## The ward's HP: a share of the Heart's max HP, more with Thick Ward.
func ward_max() -> int:
	return maxi(1, roundi(state.max_hp * cfg.ward_hp_share * (1.0 + state.mod(&"ward_hp_pct"))))


## A monster at the ward claws it; at 0 HP it breaks for the rest of the attempt.
func _on_clawed(m: Enemy) -> void:
	if phase != Phase.PLAYING or m.dead or not ward_up():
		return
	ward_damage += m.attack
	if not quiet:
		Fx.ring(_fx, Vector2(m.position.x, ward.y_at(m.position.x)), m.radius * 1.4, cfg.ward_color, 0.2)
		_float_text(m.position + Vector2(0, m.radius), "-%d" % m.attack, cfg.ward_color, 11)
	sfx.play(&"wall")
	if ward_damage >= ward_max():
		_break_ward()
	_refresh_hud()


func _break_ward() -> void:
	ward_broken = true
	for e in monsters():
		e.ward = null
	for b in _balls.get_children():
		if b is CreatureBall:
			b.ward = null
	juice.add_trauma(cfg.feel.leak_trauma)
	sfx.play(&"leak")
	if not quiet:
		for x in [ward.cx - ward.half_w * 0.6, ward.cx, ward.cx + ward.half_w * 0.6]:
			Fx.ring(_fx, Vector2(x, ward.y_at(x)), 40.0, cfg.ward_color, 0.4)


## Bounces back up on the way home (the config plus the tree's "bounces").
func home_bounces() -> int:
	return cfg.home_bounces + int(state.mod(&"bounces"))


## Auto-Launch is on (the config's flag or the tree's "auto_launch" modifier).
func auto_launch_on() -> bool:
	return state.flag(&"auto_launch", cfg.auto_launch)


## The home wait before an auto launch (the tree's Quick Return cuts it).
func auto_wait() -> float:
	return maxf(0.1, cfg.auto_wait - state.mod(&"auto_wait_cut")) / (1.0 + state.mod(&"launch_rate"))


## aimed: the player dragged this shot by hand (any manual launch, with or without Auto-Launch).
func launch(aimed := false) -> void:
	if phase != Phase.PLAYING or not beast_ready:
		return
	state.stats.shots += 1
	beast_ready = false
	var b := _spawn_ball(launcher, aim_dir)
	b.aimed = aimed
	b.skill_ready = state.skill_ready()
	# Twin Launch: every twin_every-th launch also fires a second shot a little to the side.
	if state.mod(&"twin_launch") > 0.0 and cfg.twin_every > 0 and state.stats.shots % cfg.twin_every == 0:
		var twin := _spawn_ball(launcher, aim_dir.rotated(cfg.twin_angle if aim_dir.x <= 0.0 else -cfg.twin_angle))
		twin.aimed = aimed
		state.stats.twins += 1
	sfx.play(&"launch")
	queue_redraw()


func _spawn_ball(pos: Vector2, dir: Vector2) -> CreatureBall:
	var c := state.beast
	var b := CreatureBall.new()
	b.position = pos
	b.setup(c, cfg.creature_radius * c.form_radius_scale(state.form), launch_speed(), cfg, launcher)
	b.art = state.art()
	b.trail = c.trail_for(state.form)
	b.art_scale = c.form_radius_scale(state.form)   # a little bigger each form
	b.fence_left = home_bounces()
	b.fence_y = defend_y
	b.ward = ward if ward_up() else null
	b.launch(dir)
	b.hit_monster.connect(_on_hit_monster)
	b.hit_wall.connect(_on_hit_wall)
	b.returned.connect(_on_ball_returned)
	_balls.add_child(b)
	return b


func _on_ball_returned(_b: CreatureBall) -> void:
	_cooldown = cfg.return_cooldown / (1.0 + state.mod(&"launch_rate"))


# ---------------------------------------------------------------- hits and the skill

func _on_hit_monster(ball: CreatureBall, m: Enemy) -> void:
	if phase != Phase.PLAYING:
		return
	state.stats.bounces += 1
	state.stats.monster_hits += 1
	state.record_combo(ball.bounces)
	ball.flash()
	if ball.aimed:
		state.stats.aimed_hits += 1
		_check_goal(&"aimed_hits", state.stats.aimed_hits)
	_bounce_speedup(ball)
	if ball.creature.on_hit_ability == &"burn" and not m.dead:
		if not m.is_burning():
			state.stats.burns += 1
		m.ignite(cfg.burn_time, cfg.burn_tick)
	juice.sparks(ball.position.lerp(m.position, 0.5), cfg.feel.hit_sparks, ball.creature.placeholder_color)
	juice.add_trauma(cfg.feel.boss_hit_trauma if m.is_boss else cfg.feel.hit_trauma)
	sfx.play(&"hit", minf(ball.bounces * cfg.feel.combo_pitch_step, cfg.feel.combo_pitch_max))
	var shield := m.shield_factor(ball.position)
	if shield < 1.0:
		state.stats.blocked += 1
		Fx.ring(_fx, ball.position.lerp(m.position, 0.5), 8.0, Color(0.8, 0.8, 0.85), 0.15)
		_damage(m, hit_damage(ball) * shield, 0, Color(0.7, 0.7, 0.75))
	else:
		_damage(m, hit_damage(ball), ball.bounces)
	ball.monster_hits += 1
	_charge_skill(ball, m)
	_show_combo(ball.bounces)


func _on_hit_wall(ball: CreatureBall) -> void:
	if phase != Phase.PLAYING:
		return
	state.stats.bounces += 1
	state.record_combo(ball.bounces)
	sfx.play(&"wall")
	ball.wall_bounces += 1
	_bounce_speedup(ball)
	_show_combo(ball.bounces)


## Springy Hide: each bounce speeds the beast up, to bounce_speed_cap x its launch speed.
## Also checks the one-launch bounce challenge.
func _bounce_speedup(ball: CreatureBall) -> void:
	_check_goal(&"launch_bounces", ball.bounces)
	var k := state.mod(&"bounce_speedup")
	if k <= 0.0:
		return
	ball.speed = minf(ball.speed * (1.0 + k), launch_speed() * cfg.bounce_speed_cap)
	ball.velocity = ball.velocity.normalized() * ball.speed


## Damage of one hit: base, form and combo; a hand-aimed launch adds the aim bonus; Lucky Horn
## may double it.
func hit_damage(ball: CreatureBall) -> float:
	var d := state.compute_damage(ball.bounces, ball.damage_scale)
	if ball.aimed:
		d *= 1.0 + state.mod(&"aim_bonus")
	var chance := state.mod(&"double_hit")
	if chance > 0.0 and state.luck.randf() < chance:
		d *= 2.0
	return d


## Every monster hit adds 1 to the skill meter; with the meter full, this hit fires the skill
## instead and empties it. docs/design/skills.md
func _charge_skill(ball: CreatureBall, m: Enemy) -> void:
	if not state.skill_on():
		return
	if state.skill_ready():
		state.charge = 0
		ball.skill_ready = false
		_fire_skill.call_deferred(m.position)
	else:
		state.charge = mini(state.charge + 1, state.beast.skill_charge)
		ball.skill_ready = state.skill_ready()


## Monsters within r of pos (counting their size).
func _monsters_near(pos: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for m in monsters():
		if m.position.distance_to(pos) <= r + m.radius:
			out.append(m)
	return out


## The skill's effect and its moment. Emberhorn: Flare Burst, an explosion that hurts and sets
## fire to every monster nearby.
func _fire_skill(at: Vector2) -> void:
	if phase != Phase.PLAYING:
		return
	var c := state.beast
	state.stats.skills += 1
	var dmg := maxf(0.1, state.compute_damage(0) * state.skill("damage")) if c.skill_params.has("damage") else 0.0
	dmg *= 1.0 + state.mod(&"skill_damage_pct")
	_check_goal(&"skills", state.stats.skills)
	match c.skill:
		&"flare_burst":
			for m in _monsters_near(at, state.skill("radius")):
				_damage(m, dmg * (1.0 + state.mod(&"skill_boss") if m.is_boss else 1.0), 0, Color(1, 0.6, 0.25))
				if not m.dead:
					m.ignite(cfg.burn_time * state.skill("burn_mult"), cfg.burn_tick)
			sfx.play(&"fire")
		_:
			push_warning("%s: unknown skill %s" % [c.id, c.skill])
	_skill_moment(at, c.placeholder_color)


## What the player sees: a hit-stop and shake, the beast's ability pose big over the hit, a ring
## in its colour and its skill name.
func _skill_moment(at: Vector2, col: Color) -> void:
	juice.add_trauma(cfg.skill_trauma)
	if quiet:
		return
	juice.hit_stop(cfg.skill_hit_stop)
	Fx.ring(_fx, at, 70.0, col.lightened(0.3), 0.35)
	Fx.ring(_fx, at, 40.0, Color(1, 0.95, 0.7), 0.25)
	var look := state.art()
	var pose := &"ability" if look.has_anim(&"ability") else &"ready"
	var spr := Sprite2D.new()
	spr.name = "SkillPose"
	spr.texture = look.anim_frame(pose, 0.0) if look.has_anim(pose) else look.icon()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = Vector2(clampf(at.x, arena.position.x + 40, arena.end.x - 40), clampf(at.y, arena.position.y + 50, arena.end.y - 50))
	spr.z_index = 20
	spr.scale = Vector2.ONE * cfg.skill_pose_scale * 0.4
	_fx.add_child(spr)
	var t := cfg.skill_pose_time
	var tw := spr.create_tween().set_ignore_time_scale(true)
	tw.tween_property(spr, "scale", Vector2.ONE * cfg.skill_pose_scale, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if look.has_anim(pose):
		tw.parallel().tween_method(func(k: float) -> void:
			if is_instance_valid(spr):
				spr.texture = look.anim_frame(pose, k), 0.0, t, t)
	tw.tween_property(spr, "modulate:a", 0.0, 0.2)
	tw.tween_callback(spr.queue_free)
	# Its skill name, above the pose (below it near the top of the arena).
	var l := UiKit.label(state.beast.skill_name.to_upper() + "!", 22, UiKit.GOLD, 6)
	l.name = "SkillName"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(view.x, 30)
	var above := spr.position.y - 32.0 * cfg.skill_pose_scale
	l.position = Vector2(0, above - 30 if above - 30 > arena.position.y else spr.position.y + 28.0 * cfg.skill_pose_scale)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.4, 0.4)
	l.z_index = 21
	_fx.add_child(l)
	var lt := l.create_tween().set_ignore_time_scale(true)
	lt.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lt.tween_interval(cfg.skill_shout_time * 0.6)
	lt.tween_property(l, "modulate:a", 0.0, cfg.skill_shout_time * 0.4)
	lt.tween_callback(l.queue_free)


func _on_burn_tick(m: Enemy) -> void:
	if phase == Phase.PLAYING:
		_damage(m, (cfg.burn_damage + state.mod(&"burn_damage_bonus")) * (1.0 + state.mod(&"burn_pct")), 0, Color(1, 0.6, 0.25))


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


func _damage(m: Enemy, dmg: float, combo: int, color := Color.WHITE) -> void:
	if not is_instance_valid(m) or m.dead:
		return
	dmg *= m.damage_taken_mult()
	if m.is_elite:
		dmg *= 1.0 + state.mod(&"elite_damage")
	state.stats.damage += dmg
	var c := color
	if combo >= cfg.combo_tiers[0]:
		c = Color(1, 0.9, 0.4)
	_float_text(m.position + Vector2(randf_range(-6, 6), -m.radius), UiKit.num(dmg), c, 16 if dmg < 12.0 else 22)
	var before := m.hp
	m.take_damage(dmg)
	if m.is_boss:  # the boss pays Valor per share of its HP taken; overkill pays nothing
		state.valor += state.boss_valor(m.art as MonsterData, state.wave_index + 1) * (before - m.hp) / m.max_hp
		_update_valor_label()


# ---------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	if phase == Phase.RUSH:
		_rush_step(delta)
		return
	if phase != Phase.PLAYING:
		return
	run_time += delta
	if not wave_clear_pending:
		state.challenge_time += delta
	var w := state.current_wave()
	if spawned < _spawn_queue.size():
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = w.spawn_interval
			spawned += 1
			_spawn_monster(false, _spawn_queue[spawned - 1])
	elif w.boss and not boss_spawned:
		boss_spawned = true
		_spawn_monster(true)
	if not beast_ready and _balls.get_child_count() == 0:
		_cooldown -= delta
		if _cooldown <= 0.0:
			beast_ready = true
			_auto_left = auto_wait()
	if beast_ready and auto_launch_on() and not aiming and not bot:
		_auto_step(delta)
	for m in monsters():
		if m.is_boss and m.parked_for >= cfg.boss_rage_time:
			_boss_rage(m)
			return
	# Rage first, then the timer; it stops once the last wave is cleared (the win is pending).
	if not (wave_clear_pending and state.is_last_wave()) and state.tick_time(delta):
		_time_up()
		return
	_combo.step(delta, run_time)
	_update_aim_end()
	queue_redraw()


## Auto-Launch: count down the home wait (a press stops it: aiming is then true), then launch
## at the monster nearest the launcher. With no monster on the field it keeps waiting.
func _auto_step(delta: float) -> void:
	_auto_left -= delta
	if _auto_left > 0.0:
		return
	var best: Enemy = null
	for m in monsters():
		if best == null or m.position.distance_squared_to(launcher) < best.position.distance_squared_to(launcher):
			best = m
	if best == null:
		return
	var d := (best.position - launcher).normalized()
	d.y = minf(d.y, -0.18)
	aim_dir = d.normalized()
	launch(false)


## The boss's rage bar is full: it smashes the Heart and the attempt ends.
func _boss_rage(m: Enemy) -> void:
	state.damage_player(state.hp, true)
	danger_flash = cfg.feel.danger_flash_time
	juice.add_trauma(1.0)
	sfx.play(&"leak")
	Fx.ring(_fx, m.position, m.radius * 3.0, Color(1, 0.3, 0.3), 0.4)
	_refresh_hud()
	_game_over(false)


## The timer ran out: every monster charges the Heart over rush_time, nothing else moves.
func _time_up() -> void:
	phase = Phase.RUSH
	time_up = true
	state.stats.time_up = true
	aiming = false
	Engine.time_scale = 1.0
	_rush_left = cfg.rush_time
	_rush_from.clear()
	for b in _balls.get_children():
		b.queue_free()
	for m in monsters():
		m.set_physics_process(false)
		_rush_from[m] = m.position
	if _pause_button:
		_pause_button.visible = false
	if not quiet:
		_shout("TIME'S UP", cfg.rush_time)
	sfx.play(&"leak")


func _rush_step(delta: float) -> void:
	_rush_left -= delta
	var k := ease(clampf(1.0 - _rush_left / maxf(cfg.rush_time, 0.01), 0.0, 1.0), 2.0)
	for m: Enemy in _rush_from:
		if is_instance_valid(m):
			m.position = (_rush_from[m] as Vector2).lerp(heart_pos, k)
	_refresh_hud()
	if _rush_left > 0.0:
		return
	state.damage_player(state.hp, true)
	danger_flash = cfg.feel.danger_flash_time
	juice.add_trauma(1.0)
	Fx.ring(_fx, heart_pos, cfg.heart_radius * 3.0, Color(1, 0.3, 0.3), 0.4)
	_refresh_hud()
	_game_over(false)


## Where the aim line first hits a wall or monster.
func _update_aim_end() -> void:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(launcher, launcher + aim_dir * 1500.0, CreatureBall.LAYER_ARENA)
	var hit := space.intersect_ray(q)
	aim_end = hit.position if hit else launcher + aim_dir * 600.0


func _process(delta: float) -> void:
	anim_t += delta
	_update_danger(delta)
	_update_travel(delta)
	_update_rage()
	_time_bar.value = state.time_left / maxf(state.time_cap(), 0.01)
	_time_bar.text = str(ceili(state.time_left))
	_bank_t += delta
	if _bank_t >= cfg.valor_save_every:
		_bank_t = 0.0
		if state.valor > _banked:
			_bank()
	if _debug_label:
		_debug_label.text = "fps %d" % Engine.get_frames_per_second()
	if bot and phase == Phase.PLAYING:
		_bot_wait += delta
		if _bot_wait > 0.3:
			_bot_wait = 0.0
			_bot_turn()


## The charge toward the corruption: the floor scrolls while playing and between waves, eases
## to a stop in the boss wave, and moves at reduced_motion_share with reduce motion.
func _update_travel(delta: float) -> void:
	if phase != Phase.PLAYING or paused:
		travel_speed_now = 0.0
		return
	var k := 1.0
	if _stop_t >= 0.0:
		_stop_t += delta
		k = 1.0 - smoothstep(0.0, 1.0, _stop_t / maxf(cfg.travel_stop_time, 0.01))
	var motion := cfg.feel.reduced_motion_share if GameData.reduce_motion else 1.0
	travel_speed_now = cfg.travel_speed * k * motion
	travel += travel_speed_now * delta


## 0..1: how far into the boss wave's stop the charge is (the haze thickens with it).
func boss_k() -> float:
	return clampf(_stop_t / maxf(cfg.travel_stop_time, 0.01), 0.0, 1.0) if _stop_t >= 0.0 else 0.0


func _update_rage() -> void:
	if _rage_bar == null:
		return
	var boss: Enemy = null
	for m in monsters():
		if m.is_boss:
			boss = m
	_rage_bar.visible = boss != null and boss.parked_for >= 0.0 and phase == Phase.PLAYING
	if _rage_bar.visible:
		_rage_bar.value = boss.parked_for / maxf(cfg.boss_rage_time, 0.01)


func _update_danger(delta: float) -> void:
	danger_flash = maxf(danger_flash - delta, 0.0)
	# Danger from the monster closest to the Heart.
	var gap := INF
	for m in monsters():
		gap = minf(gap, m.position.distance_to(heart_pos) - m.radius - cfg.heart_radius)
	danger = clampf(1.0 - gap / cfg.feel.danger_warn, 0.0, 1.0) if gap < INF else 0.0
	queue_redraw()


func _bot_turn() -> void:
	var targets := monsters()
	if targets.is_empty() or not beast_ready:
		return
	# Aim at one of the lowest monsters (the most dangerous) with some error.
	targets.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.position.y > b.position.y)
	var t := targets[mini(state.rng.randi_range(0, 2), targets.size() - 1)]
	var d := (t.position - launcher).normalized().rotated(state.rng.randf_range(-0.2, 0.2))
	d.y = minf(d.y, -0.18)
	aim_dir = d.normalized()
	launch()


# ---------------------------------------------------------------- pause

## Opens the pause menu and freezes the attempt. Only while playing, never in bot or showcase runs.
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
	var resume_b := UiKit.button("Resume", 32, UiKit.GREEN, 16)
	resume_b.pressed.connect(resume)
	_esc_presses(resume_b)
	box.add_child(resume_b)
	var motion := _button(_motion_text(), 28)
	motion.name = "Motion"
	motion.pressed.connect(func() -> void:
		GameData.reduce_motion = not GameData.reduce_motion
		motion.text = _motion_text())
	box.add_child(motion)
	var restart := _button("Restart attempt", 28)
	restart.pressed.connect(_confirm.bind("Restart this attempt?", "Restart", restart_run))
	box.add_child(restart)
	var quit := _button("Quit to title", 28)
	quit.pressed.connect(_confirm.bind("Quit to the title?", "Quit", quit_to_menu))
	box.add_child(quit)
	resume_b.grab_focus.call_deferred()


func _motion_text() -> String:
	return "Motion: Reduced" if GameData.reduce_motion else "Motion: Full"


## Restart and Quit end the attempt, so they ask first. Esc or Cancel returns to the pause
## menu; the safe choice has the focus.
func _confirm(title: String, yes_text: String, on_yes: Callable) -> void:
	confirming = true
	var box := _open_overlay(title)
	var note := UiKit.label("This attempt ends here.", 11)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var cancel := _button("Cancel", 32)
	cancel.pressed.connect(_show_pause_menu)
	_esc_presses(cancel)
	box.add_child(cancel)
	var yes := UiKit.button(yes_text, 28, UiKit.RED, 16)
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
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unpause_tree() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0


func _notification(what: int) -> void:
	# The window lost focus (alt-tab, another app): pause the attempt.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_bank()


## Quit, restart or window close mid-attempt: the Valor earned so far is kept.
func _exit_tree() -> void:
	_bank()


## A challenge counter reached `value`: meets every open goal of that kind it satisfies.
func _check_goal(kind: StringName, value: int) -> void:
	for n in _goals.duplicate():
		if n.goal == kind and value >= maxi(n.goal_count, 1):
			_meet(n)


## A challenge is met: saved at once (even if the attempt is then lost) and shouted.
func _meet(n: TreeNodeData) -> void:
	_goals.erase(n)
	if not banks_valor():
		return
	var p := GameData.progress(biome.id)
	if not String(n.id) in p.challenges:
		p.challenges.append(String(n.id))
	GameData.save_now()
	if not quiet:
		_shout("CHALLENGE MET: %s" % n.display_name.to_upper(), 1.6)


## Player attempts add their Valor to the world's progress; bot and showcase runs never do.
func banks_valor() -> bool:
	return not bot and not showcase


## Adds the Valor not yet banked and the wave reached to the world's progress, and saves.
func _bank() -> void:
	if not banks_valor() or state == null:
		return
	var p := GameData.progress(biome.id)
	p.valor += state.valor - _banked
	_banked = state.valor
	p.best_wave = maxi(p.best_wave, state.wave_index + 1)
	GameData.save_now()


# ---------------------------------------------------------------- game over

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
	s.valor = snappedf(state.valor, 0.1)
	if won and banks_valor():
		GameData.progress(biome.id).wins += 1
	_bank()
	_log_run(s)
	run_ended.emit(won, s)
	if bot:
		return
	_show_results(won, s)


## Results (prototype §4): the wave reached, best wave, Valor, the attempt's numbers, RETRY,
## UPGRADE TREE and TITLE.
func _show_results(won: bool, s: Dictionary) -> void:
	var box := _open_overlay("THE HEART HOLDS!" if won else "TIME'S UP" if s.time_up else "THE HEART FELL")
	box.get_parent().name = "Results"
	var wave := UiKit.label("Reached wave %d of %d" % [s.wave, cfg.waves.size()], 16)
	wave.name = "WaveReached"
	wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(wave)
	var p := GameData.progress(biome.id)
	var valor := UiKit.label("Valor +%s   Total %s   Best wave %d" % [UiKit.num(state.valor), UiKit.num(p.valor), p.best_wave], 16)
	valor.name = "ValorLine"
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(valor)
	var line := UiKit.label("Time %d:%02d   Best combo x%d   Damage %d   Kills %d" % [
			int(run_time) / 60, int(run_time) % 60, s.best_combo, roundi(s.damage), s.kills], 11)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	var retry := UiKit.button("RETRY", 32, UiKit.GREEN, 16)
	retry.name = "Retry"
	retry.pressed.connect(restart_run)
	box.add_child(retry)
	var up := _button("UPGRADE TREE", 28)
	up.name = "UpgradeTree"
	up.pressed.connect(open_tree)
	box.add_child(up)
	var title := _button("TITLE", 28)
	title.name = "Title"
	title.pressed.connect(quit_to_menu)
	_esc_presses(title)
	box.add_child(title)
	retry.grab_focus.call_deferred()


## The world's upgrade tree over the results (prototype §4 "Tree screen"); the results panel is
## hidden meanwhile so its buttons take no keys.
func open_tree() -> TreeScreen:
	var ts := TreeScreen.make(biome.id, biome.theme, sfx)
	ts.name = "TreeScreen"
	if _overlay:
		_overlay.visible = false
	ts.closed.connect(func() -> void:
		if _overlay:
			_overlay.visible = true)
	ts.play_pressed.connect(restart_run)
	add_child(ts)
	return ts


func _log_run(s: Dictionary) -> void:
	var line := JSON.stringify(s)
	print("RUN ", line)
	var f := FileAccess.open(RUN_LOG, FileAccess.READ_WRITE if FileAccess.file_exists(RUN_LOG) else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(line)


# ---------------------------------------------------------------- HUD

func _button(text: String, height: float) -> Button:
	return UiKit.button(text, height, UiKit.WOOD, 16)


## PC HUD (owner, 2026-12-07): small, in the corners, no boards or boxes, and no wave meter
## (the player never sees when the next wave comes).
func _build_hud() -> void:
	_hud = CanvasLayer.new()
	# The HUD keeps working while the attempt is paused, so the pause menu can be used.
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)
	# Pause button, top right (two bars, drawn so it needs no font or icon); Esc also pauses.
	_pause_button = UiKit.button("", 20, UiKit.WOOD, 11)
	_pause_button.name = "Pause"
	_pause_button.custom_minimum_size = Vector2(20, 20)
	_pause_button.size = Vector2(20, 20)
	_pause_button.position = Vector2(view.x - 24, 4)
	_pause_button.tooltip_text = "Pause (Esc)"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.visible = not bot and not showcase
	_pause_button.pressed.connect(pause)
	for x in [6, 11]:
		var bar := ColorRect.new()
		bar.color = UiKit.tint(UiKit.TEXT)
		bar.position = Vector2(x, 6)
		bar.size = Vector2(3, 8)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pause_button.add_child(bar)
	_hud.add_child(_pause_button)
	# Wave, top centre: plain outlined text, no box.
	_wave_label = _label(Vector2(arena.get_center().x - 70, 2), 16)
	_wave_label.name = "WaveLabel"
	_wave_label.add_theme_constant_override("outline_size", 4)
	_wave_label.size = Vector2(140, 20)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# The boss's rage, under the wave text while a parked boss lives.
	_rage_bar = HudBar.make(120, UiKit.RED)
	_rage_bar.name = "RageBar"
	_rage_bar.badge_text = "!"
	_rage_bar.position = Vector2(arena.get_center().x - 60, 22)
	_rage_bar.visible = false
	_hud.add_child(_rage_bar)
	# The Heart's HP, bottom left, built at full size and shrunk into its corner.
	_hp_bar = HudBar.make(BAR_W, UiKit.RED, "", UiKit.icon("heart"))
	_hp_bar.name = "HeartBar"
	_hp_bar.position = Vector2(_hp_bar_x(view.y - 30.0), view.y - 30.0)
	var corner := _corner(Vector2(0, view.y))
	corner.add_child(_hp_bar)
	# The Ember Ward's HP, just above the Heart's, while the ward stands.
	_ward_bar = HudBar.make(BAR_W, UiKit.GOLD)
	_ward_bar.name = "WardBar"
	_ward_bar.position = _hp_bar.position - Vector2(0, 22)
	corner.add_child(_ward_bar)
	# Combo badge, top left; its own pops animate its scale, so the shrink sits on a holder.
	_combo = ComboBadge.new()
	_combo.setup(cfg.feel, cfg)
	_combo.position = arena.position + Vector2(6, 6)
	_corner(Vector2.ZERO).add_child(_combo)
	# The attempt's Valor, top right, left of the pause button.
	_valor_label = _label(Vector2(view.x - 134, 4), 16)
	_valor_label.name = "ValorLabel"
	_valor_label.size = Vector2(104, 20)
	_valor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_valor_label.add_theme_constant_override("outline_size", 4)
	# The attempt's timer, top right under the Valor (prototype §3 "Time limit").
	_time_bar = HudBar.make(BAR_W, UiKit.GOLD_DARK)
	_time_bar.name = "TimeBar"
	_time_bar.position = Vector2(view.x - BAR_W - 6, 26)
	_corner(Vector2(view.x, 0)).add_child(_time_bar)
	_debug_label = _label(Vector2(view.x - 90, 6), 11)
	# Frame counter only in editor/debug runs, never in release builds or recorded clips.
	_debug_label.visible = GameData.show_fps and not showcase
	_debug_label.modulate = Color(1, 1, 1, 0.4)


## The HP bar's x (unscaled): the first spot right of SIDE where the ward arc passes above the
## bar's top, so the bar never covers it when the Ember Ward is up.
func _hp_bar_x(y: float) -> float:
	var top := view.y - (view.y - y) * cfg.hud_scale  # on screen, after the corner shrink
	var x := SIDE * cfg.hud_scale
	while x < arena.get_center().x and ward.y_at(x) > top - 2.0:
		x += 1.0
	return maxf(SIDE, x / cfg.hud_scale)


## A full-screen holder that shrinks its children (RunConfig.hud_scale) toward one corner.
func _corner(pivot: Vector2) -> Control:
	var c := Control.new()
	c.size = view
	c.pivot_offset = pivot
	c.scale = Vector2.ONE * cfg.hud_scale
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(c)
	return c


func _update_valor_label() -> void:
	if _valor_label:
		_valor_label.text = "Valor %s" % UiKit.num(state.valor)


func _label(pos: Vector2, font_size: int, parent: Node = null) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", UiKit.tint(UiKit.TEXT))
	l.add_theme_color_override("font_outline_color", UiKit.tint(UiKit.OUTLINE))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else _hud).add_child(l)
	return l


func _refresh_hud() -> void:
	if _hp_bar == null:
		return
	_hp_bar.value = float(state.hp) / state.max_hp
	_hp_bar.text = "%d / %d" % [state.hp, state.max_hp]
	_ward_bar.visible = ward_up()
	if ward_up():
		_ward_bar.value = 1.0 - float(ward_damage) / ward_max()
		_ward_bar.text = "%d / %d" % [ward_max() - ward_damage, ward_max()]
	_update_valor_label()
	_wave_label.text = "WAVE %d" % (state.wave_index + 1) if not state.current_wave().boss else "BOSS WAVE"


func _show_combo(combo: int) -> void:
	_combo.show_combo(combo, run_time)
	var f := cfg.feel
	# Shout exactly on a milestone count (14, 20, ...), never again mid-streak.
	var at := cfg.combo_tiers.find(combo)
	if not quiet and at >= f.combo_shout_tier:
		_shout("x%d COMBO!" % combo, f.combo_shout_time)


## A big gold word that pops in the middle of the arena and fades (combo milestones, boss KO).
func _shout(text: String, time: float) -> void:
	var l := UiKit.label(text, 33, UiKit.GOLD, 8)
	l.name = "Shout"
	l.add_theme_color_override("font_outline_color", UiKit.tint(UiKit.OUTLINE))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(view.x, 44)
	l.position = Vector2(0, arena.get_center().y - 44)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.3, 0.3)
	_hud.add_child(l)
	var tw := l.create_tween().set_ignore_time_scale(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(time * 0.6)
	tw.tween_property(l, "modulate:a", 0.0, time * 0.4)
	tw.tween_callback(l.queue_free)


## Boss down: a white flash, slow motion and a KO! shout.
func _boss_ko() -> void:
	var f := cfg.feel
	juice.slow_mo(f.boss_ko_slowmo, f.boss_ko_time_scale)
	var flash := ColorRect.new()
	flash.name = "KoFlash"
	flash.color = Color(1, 1, 1, f.boss_ko_flash)
	flash.size = view
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(flash)
	var tw := flash.create_tween().set_ignore_time_scale(true)
	tw.tween_property(flash, "color:a", 0.0, 0.35)
	tw.tween_callback(flash.queue_free)
	_shout("K.O.!", f.boss_ko_slowmo + 0.4)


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


## A small centred panel over a dim screen (pause, confirm, results).
func _open_overlay(title: String) -> VBoxContainer:
	_close_overlay()
	_overlay = Control.new()
	_overlay.size = view
	var dim := ColorRect.new()
	dim.color = UiKit.tint(Color(UiKit.OUTLINE, 0.7))
	dim.size = view
	_overlay.add_child(dim)
	var panel := PanelContainer.new()
	var sb := UiKit.panel(&"wood")
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(260, 0)
	_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var t := UiKit.title(title, 22)
	box.add_child(t)
	_hud.add_child(_overlay)
	# Centre it once its size is known.
	panel.size = panel.get_combined_minimum_size()
	panel.position = ((view - panel.size) / 2.0).round()
	panel.resized.connect(func() -> void: panel.position = ((view - panel.size) / 2.0).round())
	return box


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# The arena fills the screen (no boards or frame lines); the HUD floats over it.
	draw_rect(Rect2(Vector2.ZERO, view), biome.floor)
	# Floor from the world's theme: painted art tiled at 1:1 if the world has it, else greybox.
	if biome.background:
		var tile := biome.background.get_size()
		var y := arena.position.y - tile.y + fposmod(travel, tile.y)
		while y < arena.end.y:
			var x := arena.position.x
			while x < arena.end.x:
				var top := maxf(y, arena.position.y)  # the first row starts above the arena: clip it
				var part := Vector2(minf(tile.x, arena.end.x - x), minf(y + tile.y, arena.end.y) - top)
				draw_texture_rect_region(biome.background, Rect2(Vector2(x, top), part), Rect2(Vector2(0, top - y), part))
				x += tile.x
			y += tile.y
	else:
		_draw_greybox_floor()
	_draw_near_layer()
	# The corruption haze at the top, where the monsters come from; thicker at the boss.
	var hz := Color(biome.haze, minf(1.0, biome.haze.a * lerpf(1.0, cfg.feel.haze_boss_mult, boss_k())))
	var depth := 90.0 * lerpf(1.0, cfg.feel.haze_boss_mult, boss_k() * 0.5)
	draw_polygon(PackedVector2Array([arena.position, Vector2(arena.end.x, arena.position.y),
			Vector2(arena.end.x, arena.position.y + depth), Vector2(arena.position.x, arena.position.y + depth)]),
			PackedColorArray([hz, hz, Color(hz, 0.0), Color(hz, 0.0)]))
	_draw_danger_zone()
	_draw_heart()
	_draw_play()


## Near layer of the moving battle: sparks and ash streaking down past the defence (hidden with
## reduce motion).
func _draw_near_layer() -> void:
	if GameData.reduce_motion:
		return
	var f := cfg.feel
	var off := travel * f.parallax_near
	var streak := clampf(travel_speed_now * f.parallax_near * 0.12, 0.0, 8.0)
	for i in f.near_sparks:
		var x := arena.position.x + fposmod(i * 97.3, arena.size.x)
		var y := arena.position.y + fposmod(i * 61.7 + off, arena.size.y)
		var c := Color(biome.detail, 0.55 if i % 3 else 0.85)
		draw_line(Vector2(x, y - streak - 1.0), Vector2(x, y), c, 1.0)


## The Ember Heart under the launcher: a glowing crystal in the theme's main colour that pulses,
## dims as the Heart loses HP and cracks below 60 %.
func _draw_heart() -> void:
	var r := cfg.heart_radius
	var p := heart_pos
	var share := float(state.hp) / maxf(1.0, state.max_hp)
	var main := UiKit.tint(UiKit.GOLD)
	var pulse := 0.5 + 0.5 * sin(anim_t * 3.0)
	draw_circle(p, r * (1.6 + 0.2 * pulse), Color(main, (0.12 + 0.1 * pulse) * (0.4 + 0.6 * share)))
	var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.75, 0), p + Vector2(0, r), p + Vector2(-r * 0.75, 0)])
	draw_colored_polygon(pts, main.darkened(0.55 * (1.0 - share)))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 0.6), p + Vector2(r * 0.3, 0), p, p + Vector2(-r * 0.3, 0)]),
			Color(1, 1, 0.85, 0.35 + 0.4 * pulse * share))
	pts.append(pts[0])
	draw_polyline(pts, UiKit.tint(UiKit.OUTLINE), 1.0)
	if share < 0.6:
		draw_line(p + Vector2(-2, -r * 0.7), p + Vector2(1, -1), UiKit.tint(UiKit.OUTLINE), 1.0)
		if share < 0.3:
			draw_line(p + Vector2(1, -1), p + Vector2(-1, r * 0.6), UiKit.tint(UiKit.OUTLINE), 1.0)


## The danger around the Ember Heart: a red glow that grows and pulses as the closest monster
## nears and flashes when one reaches the Heart. With the Ember Ward up (tree), the ward's
## glowing arc over the Heart too. Tuning: data/run/feel.tres "Danger zone".
func _draw_danger_zone() -> void:
	var f := cfg.feel
	var flash := clampf(danger_flash / f.danger_flash_time, 0.0, 1.0) if f.danger_flash_time > 0.0 else 0.0
	var pulse := 0.5 + 0.5 * sin(anim_t * f.danger_pulse_speed)
	var a := lerpf(f.danger_alpha_idle, f.danger_alpha_max, danger * (0.6 + 0.4 * pulse))
	a = maxf(a, f.danger_alpha_max * flash)
	var red := Color(0.95, 0.2, 0.15)
	# Soft disc: rings from the glow's edge in to the Heart, each a little stronger.
	var outer := cfg.heart_radius + f.danger_glow_height * (0.5 + 0.5 * danger)
	for i in 6:
		draw_circle(heart_pos, lerpf(outer, cfg.heart_radius, i / 6.0), Color(red, a / 4.0))
	if not ward_up():
		return
	var low := ward.points(48)
	var col := cfg.ward_color.lerp(red, flash)
	# The glow dims as the ward wears down.
	var shimmer := (0.75 + 0.25 * sin(anim_t * 2.0)) * lerpf(0.35, 1.0, 1.0 - float(ward_damage) / ward_max())
	draw_polyline(low, Color(col, 0.25 * shimmer), cfg.ward_width * 4.0, true)
	draw_polyline(low, Color(col, 0.9), cfg.ward_width, true)
	draw_polyline(ward.points(48, 3.0), Color(col, 0.35 * shimmer), 1.0, true)
	# Rune sparks drifting along the arc.
	for k in 7:
		var x := ward.cx - ward.half_w + fposmod(anim_t * 18.0 + k * ward.half_w * 2.0 / 7.0, ward.half_w * 2.0)
		draw_circle(Vector2(x, ward.y_at(x)), 1.5, Color(1, 0.9, 0.6, 0.8 * shimmer))


## The greybox floor of the moving battle: deep glowing seams (0.4x), then the ground tiles and
## ember marks (1x), each scrolled down by the travel and wrapped.
func _draw_greybox_floor() -> void:
	draw_rect(arena, biome.floor)
	var tile := biome.tile_size
	var deep_off := travel * cfg.feel.parallax_deep
	for i in 14:
		var x := arena.position.x + fposmod(i * 131.0, arena.size.x)
		var y := arena.position.y + fposmod(i * 47.0 + deep_off, arena.size.y + 40.0) - 20.0
		draw_line(Vector2(x, y), Vector2(x + 14.0, y + 9.0), biome.deep, 2.0)
		draw_line(Vector2(x + 14.0, y + 9.0), Vector2(x + 9.0, y + 22.0), biome.deep, 2.0)
	var span := 52.0 * tile  # tile rows 0..50 plus a gap, wrapped
	var off := fposmod(travel, span)
	for t in _tiles:
		var y := fposmod(t.y * tile + off, span)
		var r := Rect2(arena.position + Vector2(t.x * tile, y), Vector2(tile, tile)).intersection(arena)
		if r.has_area():
			draw_rect(r, biome.floor_alt)
	# Small marks (embers on the Fire floor) so the greybox floor has texture.
	for i in _tiles.size():
		var t := _tiles[i]
		var p := arena.position + Vector2(t.x * 37 % int(arena.size.x),
				fposmod(t.y * 53 % int(arena.size.y) + travel, arena.size.y))
		if arena.has_point(p):
			draw_line(p, p + Vector2(-2, -4), biome.detail, 1.0)
			draw_line(p, p + Vector2(0, -5), biome.detail, 1.0)
			draw_line(p, p + Vector2(2, -4), biome.detail, 1.0)
	if biome.grid.a > 0.0:
		var x := arena.position.x
		while x < arena.end.x:
			draw_line(Vector2(x, arena.position.y), Vector2(x, arena.end.y), biome.grid, 1.0)
			x += tile
		var y := arena.position.y + fposmod(travel, tile)
		while y < arena.end.y:
			draw_line(Vector2(arena.position.x, y), Vector2(arena.end.x, y), biome.grid, 1.0)
			y += tile


func _draw_play() -> void:
	if phase != Phase.PLAYING:
		return
	_draw_skill_meter()
	if not beast_ready:
		return
	# The beast waiting at the launcher.
	var c := state.beast
	draw_circle(launcher + Vector2(0, 8), cfg.creature_radius * 0.9, Color(0, 0, 0, 0.3))
	var look := state.art()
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
		draw_set_transform(feet, 0.0, sq * f.ready_art_scale * c.form_radius_scale(state.form))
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


## The skill meter, a thin bar beside the launcher: fills in the beast's colour, pulses gold
## when full.
func _draw_skill_meter() -> void:
	var c := state.beast
	if c.skill == &"":
		return
	var r := Rect2(launcher + Vector2(20, 4), Vector2(28, 3))
	draw_rect(r.grow(1), UiKit.tint(Color(UiKit.OUTLINE, 0.85)))
	var k := float(state.charge) / maxf(1.0, c.skill_charge)
	var col := UiKit.tint(UiKit.GOLD).lerp(Color.WHITE, 0.2 + 0.2 * sin(anim_t * 10.0)) if state.skill_ready() else c.placeholder_color
	draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * k), r.size.y)), col)
