## Shared builders for out-of-run screens (hub, pre-battle, results), in the STYLE.md look.
## The project theme (assets/ui/theme.tres) covers the defaults; these add the variants.
class_name UiKit
extends RefCounted

const NAVY := Color("1b2236")
const NAVY_DARK := Color("10142a")
const BORDER := Color("4a5f8a")
const TEXT := Color("f2f5fb")
const GOLD := Color("ffd84a")
const GOLD_DARK := Color("c9a04a")
const DANGER := Color("d9534a")
const ICON_DIR := "res://assets/ui/icons/"
## CreatureData.Rarity order: Common, Rare, Epic, Legendary.
const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
const RARITY_COLORS := [Color("a9bfae"), Color("5fa8f0"), Color("b07cf0"), Color("ffc93c")]


static func box(fill: Color, border: Color, width := 2, radius := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(4)
	return sb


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
	l.add_theme_color_override("font_shadow_color", Color(NAVY_DARK, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Button in a fill colour: "primary" (gold, the one main action), "danger", or a custom colour.
static func button(text: String, height := 48.0, fill := NAVY, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	var border := fill.lightened(0.35) if fill != NAVY else BORDER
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
	p.add_theme_stylebox_override("panel", box(Color(NAVY_DARK, 0.92), GOLD_DARK, 2, 6))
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
