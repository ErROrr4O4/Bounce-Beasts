## One run: real-time waves of monsters march down; the player taps a squad slot, drags to
## aim and launches creatures upward. Creatures bounce off walls and monsters only.
## Greybox shapes in the concept-art palette. Tuning lives in data/run/run_config.tres.
extends Node2D

signal run_ended(won: bool, stats: Dictionary)

enum Phase { PLAYING, UPGRADE, GAME_OVER }
enum Slot { READY, OUT, COOLDOWN }

const CONFIG_PATH := "res://data/run/run_config.tres"
## Quitting a run returns to the title (the PC build has no hub yet); practice, opened from the
## phone hub, returns there.
const TITLE_SCENE := "res://scenes/boot/boot.tscn"
const HUB_SCENE := "res://scenes/meta/hub.tscn"
const RUN_LOG := "user://runs.log"
const PLAQUE_WIN := "res://assets/ui/plaque_victory.png"
const PLAQUE_LOSS := "res://assets/ui/plaque_defeat.png"
## Grass margin each side of the arena.
const SIDE := 8.0
## Squad slot button size; the squad row sits bottom right, opposite the HP bar.
const SLOT := Vector2(44, 48)
const SLOT_GAP := 4.0
const BAR_W := 184.0

# UI frame colours (shared by all worlds). Floor colours come from the world's BiomeData.
const C_UI := Color("7a4128")
const C_UI_BORDER := Color("b07444")
const C_UI_TEXT := Color("fff4e0")
const C_UI_GOLD := Color("c9a04a")
const C_DANGER := Color("d9534a")
## The barricade art reaches this far below the defence line (its posts stand on it).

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
## Practice battle ({creature, form}; empty: GameData.practice, else a normal run): that beast
## leads, dummy monsters never die or march, no waves, no rewards (data/run/practice.tres).
@export var practice: Dictionary = {}
const PRACTICE_PATH := "res://data/run/practice.tres"
var _practice: PracticeData

var cfg: RunConfig
var biome: BiomeData
var state: RunState
var phase := Phase.PLAYING
var view := Vector2(360, 640)
var launcher := Vector2.ZERO
var defend_y := 0.0
## The Heart's ward (systems/ward.gd); defend_y is its peak, above the core.
var ward: Ward
## 0..1: how close the lowest monster is to the defence line (drives the red glow).
var danger := 0.0
## Seconds left of the red flash after a monster broke through.
var danger_flash := 0.0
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
## This wave's monsters in spawn order (WaveData.spawn_order).
var _spawn_queue: Array[WaveGroup] = []
## Monsters added mid-wave (split pieces, summons); the wave clears when they are gone too.
var _extra := 0
var wave_clear_pending := false
var _bot_wait := 0.0
var _tiles: Array[Vector2i] = []

var _balls: Node2D
var _monsters: Node2D
var _fx: Node2D
var _hud: CanvasLayer
var _hp_bar: HudBar
var _wave_label: Label
var _wave_bar: HudBar
var _combo: ComboBadge
var _debug_label: Label
var _slot_buttons: Array[Panel] = []
var _slot_art: Array[TextureRect] = []
var _slot_text: Array[Label] = []
var _slot_meter: Array[ColorRect] = []   # skill charge fill under each slot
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
## Twinkledeer Form 3's relay link: the next other creature launched carries a string for it.
var relay_string: CreatureData = null
## Sleigh Ride: the wave it was last used in (once per wave).
var sleigh_wave := -1
var _quills: Node2D
var _vortices: Node2D


func _ready() -> void:
	# The stage picked on the pre-battle screen, else the default run (tests, bot, clips).
	cfg = GameData.current_stage.config if GameData.current_stage else load(CONFIG_PATH)
	if practice.is_empty() and not bot:
		practice = GameData.practice
	if not practice.is_empty():
		_practice = load(PRACTICE_PATH)
		cfg = _practice.config
	biome = cfg.biome
	var ids: Array[StringName] = squad_ids
	if ids.is_empty() and not bot:
		ids = GameData.squad
	if not practice.is_empty():
		ids = _practice_squad(ids)
	var stage := GameData.current_stage
	if stage and practice.is_empty():
		ids = stage_team(stage, ids if not ids.is_empty() else cfg.squad)
	state = RunState.new(cfg, GameData.creatures, run_seed, ids)
	if not bot and practice.is_empty():
		# A real run: each beast in its saved form, level and stars; a story guest at the
		# level of the player's best beast.
		for i in state.squad.size():
			var id := state.squad[i].id
			var b: Dictionary = GameData.beast(id)
			if not b.is_empty():
				state.forms[i] = clampi(int(b.form), 1, 3)
				state.power[i] = GameData.beast_power(id)
			elif stage and id == stage.guest:
				state.power[i] = GameData.progression.power(GameData.guest_level(), 1)
	if not practice.is_empty():
		state.forms.fill(1)
		state.forms[0] = int(practice.form)
		var mate_forms: Dictionary = practice.get("mate_forms", {})
		for i in range(1, state.squad.size()):
			state.forms[i] = clampi(int(mate_forms.get(String(state.squad[i].id), 1)), 1, 3)
	view = get_viewport_rect().size
	arena = Rect2(cfg.arena_side, cfg.arena_top, view.x - cfg.arena_side * 2.0, view.y - cfg.arena_top - cfg.arena_bottom)
	launcher = Vector2(arena.get_center().x, arena.end.y - cfg.launcher_from_bottom)
	defend_y = launcher.y - cfg.ward_peak_above_launcher
	ward = Ward.make(arena, defend_y, arena.end.y - cfg.ward_edge_from_bottom)
	RenderingServer.set_default_clear_color(UiKit.WOOD_DARK)
	UiKit.skin = GameData.ui_skin()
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
	if stage and stage.tutorial and practice.is_empty() and not bot:
		var coach := TutorialCoach.new()
		coach.run = self
		_hud.add_child(coach)
	state.wave_index = clampi(start_wave, 0, cfg.waves.size() - 1)
	if not practice.is_empty():
		state.wave_index = cfg.waves.size() - 1   # the boss wave: its boss stands behind
	_start_wave()
	if not practice.is_empty():
		_start_practice()


# ---------------------------------------------------------------- practice battle

## A stage's team: the picked beasts up to its team size, the story guest in the last slot.
static func stage_team(stage: StageData, picked: Array[StringName]) -> Array[StringName]:
	var keep := stage.team_size - (1 if stage.guest != &"" else 0)
	var out: Array[StringName] = []
	for id in picked:
		if out.size() < keep and id != stage.guest and not out.has(id):
			out.append(id)
	if stage.guest != &"":
		out.append(stage.guest)
	return out


