## Cometail's Star Whirl: a small swirl that pulls nearby monsters toward its centre for a
## while. The run calls pull() every physics step; bosses are too heavy to move.
class_name Vortex
extends Node2D

var radius := 48.0
var strength := 60.0
var life := 2.0
var _t := 0.0
## Monsters that shook this vortex off (control limit); it never grabs them again.
var _released := {}


static func make(pos: Vector2, r: float, pull_speed: float, duration: float) -> Vortex:
	var v := Vortex.new()
	v.position = pos
	v.radius = r
	v.strength = pull_speed
	v.life = duration
	return v


## Pulls monsters in range toward the centre; returns false once it has ended.
func pull(delta: float, monsters: Array[Enemy]) -> bool:
	_t += delta
	if _t >= life:
		return false
	for m in monsters:
		if m.is_boss or _released.has(m):
			continue
		if not m.can_control():
			_released[m] = true
			continue
		var to := position - m.position
		var d := to.length()
		if d <= radius + m.radius and d > 2.0:
			m.pull(to.limit_length(minf(strength * delta, d - 2.0)))
	return true


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var fade := clampf((life - _t) / 0.3, 0.0, 1.0) * clampf(_t / 0.15, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.25, 0.3, 0.7, 0.18 * fade))
	# Three spiral arms turning inward, plus a few star pixels.
	for k in 3:
		var base := -_t * 6.0 + k * TAU / 3.0
		for j in 6:
			var r := radius * (1.0 - j / 6.0)
			var a := base + j * 0.45
			draw_rect(Rect2(Vector2(cos(a), sin(a)) * r - Vector2(1, 1), Vector2(2, 2)),
					Color(0.75, 0.85, 1.0, fade * (0.4 + 0.6 * j / 6.0)))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.6, 0.7, 1.0, 0.5 * fade), 1.0)
