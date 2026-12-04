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
var just_pierced := false
## Damage multiplier from a support's glow (Glimbun); > 1 draws a gold ring.
var boost := 1.0
var quills_fired := 0
var whirl_done := false
## Twinkledeer's String of Lights: monsters hit this launch, in order (zapped when it comes home).
var strung: Array[Enemy] = []
## Bubbles (Budhop): drawn as a bubble, pop when max_life runs out (0 = no limit).
var is_bubble := false
var max_life := 0.0
## Bounces this launch; drives the combo damage multiplier.
var bounces := 0
var home := Vector2.ZERO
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
	returned.emit(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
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
		if other is Enemy and pierce_left > 0:
			# Pass through: keep going, never hit this monster again this launch.
			pierce_left -= 1
			just_pierced = true
			add_collision_exception_with(other)
			motion = col.get_remainder()
		else:
			velocity = velocity.bounce(n)
			motion = col.get_remainder().bounce(n)
		bounces += 1
		if other is Enemy:
			hit_monster.emit(self, other)
		else:
			hit_wall.emit(self)
		if _done or _recalled:
			return
	_keep_angle()
	# Coming back down past the launcher = home.
	if global_position.y > home.y and velocity.y > 0.0:
		finish()
	elif max_life > 0.0 and _age >= max_life:
		finish()
	elif _age > timeout:
		recall()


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
	queue_redraw()


## Trail and glow colour: the creature's rarity colour (Common a soft cream).
func rarity_color() -> Color:
	if creature == null:
		return Color.WHITE
	return Color("fff4e0") if creature.rarity == 0 else UiKit.RARITY_COLORS[clampi(creature.rarity, 0, 3)]


func _draw_trail() -> void:
	if feel == null or creature == null or is_bubble or _trail.size() < 2:
		return
	var c := rarity_color()
	var r := radius * art_scale * feel.flight_art_scale * 1.1   # just outside the drawn body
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
	var streaks := maxi(feel.trail_streaks, 2)
	# Faint wake filling the space between the outer streaks.
	var wake := PackedVector2Array()
	var cols := PackedColorArray()
	var left: Array[Vector2] = []
	var right: Array[Vector2] = []
	for i in n:
		var k := float(i) / (n - 1)
		var w := r * lerpf(1.0, feel.trail_spread, k)
		left.append(path[i] + side[i] * w)
		right.append(path[i] - side[i] * w)
	for i in range(1, n):
		var k := float(i) / (n - 1)
		var a0 := feel.trail_wake_alpha * (1.0 - float(i - 1) / (n - 1))
		var a1 := feel.trail_wake_alpha * (1.0 - k)
		draw_polygon(PackedVector2Array([left[i - 1], left[i], right[i], right[i - 1]]),
				PackedColorArray([Color(c, a0), Color(c, a1), Color(c, a1), Color(c, a0)]))
	# Streaks: each starts on the front of the body, wraps round it, then streams back and out.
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
			var a := feel.trail_alpha * (1.0 - k * 0.85) * flow * (0.75 if absf(o) > 0.9 else 1.0)
			var wid := maxf(1.0, roundf(feel.trail_width * (1.0 - k * 0.6)))
			draw_line(pts[i - 1], pts[i], Color(c, a), wid)
	# Bow wave: bright arcs of air pressed against the front of the body, flickering.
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
