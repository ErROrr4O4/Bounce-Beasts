## Visual feedback only: camera shake from decaying trauma, hit-stop and spark bursts.
## Never touches the simulation. Shake and hit-stop timers run on real time.
class_name Juice
extends Camera2D

var feel: FeelConfig
var trauma := 0.0
var _t := 0.0
var _stop_id := 0
var _fx_parent: Node


func setup(cfg: FeelConfig, center: Vector2, fx_parent: Node) -> void:
	feel = cfg
	position = center
	ignore_rotation = false
	_fx_parent = fx_parent


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Near-freeze for a moment. Only the newest call restores time, and a stop already in
## progress is not stacked.
func hit_stop(duration: float) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	_stop_id += 1
	var my_id := _stop_id
	Engine.time_scale = feel.stop_time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _stop_id:
		Engine.time_scale = 1.0


## Slow motion for a big moment (boss KO): like hit_stop but at a chosen time scale.
func slow_mo(duration: float, scale: float) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	_stop_id += 1
	var my_id := _stop_id
	Engine.time_scale = scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _stop_id:
		Engine.time_scale = 1.0


func is_stopped() -> bool:
	return Engine.time_scale < 1.0


func sparks(pos: Vector2, count: int, color: Color) -> void:
	if count <= 0 or _fx_parent == null:
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = true
	p.amount = count
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 140.0
	p.gravity = Vector2.ZERO
	p.damping_min = 200.0
	p.damping_max = 300.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 0.85, 1))
	ramp.set_color(1, Color(color, 0))
	p.color_ramp = ramp
	_fx_parent.add_child(p)
	p.finished.connect(p.queue_free)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(dt: float) -> void:
	if trauma <= 0.0:
		return
	var real_dt := dt / maxf(Engine.time_scale, 0.0001)
	trauma = maxf(trauma - feel.shake_decay * real_dt, 0.0)
	var shake := trauma * trauma * feel.shake_strength
	_t += real_dt * 30.0
	offset = Vector2(feel.shake_max_offset.x * shake * sin(_t * 1.7), feel.shake_max_offset.y * shake * sin(_t * 2.3))
	rotation = feel.shake_max_roll * shake * sin(_t * 1.1)
	if trauma == 0.0:
		offset = Vector2.ZERO
		rotation = 0.0
