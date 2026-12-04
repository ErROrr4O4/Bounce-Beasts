## A beast's rarity as its name on a coloured plate (no stars; owner 2026-12-04). Each tier has
## its own look (STYLE.md "Rarity look"): Common plain grey; Rare blue with a soft glow; Epic
## purple with a glow and a light sheen sweeping across; Legendary glowing gold with a brighter
## sweep and twinkles around it. Effects stay behind and around the text, never over it.
class_name RarityBadge
extends Control

const NAMES := UiKit.RARITY_NAMES
const COLORS := UiKit.RARITY_COLORS

var rarity := 0
var t := 0.0
var _label: Label


static func make(r: int, w := 72.0, font := 11) -> RarityBadge:
	var b := RarityBadge.new()
	b.name = "Rarity"
	b.rarity = clampi(r, 0, NAMES.size() - 1)
	b.size = Vector2(w, font + 6)
	b.custom_minimum_size = b.size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b._label = UiKit.label(NAMES[b.rarity].to_upper(), font, UiKit.TEXT, 3)
	b._label.name = "Name"
	b._label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b._label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b._label.add_theme_color_override("font_outline_color", b.color().darkened(0.7))
	b._label.size = b.size
	b._label.position = Vector2(0, -1)
	b.add_child(b._label)
	return b


func color() -> Color:
	return COLORS[rarity]


## Tier effects: 0 none, 1 glow, 2 glow + sheen, 3 glow + bright sheen + twinkles.
func has_glow() -> bool:
	return rarity >= 1


func has_sheen() -> bool:
	return rarity >= 2


func has_twinkles() -> bool:
	return rarity >= 3


func _process(delta: float) -> void:
	if rarity > 0:
		t += delta
		queue_redraw()


func _draw() -> void:
	var c := color()
	var r := Rect2(Vector2.ZERO, size)
	if has_glow():
		# Pulsing halo: a few soft rings outside the plate.
		var pulse := 0.5 + 0.5 * sin(t * (2.0 + rarity))
		var strength := 0.12 + 0.06 * rarity
		for i in range(3, 0, -1):
			_round_rect(r.grow(i * 1.5), Color(c.lightened(0.3), strength * (0.6 + 0.4 * pulse) / i))
	_round_rect(r, c.darkened(0.55))           # outline
	_round_rect(r.grow(-1), c.darkened(0.15))   # plate
	draw_rect(Rect2(2, 1, size.x - 4, 2), c.lightened(0.35))  # top light
	if has_sheen():
		# A slanted band of light sweeps across every couple of seconds.
		var period := 2.4 if rarity == 2 else 1.6
		var x := fposmod(t, period) / period * (size.x + 30.0) - 15.0
		var a := 0.35 if rarity == 2 else 0.6
		var pts := PackedVector2Array([Vector2(x, 1), Vector2(x + 6, 1), Vector2(x + 2, size.y - 1), Vector2(x - 4, size.y - 1)])
		var clipped := Geometry2D.intersect_polygons(pts, PackedVector2Array([Vector2(1, 1), Vector2(size.x - 1, 1), Vector2(size.x - 1, size.y - 1), Vector2(1, size.y - 1)]))
		for poly in clipped:
			draw_colored_polygon(poly, Color(1, 1, 1, a))
	if has_twinkles():
		for i in 3:
			var ph := fposmod(t * 1.3 + i * 0.37, 1.0)
			if ph < 0.5:
				var s := 1.0 if ph < 0.15 or ph > 0.35 else 2.0
				var p: Vector2 = [Vector2(-2, -2), Vector2(size.x + 1, size.y * 0.3), Vector2(size.x * 0.6, size.y + 1)][i]
				draw_rect(Rect2(p - Vector2(s, 0), Vector2(s * 2 + 1, 1)), Color("fff7c8"))
				draw_rect(Rect2(p - Vector2(0, s), Vector2(1, s * 2 + 1)), Color("fff7c8"))


func _round_rect(r: Rect2, c: Color) -> void:
	# Pixel rounded corners: inset the top and bottom rows by 1 px.
	draw_rect(Rect2(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), c)
	draw_rect(Rect2(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), c)
