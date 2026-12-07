## A monster marching down the arena. Creatures bounce off it and damage it.
class_name Enemy
extends StaticBody2D

signal died(enemy: Enemy)
signal reached_line(enemy: Enemy)
signal burn_ticked(enemy: Enemy)
## A summoner's ring has charged: the run plants its summons now.
signal summoned(enemy: Enemy)
## Clawing the Ember Ward: deal attack to it (world_look.md §3).
signal clawed(enemy: Enemy)

## Decimal HP (world_look.md §3): small damage bonuses always count.
var hp := 6.0
var max_hp := 6.0
var attack := 3
var radius := 13.0
var speed := 20.0
var wobble := 10.0
var is_boss := false
## A corrupted elite (dark violet aura, more HP and attack); the tree's Shadow Burner hits it harder.
var is_elite := false
## Bosses park: they stop at this y and never march on (INF = march to the Heart).
var park_y := INF
## Seconds since the boss reached its park line (-1 = not parked yet); the run's rage bar reads it.
var parked_for := -1.0
var dead := false
var defend_y := 500.0
## Monsters head for the Ember Heart and hurt it on touching it (reach = the Heart's radius).
var heart_pos := Vector2(INF, INF)
var heart_reach := 0.0
## The Ember Ward while it stands (null: none or broken); a monster touching it stops and claws
## it every claw_every seconds.
var ward: Ward = null
var claw_every := 1.0
var clawing := false
## Seconds until the next claw; counts down while not stunned and never resets on leaving, so
## knocking a monster off and back never claws faster than once per claw_every.
var _claw_cd := 0.0
## Draw scale of the sprite (RunConfig.monster_size); the radius is already scaled.
var art_scale := 1.0
var burn_left := 0.0
## Weakened: takes weak_mult x damage while weak_left > 0 (Shadepip).
var weak_left := 0.0
var weak_mult := 1.0
## Dazzled or trapped: stands still while stun_left > 0 (Hootlet's flash).
var stun_left := 0.0
## Crowd-control limit (numbers from RunConfig): being controlled fills control_meter; at
## control_limit the monster shakes it off and is immune (drawn dark) for control_immunity.
var control_meter := 0.0
var immune_left := 0.0
var control_limit := INF
var control_immunity := 0.0
var control_decay := 0.0
var _pulled := false
var burn_tick := 0.5
var min_x := 0.0
var max_x := 360.0
## Entrance: rush down at rush_speed until rush_until_y, easing over rush_ease pixels (0 = none).
var rush_until_y := -INF
var rush_speed := 0.0
var rush_ease := 30.0

var _base_x := 0.0
var _t := 0.0
var _phase := 0.0
var _tick := 0.0
var _flash := 0.0
var _pop: Tween
## Visual-only squash (scaling the body would also scale its collision shape).
var squash := Vector2.ONE
## Idle animation tuning (hover, breathing, blink); set by the run.
var anim: FeelConfig
## Sprite and poses (idle loop, hit flinch); null draws the placeholder.
var art: CreatureArt
## Flames drawn on the body while burning (a looping FxData); null draws the greybox ring.
var burn_fx: FxData
var _since_hit := 99.0
## Hopper: seconds into the hop cycle, and pixels of the current hop still to travel.
var _hop_t := 0.0
var _hop_left := 0.0
## Summoner: seconds into the summon cycle.
var _summon_t := 0.0


func setup(health: float, atk: int, r: float, spd: float, wob: float, boss: bool, line_y: float,
		phase: float) -> void:
	hp = health
	max_hp = health
	attack = atk
	radius = r
	speed = spd
	wobble = wob
	is_boss = boss
	defend_y = line_y
	_phase = phase
	_base_x = position.x
	var shape := CircleShape2D.new()
	shape.radius = r
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	collision_layer = CreatureBall.LAYER_ARENA
	collision_mask = 0


func ignite(duration: float, tick: float) -> void:
	if dead:
		return
	burn_left = maxf(burn_left, duration)
	burn_tick = tick


func weaken(duration: float, mult: float) -> void:
	if dead:
		return
	weak_left = maxf(weak_left, duration)
	weak_mult = maxf(mult, 1.0)


