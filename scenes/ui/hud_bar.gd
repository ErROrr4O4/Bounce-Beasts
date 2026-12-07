## A wood-framed bar from the battle UI concept (concept_11): a round badge on the left (a word
## like "HP" or an icon), a dark red track, a fill with a light top edge, and an optional arrow
## tip on the right. Drawn in code at whole pixels; set `value` (0..1) to move it.
class_name HudBar
extends Control

var value := 1.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var fill := UiKit.GREEN
var track := Color("8c2f25")
var badge_text := ""
var badge_icon: Texture2D
var arrow := false
var text := "":
	set(v):
		text = v
		queue_redraw()

const BADGE := 22.0


static func make(w: float, fill_color: Color, badge: String = "", icon: Texture2D = null, tip := false) -> HudBar:
	var b := HudBar.new()
	b.size = Vector2(w, BADGE)
	b.custom_minimum_size = b.size
	b.fill = fill_color
	b.badge_text = badge
	b.badge_icon = icon
	b.arrow = tip
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _draw() -> void:
	var h := size.y
	var x0 := BADGE * 0.6
	var tip := h * 0.5 if arrow else 0.0
	var body := Rect2(x0, 3, size.x - x0 - tip, h - 6)
	# Frame: outline, wood, then the track inside.
	_shape(body.grow(2), tip, UiKit.tint(UiKit.OUTLINE))
	_shape(body.grow(1), tip, UiKit.tint(UiKit.EDGE))
	_shape(body, tip, UiKit.tint(UiKit.WOOD_DARK))
	var inner := body.grow(-2)
	draw_rect(inner, UiKit.theme.well_fill if UiKit.theme else track)
	var fw := roundf(inner.size.x * value)
	var fill := UiKit.tint(self.fill)
	if fw > 0.0:
		draw_rect(Rect2(inner.position, Vector2(fw, inner.size.y)), fill)
		draw_rect(Rect2(inner.position, Vector2(fw, 2)), fill.lightened(0.35))
	if text != "":
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(inner.position.x, inner.end.y - 2), text, HORIZONTAL_ALIGNMENT_CENTER,
				inner.size.x, 11, 3, UiKit.tint(UiKit.OUTLINE))
		draw_string(font, Vector2(inner.position.x, inner.end.y - 2), text, HORIZONTAL_ALIGNMENT_CENTER,
				inner.size.x, 11, UiKit.tint(UiKit.TEXT))
	# Round badge on the left.
	var c := Vector2(BADGE / 2.0, h / 2.0)
	draw_circle(c, BADGE / 2.0, UiKit.tint(UiKit.OUTLINE))
	draw_circle(c, BADGE / 2.0 - 2.0, UiKit.tint(UiKit.EDGE))
	draw_circle(c, BADGE / 2.0 - 4.0, UiKit.tint(UiKit.WOOD_DARK))
	if badge_icon:
		var s := badge_icon.get_size()
		draw_texture(badge_icon, (c - s / 2.0).round())
	elif badge_text != "":
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(0, c.y + 4), badge_text, HORIZONTAL_ALIGNMENT_CENTER, BADGE, 11, 3, UiKit.tint(UiKit.OUTLINE))
		draw_string(font, Vector2(0, c.y + 4), badge_text, HORIZONTAL_ALIGNMENT_CENTER, BADGE, 11, UiKit.tint(UiKit.GOLD))


## A bar body, with an arrow point on the right when tip > 0.
func _shape(r: Rect2, tip: float, color: Color) -> void:
	if tip <= 0.0:
		draw_rect(r, color)
		return
	draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y),
			Vector2(r.end.x + tip, r.get_center().y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]), color)
