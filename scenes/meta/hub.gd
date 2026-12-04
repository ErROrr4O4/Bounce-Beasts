## Home hub (mobile-meta-ui), in the wood-and-cream look of the owner's concepts
## (docs/concept/concept_02_hub.jpg): currency bar (Coins, Gems, Energy), then five tabs:
## Play (the default), Summon, Roster, Shop and Event (only while an event runs). A stack holds
## pushed screens and popups. Back: closes the top of the stack; on another tab goes to Play;
## on Play asks to quit.
extends Control

const RUN_SCENE := "res://scenes/run/run.tscn"
const W := 360.0
## Screen height: 640 on a 16:9 phone, up to ~800 on a 20:9 one (the width is always 360).
var H := 640.0
const TOP_H := 40.0
const BAR_H := 74.0
## id, label, icon. Play is first and the default; Event only while one runs.
const TABS := [
	[&"play", "Play", "claws"],
	[&"summon", "Summon", "egg"],
	[&"roster", "Roster", "book"],
	[&"shop", "Shop", "bag"],
	[&"event", "Event", "star"],
]

var current := &""
var pages := {}          # tab id -> Control
var tab_buttons := {}    # tab id -> Button
## Pushed screens and popups, top last. Back closes the top one.
var stack: Array[Control] = []
var t := 0.0
var _anim: Array = []    # [TextureRect, CreatureArt, phase] idling creatures on pages
var _pulse: Control      # the current stage node, pulsing gently
var event: EventData     # the running event, or null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	H = maxf(get_viewport_rect().size.y, 640.0)
	event = GameData.active_event()
	UiKit.skin = GameData.ui_skin()
	_build_backdrop()
	var page_area := Control.new()
	page_area.position = Vector2(0, TOP_H)
	page_area.size = Vector2(W, H - TOP_H - BAR_H)
	add_child(page_area)
	pages[&"play"] = _play_page()
	pages[&"summon"] = _summon_page()
	pages[&"roster"] = _squad_page()
	pages[&"shop"] = _soon_page("bag", "SHOP", "Summon tickets, cosmetics and the event shop. One price for everyone, and nothing you pay for ever expires.")
	if event:
		pages[&"event"] = _event_page()
	for id in pages:
		var p: Control = pages[id]
		p.size = page_area.size
		p.visible = false
		page_area.add_child(p)
	_build_top_bar()
	_build_tab_bar()
	show_tab(GameData.hub_tab)


func _process(delta: float) -> void:
	t += delta
	for a in _anim:
		if is_instance_valid(a[0]) and a[0].is_visible_in_tree():
			a[0].texture = (a[1] as CreatureArt).anim_frame(&"idle", t + a[2])
	if _pulse and is_instance_valid(_pulse):
		var k := 1.0 + 0.06 * sin(t * 4.0)
		_pulse.scale = Vector2(k, k)


# ---------------------------------------------------------------- tabs

func show_tab(id: StringName) -> void:
	if not pages.has(id):
		id = &"play"
	current = id
	GameData.hub_tab = id
	for k in pages:
		var on: bool = k == id
		pages[k].visible = on
		pages[k].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for k in tab_buttons:
		_style_tab(tab_buttons[k], k == id)


func _build_tab_bar() -> void:
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD_DARK, UiKit.OUTLINE, 0))
	bar.position = Vector2(0, H - BAR_H)
	bar.size = Vector2(W, BAR_H)
	add_child(bar)
	var line := ColorRect.new()
	line.color = UiKit.EDGE
	line.size = Vector2(W, 3)
	bar.add_child(line)
	var ids: Array = TABS.filter(func(tab: Array) -> bool: return pages.has(tab[0]))
	var tw := W / ids.size()
	for i in ids.size():
		var tab: Array = ids[i]
		var b := Button.new()
		b.name = "Tab_" + String(tab[0])
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(i * tw + 3, H - BAR_H + 8)
		b.size = Vector2(tw - 6, BAR_H - 12)
		var icon := UiKit.pic(UiKit.icon(tab[2]), 2)
		icon.name = "Icon"
		icon.size = Vector2(32, 32)
		icon.position = Vector2((b.size.x - 32) / 2.0, 4)
		b.add_child(icon)
		var l := UiKit.label(tab[1].to_upper(), 11)
		l.name = "Label"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(b.size.x, 16)
		l.position = Vector2(0, 40)
		b.add_child(l)
		b.pressed.connect(show_tab.bind(tab[0]))
		add_child(b)
		tab_buttons[tab[0]] = b
		if tab[0] == &"event":
			UiKit.trim(b)