func is_weak() -> bool:
	return weak_left > 0.0 and not dead


## Damage multiplier for every hit on it (burns and zaps too).
func damage_taken_mult() -> float:
	return weak_mult if is_weak() else 1.0


func stun(duration: float) -> void:
	if can_control():
		stun_left = maxf(stun_left, duration)
		_cancel_hop()


## Behaviour (split, shield, hop, summon) comes with the look; null = a plain walker.
func look() -> MonsterData:
	return art as MonsterData


## Damage share of a creature hit coming from `from`: shielded monsters block hits from below.
func shield_factor(from: Vector2) -> float:
	var l := look()
	if l == null or l.shield_mult >= 1.0 or from.y <= position.y:
		return 1.0
	return l.shield_mult


## Crouching before a hop (the landing marker shows).
func is_crouching() -> bool:
	var l := look()
	return l != null and l.hop_every > 0.0 and not dead and _hop_left <= 0.0 \
			and _hop_t >= l.hop_every - l.hop_warning


func is_hopping() -> bool:
	return _hop_left > 0.0 and not dead


## A stun or knockback during the crouch makes it start the cycle over.
func _cancel_hop() -> void:
	if is_crouching():
		_hop_t = 0.0


## The summon ring is glowing.
func is_charging_summon() -> bool:
	var l := look()
	return l != null and l.summon and l.summon_every > 0.0 and not dead \
			and _summon_t >= l.summon_every - l.summon_warning


## False while it has shaken off control (or is dead): pulls, dazzles and knockbacks do nothing.
func can_control() -> bool:
	return immune_left <= 0.0 and not dead


func is_immune() -> bool:
	return immune_left > 0.0 and not dead


## Adds control time; at the limit the monster shakes off all control and turns immune.
func add_control(seconds: float) -> void:
	control_meter += seconds
	if control_meter >= control_limit:
		control_meter = 0.0
		stun_left = 0.0
		immune_left = control_immunity


## How strongly control still works on it (1 when fresh, toward 0 as the meter fills): repeated
## knockbacks push less and less before it shakes them off.
func control_strength() -> float:
	return clampf(1.0 - control_meter / control_limit, 0.0, 1.0) if can_control() else 0.0


## A vortex pulls it this step (counts as control while it lasts).
func pull(offset: Vector2) -> void:
	if can_control():
		_pulled = true
		push(offset)


func is_stunned() -> bool:
	return stun_left > 0.0 and not dead


## Moved by a creature (knockback, a vortex). Its march line moves with it, and a monster
## pushed back up never re-runs its entrance rush.
func push(offset: Vector2) -> void:
	if dead:
		return
	if can_control():
		_cancel_hop()
	position += offset
	position.y = maxf(position.y, -radius)
	_base_x += offset.x
	rush_until_y = minf(rush_until_y, position.y)


func is_burning() -> bool:
	return burn_left > 0.0 and not dead


## The march speed, or faster during the entrance, easing down as the stop gets close.
func current_speed() -> float:
	var left := rush_until_y - position.y
	if left <= 0.0 or rush_speed <= speed:
		return speed
	return lerpf(speed, rush_speed, clampf(left / maxf(rush_ease, 1.0), 0.0, 1.0))


## Returns true if this hit killed it.
func take_damage(amount: float) -> bool:
	if dead:
		return false
	hp = maxf(0.0, hp - amount)
	if hp < 0.001:
		hp = 0.0
	_flash = 0.1
	_since_hit = 0.0
	if hp > 0:
		_squash()
		# A hopper hit while it crouches loses its leap (monster_roster.md §2, Flarepup).
		if is_crouching():
			_cancel_hop()
	if hp == 0.0:
		_die()
		died.emit(self)
	return dead


