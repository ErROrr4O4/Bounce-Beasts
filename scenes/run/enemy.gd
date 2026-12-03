## A static enemy on the board. Creatures bounce off it and damage it.
class_name Enemy
extends StaticBody2D

signal died(enemy: Enemy)

var hp := 10
var max_hp := 10
var attack := 3
var radius := 16.0
var is_boss := false
var dead := false
var _flash := 0.0


func setup(health: int, atk: int, r: float, boss: bool) -> void:
	hp = health
	max_hp = health
	attack = atk
	radius = r
	is_boss = boss
	var shape := CircleShape2D.new()
	shape.radius = r
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.0  # creature bounciness decides; Godot adds both sides
	mat.friction = 0.0
	physics_material_override = mat
	collision_layer = CreatureBall.LAYER_BOARD
	collision_mask = 0


## Returns true if this hit killed it.
func take_damage(amount: int) -> bool:
	if dead:
		return false
	hp = maxi(0, hp - amount)
	_flash = 0.12
	queue_redraw()
	if hp == 0:
		dead = true
		set_deferred("collision_layer", 0)
		died.emit(self)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.4, 1.4), 0.08)
		tw.tween_property(self, "scale", Vector2.ZERO, 0.15)
		tw.tween_callback(queue_free)
	return dead


## Small lunge when it attacks the player.
func play_attack() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.25, 1.25), 0.1)
	tw.tween_property(self, "scale", Vector2.ONE, 0.15)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		queue_redraw()


func _draw() -> void:
	var body := Color(0.55, 0.2, 0.6) if is_boss else Color(0.85, 0.25, 0.3)
	draw_circle(Vector2.ZERO, radius, Color.WHITE if _flash > 0.0 else body)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0.1, 0.05, 0.1), 2.0)
	var eye := radius * 0.18
	draw_circle(Vector2(-radius * 0.35, -radius * 0.15), eye, Color.WHITE)
	draw_circle(Vector2(radius * 0.35, -radius * 0.15), eye, Color.WHITE)
	# HP bar
	var w := radius * 2.0
	var y := radius + 4.0
	draw_rect(Rect2(-w / 2, y, w, 4), Color(0.1, 0.05, 0.1))
	draw_rect(Rect2(-w / 2, y, w * float(hp) / max_hp, 4), Color(0.4, 0.95, 0.45))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-w / 2, y + 14), str(hp), HORIZONTAL_ALIGNMENT_CENTER, w, 10, Color.WHITE)
	draw_string(font, Vector2(-w / 2, -radius - 4), "ATK %d" % attack, HORIZONTAL_ALIGNMENT_CENTER, w, 9,
			Color(1, 0.8, 0.8))
