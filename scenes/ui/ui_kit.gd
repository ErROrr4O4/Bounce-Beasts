## Shared builders for menus and overlays (pause, results), in the STYLE.md look.
## The project theme (assets/ui/theme.tres) covers the defaults; these add the variants.
class_name UiKit
extends RefCounted

## Wood and cream look from the owner's concepts (docs/concept/concept_02..07, STYLE.md).
const WOOD := Color("7a4128")        # panels, buttons
const WOOD_DARK := Color("4e2418")   # bars, wells, pressed
const EDGE := Color("b07444")        # light wood rim
const WOOD_LIGHT := Color("c99a62")  # selected tab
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
## The active world's UI look (docs/design/world_look.md §1); null = the wood look. The colour
## constants above are role keys: tint() turns them into the theme's colours.
static var theme: WorldTheme
const ICON_DIR := "res://assets/ui/icons/"
const BUTTON_DIR := "res://assets/ui/buttons/"
const PANEL_DIR := "res://assets/ui/panels/"
## CreatureData.Rarity order: Common, Rare, Epic, Legendary.
const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
const RARITY_COLORS := [Color("a9bfae"), Color("5fa8f0"), Color("b07cf0"), Color("ffc93c")]


## Sets the world's UI look for every screen built from now on; null restores wood.
static func use(t: WorldTheme) -> void:
	theme = t


## The active theme's colour for a role constant (WOOD, GOLD, RED, OUTLINE, ...); any other
## colour (a creature's, a rarity's) comes back unchanged, and so does everything without a theme.
## Alpha is kept, so Color(UiKit.OUTLINE, 0.7) stays 70 %.
static func tint(c: Color) -> Color:
	if theme == null:
		return c
	var opaque := Color(c, 1.0)
	var out := c
	match opaque:
		WOOD: out = theme.neutral
		WOOD_DARK: out = theme.well_fill
		WOOD_LIGHT, EDGE: out = theme.rim_light
		GOLD: out = theme.accent
		GOLD_DARK: out = theme.main
		GREEN: out = theme.good
		RED: out = theme.bad
		OUTLINE: out = theme.panel_edge
		TEXT: out = theme.text
		CREAM, CREAM_DARK: out = theme.card_fill
		INK: out = theme.card_text
	return Color(out, c.a * out.a)


## A damage or HP number: one decimal under 10 (no trailing .0), else rounded.
static func num(x: float) -> String:
	if absf(x) < 10.0:
		var s := "%.1f" % x
		return s.trim_suffix(".0")
	return str(roundi(x))


## Chunky wood box: rim, thicker bottom edge for depth, dark outer edge.
static func box(fill: Color, border: Color, width := 3, radius := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	fill = tint(fill)
	border = tint(border)
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	if fill.a == 0.0:
		# Focus rings: just the border, no fill and no shadow showing through.
		sb.draw_center = false
	elif width > 0:
		sb.border_width_bottom = width + 2
		sb.shadow_color = tint(OUTLINE)
		sb.shadow_size = 2
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(6)
	return sb


## Cream card inside wood (roster cards, shop items, quest lists): the painted parchment card.
static func card() -> StyleBox:
	return panel(&"cream")


## Painted panel art (assets/ui/panels/, PixelLab) as a 9-slice: wood (window board, its planks
## tiled), cream (parchment card), ribbon (red title plate), well (dark inset for counters and
## the battle HUD). Content margins match the old flat boxes so layouts don't move.
static func panel(kind: StringName) -> StyleBox:
	if theme:
		return _theme_panel(kind)
	var sb := StyleBoxTexture.new()
	var path := PANEL_DIR + String(kind) + ".png"
	sb.texture = load(path)
	var m: int = {&"wood": 7, &"cream": 6, &"ribbon": 4, &"well": 7}.get(kind, 6)
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	if kind == &"wood":
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.set_content_margin_all(6)
	return sb


## A panel in the world's look: its fill, an ember rim and a soft outer glow.
static func _theme_panel(kind: StringName) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = {&"wood": theme.panel_fill, &"well": theme.well_fill, &"cream": theme.card_fill,
			&"ribbon": theme.ribbon_fill}.get(kind, theme.panel_fill)
	sb.border_color = theme.panel_rim if kind != &"well" else theme.panel_rim.darkened(0.45)
	sb.set_border_width_all(2 if kind != &"cream" else 1)
	sb.set_corner_radius_all(3)
	if kind == &"wood":
		sb.shadow_color = theme.panel_glow
		sb.shadow_size = 6
	sb.set_content_margin_all(6)
	return sb


static func icon(name: String) -> Texture2D:
	return load(ICON_DIR + name + ".png")


## An icon shown about px pixels wide at a whole-number scale: 32 px PixelLab icons at 1x,
## older 16 px code-drawn ones doubled, so both stay crisp.
static func icon_pic(name: String, px := 32) -> TextureRect:
	var tex := icon(name)
	var r := pic(tex, maxi(1, px / maxi(1, tex.get_width())) if tex else 1)
	r.size = Vector2(px, px)
	return r


## A label with the theme outline; size from GameData.FONT_SIZES.
static func label(text: String, size := 16, color := TEXT, outline := 3) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", tint(color))
	l.add_theme_constant_override("outline_size", outline)
	if theme:
		l.add_theme_color_override("font_outline_color", theme.panel_edge)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Big title text: gold, thick outline, drop shadow.
static func title(text: String, size := 33) -> Label:
	var l := label(text, size, GOLD, 10)
	l.add_theme_color_override("font_shadow_color", tint(Color(OUTLINE, 0.8)))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Button in a fill colour: "primary" (gold, the one main action), "danger", or a custom colour.
## Wood, gold, green and red buttons use the painted plates (plate()); other colours a flat box.
static func button(text: String, height := 48.0, fill := WOOD, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	if theme:
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(st, theme.text)
		b.add_theme_color_override("font_outline_color", theme.panel_edge)
	if plate(fill) != null:
		_style_plate(b, fill)
		return b
	var border := fill.lightened(0.35) if fill != WOOD else EDGE
	fill = tint(fill)
	b.add_theme_stylebox_override("normal", box(fill, border, 3, 6))
	b.add_theme_stylebox_override("hover", box(fill.lightened(0.1), border.lightened(0.2), 3, 6))
	var pressed := box(fill.darkened(0.2), border, 3, 6)
	pressed.content_margin_top = 7
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, tint(GOLD), 3, 6))
	return b