## Every tab is a wood button; the selected one is lighter cream-wood, raised and bigger.
func _style_tab(b: Button, on: bool) -> void:
	var base_y := H - BAR_H + 8
	var fill := Color("c99a62") if on else UiKit.WOOD
	var border := UiKit.CREAM if on else UiKit.EDGE
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, UiKit.box(fill, border, 3, 6))
	var l: Label = b.get_node("Label")
	l.add_theme_font_size_override("font_size", 16 if on else 11)
	l.add_theme_color_override("font_color", UiKit.TEXT if on else Color(UiKit.TEXT, 0.8))
	l.position.y = 40 if on else 40
	var target_y := base_y - 8.0 if on else base_y
	var h := BAR_H - 12.0 + (8.0 if on else 0.0)
	var tw := b.create_tween().set_parallel().set_ignore_time_scale(true)
	tw.tween_property(b, "position:y", target_y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "size:y", h, 0.18)


# ---------------------------------------------------------------- frame

func _build_backdrop() -> void:
	var biome: BiomeData = GameData.world.biome
	# Warm sunset sky above the meadow (concept_02).
	var sky := _Sky.new()
	sky.size = Vector2(W, H)
	add_child(sky)
	UiKit.floor(self, biome, Rect2(0, TOP_H + 150, W, H - TOP_H - 150 - BAR_H))


## Currencies: Coins, Gems, Energy. Static counters; tapping one says where it comes from.
## shortcut: values are the starting wallet until save (Phase 3) keeps real ones.
func _build_top_bar() -> void:
	var energy: EnergyRules = load("res://data/economy/energy.tres")
	var chips := [
		["coin", "0", "Coins: from every run and daily quests. Spent on level-ups."],
		["gem", "0", "Gems: free from quests and events, or bought. Buy summon tickets and cosmetics."],
		["bolt", "%d/%d" % [energy.max_energy, energy.max_energy],
			"Energy: 1 per run, given back if you lose. Refills 1 every %d min." % int(energy.regen_minutes)],
	]
	for i in chips.size():
		var c: Array = chips[i]
		var chip := UiKit.chip(c[0], c[1], 112)
		chip.name = "Chip_" + String(c[0])
		chip.position = Vector2(6 + i * 118, 6)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		var msg: String = c[2]
		chip.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				UiKit.toast(self, msg))
		add_child(chip)


# ---------------------------------------------------------------- pages

func _page_title(page: Control, text: String, y := 10.0) -> Label:
	var l := UiKit.title(text, 33)
	l.position = Vector2(0, y)
	l.size = Vector2(W, 40)
	page.add_child(l)
	return l


## Round wood button with an icon and a small caption (side buttons on the Play page).
func _side_button(id: String, icon_name: String, caption: String, at: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.position = at
	b.size = Vector2(52, 48)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, UiKit.box(UiKit.WOOD if s != "pressed" else UiKit.WOOD_DARK, UiKit.EDGE, 3, 8))
	var ic := UiKit.pic(UiKit.icon(icon_name), 2)
	ic.size = Vector2(32, 32)
	ic.position = Vector2(10, 6)
	b.add_child(ic)
	if caption != "":
		var l := UiKit.label(caption, 11)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(-14, 46)
		l.size = Vector2(80, 16)
		b.add_child(l)
	b.pressed.connect(action)
	return b


