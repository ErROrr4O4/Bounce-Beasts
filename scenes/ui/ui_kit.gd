## Shared builders for out-of-run screens (hub, pre-battle, results), in the STYLE.md look.
## The project theme (assets/ui/theme.tres) covers the defaults; these add the variants.
class_name UiKit
extends RefCounted

## Wood and cream look from the owner's concepts (docs/concept/concept_02..07, STYLE.md).
const WOOD := Color("7a4128")        # panels, buttons
const WOOD_DARK := Color("4e2418")   # bars, wells, pressed
const EDGE := Color("b07444")        # light wood rim
const OUTLINE := Color("2a0e06")     # text outline, outer edge
const CREAM := Color("f3dfb5")       # cards and inner panels
const CREAM_DARK := Color("d9a877")  # card rim
const INK := Color("5a2c1c")         # text on cream
const TEXT := Color("fff4e0")
const GOLD := Color("ffd84a")
const GOLD_DARK := Color("c9902e")
const GREEN := Color("4f8a3c")       # confirm / level up
const RED := Color("b03a2e")         # pull / danger
const DANGER := RED
## The active trim: wood all year, an event's skin (holly, snow) while it runs.
static var skin: UiSkin
const ICON_DIR := "res://assets/ui/icons/"
## CreatureData.Rarity order: Common, Rare, Epic, Legendary.
const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
const RARITY_COLORS := [Color("a9bfae"), Color("5fa8f0"), Color("b07cf0"), Color("ffc93c")]


## Chunky wood box: rim, thicker bottom edge for depth, dark outer edge.
static func box(fill: Color, border: Color, width := 3, radius := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	if fill.a == 0.0:
		# Focus rings: just the border, no fill and no shadow showing through.
		sb.draw_center = false
	elif width > 0:
		sb.border_width_bottom = width + 2
		sb.shadow_color = OUTLINE
		sb.shadow_size = 2
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(6)
	return sb


## Cream card inside wood (roster cards, shop items, quest lists).
static func card() -> StyleBoxFlat:
	return box(CREAM, CREAM_DARK, 3, 4)


static func icon(name: String) -> Texture2D:
	return load(ICON_DIR + name + ".png")


## A label with the theme outline; size from GameData.FONT_SIZES.
static func label(text: String, size := 16, color := TEXT, outline := 3) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Big title text: gold, thick outline, drop shadow.
static func title(text: String, size := 33) -> Label:
	var l := label(text, size, GOLD, 10)
	l.add_theme_color_override("font_shadow_color", Color(OUTLINE, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Button in a fill colour: "primary" (gold, the one main action), "danger", or a custom colour.
static func button(text: String, height := 48.0, fill := WOOD, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	var border := fill.lightened(0.35) if fill != WOOD else EDGE
	b.add_theme_stylebox_override("normal", box(fill, border, 3, 6))
	b.add_theme_stylebox_override("hover", box(fill.lightened(0.1), border.lightened(0.2), 3, 6))
	var pressed := box(fill.darkened(0.2), border, 3, 6)
	pressed.content_margin_top = 7
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOLD, 3, 6))
	return b


static func primary(text: String, height := 60.0) -> Button:
	var b := button(text, height, GOLD_DARK, 33)
	style_primary(b)
	return b


## Gold "main action" look for an existing button (e.g. one placed in a .tscn).
static func style_primary(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 33)
	b.add_theme_stylebox_override("normal", box(Color("e0a92e"), GOLD, 3, 8))
	b.add_theme_stylebox_override("hover", box(Color("efbb3c"), Color("fff3a6"), 3, 8))
	var pressed := box(Color("b8861f"), GOLD, 3, 8)
	pressed.content_margin_top = 7
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, Color("fff3a6"), 3, 8))