## Squash and spring back (visual only).
func _squash() -> void:
	if _pop:
		_pop.kill()
	squash = Vector2(1.25, 0.8)
	_pop = create_tween()
	_pop.tween_property(self, "squash", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func leak() -> void:
	if dead:
		return
	_die()


func _die() -> void:
	dead = true
	set_deferred("collision_layer", 0)
	if _pop:
		_pop.kill()
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.3, 1.3), 0.06)
	tw.tween_property(self, "scale", Vector2.ZERO, 0.14)
	tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if dead:
		return
	_t += delta
	weak_left = maxf(weak_left - delta, 0.0)
	immune_left = maxf(immune_left - delta, 0.0)
	if stun_left > 0.0 or _pulled:
		add_control(delta)
	else:
		control_meter = maxf(control_meter - control_decay * delta, 0.0)
	_pulled = false
	if stun_left <= 0.0:
		_claw_cd = maxf(_claw_cd - delta, 0.0)
	if stun_left > 0.0:
		stun_left = maxf(stun_left - delta, 0.0)
	elif position.y >= park_y:
		# Parked boss: wobbles in place and counts toward its rage.
		position.y = park_y
		parked_for = maxf(parked_for, 0.0) + delta
		position.x = clampf(_base_x + sin(_t * 1.2 + _phase) * wobble, min_x + radius, max_x - radius)
	elif at_ward():
		_claw()
	else:
		clawing = false
		_march(delta)
	var l := look()
	if l and l.summon and l.summon_every > 0.0:
		_summon_t += delta
		if _summon_t >= l.summon_every:
			_summon_t = 0.0
			summoned.emit(self)
	if burn_left > 0.0:
		burn_left -= delta
		_tick += delta
		if _tick >= burn_tick:
			_tick = 0.0
			burn_ticked.emit(self)
	if heart_pos.x < INF:
		if position.distance_to(heart_pos) <= radius + heart_reach:
			reached_line.emit(self)
	elif position.y >= defend_y:
		reached_line.emit(self)


## Touching the standing ward (or below it: pieces, summons, knockback and hops are held at it).
func at_ward() -> bool:
	return ward != null and not is_boss and position.y + radius >= ward.y_at(position.x)


## Stands on the ward's outer side and claws it: on arrival, then every claw_every seconds.
func _claw() -> void:
	clawing = true
	_hop_left = 0.0
	_hop_t = 0.0
	position.y = minf(position.y, ward.y_at(position.x) - radius)
	if _claw_cd <= 0.0:
		_claw_cd = claw_every
		clawed.emit(self)


func _march(delta: float) -> void:
	var l := look()
	if _hop_left > 0.0:
		var step := minf(_hop_left, l.hop_distance / maxf(l.hop_time, 0.01) * delta)
		_hop_left -= step
		_advance(step)
		return
	if l and l.hop_every > 0.0:
		_hop_t += delta
		if _hop_t >= l.hop_every:
			_hop_t = 0.0
			_hop_left = l.hop_distance
			return
		if is_crouching():
			return
	_advance(current_speed() * delta)


## Moves the march point step pixels toward the Heart (straight down when there is none); the body
## wobbles sideways around it.
func _advance(step: float) -> void:
	var dir := Vector2.DOWN
	if heart_pos.x < INF:
		var to := heart_pos - Vector2(_base_x, position.y)
		if to.length() > 0.5:
			dir = to.normalized()
	_base_x += dir.x * step
	position.y += dir.y * step
	# The wobble shrinks near the Heart so monsters close in on it.
	var w := wobble * clampf((heart_pos.y - position.y) / 60.0, 0.0, 1.0) if heart_pos.x < INF else wobble
	position.x = clampf(_base_x + sin(_t * 2.2 + _phase) * w, min_x + radius, max_x - radius)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
	_since_hit += delta
	queue_redraw()