## The practice beast first, then the companions picked with TEAM, else the player's squad
## (or the practice config's squad), to fill three slots.
func _practice_squad(picked: Array[StringName]) -> Array[StringName]:
	var ids: Array[StringName] = [StringName(practice.creature)]
	var mates: Array[StringName] = []
	for id in practice.get("mates", []):
		mates.append(StringName(id))
	for id in mates + picked + _practice.config.squad:
		if ids.size() >= 3:
			break
		if not ids.has(id) and GameData.creatures.has(id):
			ids.append(id)
	return ids


## Dummies: one of each monster kind the config's waves use (up to the spots), and the boss
## behind them. They take every hit and effect, never die, never march.
func _start_practice() -> void:
	_spawn_queue.clear()
	boss_spawned = true
	var kinds: Array[WaveGroup] = []
	for w: WaveData in cfg.waves:
		for g in w.groups():
			if kinds.size() < _practice.monster_spots.size() and not kinds.any(func(k: WaveGroup) -> bool: return k.monster == g.monster):
				kinds.append(g)
	for i in kinds.size():
		_make_dummy(_spawn_monster(false, kinds[i], arena.position + arena.size * _practice.monster_spots[i]))
	if state.current_wave().boss:
		_make_dummy(_spawn_monster(true, null, arena.position + arena.size * _practice.boss_spot))
	_refresh_hud()


func _make_dummy(m: Enemy) -> void:
	m.dummy_home = m.position
	m.home_pull = _practice.home_pull
	m.rush_until_y = -INF


## Practice: switch the form of the beast picked in the team slots (the lead at first). Every
## form works, art or not: a form without its own art flies in the art before it, with that
## form's numbers, twist and trail.
func set_practice_form(f: int) -> void:
	var i := _form_target
	state.forms[i] = clampi(f, 1, 3)
	if i == 0:
		practice.form = state.forms[0]
	else:
		var mf: Dictionary = practice.get("mate_forms", {})
		mf[String(state.squad[i].id)] = state.forms[i]
		practice.mate_forms = mf
	GameData.practice = practice
	sleigh_wave = -1
	_refresh_practice_tabs()
	_refresh_slots()


## Practice: tap a team slot to pick which beast the form buttons change.
func set_form_target(i: int) -> void:
	_form_target = clampi(i, 0, state.squad.size() - 1)
	_refresh_practice_tabs()
	_refresh_slots()


var _form_tabs: Array[Button] = []
var _form_target := 0
var _form_label: Label
var _team_pick: Array[StringName] = []


## Practice: pick the two companions from the owned beasts; GO restarts the practice with them.
func open_practice_team() -> void:
	get_tree().paused = true
	paused = true
	_pause_button.visible = false
	_team_pick.assign(state.squad.slice(1).map(func(c: CreatureData) -> StringName: return c.id))
	var box := _open_overlay("Pick 2 companions")
	var grid := GridContainer.new()
	grid.name = "TeamGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, minf(view.y * 0.45, 4 * 72.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(grid)
	box.add_child(scroll)
	for id in GameData.owned:
		if id == state.squad[0].id or not GameData.creatures.has(id):
			continue
		var c: CreatureData = GameData.creatures[id]
		var b := Button.new()
		b.name = "Mate_%s" % id
		b.custom_minimum_size = Vector2(66, 66)
		b.focus_mode = Control.FOCUS_NONE
		b.icon = c.art(1).icon()
		b.expand_icon = true
		b.tooltip_text = c.display_name
		b.pressed.connect(_toggle_mate.bind(id))
		grid.add_child(b)
	_refresh_team_grid(grid)
	var go := UiKit.button("GO", 48, UiKit.GREEN, 22)
	go.name = "TeamGo"
	go.pressed.connect(_apply_practice_team)
	box.add_child(go)
	var back := _button("Cancel", 40)
	back.pressed.connect(resume)
	_esc_presses(back)
	box.add_child(back)


## Tap a beast to add it; a third pick replaces the one picked longest ago; tap again to drop it.
func _toggle_mate(id: StringName) -> void:
	if _team_pick.has(id):
		_team_pick.erase(id)
	else:
		_team_pick.append(id)
		if _team_pick.size() > 2:
			_team_pick.pop_front()
	_refresh_team_grid(_overlay.find_child("TeamGrid", true, false))


func _refresh_team_grid(grid: Node) -> void:
	for b: Button in grid.get_children():
		var on := _team_pick.has(StringName(String(b.name).trim_prefix("Mate_")))
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, UiKit.box(UiKit.GREEN if on else UiKit.WOOD, UiKit.GOLD if on else UiKit.OUTLINE, 3 if on else 2, 6))


func _apply_practice_team() -> void:
	practice.mates = _team_pick.map(func(id: StringName) -> String: return String(id))
	GameData.practice = practice
	restart_run()


func _refresh_practice_tabs() -> void:
	if _form_label:
		_form_label.text = "FORM: %s" % state.squad[_form_target].form_name(state.forms[_form_target])
	for i in _form_tabs.size():
		var on := state.forms[_form_target] == i + 1
		var b := _form_tabs[i]
		for st in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(st, UiKit.box(UiKit.RED if on else UiKit.WOOD, UiKit.GOLD if on else UiKit.OUTLINE, 2, 6))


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
	selected = 0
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
		m.position = Vector2(clampf(at.x, arena.position.x + r, arena.end.x - r), clampf(at.y, arena.position.y + r, ward.y_at(at.x) - r))
	else:
		m.position = Vector2(arena.get_center().x if boss else state.rng.randf_range(arena.position.x + margin,
				arena.end.x - margin), arena.position.y + r + 4.0)
	var speed_mult := maxf(0.2, 1.0 + state.mod(&"monster_speed_bonus"))
	if boss:
		m.setup(roundi(w.boss_hp * cfg.hp_scale * cfg.boss_hp_scale), w.boss_attack, r, w.boss_speed * speed_mult, wob, true, defend_y, 0.0)
	else:
		m.setup(maxi(1, roundi(g.hp * cfg.hp_scale)), g.attack, r, g.speed * speed_mult, wob, false, defend_y, state.rng.randf() * TAU)
	m.ward = ward
	m.art_scale = cfg.monster_size
	var depth := cfg.boss_entrance_depth if boss else state.rng.randf_range(cfg.entrance_depth_min, cfg.entrance_depth_max)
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
	if m.burn_left > 0.0:  # is_burning() is false once dead
		_spread_fire(m)
	if look and look.split and phase == Phase.PLAYING:
		state.stats.monster_splits += 1
		_spawn_around(look.split, m.position, m.radius * 0.6 + look.split.radius)
	_check_wave_clear()


