## Plays a GuideData over a screen (docs/design/onboarding.md 3.3): the screen dims around one
## target button, an arrow bobs toward it and one line says what to do. Only the hole lets taps
## through, so the target is the one thing that works. Back, or a target that does not show up
## within MISSING_LIMIT seconds, ends the guide, so it can never trap the player.
class_name Guide
extends Control

signal finished

const DIM := Color(0.02, 0.03, 0.08, 0.72)
const PAD := 4.0
const MISSING_LIMIT := 4.0

var host: Control
var data: GuideData
var step := -1
var _shades: Array[ColorRect] = []
var _arrow: Control
var _box: PanelContainer
var _text: Label
var _target: Control
var _missing := 0.0
var _hooked := {}   # instance id -> the step it was hooked for
var _t := 0.0


static func play(host_node: Control, guide: GuideData) -> Guide:
	var g := Guide.new()
	g.host = host_node
	g.data = guide
	g.name = "Guide"
	host_node.add_child(g)
	return g


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 90
	for i in 4:
		var r := ColorRect.new()
		r.color = DIM
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		r.gui_input.connect(_on_shade_input)
		add_child(r)
		_shades.append(r)
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(_draw_arrow)
	_arrow.size = Vector2(28, 30)
	add_child(_arrow)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UiKit.panel(&"well"))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text = UiKit.label("", 16)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(280, 0)
	_box.add_child(_text)
	add_child(_box)
	_next()


func _next() -> void:
	step += 1
	_target = null
	_missing = 0.0
	if step >= data.steps.size():
		end()
		return
	_text.text = String(data.steps[step].get("text", ""))
	if String(data.steps[step].get("target", "")) == "":
		_text.text += "\n(tap to continue)"


## Ends the guide (finished or skipped); either way it is saved as seen.
func end() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)   # screens pushed later must stay under the guide
	if step < 0 or step >= data.steps.size():
		return
	var want := String(data.steps[step].get("target", ""))
	if want == "":
		_place_hole(Rect2())
		return
	if _target == null or not is_instance_valid(_target) or not _target.is_visible_in_tree():
		_target = find_target(host, want)
		if _target and not _hooked.has(_target.get_instance_id()):
			_hooked[_target.get_instance_id()] = step
			if _target is BaseButton:
				(_target as BaseButton).pressed.connect(_on_target_pressed.bind(step))
			else:
				_target.gui_input.connect(_on_target_input.bind(step))
	if _target == null:
		_missing += delta
		_place_hole(Rect2())
		if _missing > MISSING_LIMIT:
			end()
		return
	_missing = 0.0
	_place_hole(_target.get_global_rect().grow(PAD))


## The node a step points at: a visible node named `path` under `root`, or for "A/B" a node
## named B under a node named A.
static func find_target(root: Node, path: String) -> Control:
	var node: Node = root
	for part in path.split("/"):
		node = _visible_child(node, part)
		if node == null:
			return null
	return node as Control


static func _visible_child(root: Node, n: String) -> Node:
	for c in root.find_children(n, "", true, false):
		if c is Control and (c as Control).is_visible_in_tree():
			return c
	return null


## Dims everything but `hole` (an empty hole dims the whole screen) and points the arrow at it.
func _place_hole(hole: Rect2) -> void:
	var full := Rect2(Vector2.ZERO, get_viewport_rect().size)
	if hole.size == Vector2.ZERO:
		_shades[0].position = Vector2.ZERO
		_shades[0].size = full.size
		for i in range(1, 4):
			_shades[i].size = Vector2.ZERO
		_arrow.visible = false
		_box.position = Vector2((full.size.x - _box.size.x) / 2.0, full.size.y * 0.42)
		return
	hole = hole.intersection(full)
	_shades[0].position = Vector2.ZERO
	_shades[0].size = Vector2(full.size.x, hole.position.y)
	_shades[1].position = Vector2(0, hole.end.y)
	_shades[1].size = Vector2(full.size.x, full.size.y - hole.end.y)
	_shades[2].position = Vector2(0, hole.position.y)
	_shades[2].size = Vector2(hole.position.x, hole.size.y)
	_shades[3].position = Vector2(hole.end.x, hole.position.y)
	_shades[3].size = Vector2(full.size.x - hole.end.x, hole.size.y)
	# Arrow and text above the hole, or below it when the hole is in the top half.
	var above := hole.get_center().y > full.size.y * 0.5
	var bob := 4.0 * sin(_t * 6.0)
	_arrow.visible = true
	_arrow.rotation = 0.0 if above else PI
	_arrow.pivot_offset = _arrow.size / 2.0
	var ax := hole.get_center().x - _arrow.size.x / 2.0
	if above:
		_arrow.position = Vector2(ax, hole.position.y - _arrow.size.y - 4 + bob)
		_box.position = Vector2((full.size.x - _box.size.x) / 2.0, _arrow.position.y - _box.size.y - 6)
	else:
		_arrow.position = Vector2(ax, hole.end.y + 4 - bob)
		_box.position = Vector2((full.size.x - _box.size.x) / 2.0, _arrow.position.y + _arrow.size.y + 6)
	_box.position.y = clampf(_box.position.y, 8, full.size.y - _box.size.y - 8)


## A chunky gold arrow pointing down, outlined in ink (STYLE.md).
func _draw_arrow() -> void:
	var w := _arrow.size.x
	var h := _arrow.size.y
	var pts := PackedVector2Array([Vector2(w * 0.3, 0), Vector2(w * 0.7, 0), Vector2(w * 0.7, h * 0.45),
			Vector2(w, h * 0.45), Vector2(w * 0.5, h), Vector2(0, h * 0.45), Vector2(w * 0.3, h * 0.45)])
	_arrow.draw_colored_polygon(pts, UiKit.GOLD)
	pts.append(pts[0])
	_arrow.draw_polyline(pts, UiKit.INK, 2.0)


func _on_target_pressed(at: int) -> void:
	if at == step:
		_next.call_deferred()


func _on_target_input(e: InputEvent, at: int) -> void:
	if at == step and e is InputEventMouseButton and not e.pressed:
		_next.call_deferred()


func _on_shade_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed and String(data.steps[step].get("target", "")) == "":
		_next()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		end()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		end()
