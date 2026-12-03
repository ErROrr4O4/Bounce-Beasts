## A bumper peg. Can be set burning by Ember Fox; a burning peg explodes when hit again.
class_name Peg
extends StaticBody2D

const COLOR_IDLE := Color(0.55, 0.6, 0.78)
const COLOR_BURN := Color(1.0, 0.5, 0.15)

var radius := 5.0
var burning := false
var _flash := 0.0


func setup(r: float, bounce: float) -> void:
	radius = r
	var shape := CircleShape2D.new()
	shape.radius = r
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	var mat := PhysicsMaterial.new()
	mat.bounce = bounce
	mat.friction = 0.0
	physics_material_override = mat
	collision_layer = CreatureBall.LAYER_BOARD
	collision_mask = 0
	set_process(false)


func flash() -> void:
	_flash = 0.12
	set_process(true)
	queue_redraw()


func set_burning(value: bool) -> void:
	burning = value
	queue_redraw()


func _process(delta: float) -> void:
	_flash -= delta
	if _flash <= 0.0:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var c := COLOR_BURN if burning else COLOR_IDLE
	if _flash > 0.0:
		c = Color.WHITE
	draw_circle(Vector2.ZERO, radius, c)
	if burning:
		draw_arc(Vector2.ZERO, radius + 2.0, 0.0, TAU, 16, Color(1, 0.85, 0.3, 0.8), 1.0)