func _draw() -> void:
	var l := look()
	var body := l.placeholder_color if l else (Color(0.42, 0.3, 0.55) if is_boss else Color(0.36, 0.27, 0.38))
	if _flash > 0.0:
		body = Color.WHITE
	# Shadow stays on the ground; the body hovers and breathes above it.
	var hover := 0.0
	var breath := Vector2.ONE
	var blink := false
	if anim and not dead:
		hover = roundf(sin(_t * anim.monster_hover_speed + _phase) * anim.monster_hover) - anim.monster_hover
		var b := sin(_t * anim.breathe_speed + _phase) * anim.breathe
		# Animated sprites breathe on their own; only stills and the placeholder need it.
		if not (art and art.has_anim(&"idle")):
			breath = Vector2(1.0 - b * 0.5, 1.0 + b)
		var every := anim.blink_every * (0.8 + 0.4 * fposmod(_phase, 1.0))
		blink = fposmod(_t + _phase, every) < anim.blink_time
	_draw_telegraphs(l)
	if is_elite:
		_draw_corruption(hover)
	if is_crouching():
		breath *= Vector2(1.2, 0.8)
	# A flat ellipse under the feet: shrinks a little as the body hovers up.
	draw_set_transform(Vector2(0, radius * 0.9), 0.0, squash * Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, radius * 0.8 * (1.0 + hover * 0.03), Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2(0, hover), 0.0, squash * breath)
	if art and art.sprite:
		_draw_art()
	else:
		_draw_placeholder(body, blink)
	if is_burning() and burn_fx:
		var r := burn_fx.region(burn_fx.frame_at(_t + _phase))
		draw_texture_rect_region(burn_fx.sheet, Rect2(Vector2(0, roundf(radius * 0.9)) - Vector2(burn_fx.pivot), r.size), r)
	elif is_burning():
		var f := 0.6 + 0.4 * sin(_t * 20.0)
		draw_arc(Vector2.ZERO, radius + 2.0, 0.0, TAU, 20, Color(1, 0.55, 0.15, f), 2.0)
		draw_circle(Vector2(0, -radius - 2), 2.5 * f + 1.0, Color(1, 0.7, 0.2, f))
	if is_immune():
		# Shook off control: a dim shadow wraps it until it can be controlled again.
		var f := 0.55 + 0.2 * sin(_t * 10.0)
		draw_circle(Vector2.ZERO, radius + 3.0, Color(0.06, 0.03, 0.12, 0.45 * f))
		draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 24, Color(0.2, 0.1, 0.35, f), 2.0)
	if is_weak():
		# Weakened: a violet crack ring.
		var f := 0.65 + 0.35 * sin(_t * 8.0)
		for k in 4:
			var a := _t * 1.5 + k * TAU / 4.0
			draw_arc(Vector2.ZERO, radius + 3.0, a, a + 0.9, 6, Color(0.78, 0.45, 1.0, f), 2.0)
	if is_stunned():
		# Dazzled: little gold stars circling the head.
		for k in 3:
			var a := _t * 5.0 + k * TAU / 3.0
			var p := Vector2(cos(a) * radius * 0.8, -radius - 3.0 + sin(a) * 2.5)
			draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.92, 0.45))
	if l and l.shield_mult < 1.0 and not (art and art.sprite):
		# Greybox shield: a thick grey cap on the bottom half.
		draw_arc(Vector2(0, hover), radius + 1.0, 0.25, PI - 0.25, 16, Color(0.75, 0.75, 0.8), 4.0)
	if l and l.split and hp * 2 <= max_hp:
		# Splitter about to burst: cracks across the cap.
		var c := Color(1, 0.9, 0.95)
		draw_polyline(PackedVector2Array([Vector2(-radius * 0.6, hover - radius * 0.3), Vector2(-radius * 0.2, hover),
				Vector2(0.1 * radius, hover - radius * 0.4), Vector2(radius * 0.5, hover - radius * 0.1)]), c, 1.0)
	# HP bar (does not hover).
	draw_set_transform(Vector2.ZERO, 0.0, squash)
	if hp < max_hp:
		var w := radius * 2.0
		var y := radius + 3.0
		draw_rect(Rect2(-w / 2, y, w, 3), Color(0.08, 0.05, 0.1))
		draw_rect(Rect2(-w / 2, y, w * hp / max_hp, 3), Color(0.95, 0.35, 0.35))
	if is_boss:
		draw_string(ThemeDB.fallback_font, Vector2(-radius, -radius - 6), UiKit.num(hp), HORIZONTAL_ALIGNMENT_CENTER,
				radius * 2.0, 11, Color.WHITE)


