## The Heart's ward: the barrier monsters must not cross, an arc over the core shaped like a
## parenthesis lying on its side (owner, 2026-12-07). Highest (peak_y) above the core at cx,
## curving down to edge_y at the side walls. Pure maths: the run draws it, monsters leak past
## it, beasts bounce off it. Numbers come from RunConfig (Layout).
class_name Ward
extends RefCounted

var cx := 0.0
var half_w := 1.0
var peak_y := 0.0
var edge_y := 0.0


static func make(arena: Rect2, peak: float, edge: float) -> Ward:
	var w := Ward.new()
	w.cx = arena.get_center().x
	w.half_w = maxf(arena.size.x / 2.0, 1.0)
	w.peak_y = peak
	w.edge_y = edge
	return w


## The ward's height at x: a half-ellipse, flat on top, turning steeply down at the walls.
func y_at(x: float) -> float:
	var u := clampf((x - cx) / half_w, -1.0, 1.0)
	return edge_y - (edge_y - peak_y) * sqrt(1.0 - u * u)


## True once a point is on or past the ward (below the arc).
func crossed(p: Vector2) -> bool:
	return p.y >= y_at(p.x)


## Unit normal at x, pointing up and away from the core (the side a beast bounces back to).
func normal_at(x: float) -> Vector2:
	var u := clampf((x - cx) / half_w, -0.98, 0.98)
	var h := edge_y - peak_y
	# dy/dx of y_at: h * u / (half_w * sqrt(1 - u^2)).
	var slope := h * u / (half_w * sqrt(1.0 - u * u))
	return Vector2(slope, -1.0).normalized()


## Points along the arc for drawing, raised by lift pixels (negative lowers it).
func points(steps := 48, lift := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var x := cx - half_w + 2.0 * half_w * i / steps
		pts.append(Vector2(x, y_at(x) - lift))
	return pts
