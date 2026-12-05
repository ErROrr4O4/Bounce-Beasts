## Sleigh Ride's sleigh: it rides the leader's recorded path one gap behind the last team member,
## pulled on a gold harness through every member up to the leader, and leaves a trail of snow
## puffs and gold twinkles. Looks only: it never hits anything.
class_name SleighCart
extends Node2D

var team: Dictionary
## Team members, leader first (the harness runs through them in order).
var members: Array[CreatureBall] = []
var delay := 0
var feel: FeelConfig
var at := Vector2.INF
var heading := Vector2.UP
var _f := 0
var _gone := 0.0   # > 0: fading out after the ride
var _snow: Array[Dictionary] = []   # {p, v, life, max, gold}
var _emit := 0.0
var _rng := RandomNumberGenerator.new()
## The sleigh itself, drawn above the beasts' trails so it stays visible; the run adds it
## after the balls. Harness and snow stay on this node, under the beasts.
var body := Node2D.new()


func setup(t: Dictionary, team_members: Array[CreatureBall], frames_behind: int, f: FeelConfig) -> void:
	team = t
	members = team_members
	body.name = "SleighBody"
	body.draw.connect(_draw_body)
	delay = frames_behind
	feel = f


func _physics_process(delta: float) -> void:
	_f += 1
	var pts: Array = team.pts
	var i := _f - delay
	if _gone <= 0.0 and i >= 0 and i < pts.size():
		var p: Vector2 = pts[i]
		if at != Vector2.INF and p != at:
			heading = heading.lerp((p - at).normalized(), 0.5).normalized()
		at = p
	elif _gone <= 0.0 and at != Vector2.INF and ((team.done or team.out <= 0) and i >= pts.size() or _team_gone()):
		_gone = 0.001
		_burst(18)
	_emit += feel.sleigh_snow_rate * delta if _gone <= 0.0 and at != Vector2.INF else 0.0
	while _emit >= 1.0:
		_emit -= 1.0
		_puff()
	for s in _snow:
		s.life -= delta
		s.p += s.v * delta
		s.v *= 0.92
	_snow = _snow.filter(func(s: Dictionary) -> bool: return s.life > 0.0)
	if _gone > 0.0:
		_gone += delta
		if _snow.is_empty() and _gone > 0.3:
			queue_free()
	queue_redraw()
	body.queue_redraw()


## Every member freed without coming home (the run cleared its balls): end the ride here.
func _team_gone() -> bool:
	return members.all(func(b: Variant) -> bool: return not is_instance_valid(b) or (b as Node).is_queued_for_deletion())


## A snow puff (or a gold twinkle) thrown up behind the runners.
func _puff() -> void:
	# From the sleigh's back edge (the art is seen from behind, front along the heading).
	var half := (feel.sleigh_art.get_height() * feel.sleigh_scale * 0.45) if feel.sleigh_art else 14.0
	var back := at - heading * half + Vector2(-heading.y, heading.x) * _rng.randf_range(-half * 0.6, half * 0.6)
	var side := Vector2(-heading.y, heading.x) * _rng.randf_range(-30.0, 30.0)
	_snow.append({"p": back, "v": -heading * _rng.randf_range(10.0, 40.0) + side, "life": feel.sleigh_snow_life,
			"max": feel.sleigh_snow_life, "gold": _rng.randf() < feel.sleigh_twinkle_share})


func _burst(n: int) -> void:
	for k in n:
		var d := Vector2.from_angle(TAU * k / n)
		_snow.append({"p": at, "v": d * _rng.randf_range(40.0, 90.0), "life": feel.sleigh_snow_life,
				"max": feel.sleigh_snow_life, "gold": k % 3 == 0})


func _draw() -> void:
	for s in _snow:
		var k: float = s.life / s.max
		if s.gold:
			var c := Color(1.0, 0.88, 0.4, k)
			var r := 1.0 + 2.0 * k
			draw_line(s.p - Vector2(r, 0), s.p + Vector2(r, 0), c, 1.0)
			draw_line(s.p - Vector2(0, r), s.p + Vector2(0, r), c, 1.0)
		else:
			draw_circle(s.p, 2.0 + 4.0 * (1.0 - k), Color(1, 1, 1, 0.8 * k))
			draw_circle(s.p, 1.0 + 1.5 * (1.0 - k), Color(0.85, 0.93, 1.0, k))
	if at == Vector2.INF or _gone > 0.0:
		return
	# The harness: from the sleigh through each member (last first) to the leader, with bells.
	var line := PackedVector2Array([at])
	for m in range(members.size() - 1, -1, -1):
		var b := members[m]
		if is_instance_valid(b) and not b.is_queued_for_deletion() and (b.follow_delay < 0 or b._follow_f >= b.follow_delay):
			line.append(b.global_position)
	if line.size() > 1:
		draw_polyline(line, Color(0.35, 0.15, 0.05), 3.0)
		draw_polyline(line, Color(1.0, 0.82, 0.3), 1.0)
		for p in line.slice(1):
			draw_circle(p + Vector2(0, 6), 2.0, Color(1.0, 0.85, 0.3))


func _draw_body() -> void:
	var tex := feel.sleigh_art
	if tex == null or at == Vector2.INF or _gone > 0.0:
		return
	# The art is seen from behind with its front up the screen; turn that front to the heading.
	var sz := tex.get_size() * feel.sleigh_scale
	body.draw_set_transform(at, heading.angle() + PI / 2.0, Vector2.ONE)
	body.draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false)
	body.draw_set_transform(Vector2.ZERO)


func _exit_tree() -> void:
	if is_instance_valid(body):
		body.queue_free()