## A corrupted elite: a pulsing dark violet aura with ember flecks rising off it (greybox).
func _draw_corruption(hover: float) -> void:
	var f := 0.6 + 0.4 * sin(_t * 5.0 + _phase)
	var c := Vector2(0, hover)
	draw_circle(c, radius + 6.0, Color(0.12, 0.02, 0.18, 0.35 * f))
	draw_circle(c, radius + 3.0, Color(0.25, 0.05, 0.35, 0.45 * f))
	draw_arc(c, radius + 5.0, 0.0, TAU, 24, Color(0.62, 0.2, 0.85, 0.7 * f), 1.5)
	for k in 4:
		var t := fposmod(_t * 0.9 + k * 0.25 + _phase, 1.0)
		var x := sin(k * 2.4 + _phase) * radius * 0.8
		draw_rect(Rect2(c + Vector2(x, -radius - t * 14.0), Vector2(2, 2)), Color(1.0, 0.5, 0.15, 1.0 - t))


## Hop landing marker and summon ring, on the ground (no squash, no hover).
func _draw_telegraphs(l: MonsterData) -> void:
	draw_set_transform(Vector2.ZERO)
	if is_crouching():
		var k := clampf((_hop_t - (l.hop_every - l.hop_warning)) / maxf(l.hop_warning, 0.01), 0.0, 1.0)
		var at := Vector2(0, l.hop_distance + radius * 0.9)
		var col := Color(1, 0.35, 0.3, 0.4 + 0.5 * k)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, radius * (1.4 - 0.4 * k), 0.0, TAU, 20, col, 2.0)
		draw_circle(Vector2.ZERO, radius * 0.3, col)
		draw_set_transform(Vector2.ZERO)
	if is_charging_summon():
		var k := clampf((_summon_t - (l.summon_every - l.summon_warning)) / maxf(l.summon_warning, 0.01), 0.0, 1.0)
		var r := radius + l.summon_spread
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.85, 1.0, 0.6, 0.3 + 0.6 * k), 2.0 + 2.0 * k)
		for p in fan(l.summon.count, r):
			draw_circle(p, 2.0 + 3.0 * k, Color(0.85, 1.0, 0.6, 0.5 + 0.5 * k))


## n points on a fan below the centre at distance r (where summons and split pieces land).
static func fan(n: int, r: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in n:
		var a := 0.0 if n == 1 else lerpf(-PI * 0.45, PI * 0.45, float(i) / (n - 1))
		out.append(Vector2.DOWN.rotated(a) * r)
	return out


## Sprite drawn with its feet on the shadow; the hit pose plays after a hit, idle otherwise.
func _draw_art() -> void:
	var hit := _since_hit < art.anim_length(&"hit")
	var tex := art.anim_frame(&"hit", _since_hit) if hit else art.anim_frame(&"idle", _t + _phase)
	if tex == null:
		return
	var size := tex.get_size()
	var feet := radius * 0.9 + 1.0
	draw_set_transform(Vector2(0, feet), 0.0, Vector2.ONE * art_scale)
	draw_texture(tex, Vector2(-size.x / 2.0, -size.y).round(), Color(2.5, 2.5, 2.5) if _flash > 0.0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)


## Greybox look: a circle with flapping wings (regular monsters) and glowing eyes.
func _draw_placeholder(body: Color, blink: bool) -> void:
	if not is_boss:
		# Flapping wings.
		var flap := sin(_t * 12.0 + _phase) * radius * 0.35
		for s in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(s * radius * 0.6, -2),
					Vector2(s * radius * 2.0, -radius * 0.6 - flap), Vector2(s * radius * 1.6, radius * 0.4 - flap * 0.5),
					Vector2(s * radius * 0.6, radius * 0.3)]), body.darkened(0.15))
	draw_circle(Vector2.ZERO, radius, body)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.08, 0.05, 0.1), 1.5)
	var eye := maxf(1.5, radius * 0.14)
	for ex in [-0.32, 0.32]:
		var ep := Vector2(radius * ex, -radius * 0.1)
		if blink:
			draw_line(ep - Vector2(eye, 0), ep + Vector2(eye, 0), Color(1, 0.85, 0.5), 1.0)
		else:
			draw_circle(ep, eye, Color(1, 0.85, 0.5))
