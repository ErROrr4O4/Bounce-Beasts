## Plays one FxData sheet once at its pivot and frees itself at the end.
class_name FxSprite
extends Node2D

var fx: FxData
var _t := 0.0


static func spawn(parent: Node, data: FxData, at: Vector2) -> FxSprite:
	var s := FxSprite.new()
	s.fx = data
	s.position = at.round()
	parent.add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	if _t >= fx.length():
		queue_free()
	queue_redraw()


func _draw() -> void:
	var r := fx.region(int(_t * fx.fps))
	draw_texture_rect_region(fx.sheet, Rect2(-Vector2(fx.pivot), r.size), r)
