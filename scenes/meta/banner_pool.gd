## What a banner can give (its INFO button): every beast in its pool, grouped by rarity, with the
## same base rates the roll uses (gacha-economy rule 3). Tap a beast for its info screen.
class_name BannerPool
extends Control

var banner: BannerData
## rarity -> Array of CreatureData (GameData.pool_by_rarity, the roll's own pool).
var pool: Dictionary
var on_back: Callable
var on_pick: Callable   # (CreatureData) -> void


static func make(b: BannerData, by_rarity: Dictionary, back: Callable, pick: Callable) -> BannerPool:
	var s := BannerPool.new()
	s.name = "BannerPool"
	s.banner = b
	s.pool = by_rarity
	s.on_back = back
	s.on_pick = pick
	return s


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var w := size.x if size.x > 0.0 else 360.0
	var h := size.y if size.y > 0.0 else 640.0
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.05, 0.03, 0.92)
	bg.size = Vector2(w, h)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var rib := UiKit.ribbon(banner.display_name.to_upper(), 220)
	rib.position = Vector2((w - rib.size.x) / 2.0, 8)
	add_child(rib)
	var back := UiKit.button("Back", 40, UiKit.WOOD, 16)
	back.name = "Back"
	back.position = Vector2(12, h - 52)
	back.size = Vector2(w - 24, 40)
	back.pressed.connect(func() -> void: on_back.call())
	add_child(back)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 50)
	scroll.size = Vector2(w - 24, h - 50 - 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(w - 36, 0)
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	var intro := UiKit.label("Every beast this banner can give, and the chance of each rarity on one pull. Pity raises the Legendary chance from pull %d and makes it certain by pull %d." % [
			banner.soft_pity_start, banner.hard_pity], 11, UiKit.TEXT, 3)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(w - 48, 0)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(intro)
	for r in range(banner.base_rates.size() - 1, -1, -1):
		var list: Array = pool.get(r, [])
		if list.is_empty():
			continue
		var rc: Color = UiKit.RARITY_COLORS[r]
		var card := PanelContainer.new()
		card.name = "Rarity%d" % r
		var sb := UiKit.box(UiKit.CREAM.lerp(rc, 0.1), rc.darkened(0.25), 3, 6)
		sb.set_content_margin_all(8)
		card.add_theme_stylebox_override("panel", sb)
		col.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		head.add_child(RarityBadge.make(r, 110, 16))
		var rate := banner.base_rates[r] * 100.0
		var each := rate / float(list.size())
		var rl := UiKit.label(("%.1f%%  ·  each %.2f%%" % [rate, each]) if feat_free(list) else "%.1f%%" % rate, 16, UiKit.INK, 0)
		rl.name = "Rate"
		head.add_child(rl)
		box.add_child(head)
		var feat := list.filter(func(c: CreatureData) -> bool: return banner.featured.has(c.id))
		if not feat.is_empty() and banner.featured_chance < 1.0:
			var fl := UiKit.label("%s is %d%% of the Legendaries here; miss once and the next one is %s." % [
					feat[0].display_name, roundi(banner.featured_chance * 100.0), feat[0].display_name], 11, UiKit.INK, 0)
			fl.name = "FeaturedNote"
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fl.custom_minimum_size = Vector2(w - 64, 0)
			box.add_child(fl)
		var grid := GridContainer.new()
		grid.name = "Beasts"
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		box.add_child(grid)
		for c: CreatureData in list:
			grid.add_child(_tile(c, (w - 72) / 4.0))


## True when every beast in the list has the same chance (no featured beast among them), so a
## per-beast share is honest.
func feat_free(list: Array) -> bool:
	return not list.any(func(c: CreatureData) -> bool: return banner.featured.has(c.id))


func _tile(c: CreatureData, tw: float) -> Button:
	var b := Button.new()
	b.name = "Beast_%s" % c.id
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(tw, tw + 14)
	var featured := banner.featured.has(c.id)
	var sb := UiKit.box(Color(UiKit.GOLD, 0.45) if featured else Color(1, 1, 1, 0.35),
			UiKit.GOLD if featured else UiKit.RARITY_COLORS[c.rarity].darkened(0.2), 3 if featured else 2, 6)
	for st in [&"normal", &"hover", &"pressed"]:
		b.add_theme_stylebox_override(st, sb)
	var pic := UiKit.pic(c.art(1).icon(), 1)
	pic.position = Vector2(4, 2)
	pic.size = Vector2(tw - 8, tw - 8)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var n := UiKit.label(c.display_name, 11, UiKit.INK, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.position = Vector2(0, tw - 6)
	n.size = Vector2(tw, 16)
	n.clip_text = true
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(n)
	b.pressed.connect(func() -> void: on_pick.call(c))
	return b