func _coming(what: String) -> Callable:
	return func() -> void: UiKit.toast(self, "%s come with saving, in the next big update." % what)


## Play tab: avatar and level, side buttons, the squad leader sitting in the meadow, PLAY.
func _play_page() -> Control:
	var page := Control.new()
	page.name = "Play"
	var ph := H - TOP_H - BAR_H
	# Avatar with level badge (top left).
	var av := Button.new()
	av.name = "Avatar"
	av.focus_mode = Control.FOCUS_NONE
	av.position = Vector2(8, 6)
	av.size = Vector2(56, 56)
	for s in ["normal", "hover", "pressed", "focus"]:
		av.add_theme_stylebox_override(s, UiKit.box(UiKit.CREAM, UiKit.WOOD, 4, 28))
	var leader := _leader()
	if leader:
		var face := UiKit.pic(leader.art(1).icon(), 1)
		face.size = Vector2(48, 48)
		face.position = Vector2(4, 4)
		av.add_child(face)
	var lvl := Panel.new()
	lvl.add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD_DARK, UiKit.EDGE, 2, 4))
	lvl.position = Vector2(36, 40)
	lvl.size = Vector2(26, 20)
	lvl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ln := UiKit.label("1", 11)
	ln.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ln.size = Vector2(26, 18)
	lvl.add_child(ln)
	av.add_child(lvl)
	av.pressed.connect(_coming("Your profile and player level"))
	page.add_child(av)
	# Right column: settings, mail. Left column: event (while one runs), daily quests.
	page.add_child(_side_button("Settings", "gear", "", Vector2(W - 60, 6), open_settings))
	page.add_child(_side_button("Mail", "book", "", Vector2(W - 60, 62), _coming("Mail and gifts")))
	var y := 84.0
	if event:
		var ev := _side_button("EventButton", "star", "EVENT", Vector2(10, y), show_tab.bind(&"event"))
		UiKit.trim(ev)
		page.add_child(ev)
		y += 72.0
	page.add_child(_side_button("Quests", "heart", "DAILY QUEST", Vector2(10, y), _coming("Daily quests")))
	# World name on a ribbon.
	var world: WorldData = GameData.world
	var rib := UiKit.ribbon("WORLD %d: %s" % [world.number, world.display_name.to_upper()], 216)
	rib.position = Vector2((W - 216) / 2.0, 120)
	page.add_child(rib)
	# The squad leader, big, sitting in the meadow with a shadow.
	if leader:
		var art := leader.art(_form(world.stages[0].config))
		var shadow := ColorRect.new()
		shadow.color = Color(0.1, 0.2, 0.05, 0.35)
		shadow.size = Vector2(96, 14)
		shadow.position = Vector2((W - 96) / 2.0, ph * 0.62 + 4)
		page.add_child(shadow)
		var hero := UiKit.pic(art.icon(), 4)
		hero.name = "Hero"
		hero.size = Vector2(192, 192)
		hero.position = Vector2((W - 192) / 2.0, ph * 0.62 - 180)
		page.add_child(hero)
		_anim.append([hero, art, 0.0])
	var play := UiKit.primary("PLAY", 60)
	play.name = "Play"
	play.position = Vector2(70, ph - 78.0)
	play.size = Vector2(W - 140, 60)
	play.pressed.connect(open_world_map)
	UiKit.trim(play)
	page.add_child(play)
	return page


func _leader() -> CreatureData:
	var squad := GameData.squad_for(GameData.world.stages[0].config)
	return GameData.creatures.get(squad[0]) if not squad.is_empty() else null