func _on_monster_reached(m: Enemy) -> void:
	if m.dead:
		return
	if cfg.no_defeat_pushback > 0.0:
		# The tutorial cannot be lost: the line throws the monster back up.
		m.position.y -= cfg.no_defeat_pushback
		Fx.ring(_fx, Vector2(m.position.x, ward.y_at(m.position.x)), m.radius * 2.0, UiKit.GOLD, 0.3)
		_float_text(Vector2(m.position.x, ward.y_at(m.position.x) - 10), "BLOCKED!", UiKit.GOLD, 16)
		return
	m.leak()
	resolved += 1
	state.stats.leaks += 1
	state.damage_player(m.attack)
	danger_flash = cfg.feel.danger_flash_time
	juice.add_trauma(cfg.feel.leak_trauma)
	sfx.play(&"leak")
	_float_text(Vector2(m.position.x, ward.y_at(m.position.x)), "-%d" % m.attack, Color(1, 0.35, 0.35), 22)
	Fx.ring(_fx, m.position, m.radius * 2.0, Color(1, 0.3, 0.3), 0.3)
	_refresh_hud()
	# A boss that breaks through ends the run (owner 2026-12-04): it must be beaten, not outlasted.
	if state.is_dead() or m.is_boss:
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
	b.skill_ready = state.skill_ready(selected)
	if relay_string and relay_string != c:
		b.string_from = relay_string
		b.string_cap = int(state.ability(relay_string, "relay_links"))
		relay_string = null
	if glow_bonus > 0.0:
		b.boost = 1.0 + glow_bonus
		glow_bonus = 0.0
	if &"sleigh_ride" in c.twists(state.form_of(c)) and (sleigh_wave != state.wave_index or not practice.is_empty()):
		_start_sleigh(b, c)
	sfx.play(&"launch")
	_advance_slot()
	_refresh_slots()
	queue_redraw()


## Sleigh Ride: every other ready beast launches too, as followers on the leader's exact path
## (sleigh_gap seconds apart), sharing its light string. The whole sleigh pierces: the leader
## passes through monsters (bouncing off walls only) and the followers retrace it. No one
## ready: nothing is used up.
func _start_sleigh(leader: CreatureBall, c: CreatureData) -> void:
	var team := {"pts": [], "walls": [], "done": false, "out": 1, "cool": state.ability(c, "sleigh_hit_cooldown")}
	var gap := maxi(1, roundi(state.ability(c, "sleigh_gap") * Engine.physics_ticks_per_second))
	var members: Array[CreatureBall] = [leader]
	for i in state.squad.size():
		if i == selected or slot_state[i] != Slot.READY:
			continue
		var f := _spawn_ball(state.squad[i], launcher, aim_dir, 1.0, false)
		f.set_meta("slot", i)
		slot_state[i] = Slot.OUT
		f.follow(team, gap * team.out)
		f.strung = leader.strung
		f.string_from = c
		f.string_cap = int(state.ability(c, "max_links"))
		team.out += 1
		members.append(f)
	if team.out == 1:
		return
	# The sleigh they pull, one gap behind the last of them (looks only).
	var cart := SleighCart.new()
	cart.name = "Sleigh"
	cart.setup(team, members, gap * team.out, cfg.feel)
	add_child(cart)
	move_child(cart, _balls.get_index())
	add_child(cart.body)
	move_child(cart.body, _balls.get_index() + 1)   # the sleigh above the trails
	leader.sleigh = team
	leader.pierce_all = true
	sleigh_wave = state.wave_index
	state.stats.sleighs += 1
	sfx.play(&"chime", 0.3)


## Sleigh followers don't collide: they hit every monster they pass over (once per
## sleigh_hit_cooldown each), with their own abilities, and string it for the leader.
func _sleigh_hits() -> void:
	for n in _balls.get_children():
		var f := n as CreatureBall
		if f == null or f.follow_delay < 0 or f._follow_f < f.follow_delay or f.is_queued_for_deletion():
			continue
		for m in monsters():
			if f.sleigh_cool.get(m, 0.0) > 0.0 or m.position.distance_to(f.position) > f.radius + m.radius:
				continue
			f.sleigh_cool[m] = f.sleigh.cool
			f.bounces += 1
			_on_hit_monster(f, m)


func _spawn_ball(c: CreatureData, pos: Vector2, dir: Vector2, scale_factor: float, child: bool) -> CreatureBall:
	var b := CreatureBall.new()
	b.position = pos
	var form := state.form_of(c)
	b.setup(c, cfg.creature_radius * scale_factor * c.form_radius_scale(form), launch_speed(), cfg, launcher)
	b.art = c.art(form)
	b.trail = c.trail_for(form)
	b.art_scale = scale_factor * c.form_radius_scale(form)   # a little bigger each form
	b.damage_scale = scale_factor
	b.is_split_child = child
	if c.on_hit_ability == &"phase_pounce" and not child:
		b.pierce_left = int(state.ability(c, "pierce"))
	b.fence_left = cfg.fence_bounces
	b.fence_y = defend_y
	b.ward = ward
	b.launch(dir)
	b.hit_monster.connect(_on_hit_monster)
	b.hit_wall.connect(_on_hit_wall)
	b.returned.connect(_on_ball_returned)
	_balls.add_child(b)
	return b


func _on_ball_returned(b: CreatureBall) -> void:
	if b.is_bubble:
		_bubble_pop(b)
	# A sleigh's shared string flashes once, when the last of the team is home.
	if not b.strung.is_empty() and (b.sleigh.is_empty() or b.sleigh.out == 0):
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
	var shield := m.shield_factor(ball.position)
	if shield < 1.0:
		state.stats.blocked += 1
		Fx.ring(_fx, ball.position.lerp(m.position, 0.5), 8.0, Color(0.8, 0.8, 0.85), 0.15)
		_damage(m, roundi(hit_damage(ball) * shield), 0, Color(0.7, 0.7, 0.75))
	else:
		_damage(m, hit_damage(ball), ball.bounces)
	if ability == &"split" and not ball.has_split and not ball.is_split_child:
		ball.has_split = true
		_split.call_deferred(ball)
	if not ball.is_split_child:
		ball.monster_hits += 1
		_batch2_on_hit(ball, m)
		if ball.string_from and not ball.strung.has(m) and ball.strung.size() < ball.string_cap:
			ball.strung.append(m)
		_charge_skill(ball, m)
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


# ---------------------------------------------------------------- charged skills

