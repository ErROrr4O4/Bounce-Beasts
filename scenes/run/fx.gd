## Short-lived greybox effects: expanding rings and zap lines. Frees itself.
class_name Fx
extends Node2D

enum Kind { RING, LINE }

var kind := Kind.RING
var color := Color.WHITE
var radius := 40.0
var to := Vector2.ZERO
var life := 0.25
var _t := 0.0


static func ring(parent: Node, pos: Vector2, r: float, c: Color, duration := 0.25) -> void:
	var f := Fx.new()
	f.kind = Kind.RING
	f.position = pos
	f.radius = r
	f.color = c
	f.life = duration
	parent.add_child(f)


static func line(parent: Node, from: Vector2, target: Vector2, c: Color, duration := 0.15) -> void:
	var f := Fx.new()
	f.kind = Kind.LINE
	f.position = from
	f.to = target - from
	f.color = c
	f.life = duration
	parent.add_child(f)


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / life, 0.0, 1.0)
	var c := Color(color, 1.0 - k)
	if kind == Kind.RING:
		draw_circle(Vector2.ZERO, radius * (0.3 + 0.7 * k), Color(c, 0.25 * (1.0 - k)))
		draw_arc(Vector2.ZERO, radius * (0.3 + 0.7 * k), 0.0, TAU, 32, c, 2.0)
	else:
		# Jagged bolt between the two points.
		var pts := PackedVector2Array([Vector2.ZERO])
		var n := 6
		for i in range(1, n):
			var p := to * (float(i) / n)
			pts.append(p + to.orthogonal().normalized() * randf_range(-6.0, 6.0))
		pts.append(to)
		draw_polyline(pts, c, 2.0)
