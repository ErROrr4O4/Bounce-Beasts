## Shared builders for out-of-run screens (hub, pre-battle, results), in the STYLE.md look.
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
## The active trim: wood all year, an event's skin (holly, snow) while it runs.
static var skin: UiSkin
const ICON_DIR := "res://assets/ui/icons/"
const BUTTON_DIR := "res://assets/ui/buttons/"
const PANEL_DIR := "res://assets/ui/panels/"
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


## Cream card inside wood (roster cards, shop items, quest lists): the painted parchment card.
static func card() -> StyleBox:
	return panel(&"cream")


## Painted panel art (assets/ui/panels/, PixelLab) as a 9-slice: wood (window board, its planks
## tiled), cream (parchment card), ribbon (red title plate), well (dark inset for counters and
## the battle HUD). Content margins match the old flat boxes so layouts don't move.
static func panel(kind: StringName) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	var path := PANEL_DIR + String(kind) + ".png"
	if skin and skin.panel_dir != "" and ResourceLoader.exists(skin.panel_dir.path_join(String(kind) + ".png")):
		path = skin.panel_dir.path_join(String(kind) + ".png")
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
## Wood, gold, green and red buttons use the painted plates (plate()); other colours a flat box.
static func button(text: String, height := 48.0, fill := WOOD, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	if plate(fill) != null:
		_style_plate(b, fill)
		return b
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
	_style_plate(b, GOLD)


## The painted button plate for a UI colour (assets/ui/buttons/, PixelLab), drawn as a 9-slice
## so any size keeps its rim, corners and bottom bevel; null for colours without a plate.
## state: normal, hover, pressed or disabled.
static func plate(fill: Color, state := &"normal") -> StyleBoxTexture:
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
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, Color("fff3a6"), 2, 8))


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


## Title on a ribbon (event or skin colour), e.g. a page or banner name; w wide, or wider when
## the text needs it.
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


## The ribbon plate: the painted red one, or a flat box in an event skin's own ribbon colour.
static func ribbon_box() -> StyleBox:
	if skin and skin.ribbon != RED and not (skin.panel_dir != "" and ResourceLoader.exists(skin.panel_dir.path_join("ribbon.png"))):
		return box(skin.ribbon, skin.ribbon.darkened(0.35), 3, 4)
	return panel(&"ribbon")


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
	var _holly: Texture2D   # loaded before the first draw: a texture loaded inside _draw shows white

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if skin.corners == "holly":
			_holly = UiKit.icon("holly")
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Drawn on top of its panel by being its last child, never by z_index: a z_index would
		# also lift it over popups and screens opened above the panel.
		get_parent().move_child.call_deferred(self, -1)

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
			draw_texture(_holly, Vector2(-6, -12))
			draw_set_transform(Vector2(w + 6, -12), 0.0, Vector2(-1, 1))   # mirrored on the right
			draw_texture(_holly, Vector2.ZERO)
			draw_set_transform(Vector2.ZERO)