## World map (pushed from PLAY): the stage path, bottom (stage 1) to top, zigzagging.
func open_world_map() -> void:
	var screen := Control.new()
	screen.name = "WorldMap"
	var world: WorldData = GameData.world
	var bg := ColorRect.new()
	bg.color = UiKit.WOOD_DARK
	bg.size = Vector2(W, H)
	screen.add_child(bg)
	UiKit.floor(screen, world.biome, Rect2(8, 48, W - 16, H - 56))
	var head := _header(screen, "WORLD %d" % world.number)
	var sub := UiKit.label(world.display_name, 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 52)
	sub.size = Vector2(W, 22)
	screen.add_child(sub)
	var n := world.planned_stages
	var pts: Array[Vector2] = []
	var low := H - 120.0
	for i in n:
		var y := low - i * ((low - 140.0) / maxf(n - 1, 1))
		pts.append(Vector2(110.0 if i % 2 == 0 else 250.0, y))
	var path := _Dots.new()
	path.points = pts
	path.size = Vector2(W, H)
	screen.add_child(path)
	for i in n:
		screen.add_child(_stage_node(i, pts[i]))
	head.move_to_front()
	push(screen)


## Wood header strip with a back button and a title; returns it.
func _header(screen: Control, text: String) -> Control:
	var head := Panel.new()
	head.add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD, UiKit.EDGE, 3, 0))
	head.size = Vector2(W, 46)
	screen.add_child(head)
	var back := UiKit.button("", 36)
	back.name = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(6, 4)
	back.size = Vector2(36, 36)
	var arrow := UiKit.pic(UiKit.icon("back"), 1)
	arrow.size = Vector2(16, 16)
	arrow.position = Vector2(10, 10)
	back.add_child(arrow)
	back.pressed.connect(pop)
	head.add_child(back)
	var l := UiKit.label(text, 22, UiKit.GOLD, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(W, 40)
	l.position.y = 4
	head.add_child(l)
	UiKit.trim(head)
	return head


func _stage_node(i: int, at: Vector2) -> Control:
	var world: WorldData = GameData.world
	var open := i < world.stages.size()
	var current_node := i == 0
	var b := Button.new()
	b.name = "Stage%d" % (i + 1)
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(56, 56)
	b.position = at - b.size / 2.0
	b.pivot_offset = b.size / 2.0
	var fill := Color("e0a92e") if current_node else (UiKit.WOOD if open else Color("5a4a40"))
	var border := UiKit.GOLD if current_node else (UiKit.EDGE if open else Color("7a6a5e"))
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, UiKit.box(fill, border, 3, 28))
	if open:
		b.text = "%d" % (i + 1)
		b.add_theme_font_size_override("font_size", 22)
		var name_l := UiKit.label(world.stages[i].display_name, 16)
		name_l.position = Vector2(-52, 58)
		name_l.size = Vector2(160, 20)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(name_l)
		b.pressed.connect(open_prebattle.bind(world.stages[i]))
	else:
		var lk := UiKit.pic(UiKit.icon("lock"), 2)
		lk.size = Vector2(32, 32)
		lk.position = Vector2(12, 12)
		b.add_child(lk)
		b.pressed.connect(func() -> void:
			UiKit.toast(self, "Stage %d-%d is coming soon!" % [world.number, i + 1]))
	if current_node:
		_pulse = b
	return b