## A texture shown at a whole-number scale (pixel art stays crisp).
static func pic(tex: Texture2D, scale := 2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tex:
		r.custom_minimum_size = Vector2(tex.get_size()) * scale
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A world's floor for a rect of any height: the painted art from the top at 1:1, and the
## floor colour below it on screens taller than the art (20:9 phones).
static func floor(parent: Control, biome: BiomeData, rect: Rect2, tint := Color.WHITE) -> void:
	var base := ColorRect.new()
	base.color = biome.floor * tint
	base.position = rect.position
	base.size = rect.size
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(base)
	if biome.background:
		var art := TextureRect.new()
		art.texture = biome.background
		art.stretch_mode = TextureRect.STRETCH_KEEP
		art.position = rect.position
		art.size = Vector2(rect.size.x, minf(rect.size.y, biome.background.get_height()))
		art.clip_contents = true
		art.modulate = tint
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(art)


## A short message that fades out (e.g. "Coming soon" on a locked stage).
static func toast(parent: Control, text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(WOOD_DARK, 0.95), EDGE, 3, 6))
	var l := label(text, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(260, 0)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.position = Vector2((360 - 280) / 2.0, 250)
	p.z_index = 50
	var tw := p.create_tween().set_ignore_time_scale(true)
	tw.tween_interval(1.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


## Currency counter: icon, number, optional "+" (static: no border press look, per mobile-meta-ui).
static func chip(icon_name: String, text: String, w := 108.0) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(w, 28)
	p.size = Vector2(w, 28)
	p.add_theme_stylebox_override("panel", box(WOOD_DARK, OUTLINE, 2, 8))
	var ic := pic(icon(icon_name), 1)
	ic.size = Vector2(24, 24)
	ic.position = Vector2(2, 2)
	p.add_child(ic)
	var l := label(text, 16)
	l.name = "Value"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.position = Vector2(26, 2)
	l.size = Vector2(w - 32, 22)
	p.add_child(l)
	return p


## Title on a ribbon (event or skin colour), e.g. a page or banner name.
static func ribbon(text: String, w := 220.0) -> Control:
	var p := Panel.new()
	p.size = Vector2(w, 34)
	p.custom_minimum_size = p.size
	var col := skin.ribbon if skin else RED
	p.add_theme_stylebox_override("panel", box(col, col.darkened(0.35), 3, 4))
	var l := label(text, 22, TEXT, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(w, 32)
	l.position.y = 1
	p.add_child(l)
	return p


## Adds the active skin's trim (holly corners, snow cap) on top of a framed control.
static func trim(target: Control) -> void:
	if skin == null or (skin.corners == "none" and not skin.snow):
		return
	var t := _Trim.new()
	t.skin = skin
	t.name = "Trim"
	target.add_child(t)


## Holly sprigs on the top corners and a snow cap along the top edge, drawn in pixels.
class _Trim extends Control:
	var skin: UiSkin

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		z_index = 1

	func _draw() -> void:
		var w := size.x
		if skin.snow:
			var x := 4.0
			var i := 0
			while x < w - 4.0:
				var h := 3.0 + float((i * 7) % 3)
				draw_rect(Rect2(x, -2, 6, h), Color("f4f7ff"))
				draw_rect(Rect2(x, -2 + h, 6, 1), Color("b9c6dc"))
				x += 6.0
				i += 1
		if skin.corners == "holly":
			for at in [Vector2(-4, -8), Vector2(w - 24, -8)]:
				_holly(at)

	## Two leaves and three berries in 2x2 "pixels" (26x18 px) so it reads at phone size.
	func _holly(o: Vector2) -> void:
		var px := func(x: int, y: int, w: int, h: int, c: Color) -> void:
			draw_rect(Rect2(o + Vector2(x, y) * 2.0, Vector2(w, h) * 2.0), c)
		for lx in [0, 7]:
			px.call(lx, 3, 7, 5, UiKit.OUTLINE)
			px.call(lx + 1, 4, 5, 3, skin.leaf)
			px.call(lx + 1, 6, 5, 1, skin.leaf_dark)
		for b in [Vector2i(4, 0), Vector2i(7, 0), Vector2i(5, 3)]:
			px.call(b.x, b.y, 3, 3, UiKit.OUTLINE)
			px.call(b.x, b.y, 2, 2, skin.berry)
			px.call(b.x, b.y, 1, 1, Color("ffb0a0"))
