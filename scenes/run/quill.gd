## A thorn fired by Thornhog's Quill Burst: flies straight, hits the first monster it touches
## once, and vanishes off the arena. The run moves and resolves quills (step()).
class_name Quill
extends Node2D

var velocity := Vector2.ZERO
var damage := 1
var radius := 3.0
var done := false


static func make(pos: Vector2, vel: Vector2, dmg: int) -> Quill:
	var q := Quill.new()
	q.position = pos
	q.velocity = vel
	q.damage = dmg
	q.rotation = vel.angle()
	return q


## Moves; returns the monster hit this step (or null). The caller damages it and frees the quill.
func step(delta: float, monsters: Array[Enemy], bounds: Rect2) -> Enemy:
	position += velocity * delta
	if not bounds.grow(8.0).has_point(position):
		done = true
		return null
	for m in monsters:
		if m.position.distance_to(position) <= m.radius + radius:
			done = true
			return m
	return null


func _draw() -> void:
	# A short green thorn with a dark outline, pointing along its flight.
	draw_line(Vector2(-6, 0), Vector2(5, 0), Color(0.15, 0.08, 0.09), 4.0)
	draw_line(Vector2(-5, 0), Vector2(4, 0), Color(0.45, 0.75, 0.3), 2.0)
	draw_rect(Rect2(4, -1, 2, 2), Color(0.95, 0.95, 0.8))
