## A launched creature. Greybox: a coloured circle with the creature's initial.
class_name CreatureBall
extends RigidBody2D

signal hit(ball: CreatureBall, body: Node)
signal finished(ball: CreatureBall)

const LAYER_CREATURE := 1
const LAYER_BOARD := 2

var creature: CreatureData
var radius := 11.0
## Damage multiplier; split slimes hit softer.
var damage_scale := 1.0
var is_split_child := false
var has_split := false
var bottom_y := 700.0
var stall_speed := 20.0
var stall_time := 1.5
var timeout := 12.0
var max_speed := 1100.0

var _age := 0.0
var _stall := 0.0
var _flash := 0.0
var _done := false


func setup(c: CreatureData, r: float, bounce: float, cfg: RunConfig, bottom: float) -> void:
	creature = c
	radius = r
	bottom_y = bottom
	stall_speed = cfg.stall_speed
	stall_time = cfg.stall_time
	timeout = cfg.shot_timeout
	gravity_scale = cfg.gravity_scale
	var shape := CircleShape2D.new()
	shape.radius = r
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	var mat := PhysicsMaterial.new()
	mat.bounce = clampf(bounce, 0.0, 1.0)
	mat.friction = 0.0
	physics_material_override = mat
	mass = c.mass
	lock_rotation = true
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	collision_layer = LAYER_CREATURE
	collision_mask = LAYER_BOARD
	body_entered.connect(func(b: Node) -> void: hit.emit(self, b))


func flash() -> void:
	_flash = 0.1
	queue_redraw()


func finish() -> void:
	if _done:
		return
	_done = true
	finished.emit(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	var speed := linear_velocity.length()
	_stall = _stall + delta if speed < stall_speed else 0.0
	if speed > max_speed:
		linear_velocity = linear_velocity.limit_length(max_speed)
	if global_position.y > bottom_y or _stall > stall_time or _age > timeout:
		finish()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		queue_redraw()


func _draw() -> void:
	var c := creature.placeholder_color if creature else Color.WHITE
	draw_circle(Vector2.ZERO, radius, Color.WHITE if _flash > 0.0 else c)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(0.1, 0.08, 0.15), 1.5)
	if creature:
		var fs := int(radius * 1.1)
		draw_string(ThemeDB.fallback_font, Vector2(-fs * 0.3, fs * 0.35),
				creature.display_name.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0.08, 0.15))