## A beast's own monster hit (not its droplets, bubbles or quills) adds 1 to its slot's skill
## meter; with the meter full, this hit fires the skill instead and empties it.
## docs/design/skills.md
func _charge_skill(ball: CreatureBall, m: Enemy) -> void:
	var c := ball.creature
	if c.skill == &"" or not ball.has_meta("slot"):
		return
	var i: int = ball.get_meta("slot")
	if state.skill_ready(i):
		state.charge[i] = 0
		ball.skill_ready = false
		_fire_skill.call_deferred(ball, i, m.position, m)
	else:
		state.charge[i] = mini(state.charge[i] + 1, c.skill_charge)
		ball.skill_ready = state.skill_ready(i)


## Monsters within r of pos (counting their size).
func _monsters_near(pos: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for m in monsters():
		if m.position.distance_to(pos) <= r + m.radius:
			out.append(m)
	return out


## The skill moment and its effect. The ball may be gone by now; the effects that change the
## launch (Shadow Rush, Jet Stream) need it, the rest only the hit point.
func _fire_skill(ball: CreatureBall, slot: int, at: Vector2, target: Enemy) -> void:
	if phase != Phase.PLAYING:
		return
	var c := state.squad[slot]
	var live := is_instance_valid(ball) and not ball.is_queued_for_deletion()
	state.stats.skills += 1
	var dmg := maxi(1, roundi(state.compute_damage(c, 0, 1.0) * state.skill(c, "damage"))) if c.skill_params.has("damage") else 0
	var col := c.placeholder_color
	match c.skill:
		&"flare_burst":
			for m in _monsters_near(at, state.skill(c, "radius")):
				_damage(m, dmg, 0, Color(1, 0.6, 0.25))
				if not m.dead:
					m.ignite(cfg.burn_time * state.skill(c, "burn_mult"), cfg.burn_tick)
			sfx.play(&"fire")
		&"tidal_splash":
			for m in _monsters_near(at, state.skill(c, "radius")):
				_damage(m, dmg, 0, Color(0.6, 0.85, 1.0))
			var n := int(state.skill(c, "count"))
			for k in n:
				var dir := Vector2.UP.rotated(lerpf(-0.9, 0.9, (k + 0.5) / n))
				_spawn_ball(c, at, dir, cfg.split_scale, true)
		&"thunder_chain":
			var hit: Array[Enemy] = []
			var from := at
			var next: Enemy = target if is_instance_valid(target) and not target.dead else null
			for k in int(state.skill(c, "links")):
				if next == null:
					var best := state.skill(c, "range")
					for m in monsters():
						var d := m.position.distance_to(from)
						if not hit.has(m) and d <= best:
							best = d
							next = m
				if next == null:
					break
				hit.append(next)
				Fx.line(_fx, from, next.position, Color(1, 0.95, 0.45), 0.25)
				from = next.position
				next.stun(state.skill(c, "stun"))
				next.add_control(state.skill(c, "stun"))
				_damage(next, dmg, 0, Color(1, 0.95, 0.45))
				next = null
			sfx.play(&"zap")
		&"bubble_storm":
			var n := int(state.skill(c, "count"))
			for k in n:
				var b := _spawn_ball(c, at, Vector2.UP.rotated(TAU * k / n), state.ability(c, "bubble_scale"), true)
				b.is_bubble = true
				b.max_life = state.ability(c, "bubble_life")
				b.damage_scale *= state.ability(c, "bubble_damage")
			state.stats.bubbles += n
		&"black_hole":
			_vortices.add_child(Vortex.make(at, state.skill(c, "radius"), state.skill(c, "pull_speed"),
					state.skill(c, "duration")))
			for m in _monsters_near(at, state.skill(c, "radius")):
				_damage(m, dmg, 0, Color(0.75, 0.6, 1.0))
			sfx.play(&"chime")
		&"jackpot":
			glow_bonus = maxf(glow_bonus, state.skill(c, "bonus"))
			if is_instance_valid(target):
				_damage(target, dmg, 0, Color(1, 0.85, 0.3))
			sfx.play(&"chime", 0.4)
		&"sunburst":
			for m in monsters():
				m.stun(state.skill(c, "dazzle_time"))
				m.add_control(state.skill(c, "dazzle_time"))
				_damage(m, dmg, 0, Color(1, 0.92, 0.5))
			sfx.play(&"chime", 0.2)
		&"quake_stomp":
			for m in _monsters_near(at, state.skill(c, "radius")):
				if m.can_control() and not m.is_boss:
					m.push(Vector2(0, -state.skill(c, "knockback") * m.control_strength()))
					m.add_control(cfg.knockback_control)
				_damage(m, dmg, 0)
		&"shadow_rush":
			if live:
				ball.pierce_all = true
			if is_instance_valid(target):
				target.weaken(state.ability(c, "weak_time"), state.ability(c, "weak_mult"))
				_damage(target, dmg, 0, Color(0.7, 0.5, 0.9))
		&"thorn_nova":
			var qd := maxi(1, roundi(state.compute_damage(c, 0, 1.0) * state.skill(c, "quill_damage")))
			var n := int(state.skill(c, "count"))
			for k in n:
				_quills.add_child(Quill.make(at, Vector2.RIGHT.rotated(TAU * (k + 0.5) / n) * state.ability(c, "speed"), qd))
			sfx.play(&"wall", 0.3)
		&"jet_stream":
			if live:
				ball.speed *= state.skill(c, "speed_mult")
				ball.boost *= state.skill(c, "boost")
				ball.velocity = ball.velocity.normalized() * ball.speed
		&"light_show":
			for m in _monsters_near(at, state.skill(c, "radius")):
				Fx.line(_fx, at, m.position, Color(1, 0.9, 0.45), 0.3)
				Fx.ring(_fx, m.position, m.radius + 6.0, Color(1, 0.9, 0.45), 0.3)
				_damage(m, dmg, 0, Color(1, 0.9, 0.45))
			sfx.play(&"chime", 0.1)
		_:
			push_warning("%s: unknown skill %s" % [c.id, c.skill])
	_skill_moment(c, slot, at, col)


## What the player sees: a hit-stop and shake, the beast's ability pose big over the hit, a ring
## in its colour and its skill name.
func _skill_moment(c: CreatureData, slot: int, at: Vector2, col: Color) -> void:
	juice.add_trauma(cfg.skill_trauma)
	if quiet:
		return
	juice.hit_stop(cfg.skill_hit_stop)
	Fx.ring(_fx, at, 70.0, col.lightened(0.3), 0.35)
	Fx.ring(_fx, at, 40.0, Color(1, 0.95, 0.7), 0.25)
	var look := state.art(slot)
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
	var l := UiKit.label(c.skill_name.to_upper() + "!", 33, UiKit.GOLD, 8)
	l.name = "SkillName"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(view.x, 44)
	var above := spr.position.y - 32.0 * cfg.skill_pose_scale
	l.position = Vector2(0, above - 44 if above - 44 > arena.position.y else spr.position.y + 28.0 * cfg.skill_pose_scale)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.4, 0.4)
	l.z_index = 21
	_fx.add_child(l)
	var lt := l.create_tween().set_ignore_time_scale(true)
	lt.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lt.tween_interval(cfg.skill_shout_time * 0.6)
	lt.tween_property(l, "modulate:a", 0.0, cfg.skill_shout_time * 0.4)
	lt.tween_callback(l.queue_free)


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
## Form 2 and 3 (relay): after its own string flashes, the next other beast launched carries a
## new string for it. Form 3 (sleigh_ride, once per wave): the ready squad charges with it on its
## exact path, all piercing; their one shared string flashes when the last is home (launch(),
## _start_sleigh(), _sleigh_hits()).
func _string_flash(ball: CreatureBall) -> void:
	var c := ball.string_from if ball.string_from else ball.creature
	var dmg := maxi(1, roundi(state.compute_damage(c, 0, ball.damage_scale) * state.ability(c, "share")))
	state.stats.strings += 1
	sfx.play(&"chime", 0.1)
	for m in ball.strung:
		if is_instance_valid(m) and not m.dead:
			Fx.ring(_fx, m.position, m.radius + 6.0, Color(1, 0.9, 0.45), 0.25)
			_damage(m, dmg, 0, Color(1, 0.9, 0.45))
	ball.strung.clear()
	if &"relay" in c.twists(state.form_of(c)) and ball.string_from == null:
		state.stats.relays += 1
		relay_string = c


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
	if combo >= cfg.combo_tiers[0]:
		c = Color(1, 0.9, 0.4)
	_float_text(m.position + Vector2(randf_range(-6, 6), -m.radius), str(dmg), c, 22 if dmg < 12 else 33)
	m.take_damage(dmg)