## Summon tab: the featured banner (the event's while one runs), odds always shown. Pulling
## comes with save (Phase 3).
func _summon_page() -> Control:
	var page := Control.new()
	page.name = "Summon"
	var banner: BannerData = event.banner if event else GameData.banners[&"standard"]
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD, UiKit.EDGE, 4, 6))
	frame.position = Vector2(12, 16)
	frame.size = Vector2(W - 24, 250)
	page.add_child(frame)
	var sky := ColorRect.new()
	sky.color = Color("3d5f9a") if event else Color("6f9a4a")
	sky.position = Vector2(10, 10)
	sky.size = frame.size - Vector2(20, 64)
	frame.add_child(sky)
	var title := UiKit.title(banner.display_name.to_upper(), 33)
	title.position = Vector2(10, 18)
	title.size = Vector2(170, 80)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frame.add_child(title)
	if not banner.featured.is_empty():
		var c: CreatureData = GameData.creatures.get(banner.featured[0])
		if c:
			var art := c.art(1)
			var pic := UiKit.pic(art.icon(), 3)
			pic.size = Vector2(144, 144)
			pic.position = Vector2(frame.size.x - 160, 30)
			frame.add_child(pic)
			_anim.append([pic, art, 0.5])
	for i in 2:
		var b := UiKit.button(["1x SUMMON", "10x SUMMON"][i], 44, [UiKit.RED, UiKit.GOLD_DARK][i], 16)
		b.position = Vector2(14 + i * 158, 196)
		b.size = Vector2(150, 44)
		b.pressed.connect(_coming("Summons"))
		frame.add_child(b)
	UiKit.trim(frame)
	# Odds and pity, read from the banner file (gacha-economy rule 3).
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card())
	card.position = Vector2(24, 284)
	card.size = Vector2(W - 48, 0)
	var box := VBoxContainer.new()
	card.add_child(box)
	var odds := ""
	for r in range(banner.base_rates.size() - 1, -1, -1):
		odds += "%s %.1f%%   " % [UiKit.RARITY_NAMES[r], banner.base_rates[r] * 100.0]
	for line in [odds.strip_edges(),
			"Pity: chance rises from pull %d; a Legendary is certain by pull %d." % [banner.soft_pity_start, banner.hard_pity],
			"Featured: %d%% of Legendaries." % roundi(banner.featured_chance * 100.0)]:
		var l := UiKit.label(line, 11, UiKit.INK, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(W - 64, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	page.add_child(card)
	return page


## Event tab: the running event, its dates, currency rules and quests (quests and shop come
## with save).
func _event_page() -> Control:
	var page := Control.new()
	page.name = "Event"
	var rib := UiKit.ribbon(event.display_name.to_upper(), 260)
	rib.position = Vector2((W - 260) / 2.0, 12)
	UiKit.trim(rib)
	page.add_child(rib)
	var c: CreatureData = GameData.creatures.get(event.creature)
	if c:
		var art := c.art(1)
		var pic := UiKit.pic(art.icon(), 3)
		pic.size = Vector2(144, 144)
		pic.position = Vector2((W - 144) / 2.0, 52)
		page.add_child(pic)
		_anim.append([pic, art, 0.2])
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card())
	card.position = Vector2(20, 204)
	card.size = Vector2(W - 40, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var lines := [
		"%s to %s" % [event.start_date, event.end_date],
		"Earn %s in event runs and daily event quests." % event.currency_name,
		"Summon ticket: %d %s (up to %d). Enough tickets for a guaranteed %s, free." % [
			event.ticket_price, event.currency_name, event.ticket_cap, c.display_name if c else "creature"],
		"Leftover %s become %d Coins each when the event ends." % [event.currency_name, event.coins_per_token],
	]
	for line in lines:
		var l := UiKit.label(line, 16 if line == lines[0] else 11, UiKit.INK, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(W - 60, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	page.add_child(card)
	UiKit.trim(card)
	var go := UiKit.button("EVENT QUESTS AND SHOP", 48, UiKit.GREEN, 16)
	go.position = Vector2(40, H - TOP_H - BAR_H - 70)
	go.size = Vector2(W - 80, 48)
	go.pressed.connect(_coming("Event quests and the event shop"))
	page.add_child(go)
	return page


## Squad tab: the three launch slots on top, every beast below. Tap a slot to pick it, tap a
## beast to see it and put it in that slot (a beast already in the squad swaps places).
var squad_slot := 0
var _squad_refresh: Callable


func _squad_page() -> Control:
	var page := Control.new()
	page.name = "Squad"
	var ph := H - TOP_H - BAR_H
	var rib := UiKit.ribbon("ROSTER", 180)
	rib.position = Vector2((W - 180) / 2.0, 4)
	page.add_child(rib)
	var hint := UiKit.label("Your team launches in this order. Tap a slot, then a beast.", 11)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 42)
	hint.size = Vector2(W, 16)
	page.add_child(hint)
	var slots := HBoxContainer.new()
	slots.name = "Slots"
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 10)
	slots.position = Vector2(0, 62)
	slots.size = Vector2(W, 120)
	page.add_child(slots)
	var all_title := UiKit.label("ALL BEASTS (%d)" % GameData.creatures.size(), 16)
	all_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all_title.position = Vector2(0, 190)
	all_title.size = Vector2(W, 20)
	page.add_child(all_title)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 214)
	scroll.size = Vector2(W - 24, ph - 214 - 52)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "Beasts"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	var cfg: RunConfig = GameData.world.stages[0].config
	var form_btn := UiKit.button("", 36, UiKit.WOOD, 16)
	form_btn.position = Vector2(60, ph - 44)
	form_btn.size = Vector2(W - 120, 36)
	form_btn.pressed.connect(func() -> void:
		GameData.preview_form = _form(cfg) % 3 + 1
		_squad_refresh.call())
	page.add_child(form_btn)
	_squad_refresh = func() -> void:
		for n in slots.get_children() + grid.get_children():
			n.queue_free()
		_anim = _anim.filter(func(e: Array) -> bool:
			return is_instance_valid(e[0]) and not (e[0] as Node).is_queued_for_deletion())
		var f := _form(cfg)
		var squad := GameData.squad_for(cfg)
		for i in squad.size():
			slots.add_child(_squad_slot(GameData.creatures.get(squad[i]), f, i))
		var all: Array = GameData.creatures.values()
		all.sort_custom(func(x: CreatureData, y: CreatureData) -> bool:
			return x.rarity > y.rarity if x.rarity != y.rarity else x.display_name < y.display_name)
		for c: CreatureData in all:
			grid.add_child(_beast_tile(c, f, squad.find(c.id)))
		form_btn.text = "Preview form: %d of 3 (playtest)" % f
	_squad_refresh.call()
	return page


func _form(cfg: RunConfig) -> int:
	return GameData.preview_form if GameData.preview_form > 0 else cfg.squad_forms[0]


## One launch slot: number, idling creature, name and role. Gold border when selected.
func _squad_slot(c: CreatureData, form: int, i: int) -> Control:
	var b := Button.new()
	b.name = "Slot%d" % (i + 1)
	b.custom_minimum_size = Vector2(100, 120)
	var accent := c.placeholder_color if c else UiKit.EDGE
	var sel := i == squad_slot
	var box := UiKit.box(UiKit.WOOD.lerp(accent, 0.12), UiKit.GOLD if sel else UiKit.EDGE, 4 if sel else 3, 6)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, box)
	b.pressed.connect(func() -> void:
		squad_slot = i
		_squad_refresh.call())
	var num := UiKit.label(str(i + 1), 16, UiKit.GOLD)
	num.position = Vector2(8, 2)
	b.add_child(num)
	if c:
		var art := c.art(form)
		var pic := UiKit.pic(art.icon(), 2)
		pic.size = Vector2(100, 72)
		pic.position = Vector2(0, 4)
		b.add_child(pic)
		_anim.append([pic, art, i * 0.37])
		var n := UiKit.label(c.form_name(form), 16)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.position = Vector2(0, 76)
		n.size = Vector2(100, 20)
		b.add_child(n)
		var r := UiKit.label(String(c.role).capitalize(), 11, accent.lightened(0.3))
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.position = Vector2(0, 97)
		r.size = Vector2(100, 16)
		b.add_child(r)
	return b


