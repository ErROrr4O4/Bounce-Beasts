## The tutorial stage's coach (docs/design/onboarding.md 3.1, stage w1_t): a ghost finger shows
## the drag until the player has launched SHOTS_TO_LEARN times, and an arrow points at the
## first upgrade card the first time cards show. It never takes input; the run plays as normal.
class_name TutorialCoach
extends Control

const SHOTS_TO_LEARN := 2
const DRAG_TIME := 1.4   # seconds for one ghost drag

var run: Node   # scenes/run/run.gd
var _t := 0.0
var _picked_once := false
var _was_upgrade := false
var _hint: PanelContainer
var _text: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = run.view
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UiKit.panel(&"well"))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text = UiKit.label("", 16)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(260, 0)
	_hint.add_child(_text)
	add_child(_hint)


func _process(delta: float) -> void:
	_t += delta
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)   # above the upgrade overlay
	var upgrade: bool = run.phase == run.Phase.UPGRADE
	if upgrade:
		_text.text = "Pick a boost! It lasts the whole battle."
	elif run.phase == run.Phase.PLAYING and learning():
		_text.text = "Drag up to aim, let go to launch!"
	_hint.visible = (upgrade and not _picked_once) or (run.phase == run.Phase.PLAYING and learning())
	if run.phase == run.Phase.PLAYING and _was_upgrade:
		_picked_once = true
	_was_upgrade = upgrade
	_hint.position = Vector2((size.x - _hint.size.x) / 2.0, 70.0 if upgrade else run.launcher.y - 190.0)
	queue_redraw()


## Still showing the drag: fewer than SHOTS_TO_LEARN launches so far.
func learning() -> bool:
	return int(run.state.stats.get("shots", 0)) < SHOTS_TO_LEARN


func _draw() -> void:
	if run.phase == run.Phase.PLAYING and learning() and not run.aiming:
		# A ghost finger presses on the launcher, drags up and to the side, and lets go.
		var k := fmod(_t, DRAG_TIME + 0.4) / DRAG_TIME
		if k <= 1.0:
			var from: Vector2 = run.launcher + Vector2(0, -24)
			var to: Vector2 = from + Vector2(46, -120)
			var p := from.lerp(to, ease(k, -2.0))
			draw_line(from, p, Color(UiKit.GOLD, 0.6), 3.0)
			draw_circle(p, 11.0, Color(1, 1, 1, 0.85))
			draw_arc(p, 11.0, 0, TAU, 24, UiKit.INK, 2.0)
	elif run.phase == run.Phase.UPGRADE and not _picked_once:
		var card := Guide.find_target(run._hud as Node, "Upgrade0") if run._hud else null
		if card:
			var r := card.get_global_rect()
			var tip := Vector2(r.position.x + 16, r.get_center().y + 4.0 * sin(_t * 6.0))
			var pts := PackedVector2Array([tip, tip + Vector2(-16, -10), tip + Vector2(-16, -4),
					tip + Vector2(-30, -4), tip + Vector2(-30, 4), tip + Vector2(-16, 4), tip + Vector2(-16, 10)])
			draw_colored_polygon(pts, UiKit.GOLD)
			pts.append(pts[0])
			draw_polyline(pts, UiKit.INK, 2.0)