# ---------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	run_time += delta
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
	_sleigh_hits()
	for i in slot_state.size():
		if slot_state[i] == Slot.COOLDOWN:
			slot_cd[i] -= delta
			if slot_cd[i] <= 0.0:
				slot_state[i] = Slot.READY
				_skip_busy_slot()
	_step_ability_nodes(delta)
	_combo.step(delta, run_time)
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
	_update_danger(delta)
	if _slot_art.size() > 0:
		_refresh_slots()
	if _debug_label:
		_debug_label.text = "fps %d" % Engine.get_frames_per_second()
	if bot and phase == Phase.PLAYING:
		_bot_wait += delta
		if _bot_wait > 0.3:
			_bot_wait = 0.0
			_bot_turn()


func _update_danger(delta: float) -> void:
	danger_flash = maxf(danger_flash - delta, 0.0)
	# Danger from the monster closest to the ward (its gap to the arc right below it).
	var gap := INF
	for m in monsters():
		gap = minf(gap, ward.y_at(m.position.x) - m.position.y - m.radius)
	danger = clampf(1.0 - gap / cfg.feel.danger_warn, 0.0, 1.0) if gap < INF else 0.0
	queue_redraw()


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
	var resume_b := UiKit.button("Resume", 56, UiKit.GREEN, 22)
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
	var note := UiKit.label("This run's progress will be lost.", 16)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var cancel := _button("Cancel", 56)
	cancel.pressed.connect(_show_pause_menu)
	_esc_presses(cancel)
	box.add_child(cancel)
	var yes := UiKit.button(yes_text, 44, UiKit.RED, 16)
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
	if not practice.is_empty():
		GameData.reopen_info = practice.duplicate()
		GameData.practice = {}
		get_tree().change_scene_to_file(HUB_SCENE)
		return
	get_tree().change_scene_to_file(TITLE_SCENE)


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
				GameData.open_stage_map = true  # same as CONTINUE / STAGES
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
	_combo.visible = false
	_pause_button.visible = false
	var choices := state.roll_upgrade_choices()
	if bot:
		_pick_upgrade(choices[state.rng.randi_range(0, choices.size() - 1)])
		return
	var box := _open_overlay("%s cleared!\nPick one:" % state.current_wave().display_name)
	for u in choices:
		var b := _upgrade_card(u)
		b.name = "Upgrade%d" % choices.find(u)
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
	var b := _button("", 76)
	# Cream card (concept_11) framed in the colour of the beast it boosts.
	b.add_theme_stylebox_override("normal", _box_style(UiKit.CREAM, accent.darkened(0.25), 3))
	b.add_theme_stylebox_override("hover", _box_style(UiKit.CREAM.lightened(0.15), accent.darkened(0.1), 3))
	b.add_theme_stylebox_override("pressed", _box_style(UiKit.CREAM_DARK, accent.darkened(0.25), 3))
	b.add_theme_stylebox_override("focus", _box_style(Color.TRANSPARENT, accent, 3))
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", _box_style(accent.lerp(UiKit.CREAM, 0.55), accent.darkened(0.3)))
	frame.position = Vector2(8, 8)
	frame.size = Vector2(56, 56)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = state.art(slot).icon() if slot >= 0 else u.icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Creature art is 48 px, upgrade icons 32 px; both shown 1:1.
	var side := 48.0 if slot >= 0 else 32.0
	pic.size = Vector2(side, side)
	pic.position = (frame.size - pic.size) / 2.0
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	var cname := state.squad[slot].form_name(state.forms[slot]) if slot >= 0 else ""
	var tag := _ink(_label(Vector2(74, 6), 11, b), accent.darkened(0.45))
	tag.text = cname.to_upper() if slot >= 0 else "WHOLE SQUAD"
	var title := _ink(_label(Vector2(74, 18), 16, b), UiKit.INK)
	title.text = u.display_name
	var info := _ink(_label(Vector2(74, 38), 11, b), UiKit.INK.lightened(0.15))
	info.text = u.card_text(cname, u.base_value(state.squad[slot]) if slot >= 0 else 0.0)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size = Vector2(view.x - 60 - 82, 30)
	return b


