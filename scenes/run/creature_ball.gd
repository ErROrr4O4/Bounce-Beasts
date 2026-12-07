## A launched creature. Flies in a straight line at constant speed (top-down, no gravity) and
## reflects off walls and monsters. Greybox: a coloured circle with the creature's initial.
class_name CreatureBall
extends CharacterBody2D

signal hit_monster(ball: CreatureBall, monster: Enemy)
signal hit_wall(ball: CreatureBall)
signal returned(ball: CreatureBall)

const LAYER_CREATURE := 1
const LAYER_ARENA := 2

var creature: CreatureData
## Art of the creature in its current form.
var art: CreatureArt
## Flight trail of its current form (CreatureData.trail_for); empty: the creature's own.
var trail: TrailStyle
var radius := 11.0
var speed := 520.0
## Damage multiplier; split slimes hit softer.
var damage_scale := 1.0
var is_split_child := false
var has_split := false
## Batch 2 ability state for this launch (numbers come from CreatureData.ability_params).
var wall_bounces := 0
var monster_hits := 0
## Monsters it can still pass through (Shadepip); a pass-through hit sets just_pierced.
var pierce_left := 0
## Passes through every monster (each hit once per launch): the Sleigh Ride leader.
var pierce_all := false
var just_pierced := false
## Damage multiplier from a support's glow (Glimbun); > 1 draws a gold ring.
var boost := 1.0
var quills_fired := 0
var whirl_done := false
## Twinkledeer's String of Lights: monsters hit this launch, in order (zapped when it comes home).
var strung: Array[Enemy] = []
## Relay link (Twinkledeer Form 3): this ball carries a light string for that creature, up to
## string_cap monsters; it flashes with that creature's damage when the ball comes home.
var string_from: CreatureData = null
var string_cap := 0
## Sleigh Ride (Twinkledeer Form 3, set C). The whole team shares one `sleigh` dictionary:
## "pts" (the leader's position every physics frame), "walls" (frame numbers of its wall
## bounces), "done" (the leader is home) and "out" (team members still out). A follower
## (follow_delay >= 0) doesn't bounce: it retraces those points follow_delay frames behind.
var sleigh: Dictionary = {}
var follow_delay := -1
var sleigh_cool := {}  # monster -> seconds until this follower can hit it again
var _follow_f := 0
var _wall_i := 0
## Bubbles (Budhop): drawn as a bubble, pop when max_life runs out (0 = no limit).
var is_bubble := false
var max_life := 0.0
## Bounces this launch; drives the combo damage multiplier.
var bounces := 0
var home := Vector2.ZERO
## Fence bounces left (RunConfig.fence_bounces): coming down past fence_y bounces it back up
## (a wall bounce) instead of going home. docs/design/skills.md
var fence_left := 0
var fence_y := INF
## The Heart's arc-shaped ward; when set the beast bounces off the arc instead of fence_y.
var ward: Ward = null
## Its skill meter is full: the next monster hit fires the skill (glows in flight).
var skill_ready := false
var timeout := 9.0
var min_vertical := 0.22

var _age := 0.0
var _flash := 0.0
var _recalled := false
var _done := false
## Visual spin angle (clockwise) and art scale for split children.
var _spin := 0.0
var _spin_speed := 0.0
## Art scale (split children are drawn smaller). Forms bring their own bigger art.
var art_scale := 1.0
var feel: FeelConfig
var _life := 0.0
## Seconds since the last monster hit (plays the hit pose).
var _since_hit := 99.0
## Launch stretch / hit squash, springs back to 1.
var pop := Vector2.ONE
var _pop_tw: Tween
## Recent positions (global) for the rarity-coloured trail.
var _trail: PackedVector2Array = []
## Particles shed by the trail style (global positions, so they stay where they were dropped).
var bits: Array[_Bit] = []
var _emit_acc := 0.0
var _last_pos := Vector2.INF


class _Bit:
	var pos: Vector2
	var vel: Vector2
	var age := 0.0
	var life := 0.5
	var size := 3.0
	var color := Color.WHITE
	var rot := 0.0