## A beast in the collection grid, framed in its rarity colour; shows its slot if in the squad.
func _beast_tile(c: CreatureData, form: int, in_slot: int) -> Control:
	var b := Button.new()
	b.name = String(c.id)
	b.custom_minimum_size = Vector2(78, 92)
	var rc: Color = UiKit.RARITY_COLORS[c.rarity]
	var box := UiKit.box(UiKit.CREAM, UiKit.CREAM_DARK, 3, 4)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, box)
	b.pressed.connect(func() -> void: open_beast(c))
	var art := c.art(form)
	var pic := UiKit.pic(art.icon(), 1)
	pic.size = Vector2(78, 60)
	pic.position = Vector2(0, 6)
	b.add_child(pic)
	var stars := UiKit.label("★".repeat(c.rarity + 1), 11, rc.darkened(0.2), 2)
	stars.position = Vector2(6, 2)
	b.add_child(stars)
	var n := UiKit.label(c.form_name(form), 11, UiKit.INK, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.position = Vector2(0, 70)
	n.size = Vector2(78, 16)
	b.add_child(n)
	if in_slot >= 0:
		var badge := Panel.new()
		badge.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, UiKit.WOOD_DARK, 2, 10))
		badge.position = Vector2(56, 4)
		badge.size = Vector2(18, 18)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k := UiKit.label(str(in_slot + 1), 11, UiKit.WOOD_DARK, 0)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k.size = Vector2(18, 18)
		badge.add_child(k)
		b.add_child(badge)
	return b