## Dark ink text with no outline, for text on cream cards.
func _ink(l: Label, color: Color) -> Label:
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	return l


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
	var cleared_waves := cfg.waves.size() if won else state.wave_index
	var pay := GameData.reward_run(won, cleared_waves, GameData.current_stage)
	s.coins = pay.coins
	s.treats = pay.treats
	s.gems = pay.gems
	var first_clear := won and GameData.current_stage and not GameData.cleared.has(GameData.current_stage.id)
	if won and GameData.current_stage:
		GameData.mark_cleared(GameData.current_stage.id)
	if won:
		s.event_tokens = GameData.reward_event_win()
	if first_clear:
		s.joined = GameData.current_stage.joins
		s.unlocked = GameData.unlocked_by(GameData.current_stage.id)
	_show_results(won, s)


## Results (mobile-meta-ui pattern 6): win/loss, a meter filling to the waves cleared, the
## run's numbers, a play tip after a loss, then Retry and Continue/Stages (back = Continue).
func _show_results(won: bool, s: Dictionary) -> void:
	_close_overlay()
	_pause_button.visible = false
	_overlay = Control.new()
	_overlay.size = view
	var dim := ColorRect.new()
	dim.color = Color(UiKit.WOOD_DARK, 0.82)
	dim.size = view
	_overlay.add_child(dim)
	_hud.add_child(_overlay)
	var col := VBoxContainer.new()
	col.position = Vector2(20, view.y * 0.08)
	col.size = Vector2(view.x - 40, 0)
	col.add_theme_constant_override("separation", 10)
	_overlay.add_child(col)
	# VICTORY / DEFEAT on the concept's plaque (concept_11), drawn at 2x.
	var plaque := TextureRect.new()
	plaque.name = "Plaque"
	plaque.texture = load(PLAQUE_WIN if won else PLAQUE_LOSS)
	plaque.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plaque.custom_minimum_size = Vector2(0, 128)
	col.add_child(plaque)
	var head := UiKit.label("VICTORY" if won else "DEFEAT", 33, UiKit.INK if won else Color("4a2a1c"), 0)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.set_anchors_preset(Control.PRESET_FULL_RECT)
	head.offset_top = 12 if won else 0
	plaque.add_child(head)
	var stage_name := GameData.current_stage.display_name if GameData.current_stage else "Sunny Meadow"
	var sub := UiKit.label(stage_name, 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	# Waves cleared: on a win every wave, on a loss the waves before the one that broke through.
	var total := cfg.waves.size()
	var cleared := total if won else state.wave_index
	var meter := Meter.make(total, UiKit.GOLD, "WAVES", view.x - 40, 26)
	meter.name = "WaveMeter"
	col.add_child(meter)
	meter.animate_to.call_deferred(cleared, 0.4)
	_results_meter = meter
	# The run's numbers on small cream cards, like the concept's reward cards.
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 6)
	for spec in [["TIME", "%d:%02d" % [int(run_time) / 60, int(run_time) % 60], "launch"],
			["COMBO", "x%d" % s.best_combo, "momentum"], ["DAMAGE", str(s.damage), "claws"], ["KILLS", str(s.kills), "star"]]:
		cards.add_child(_stat_card(spec[0], spec[1], spec[2]))
	col.add_child(cards)
	# What the run paid (granted and saved before this screen).
	var pay := HBoxContainer.new()
	pay.name = "Rewards"
	pay.alignment = BoxContainer.ALIGNMENT_CENTER
	pay.add_theme_constant_override("separation", 8)
	if int(s.get("coins", 0)) > 0:
		pay.add_child(UiKit.chip("coin", "+%d" % s.coins, 96))
	if int(s.get("treats", 0)) > 0:
		var treats := UiKit.chip("treat", "+%d" % s.treats, 96)
		treats.name = "Treats"
		pay.add_child(treats)
	if int(s.get("gems", 0)) > 0:
		var gems := UiKit.chip("gem", "+%d" % s.gems, 96)
		gems.name = "Gems"
		pay.add_child(gems)
	if pay.get_child_count() > 0:
		col.add_child(pay)
	var ev := GameData.active_event()
	if int(s.get("event_tokens", 0)) > 0 and ev:
		var got := UiKit.label("+%d %s  (%d)" % [s.event_tokens, ev.currency_name, GameData.event_tokens(ev)], 16, UiKit.GOLD, 3)
		got.name = "EventTokens"
		got.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(got)
	# A story beast joining, and features this first clear opened.
	var joined: StringName = s.get("joined", &"")
	if joined != &"" and GameData.creatures.has(joined):
		var c: CreatureData = GameData.creatures[joined]
		var card := PanelContainer.new()
		card.name = "Joined"
		card.add_theme_stylebox_override("panel", UiKit.card())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var face := UiKit.pic(c.art(1).icon(), 1)
		face.custom_minimum_size = Vector2(40, 40)
		row.add_child(face)
		row.add_child(UiKit.label("%s joined your team!" % c.display_name, 16, UiKit.INK, 0))
		card.add_child(row)
		col.add_child(card)
	for f: StringName in s.get("unlocked", []):
		var un := UiKit.label("UNLOCKED: %s" % String(GameData.unlocks.names.get(f, f)).to_upper(), 16, UiKit.GOLD, 3)
		un.name = "Unlocked_" + String(f)
		un.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(un)
	if not won:
		var w := state.current_wave()
		var m: MonsterData = w.boss_monster if w.boss and w.boss_monster else w.monster
		var hint := ("TIP: " + m.tip) if m and m.tip != "" else ""
		var st := GameData.current_stage
		if st and not bot:
			var ids: Array[StringName] = []
			for c in state.squad:
				ids.append(c.id)
			var lv := GameData.team_level(ids)
			if lv < st.rec_level:
				hint = "Your team is Lv %d, this stage expects Lv %d. Level up on the Beasts tab." % [lv, st.rec_level]
		if hint != "":
			var card := PanelContainer.new()
			card.name = "Tip"
			card.add_theme_stylebox_override("panel", UiKit.card())
			var tip := UiKit.label(hint, 16, UiKit.INK, 0)
			tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tip.custom_minimum_size = Vector2(view.x - 64, 0)
			card.add_child(tip)
			col.add_child(card)
	# The big button is what we hope the player does next (owner 2026-12-04): after a win, gold
	# CONTINUE on to the stage map; after a loss, a green TRY AGAIN (go, not a reward) and a wood
	# STAGES button back to the map.
	var retry: Button
	var cont: Button
	if won:
		cont = UiKit.primary("CONTINUE", 60)
		retry = UiKit.button("RETRY", 48)
	else:
		retry = UiKit.button("TRY AGAIN", 60, UiKit.GREEN, 33)
		cont = UiKit.button("STAGES", 48)
	retry.name = "Retry"
	cont.name = "Continue"
	var big := cont if won else retry
	var small := retry if won else cont
	big.position = Vector2(40, view.y - 150)
	big.size = Vector2(view.x - 80, 60)
	small.position = Vector2(40, view.y - 80)
	small.size = Vector2(view.x - 80, 48)
	retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	cont.pressed.connect(func() -> void:
		GameData.open_stage_map = true
		quit_to_menu())
	_overlay.add_child(big)
	_overlay.add_child(small)
	big.grab_focus.call_deferred()