static func primary(text: String, height := 60.0) -> Button:
	var b := button(text, height, GOLD_DARK, 33)
	style_primary(b)
	return b


## Gold "main action" look for an existing button (e.g. one placed in a .tscn).
static func style_primary(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 33)
	_style_plate(b, GOLD)


## The painted button plate for a UI colour (assets/ui/buttons/, PixelLab), drawn as a 9-slice
## so any size keeps its rim, corners and bottom bevel; null for colours without a plate.
## state: normal, hover, pressed or disabled.
static func plate(fill: Color, state := &"normal") -> StyleBox:
	if theme:
		return _theme_plate(fill, state)
	var kind := ""
	if fill == WOOD or fill == WOOD_DARK:
		kind = "wood"
	elif fill == WOOD_LIGHT:
		kind = "wood_light"
	elif fill == GOLD or fill == GOLD_DARK:
		kind = "gold"
	elif fill == GREEN:
		kind = "green"
	elif fill == RED:
		kind = "red"
	if kind == "":
		return null
	return plate_tex(load(BUTTON_DIR + kind + ".png"), state)


## A button plate in the world's look for a role colour (null for other colours): its role
## fill, a light rim, a darker bottom bevel; same margins as the painted plates.
static func _theme_plate(fill: Color, state: StringName) -> StyleBoxFlat:
	var f: Color
	match fill:
		WOOD, WOOD_DARK, WOOD_LIGHT: f = theme.neutral
		GOLD, GOLD_DARK: f = theme.main
		GREEN: f = theme.good
		RED: f = theme.bad
		_: return null
	var sb := StyleBoxFlat.new()
	sb.bg_color = f
	sb.border_color = f.lightened(0.4) if f != theme.neutral else theme.panel_rim.darkened(0.25)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(3)
	sb.shadow_color = theme.panel_edge
	sb.shadow_size = 1
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 8
	match state:
		&"hover":
			sb.bg_color = f.lightened(0.12)
			sb.shadow_color = theme.panel_glow
			sb.shadow_size = 4
		&"pressed":
			sb.bg_color = f.darkened(0.2)
			sb.border_width_bottom = 2
			sb.content_margin_top = 6
			sb.content_margin_bottom = 5
		&"disabled":
			sb.bg_color = Color(f.darkened(0.4), 0.85)
	return sb


## A painted plate (any 9-sliceable button art, 8 px rim, 11 px bottom bevel) in a button state.
static func plate_tex(tex: Texture2D, state := &"normal") -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 8
	sb.texture_margin_right = 8
	sb.texture_margin_top = 8
	sb.texture_margin_bottom = 11
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 8
	match state:
		&"hover":
			sb.modulate_color = Color(1.06, 1.06, 1.06)
		&"pressed":
			sb.modulate_color = Color(0.82, 0.82, 0.82)
			sb.content_margin_top = 6
			sb.content_margin_bottom = 5
		&"disabled":
			sb.modulate_color = Color(0.6, 0.6, 0.6, 0.85)
	return sb


static func _style_plate(b: Button, fill: Color) -> void:
	for st in [&"normal", &"hover", &"pressed", &"disabled"]:
		b.add_theme_stylebox_override(st, plate(fill, st))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, theme.accent if theme else Color("fff3a6"), 2, 8))


## A button on its own painted plate (the summon buttons), with an optional icon left of the text.
static func art_button(text: String, tex: Texture2D, height := 48.0, size := 22, ico: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	b.icon = ico
	b.expand_icon = false
	for st in [&"normal", &"hover", &"pressed", &"disabled"]:
		b.add_theme_stylebox_override(st, plate_tex(tex, st))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, Color("fff3a6"), 2, 8))
	b.add_theme_constant_override("h_separation", 6)
	return b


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
	p.add_theme_stylebox_override("panel", panel(&"well"))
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
	p.add_theme_stylebox_override("panel", panel(&"well"))
	var ic := icon_pic(icon_name, 32)
	ic.position = Vector2(-6, -2)
	p.add_child(ic)
	var l := label(text, 16)
	l.name = "Value"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.position = Vector2(28, 2)
	l.size = Vector2(w - 34, 22)
	p.add_child(l)
	return p


## Title on a ribbon, e.g. a page name; w wide, or wider when the text needs it.
static func ribbon(text: String, w := 220.0) -> Control:
	var l := label(text, 22, TEXT, 6)
	w = maxf(w, ceilf(l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x) + 28.0)
	var p := Panel.new()
	p.size = Vector2(w, 34)
	p.custom_minimum_size = p.size
	p.add_theme_stylebox_override("panel", ribbon_box())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(w, 32)
	l.position.y = 1
	p.add_child(l)
	return p


static func ribbon_box() -> StyleBox:
	return panel(&"ribbon")