## A beast's details, with a button to put it in the selected launch slot.
func open_beast(c: CreatureData) -> void:
	var cfg: RunConfig = GameData.world.stages[0].config
	var form := _form(cfg)
	var box := popup(c.form_name(form).to_upper())
	var rc: Color = UiKit.RARITY_COLORS[c.rarity]
	var tags := UiKit.label("%s  ·  %s  ·  %s" % [UiKit.RARITY_NAMES[c.rarity], String(c.element).capitalize(),
			String(c.role).capitalize()], 16, rc)
	tags.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tags)
	var art := c.art(form)
	var pic := UiKit.pic(art.icon(), 3)
	pic.custom_minimum_size = Vector2(0, 150)
	box.add_child(pic)
	_anim.append([pic, art, 0.0])
	var desc := UiKit.label(c.description, 16, UiKit.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(W - 84, 0)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(desc)
	var squad := GameData.squad_for(cfg)
	var at := squad.find(c.id)
	var put := UiKit.primary("IN SLOT %d" % (at + 1) if at == squad_slot else "PUT IN SLOT %d" % (squad_slot + 1), 52)
	put.name = "Put"
	put.disabled = at == squad_slot
	put.pressed.connect(func() -> void:
		put_in_squad(c.id, squad_slot)
		pop()
		_squad_refresh.call())
	box.add_child(put)
	var close := UiKit.button("Close", 40, UiKit.WOOD, 16)
	close.pressed.connect(pop)
	box.add_child(close)
	(box.get_parent() as Control).position.y = maxf(40.0, (H - 560.0) / 2.0)


## Puts a beast in a launch slot; if it was already in another slot the two swap places.
func put_in_squad(id: StringName, slot: int) -> void:
	var cfg: RunConfig = GameData.world.stages[0].config
	var squad: Array[StringName] = GameData.squad_for(cfg).duplicate()
	var was := squad.find(id)
	if was >= 0:
		squad[was] = squad[slot]
	squad[slot] = id
	GameData.squad = squad


func _soon_page(icon: String, title_text: String, text: String) -> Control:
	var page := Control.new()
	page.name = title_text.capitalize()
	var rib := UiKit.ribbon(title_text, 200)
	rib.position = Vector2((W - 200) / 2.0, 30)
	page.add_child(rib)
	var pic := UiKit.pic(UiKit.icon(icon), 6)
	pic.size = Vector2(96, 96)
	pic.position = Vector2((W - 96) / 2.0, 100)
	page.add_child(pic)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.card())
	panel.position = Vector2(30, 240)
	panel.size = Vector2(W - 60, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var soon := UiKit.label("COMING IN THE NEXT UPDATE", 16, UiKit.RED, 0)
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(soon)
	var l := UiKit.label(text, 16, UiKit.INK, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(W - 80, 0)
	box.add_child(l)
	page.add_child(panel)
	return page


# ---------------------------------------------------------------- stack: screens and popups

func push(screen: Control) -> void:
	screen.size = Vector2(W, H)
	add_child(screen)
	stack.append(screen)


func pop() -> void:
	if stack.is_empty():
		return
	var top: Control = stack.pop_back()
	top.queue_free()


func open_prebattle(stage: StageData) -> void:
	push(PreBattle.make(stage, GameData.world, GameData.creatures, _form(stage.config),
			func() -> void: start_stage(stage), pop, GameData.squad_for(stage.config)))


func start_stage(stage: StageData) -> void:
	GameData.current_stage = stage
	GameData.hub_tab = &"play"
	get_tree().change_scene_to_file(RUN_SCENE)


## A centred popup over a dim layer; returns the box to fill. Tapping the dim area closes it.
func popup(title_text: String) -> VBoxContainer:
	var layer := Control.new()
	layer.name = "Popup"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(W, H)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			pop())
	layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD, UiKit.EDGE, 3, 10))
	panel.position = Vector2(30, 200)
	panel.size = Vector2(W - 60, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UiKit.title(title_text, 33))
	push(layer)
	return box