func setup(c: CreatureData, r: float, spd: float, cfg: RunConfig, home_pos: Vector2) -> void:
	creature = c
	art = c
	radius = r
	speed = spd
	home = home_pos
	timeout = cfg.shot_timeout
	min_vertical = cfg.min_vertical
	feel = cfg.feel
	_spin_speed = TAU * cfg.feel.spin_turns_per_sec if cfg.feel else 0.0
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CircleShape2D.new()
	shape.radius = r
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	collision_layer = LAYER_CREATURE
	collision_mask = LAYER_ARENA


func launch(direction: Vector2) -> void:
	velocity = direction.normalized() * speed
	if feel:
		_pop_to(feel.launch_stretch)


## Visual only: jump to a squash/stretch and spring back to 1.
func _pop_to(start: Vector2) -> void:
	if _pop_tw:
		_pop_tw.kill()
	pop = start
	_pop_tw = create_tween()
	_pop_tw.tween_property(self, "pop", Vector2.ONE, feel.pop_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func flash() -> void:
	_flash = 0.1
	_since_hit = 0.0
	if feel:
		_pop_to(feel.hit_squash)
	queue_redraw()


## Fly straight home, passing through everything.
func recall() -> void:
	if _recalled or _done:
		return
	_recalled = true
	collision_mask = 0
	velocity = (home - global_position).normalized() * speed * 1.6


func finish() -> void:
	if _done:
		return
	_done = true
	if not sleigh.is_empty():
		sleigh.out -= 1
		if follow_delay < 0:
			sleigh.done = true
	returned.emit(self)
	queue_free()


## Joins a sleigh team as a follower, retracing the leader's path `delay` frames behind.
func follow(team: Dictionary, delay: int) -> void:
	sleigh = team
	follow_delay = delay
	collision_mask = 0
	collision_layer = 0


func _physics_process(delta: float) -> void:
	if _done:
		return
	if follow_delay >= 0:
		_follow_step(delta)
		return
	_age += delta
	if not sleigh.is_empty():
		sleigh.pts.append(global_position)
	if _recalled:
		global_position += velocity * delta
		if global_position.distance_to(home) < speed * delta * 2.0 or global_position.y > home.y + 40.0:
			finish()
		return
	var motion := velocity * delta
	for i in 4:
		var col := move_and_collide(motion)
		if col == null:
			break
		var n := col.get_normal()
		var other := col.get_collider()
		just_pierced = false
		if other is Enemy and (pierce_all or pierce_left > 0):
			# Pass through: keep going, never hit this monster again this launch.
			if not pierce_all:
				pierce_left -= 1
			just_pierced = true
			add_collision_exception_with(other)
			motion = col.get_remainder()
		else:
			velocity = velocity.bounce(n)
			motion = col.get_remainder().bounce(n)
		bounces += 1
		_burst()
		if other is Enemy:
			hit_monster.emit(self, other)
		else:
			if not sleigh.is_empty():
				sleigh.walls.append(sleigh.pts.size())
			hit_wall.emit(self)
		if _done or _recalled:
			return
	_keep_angle()
	# Coming down onto the fence: bounce once (a wall bounce), then past the launcher = home.
	var line := ward.y_at(global_position.x) if ward else fence_y
	if fence_left > 0 and global_position.y > line and velocity.y > 0.0:
		fence_left -= 1
		global_position.y = line
		if ward:
			velocity = velocity.bounce(ward.normal_at(global_position.x))
		velocity.y = -absf(velocity.y)
		bounces += 1
		_burst()
		if not sleigh.is_empty():
			sleigh.walls.append(sleigh.pts.size())
		hit_wall.emit(self)
	elif global_position.y > home.y and velocity.y > 0.0 and fence_left <= 0:
		finish()
	elif max_life > 0.0 and _age >= max_life:
		finish()
	elif _age > timeout:
		recall()


## A follower's step: the leader's point from follow_delay frames ago, its wall bounces as
## this ball's own (so wall abilities fire); home once it reaches the end after the leader.
func _follow_step(delta: float) -> void:
	_follow_f += 1
	for m in sleigh_cool.keys():
		sleigh_cool[m] -= delta
	var i := _follow_f - follow_delay
	var pts: Array = sleigh.pts
	if i < 0:
		return
	if i < pts.size():
		var p: Vector2 = pts[i]
		if delta > 0.0 and p != global_position:
			velocity = (p - global_position) / delta
		global_position = p
		var walls: Array = sleigh.walls
		while _wall_i < walls.size() and walls[_wall_i] <= i:
			_wall_i += 1
			bounces += 1
			_burst()
			hit_wall.emit(self)
			if _done:
				return
	elif sleigh.done:
		finish()


## Constant speed, and never so flat that it ping-pongs between the side walls forever.
func _keep_angle() -> void:
	var v := velocity.normalized()
	if absf(v.y) < min_vertical:
		v.y = min_vertical * (signf(v.y) if v.y != 0.0 else 1.0)
		v.x = signf(v.x) * sqrt(1.0 - v.y * v.y)
	velocity = v * speed


func _process(delta: float) -> void:
	_spin = fmod(_spin + _spin_speed * delta, TAU)
	_life += delta
	_since_hit += delta
	if _flash > 0.0:
		_flash -= delta
	if feel and creature and not is_bubble:
		# Sampled by distance, so the wake's length doesn't depend on the frame rate.
		if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(global_position) >= feel.trail_step:
			_trail.append(global_position)
			if _trail.size() > feel.trail_points:
				_trail.remove_at(0)
		_emit_bits()
	for i in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		b.age += delta
		if b.age >= b.life:
			bits.remove_at(i)
			continue
		b.pos += b.vel * delta
	queue_redraw()


## The creature's trail style; one without falls back to rarity-coloured airflow.
func trail_style() -> TrailStyle:
	if trail:
		return trail
	if creature and creature.trail:
		return creature.trail
	var t := TrailStyle.new()
	t.ribbon_color = rarity_color()
	t.ribbon_alpha = feel.trail_alpha if feel else 0.7
	t.rate = 0.0
	return t


func _wake_radius() -> float:
	return radius * art_scale * feel.flight_art_scale * 1.1   # just outside the drawn body


## Sheds particles by distance flown (not per frame), spread across the body's width.
func _emit_bits() -> void:
	var t := trail_style()
	var moved := 0.0 if _last_pos == Vector2.INF else global_position.distance_to(_last_pos)
	_last_pos = global_position
	if t.rate <= 0.0 or moved > speed * 0.2:   # a jump (spawn, teleport) sheds nothing
		return
	_emit_acc += moved * t.rate / 100.0
	var fwd := velocity.normalized() if velocity.length() > 1.0 else Vector2.UP
	var perp := Vector2(-fwd.y, fwd.x)
	var r := _wake_radius()
	while _emit_acc >= 1.0:
		_emit_acc -= 1.0
		_add_bit(t, global_position + perp * randf_range(-1.0, 1.0) * r * t.spread - fwd * r * 0.4,
				t.drift - fwd * t.back_speed + Vector2.from_angle(randf() * TAU) * randf() * t.jitter)


func _add_bit(t: TrailStyle, pos: Vector2, vel: Vector2, life_scale := 1.0) -> void:
	var b := _Bit.new()
	b.pos = pos
	b.vel = vel
	b.life = t.life * randf_range(0.7, 1.1) * life_scale
	b.size = randf_range(t.size_min, t.size_max)
	b.color = t.colors[randi() % t.colors.size()] if not t.colors.is_empty() else Color.WHITE
	b.rot = randf() * TAU
	bits.append(b)


## Form flourish: a ring of particles thrown out on a bounce.
func _burst() -> void:
	if feel == null or creature == null or is_bubble:
		return
	var t := trail_style()
	if t.bounce_burst <= 0:
		return
	var r := _wake_radius()
	for i in t.bounce_burst:
		var dir := Vector2.from_angle(TAU * i / t.bounce_burst + randf() * 0.4)
		_add_bit(t, global_position + dir * r * 0.6, t.drift + dir * randf_range(60.0, 110.0), 1.2)


## Trail and glow colour: the creature's rarity colour (Common a soft cream).
func rarity_color() -> Color:
	if creature == null:
		return Color.WHITE
	return Color("fff4e0") if creature.rarity == 0 else UiKit.RARITY_COLORS[clampi(creature.rarity, 0, 3)]


func _draw_trail() -> void:
	if feel == null or creature == null or is_bubble:
		return
	var t := trail_style()
	_draw_bits(t)
	if _trail.size() < 2:
		return
	var r := _wake_radius()
	var fwd := velocity.normalized() if velocity.length() > 1.0 else Vector2.UP
	# The path behind the body, newest first, starting at the body itself.
	var path: Array[Vector2] = [Vector2.ZERO]
	for i in range(_trail.size() - 1, -1, -1):
		var p := to_local(_trail[i])
		if p.distance_to(path[path.size() - 1]) > 0.5:
			path.append(p)
	var n := path.size()
	if n < 2:
		return
	# Sideways direction at each point of the path (perpendicular to the way it was moving).
	var side: Array[Vector2] = []
	for i in n:
		var d: Vector2 = (path[maxi(i - 1, 0)] - path[mini(i + 1, n - 1)]).normalized()
		if d == Vector2.ZERO:
			d = fwd
		side.append(Vector2(-d.y, d.x))
	_draw_afterimages(t, path)
	if t.strands <= 1:
		_ribbon(t, path, side, r * t.ribbon_width, fwd)
	else:
		# Form flourish: thinner copies of the ribbon braided round the path.
		for s_i in t.strands:
			var braid: Array[Vector2] = []
			for i in n:
				var k := float(i) / (n - 1)
				var phase := k * t.strand_twist - _life * t.strand_twist * 0.8 + TAU * s_i / t.strands
				braid.append(path[i] + side[i] * sin(phase) * r * t.strand_swing * minf(1.0, k * 3.0))
			_ribbon(t, braid, side, r * t.ribbon_width * lerpf(1.0, 0.6, minf(1.0, (t.strands - 1) / 2.0)), fwd)
	_draw_aura(t, r)
	_draw_orbit(t, r)
	# Rarity layer on top of any style. Bow wave: bright arcs of air pressed against the front.
	var c := rarity_color()
	var ang := fwd.angle()
	for j in 2:
		var rr := r * (1.0 + j * 0.22)
		var span := deg_to_rad(feel.trail_bow_angle) * (1.0 - j * 0.25)
		var fl := 0.75 + 0.25 * sin(_life * 18.0 + j * 2.0)
		draw_arc(Vector2.ZERO, rr, ang - span, ang + span, 14, Color(c.lightened(0.3), feel.trail_alpha * fl * (1.0 - j * 0.4)), maxf(1.0, feel.trail_width - j))
	# Rare and better: a soft glow around the body; Legendary twinkles along the wake.
	var rar := creature.rarity
	if rar >= 1:
		for i in 3:
			draw_circle(Vector2.ZERO, r * (1.15 + i * 0.3), Color(c, feel.rarity_glow_alpha * rar / (i + 1.0)))
	if rar >= 3 and int(_life * 20.0) % 2 == 0:
		var tw := path[n - 1] + Vector2(sin(_life * 13.0), cos(_life * 11.0)) * r
		draw_rect(Rect2(tw - Vector2(2, 0), Vector2(5, 1)), Color("fff7c8"))
		draw_rect(Rect2(tw - Vector2(0, 2), Vector2(1, 5)), Color("fff7c8"))


func _ribbon(t: TrailStyle, path: Array[Vector2], side: Array[Vector2], r: float, fwd: Vector2) -> void:
	match t.ribbon:
		"air":
			_ribbon_air(t, path, side, r, fwd)
		"flame":
			_ribbon_flame(t, path, side, r)
		"lightning":
			_ribbon_lightning(t, path, side, r, fwd)
		"water":
			_ribbon_water(t, path, side, r)
		"wind":
			_ribbon_wind(t, path, side, r)


## Form flourish: fading copies of the beast along its path, tinted the ribbon colour.
func _draw_afterimages(t: TrailStyle, path: Array[Vector2]) -> void:
	if t.afterimages <= 0 or art == null:
		return
	var tex := art.anim_frame(&"ready", _life)
	if tex == null:
		return
	var n := path.size()
	var big := pop * art_scale * feel.flight_art_scale
	# Spaced along the path behind the body, only where it has flown that far (none at launch).
	var gap := maxi(2, (feel.trail_points - 1) / (t.afterimages + 1))
	for j in range(t.afterimages, 0, -1):
		var i := j * gap
		if i >= n:
			continue
		var k := float(i) / (feel.trail_points - 1)
		draw_set_transform(path[i], _spin - j * 0.5, big * (1.0 - k * 0.3))
		draw_texture(tex, (-tex.get_size() / 2.0).round(), Color(t.ribbon_color.lightened(0.2), t.afterimage_alpha * (1.0 - k)))
	draw_set_transform(Vector2.ZERO)


## Form flourish: a pulsing glow and ring round the body, and turning rays like a crown.
func _draw_aura(t: TrailStyle, r: float) -> void:
	if t.aura <= 0.0:
		return
	var beat := 0.8 + 0.2 * sin(_life * 10.0)
	for i in 3:
		draw_circle(Vector2.ZERO, r * (1.2 + i * 0.28) * beat, Color(t.ribbon_color, t.aura * 0.35 / (i + 1.0)))
	draw_arc(Vector2.ZERO, r * 1.45 * beat, 0.0, TAU, 24, Color(t.ribbon_core, t.aura), 1.0)
	for i in t.aura_rays:
		var a := _life * 2.5 + TAU * i / t.aura_rays
		var d := Vector2.from_angle(a)
		draw_line(d * r * 1.55, d * r * (2.0 + 0.25 * sin(_life * 12.0 + i)), Color(t.ribbon_core, t.aura * 0.9), 1.0)


## Form flourish: particles circling the body.
func _draw_orbit(t: TrailStyle, r: float) -> void:
	for i in t.orbit_count:
		var a := _life * t.orbit_speed * TAU + TAU * i / t.orbit_count
		var p := (Vector2(cos(a), sin(a) * 0.8) * r * t.orbit_radius).round()
		var col: Color = t.colors[i % t.colors.size()] if not t.colors.is_empty() else Color.WHITE
		draw_circle(p, minf(t.size_max * 0.9, 3.0), Color(col, 0.3))
		_draw_shape(t.shape, p, minf(t.size_max, 5.0), col, a, Vector2.from_angle(a + PI / 2.0), 0.0)


## A band along the path, k = 0 at the body to 1 at the tail; width(k, i) gives its half width.
func _band(path: Array[Vector2], side: Array[Vector2], width: Callable, col: Color, alpha: float) -> void:
	var n := path.size()
	for i in range(1, n):
		var k0 := float(i - 1) / (n - 1)
		var k1 := float(i) / (n - 1)
		var w0: float = width.call(k0, i - 1)
		var w1: float = width.call(k1, i)
		# draw_primitive: no triangulation, so a twisted or zero-width quad draws without errors.
		draw_primitive(PackedVector2Array([path[i - 1] + side[i - 1] * w0, path[i] + side[i] * w1,
				path[i] - side[i] * w1, path[i - 1] - side[i - 1] * w0]),
				PackedColorArray([Color(col, alpha * (1.0 - k0)), Color(col, alpha * (1.0 - k1)),
				Color(col, alpha * (1.0 - k1)), Color(col, alpha * (1.0 - k0))]), PackedVector2Array())


## Airflow: streaks start on the front of the body, wrap round it, then stream back and out.
func _ribbon_air(t: TrailStyle, path: Array[Vector2], side: Array[Vector2], r: float, fwd: Vector2) -> void:
	var c := t.ribbon_color
	var n := path.size()
	_band(path, side, func(k: float, _i: int) -> float: return r * lerpf(1.0, feel.trail_spread, k),
			c, feel.trail_wake_alpha)
	var streaks := maxi(feel.trail_streaks, 2)
	for s_i in streaks:
		var o := lerpf(-1.0, 1.0, float(s_i) / (streaks - 1))   # -1 one side .. 1 the other
		var front := fwd * r * sqrt(maxf(0.0, 1.0 - o * o)) * 0.9 + Vector2(-fwd.y, fwd.x) * o * r
		var pts: Array[Vector2] = [front, Vector2(-fwd.y, fwd.x) * o * r * 1.05]
		for i in range(1, n):
			var k := float(i) / (n - 1)
			pts.append(path[i] + side[i] * o * r * lerpf(1.0, feel.trail_spread, k))
		var m := pts.size()
		var phase := _life * feel.trail_flow_speed + s_i * 0.37
		for i in range(1, m):
			var k := float(i) / (m - 1)
			# Dashes flowing backward: brightness waves move from front to tail.
			var flow := 0.55 + 0.45 * sin((k * 3.0 - phase) * TAU)
			var a := t.ribbon_alpha * (1.0 - k * 0.85) * flow * (0.75 if absf(o) > 0.9 else 1.0)
			var wid := maxf(1.0, roundf(feel.trail_width * (1.0 - k * 0.6)))
			draw_line(pts[i - 1], pts[i], Color(c, a), wid)


## Fire: flickering tongues that lick upward, a hot core inside.
func _ribbon_flame(t: TrailStyle, path: Array[Vector2], side: Array[Vector2], r: float) -> void:
	var n := path.size()
	var up: Array[Vector2] = []
	for i in n:
		var k := float(i) / (n - 1)
		up.append(path[i] + Vector2.UP * k * k * r * 1.2)   # flames rise as they trail
	var lick := func(k: float, i: int) -> float:
		return r * pow(1.0 - k, 0.7) * (0.8 + 0.35 * sin(_life * 26.0 + i * 1.9))
	_band(up, side, lick, t.ribbon_color, t.ribbon_alpha)
	_band(up, side, func(k: float, i: int) -> float: return lick.call(k, i) * 0.5, t.ribbon_core, t.ribbon_alpha)


## Lightning: jagged bolts along the path, re-struck many times a second; glow, colour, white core.
func _ribbon_lightning(t: TrailStyle, path: Array[Vector2], side: Array[Vector2], r: float, fwd: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_life * 20.0) * 7919 + get_instance_id()
	var n := path.size()
	for bolt in 2:
		var pts: Array[Vector2] = [-fwd * r * 0.5]
		for i in range(1, n):
			var mid := (path[i - 1] + path[i]) * 0.5 + side[i] * rng.randf_range(-1.0, 1.0) * r * 0.6
			pts.append(mid)
			pts.append(path[i] + side[i] * rng.randf_range(-1.0, 1.0) * r * 0.9)
		var m := pts.size()
		var a := t.ribbon_alpha * (1.0 if bolt == 0 else 0.6)
		for i in range(1, m):
			var k := float(i) / (m - 1)
			var fade := a * (1.0 - k)
			draw_line(pts[i - 1], pts[i], Color(t.ribbon_color, fade * 0.3), 5.0)
			draw_line(pts[i - 1], pts[i], Color(t.ribbon_color, fade), 2.0)
			draw_line(pts[i - 1], pts[i], Color(t.ribbon_core, fade), 1.0)
		# One short fork off a random point.
		var f := rng.randi_range(1, m - 1)
		var tip := pts[f] + Vector2.from_angle(rng.randf() * TAU) * r * 0.8
		draw_line(pts[f], tip, Color(t.ribbon_color, a * 0.7 * (1.0 - float(f) / m)), 1.0)


## Water: a wavy translucent ribbon with a bright highlight along it.
func _ribbon_water(t: TrailStyle, path: Array[Vector2], side: Array[Vector2], r: float) -> void:
	var n := path.size()
	var wave: Array[Vector2] = []
	for i in n:
		var k := float(i) / (n - 1)
		wave.append(path[i] + side[i] * sin(k * 7.0 - _life * 9.0) * r * 0.35 * k)
	var width := func(k: float, _i: int) -> float: return r * (1.0 - k * 0.5)
	_band(wave, side, width, t.ribbon_color, t.ribbon_alpha)
	for i in range(1, n):
		var k := float(i) / (n - 1)
		var w0: float = width.call(float(i - 1) / (n - 1), i - 1) * 0.45
		var w1: float = width.call(k, i) * 0.45
		draw_line(wave[i - 1] + side[i - 1] * w0, wave[i] + side[i] * w1, Color(t.ribbon_core, t.ribbon_alpha * (1.0 - k)), 1.0)


## Wind: thin streaks weaving round each other, curling at the tail.
func _ribbon_wind(t: TrailStyle, path: Array[Vector2], side: Array[Vector2], r: float) -> void:
	var n := path.size()
	_band(path, side, func(k: float, _i: int) -> float: return r * lerpf(0.9, 1.3, k), t.ribbon_color, t.ribbon_alpha * 0.2)
	for s_i in 3:
		var o := float(s_i - 1) * 0.7
		var pts: Array[Vector2] = []
		for i in n:
			var k := float(i) / (n - 1)
			pts.append(path[i] + side[i] * (o + sin(k * 5.0 - _life * 7.0 + s_i * 2.1) * 0.5 * k) * r)
		for i in range(1, n):
			var k := float(i) / (n - 1)
			draw_line(pts[i - 1], pts[i], Color(t.ribbon_core if s_i == 1 else t.ribbon_color, t.ribbon_alpha * (1.0 - k)), 1.0 if s_i != 1 else 2.0)
		# A curl spinning off near the tail.
		var at := pts[int((n - 1) * 0.65)]
		var spin := _life * 8.0 + s_i * 2.0
		draw_arc(at, r * 0.35, spin, spin + PI * 1.3, 8, Color(t.ribbon_core, t.ribbon_alpha * 0.5), 1.0)


## The shed particles, drawn under the body.
func _draw_bits(t: TrailStyle) -> void:
	for b in bits:
		var k := b.age / b.life
		var p := to_local(b.pos).round()
		var a := 1.0 - k
		if t.flicker and int(b.age * 30.0 + b.rot * 3.0) % 3 == 0:
			a *= 0.35
		var s := b.size * ((1.0 - k * 0.8) if t.shrink else 1.0)
		_draw_shape(t.shape, p, s, Color(b.color, a), b.rot + b.age * 5.0, b.vel, k)


## One particle of a trail shape at p (local), size s; k is its age share (for growing shapes).
func _draw_shape(shape: String, p: Vector2, s: float, col: Color, rot: float, vel: Vector2, k: float) -> void:
	match shape:
		"dot":
			draw_circle(p, maxf(0.5, s * 0.5), col)
		"square":
			var q := maxf(1.0, roundf(s))
			draw_rect(Rect2(p - Vector2(q, q) * 0.5, Vector2(q, q)), col)
		"spark":
			var dir := vel.normalized() if vel.length() > 1.0 else Vector2.from_angle(rot)
			var mid := p - dir * s * 0.5 + Vector2(-dir.y, dir.x) * s * 0.3
			draw_polyline(PackedVector2Array([p, mid, p - dir * s]), col, 1.0)
		"star":
			var q := maxi(1, roundi(s))
			draw_rect(Rect2(p - Vector2(q, 0), Vector2(q * 2 + 1, 1)), col)
			draw_rect(Rect2(p - Vector2(0, q), Vector2(1, q * 2 + 1)), col)
		"leaf":
			draw_set_transform(p, rot)
			draw_colored_polygon(PackedVector2Array([Vector2(-s, 0), Vector2(0, -s * 0.45), Vector2(s, 0), Vector2(0, s * 0.45)]), col)
			draw_set_transform(Vector2.ZERO)
		"bubble":
			draw_arc(p, maxf(1.0, s * 0.5 * (1.0 + k * 0.3)), 0.0, TAU, 10, col, 1.0)
			draw_rect(Rect2(p + Vector2(-s * 0.2, -s * 0.25).round(), Vector2.ONE), Color(1, 1, 1, col.a))
		"smoke":
			draw_circle(p, s * (0.5 + k), Color(col, col.a * 0.8))
		"bulb":
			draw_circle(p, s * 1.2, Color(col, col.a * 0.25))
			draw_circle(p, maxf(1.0, s * 0.5), col)


func _draw() -> void:
	_draw_light_string()
	_draw_trail()
	# Shadow, body, outline, initial.
	draw_circle(Vector2(0, radius * 0.7), radius * 0.8, Color(0, 0, 0, 0.3))
	if is_bubble:
		var wob := 1.0 + 0.08 * sin(_life * 9.0)
		draw_circle(Vector2.ZERO, radius * wob, Color(0.62, 0.9, 1.0, 0.35))
		draw_arc(Vector2.ZERO, radius * wob, 0.0, TAU, 24, Color(0.85, 0.97, 1.0, 0.9), 1.5)
		draw_circle(Vector2(-radius * 0.35, -radius * 0.35), radius * 0.22, Color(1, 1, 1, 0.85))
		return
	if skill_ready and creature:
		var k := 0.5 + 0.5 * sin(_life * 10.0)
		draw_circle(Vector2.ZERO, radius + 7.0 + 2.0 * k, Color(creature.placeholder_color, 0.25 + 0.2 * k))
		draw_arc(Vector2.ZERO, radius + 7.0 + 2.0 * k, 0.0, TAU, 28, Color(1, 0.95, 0.6, 0.9), 2.0)
	if boost > 1.0:
		draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 24, Color(1.0, 0.85, 0.3, 0.8), 2.0)
	var tex: Texture2D = null
	if creature:
		var hit := art.has_anim(&"hit") and _since_hit < art.anim_length(&"hit")
		tex = art.anim_frame(&"hit", _since_hit) if hit else art.anim_frame(&"ready", _life)
	if tex:
		# Ready pose spinning clockwise, centred on the body; flashes bright on a hit.
		var pulse := 1.0 + (feel.flight_pulse * sin(_life * feel.flight_pulse_speed) if feel else 0.0)
		var big := feel.flight_art_scale if feel else 1.0
		draw_set_transform(Vector2.ZERO, _spin, pop * pulse * art_scale * big)
		draw_texture(tex, (-tex.get_size() / 2.0).round(), Color(2.5, 2.5, 2.5) if _flash > 0.0 else Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		return
	var c := creature.placeholder_color if creature else Color.WHITE
	draw_circle(Vector2.ZERO, radius, Color.WHITE if _flash > 0.0 else c)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(0.08, 0.06, 0.1), 1.5)
	if creature:
		var fs := int(radius * 1.1)
		draw_string(ThemeDB.fallback_font, Vector2(-fs * 0.3, fs * 0.35),
				creature.display_name.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.08, 0.06, 0.1))


const BULB_COLORS := [Color(1, 0.3, 0.3), Color(0.4, 1, 0.45), Color(1, 0.85, 0.3), Color(0.45, 0.7, 1)]

## A wire from the ball through every strung monster, with coloured bulbs along it.
func _draw_light_string() -> void:
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in range(strung.size() - 1, -1, -1):
		if is_instance_valid(strung[i]) and not strung[i].dead:
			pts.append(to_local(strung[i].global_position))
	if pts.size() < 2:
		return
	draw_polyline(pts, Color(0.1, 0.12, 0.1, 0.9), 1.5)
	var n := 0
	for i in pts.size() - 1:
		var seg := pts[i + 1] - pts[i]
		var steps := maxi(1, int(seg.length() / 14.0))
		for k in steps:
			var p := pts[i] + seg * (float(k) + 0.5) / steps
			var on := fmod(_life * 4.0 + n * 0.5, 2.0) < 1.4
			draw_circle(p, 2.0, BULB_COLORS[n % BULB_COLORS.size()] if on else Color(0.3, 0.3, 0.3))
			n += 1