## A results card: wood-framed cream, an icon, the number big, its name small.
func _stat_card(caption: String, value: String, icon_name: String) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(76, 84)
	p.add_theme_stylebox_override("panel", UiKit.card())
	var ic := UiKit.icon_pic(icon_name, 32)
	ic.position = Vector2(22, 4)
	p.add_child(ic)
	var v := UiKit.label(value, 22, UiKit.INK, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.size = Vector2(76, 28)
	v.position = Vector2(0, 34)
	p.add_child(v)
	var c := UiKit.label(caption, 11, UiKit.INK.lightened(0.2), 0)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.size = Vector2(76, 16)
	c.position = Vector2(0, 64)
	p.add_child(c)
	return p


func _log_run(s: Dictionary) -> void:
	var line := JSON.stringify(s)
	print("RUN ", line)
	var f := FileAccess.open(RUN_LOG, FileAccess.READ_WRITE if FileAccess.file_exists(RUN_LOG) else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(line)


# ---------------------------------------------------------------- HUD

func _box_style(fill: Color, border: Color, width := 2) -> StyleBoxFlat:
	var sb := UiKit.box(fill, border, width, 6)
	sb.set_content_margin_all(4)
	return sb


func _button(text: String, height: float) -> Button:
	var b := UiKit.button(text, height, UiKit.WOOD, 16)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	# The HUD keeps working while the run is paused, so the pause menu can be used.
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)
	# PC HUD (owner, 2026-12-07): small, in the corners, no boards or boxes; Esc also pauses.
	# Pause button, top right (two bars, drawn so it needs no font or icon).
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
		bar.color = C_UI_TEXT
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
	# The squad and the bars are built at their old size, then shrunk into their corners.
	var corner_br := _corner(view)
	var corner_bl := _corner(Vector2(0, view.y))
	# Squad row, bottom right.
	var n := state.squad.size()
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel(&"well"))
	panel.size = Vector2(n * SLOT.x + (n - 1) * SLOT_GAP + 8.0, SLOT.y + 8.0)
	panel.position = Vector2(view.x - SIDE - panel.size.x, view.y - panel.size.y - 4.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner_br.add_child(panel)
	for i in n:
		# Display only: the launch order is automatic.
		var b := Panel.new()
		b.position = panel.position + Vector2(4.0 + i * (SLOT.x + SLOT_GAP), 4.0)
		b.size = SLOT
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		corner_br.add_child(b)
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
		# Skill meter: a thin bar along the slot's bottom edge.
		var track := ColorRect.new()
		track.color = Color(UiKit.OUTLINE, 0.85)
		track.position = Vector2(3, SLOT.y - 7)
		track.size = Vector2(SLOT.x - 6, 5)
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(track)
		var fill := ColorRect.new()
		fill.name = "SkillMeter"
		fill.position = Vector2(1, 1)
		fill.size = Vector2(0, 3)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(fill)
		track.visible = state.squad[i].skill != &""
		_slot_meter.append(fill)
	# HP and wave progress, bottom left: wood-framed bars (concept_11).
	var y := view.y - 54.0
	_hp_bar = HudBar.make(BAR_W, UiKit.GREEN, "HP")
	_hp_bar.position = Vector2(SIDE, y)
	corner_bl.add_child(_hp_bar)
	_wave_bar = HudBar.make(BAR_W, UiKit.GOLD, "", UiKit.icon("star"), true)
	_wave_bar.position = Vector2(SIDE, y + 28)
	_wave_bar.track = Color("5a2a1c")
	_wave_bar.value = 0.0
	corner_bl.add_child(_wave_bar)
	if not practice.is_empty():
		# Practice: form tabs where the HP and wave bars go (nothing can hurt the squad here).
		_hp_bar.visible = false
		_wave_bar.visible = false
		# Compact: "FORM: <beast>" over buttons 1-2-3, then TEAM, all clear of the team slots.
		_form_label = _label(Vector2(SIDE + 2, y - 4), 11, corner_bl)
		_form_label.name = "PracticeFormLabel"
		_form_label.size = Vector2(180, 14)
		_form_label.clip_text = true
		for f in 3:
			var b := UiKit.button("%d" % (f + 1), 30, UiKit.WOOD, 16)
			b.name = "PracticeForm%d" % (f + 1)
			b.focus_mode = Control.FOCUS_NONE
			b.position = Vector2(SIDE + f * 34, y + 14)
			b.size = Vector2(30, 30)
			b.pressed.connect(set_practice_form.bind(f + 1))
			corner_bl.add_child(b)
			_form_tabs.append(b)
		var team := UiKit.button("TEAM", 30, UiKit.GREEN, 11)
		team.name = "PracticeTeam"
		team.focus_mode = Control.FOCUS_NONE
		team.position = Vector2(SIDE + 3 * 34 + 8, y + 14)
		team.size = Vector2(56, 30)
		team.pressed.connect(open_practice_team)
		corner_bl.add_child(team)
		# Tap a team slot to change that beast's form.
		for i in _slot_buttons.size():
			var pick := Button.new()
			pick.name = "PracticeSlot%d" % i
			pick.flat = true
			pick.focus_mode = Control.FOCUS_NONE
			pick.position = _slot_buttons[i].position
			pick.size = SLOT
			pick.pressed.connect(set_form_target.bind(i))
			corner_br.add_child(pick)
		_refresh_practice_tabs()
	# Combo badge, top left of the arena; it gains effects as the combo climbs, never size.
	_combo = ComboBadge.new()
	_combo.setup(cfg.feel, cfg)
	_combo.position = arena.position + Vector2(6, 6)
	# Its own pops animate its scale, so the shrink sits on a holder in the top-left corner.
	_corner(Vector2.ZERO).add_child(_combo)
	_debug_label = _label(Vector2(view.x - 60, 10), 11)
	# Frame counter only in editor/debug runs, never in release builds or recorded clips.
	_debug_label.visible = GameData.show_fps and not showcase
	_debug_label.modulate = Color(1, 1, 1, 0.4)
	_refresh_slots()


## A full-screen holder that shrinks its children (RunConfig.hud_scale) toward one corner.
func _corner(pivot: Vector2) -> Control:
	var c := Control.new()
	c.size = view
	c.pivot_offset = pivot
	c.scale = Vector2.ONE * cfg.hud_scale
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(c)
	return c


func _label(pos: Vector2, font_size: int, parent: Node = null) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", C_UI_TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else _hud).add_child(l)
	return l


func _refresh_hud() -> void:
	if _hp_bar == null:
		return
	_hp_bar.value = float(state.hp) / state.max_hp
	_hp_bar.text = "%d / %d" % [state.hp, state.max_hp]
	_wave_label.text = "WAVE %d" % (state.wave_index + 1) if not state.current_wave().boss else "BOSS WAVE"
	if not practice.is_empty():
		_wave_label.text = "PRACTICE"
	_refresh_wave_bar()


func _refresh_wave_bar() -> void:
	if _wave_bar:
		_wave_bar.value = float(resolved) / maxi(1, _wave_total())


func _refresh_slots() -> void:
	for i in _slot_buttons.size():
		var b := _slot_buttons[i]
		var c := state.squad[i]
		var ready := slot_state[i] == Slot.READY
		# Cream slots in the wood rack; the beast up next is framed in gold.
		var up := i == selected and ready
		# Practice: the beast the form buttons change is framed in green.
		var target := not practice.is_empty() and i == _form_target
		b.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM if ready else UiKit.CREAM_DARK.darkened(0.3),
				UiKit.GREEN if target else (UiKit.GOLD if up else UiKit.EDGE), 3 if up or target else 2, 4))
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
		# Skill meter: fills in the beast's colour; full, it pulses gold.
		if c.skill != &"":
			var full := state.skill_ready(i)
			var k := float(state.charge[i]) / maxf(1.0, c.skill_charge)
			_slot_meter[i].size.x = roundf((SLOT.x - 8) * k)
			_slot_meter[i].color = UiKit.GOLD.lerp(Color.WHITE, 0.2 + 0.2 * sin(anim_t * 10.0)) if full else c.placeholder_color