func open_settings() -> void:
	var box := popup("SETTINGS")
	var sound := UiKit.button("", 48)
	sound.name = "Sound"
	var label_it := func() -> void: sound.text = "Sound: %s" % ("ON" if GameData.sound_on else "OFF")
	label_it.call()
	sound.pressed.connect(func() -> void:
		GameData.sound_on = not GameData.sound_on
		label_it.call())
	box.add_child(sound)
	var close := UiKit.button("Close", 44, UiKit.WOOD, 16)
	close.pressed.connect(pop)
	box.add_child(close)


func confirm_quit() -> void:
	var box := popup("QUIT?")
	var l := UiKit.label("Leave Bounce Beasts?", 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var stay := UiKit.button("Keep playing", 48)
	stay.pressed.connect(pop)
	box.add_child(stay)
	var quit := UiKit.button("Quit", 44, UiKit.DANGER, 16)
	quit.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(quit)
	stay.grab_focus.call_deferred()


## Android back / Esc: top of the stack first, then tabs, then ask to quit.
func go_back() -> void:
	if not stack.is_empty():
		pop()
	elif current != &"play":
		show_tab(&"play")
	else:
		confirm_quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()


## Dotted path between stage nodes.
class _Dots extends Control:
	var points: Array[Vector2] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in range(points.size() - 1):
			var a := points[i]
			var b := points[i + 1]
			var steps := int(a.distance_to(b) / 12.0)
			for k in range(1, steps):
				var p := a.lerp(b, float(k) / steps)
				draw_rect(Rect2(p.round() - Vector2(2, 2), Vector2(4, 4)), Color(1, 1, 1, 0.55))


## Warm sunset sky (concept_02): bands from peach at the top to pale gold at the horizon.
class _Sky extends Control:
	const BANDS := [Color("f5c08a"), Color("f7c995"), Color("f9d3a0"), Color("fbdcab"), Color("fde4b6")]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var bh := 40.0
		for i in BANDS.size():
			draw_rect(Rect2(0, i * bh, size.x, bh), BANDS[i])
		draw_rect(Rect2(0, BANDS.size() * bh, size.x, size.y), BANDS[-1])
		# Soft pixel clouds.
		for c in [Vector2(40, 70), Vector2(250, 52), Vector2(300, 120), Vector2(120, 140)]:
			var p: Vector2 = c
			draw_rect(Rect2(p, Vector2(44, 8)), Color("fff1d8"))
			draw_rect(Rect2(p + Vector2(8, -6), Vector2(24, 6)), Color("fff1d8"))