func _show_combo(combo: int) -> void:
	_combo.show_combo(combo, run_time)
	var f := cfg.feel
	# Shout exactly on a milestone count (14, 20, ...), never again mid-streak.
	var at := cfg.combo_tiers.find(combo)
	if not quiet and at >= f.combo_shout_tier:
		_shout("x%d COMBO!" % combo, f.combo_shout_time)


## A big gold word that pops in the middle of the arena and fades (combo milestones, boss KO).
func _shout(text: String, time: float) -> void:
	var l := UiKit.label(text, 44, UiKit.GOLD, 10)
	l.name = "Shout"
	l.add_theme_color_override("font_outline_color", UiKit.OUTLINE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(view.x, 60)
	l.position = Vector2(0, arena.get_center().y - 60)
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


func _open_overlay(title: String) -> VBoxContainer:
	_close_overlay()
	_overlay = Control.new()
	_overlay.size = view
	var dim := ColorRect.new()
	dim.color = Color(UiKit.OUTLINE, 0.7)
	dim.size = view
	_overlay.add_child(dim)
	var panel := PanelContainer.new()
	var sb := UiKit.panel(&"wood")
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(18, view.y * 0.2)
	panel.size = Vector2(view.x - 36, 0)
	_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var t := UiKit.title(title, 22)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(t)
	UiKit.trim(panel)
	_hud.add_child(_overlay)
	return box


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# The arena fills the screen (no wood boards or frame lines); the HUD floats over it.
	draw_rect(Rect2(Vector2.ZERO, view), biome.floor)
	# Floor from the world's theme: painted art tiled at 1:1 if the world has it, else greybox.
	if biome.background:
		var tile := biome.background.get_size()
		var y := arena.position.y
		while y < arena.end.y:
			var x := arena.position.x
			while x < arena.end.x:
				var part := Vector2(minf(tile.x, arena.end.x - x), minf(tile.y, arena.end.y - y))
				draw_texture_rect_region(biome.background, Rect2(Vector2(x, y), part), Rect2(Vector2.ZERO, part))
				x += tile.x
			y += tile.y
	else:
		_draw_greybox_floor()
	draw_polygon(PackedVector2Array([arena.position, Vector2(arena.end.x, arena.position.y),
			Vector2(arena.end.x, arena.position.y + 90), Vector2(arena.position.x, arena.position.y + 90)]),
			PackedColorArray([biome.haze, biome.haze, Color(biome.haze, 0.0), Color(biome.haze, 0.0)]))
	_draw_play()


## The defence line (monsters that reach it hurt you): a red glow above it that rises as the
## lowest monster gets close and pulses, and the world's barricade along it, which flashes red
## when a monster breaks through. Tuning: data/run/feel.tres "Danger zone".
func _draw_danger_zone() -> void:
	var f := cfg.feel
	var flash := clampf(danger_flash / f.danger_flash_time, 0.0, 1.0) if f.danger_flash_time > 0.0 else 0.0
	var pulse := 0.5 + 0.5 * sin(anim_t * f.danger_pulse_speed)
	var a := lerpf(f.danger_alpha_idle, f.danger_alpha_max, danger * (0.6 + 0.4 * pulse))
	a = maxf(a, f.danger_alpha_max * flash)
	# A red glow rising from the ward as monsters get close, then the ward itself: a glowing
	# magic arc over the core (fantasy, not a wooden fence), flashing red on a leak.
	var red := Color(0.95, 0.2, 0.15)
	var low := ward.points(48)
	var high := ward.points(48, f.danger_glow_height)
	for i in low.size() - 1:
		draw_polygon(PackedVector2Array([high[i], high[i + 1], low[i + 1], low[i]]),
				PackedColorArray([Color(red, 0.0), Color(red, 0.0), Color(red, a), Color(red, a)]))
	var col := cfg.ward_color.lerp(red, flash)
	var shimmer := 0.75 + 0.25 * sin(anim_t * 2.0)
	draw_polyline(ward.points(48), Color(col, 0.25 * shimmer), cfg.ward_width * 4.0, true)
	draw_polyline(ward.points(48), Color(col, 0.9), cfg.ward_width, true)
	draw_polyline(ward.points(48, 3.0), Color(col, 0.35 * shimmer), 1.0, true)
	# Rune sparks drifting along the arc.
	for k in 7:
		var x := ward.cx - ward.half_w + fposmod(anim_t * 18.0 + k * ward.half_w * 2.0 / 7.0, ward.half_w * 2.0)
		draw_circle(Vector2(x, ward.y_at(x)), 1.5, Color(1, 0.9, 0.6, 0.8 * shimmer))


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
	_draw_danger_zone()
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
			draw_set_transform(feet, 0.0, sq * f.ready_art_scale * c.form_radius_scale(state.forms[selected]))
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
