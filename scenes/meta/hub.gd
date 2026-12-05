## Home hub (mobile-meta-ui), in the wood-and-cream look of the owner's concepts
## (docs/concept/concept_02_hub.jpg): currency bar (Coins, Gems, Energy), then five tabs:
## Play (the default), Summon, Beasts (owned creatures), Shop and Event (always there; "stay tuned" when no event runs). A stack holds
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
	[&"play", "Play", "tab_play"],
	[&"summon", "Summon", "tab_summon"],
	[&"beasts", "Beasts", "tab_beasts"],
	[&"shop", "Shop", "tab_shop"],
	[&"event", "Event", "tab_event"],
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
var guide: Guide         # the guide playing, or null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	H = maxf(get_viewport_rect().size.y, 640.0)
	# The event (Event tab and its limited banner) opens after World 2 (onboarding.md 2.6).
	event = GameData.active_event() if GameData.is_unlocked(&"event") else null
	UiKit.skin = GameData.ui_skin()
	_build_backdrop()
	var page_area := Control.new()
	page_area.position = Vector2(0, TOP_H)
	page_area.size = Vector2(W, H - TOP_H - BAR_H)
	add_child(page_area)
	pages[&"play"] = _play_page()
	pages[&"summon"] = _summon_page()
	pages[&"beasts"] = _beasts_page()
	pages[&"shop"] = _soon_page("tab_shop", "SHOP", "Summon tickets, cosmetics and the event shop. One price for everyone, and nothing you pay for ever expires.")
	pages[&"event"] = _event_page() if event else _no_event_page()
	for id in pages:
		var p: Control = pages[id]
		p.size = page_area.size
		p.visible = false
		page_area.add_child(p)
	_build_top_bar()
	_build_tab_bar()
	show_tab(GameData.hub_tab)
	if not GameData.tutorial_done():
		# A new player starts in the guided first battle (docs/design/onboarding.md 3.1).
		begin_story.call_deferred()
		return
	if GameData.open_stage_map:
		GameData.open_stage_map = false
		if pending_guide() == null:   # a new guide waits on the hub, not behind the map
			open_world_map()
	if not GameData.reopen_info.is_empty():
		var back: Dictionary = GameData.reopen_info
		GameData.reopen_info = {}
		if GameData.creatures.has(back.creature):
			open_beast_info(GameData.creatures[back.creature], int(back.form))
	elif GameData.tutorial_done() and GameData.login_claimable() and stack.is_empty():
		open_login_gift()
	maybe_guide.call_deferred()


## The first guide whose feature is open and that the player has not finished, or null.
func pending_guide() -> GuideData:
	for g in GameData.unlocks.guides:
		if GameData.is_unlocked(g.feature) and not GameData.seen("guides", g.id):
			return g
	return null


## Starts the pending guide when the hub is clear (no screen or popup on top).
func maybe_guide() -> void:
	if guide or not stack.is_empty() or not GameData.tutorial_done() or not is_inside_tree():
		return
	var g := pending_guide()
	if g == null:
		return
	guide = Guide.play(self, g)
	guide.finished.connect(func() -> void:
		GameData.mark_seen("guides", g.id)
		guide = null)


func _process(delta: float) -> void:
	if int(t + delta) != int(t):
		_refresh_top_bar()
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
	if not GameData.is_unlocked(id):
		if is_inside_tree() and current != &"":
			UiKit.toast(self, GameData.unlock_text(id) + ".")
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
	bar.add_theme_stylebox_override("panel", UiKit.panel(&"wood"))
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
		var icon := UiKit.icon_pic(tab[2], 32)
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
		if not GameData.is_unlocked(tab[0]):
			b.modulate = Color(0.7, 0.7, 0.7)
			var lk := UiKit.icon_pic("lock", 16)
			lk.name = "Lock"
			lk.position = Vector2(b.size.x - 20, 2)
			lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(lk)
		add_child(b)
		tab_buttons[tab[0]] = b
		if tab[0] == &"event":
			UiKit.trim(b)


## Every tab is a wood button; the selected one is lighter cream-wood, raised and bigger.
func _style_tab(b: Button, on: bool) -> void:
	var base_y := H - BAR_H + 8
	var fill := UiKit.WOOD_LIGHT if on else UiKit.WOOD
	for s in [&"normal", &"hover", &"pressed"]:
		b.add_theme_stylebox_override(s, UiKit.plate(fill, s))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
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
	var world: WorldData = GameData.world
	# Warm sunset sky above the meadow (concept_02); the world's painted backdrop over it,
	# bottom-aligned so the clearing stays above the tab bar on tall phones.
	var layer := Control.new()
	layer.name = "BackdropLayer"
	layer.size = Vector2(W, H)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	move_child(layer, 0)
	var sky := _Sky.new()
	sky.size = Vector2(W, H)
	layer.add_child(sky)
	if world.hub_art:
		var art := TextureRect.new()
		art.name = "Backdrop"
		art.texture = world.hub_art
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		art.clip_contents = true
		var ah := minf(world.hub_art.get_height(), H - BAR_H + 10.0)
		art.size = Vector2(W, ah)
		art.position = Vector2(0, H - BAR_H + 10.0 - ah)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(art)
	else:
		UiKit.floor(layer, world.biome, Rect2(0, TOP_H + 150, W, H - TOP_H - 150 - BAR_H))


## Currencies: Coins, Gems, Energy. Static counters; tapping one says where it comes from.
## Read from the save.
func _build_top_bar() -> void:
	var energy: EnergyRules = load("res://data/economy/energy.tres")
	var w: Dictionary = GameData.wallet
	var chips := [
		["coin", str(int(w.get("coins", 0))), "Coins: from every run and daily quests. Spent on level-ups."],
		["gem", str(int(w.get("gems_free", 0)) + int(w.get("gems_paid", 0))), "Gems: free from quests and events, or bought. Buy summon tickets and cosmetics."],
		["energy", "%d/%d" % [GameData.energy_value(), energy.max_energy],
			"Energy: 1 per run, given back if you lose. Refills 1 every %d min. World 1 first clears are free." % int(energy.regen_minutes)],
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


## Coins and the other counters after something was spent or earned (energy also each second).
func _refresh_top_bar() -> void:
	var coin := find_child("Chip_coin", false, false)
	if coin:
		(coin.get_node("Value") as Label).text = str(GameData.currency("coins"))
	var gem := find_child("Chip_gem", false, false)
	if gem:
		(gem.get_node("Value") as Label).text = str(GameData.currency("gems_free") + GameData.currency("gems_paid"))
	var en := find_child("Chip_energy", false, false)
	if en:
		(en.get_node("Value") as Label).text = "%d/%d" % [GameData.energy_value(), GameData.energy_rules.max_energy]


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
	for s in [&"normal", &"hover", &"pressed"]:
		b.add_theme_stylebox_override(s, UiKit.plate(UiKit.WOOD, s))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic := UiKit.icon_pic(icon_name, 32)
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
	page.add_child(_side_button("Mail", "mail", "", Vector2(W - 60, 62), _coming("Mail and gifts")))
	var y := 84.0
	if event:
		var ev := _side_button("EventButton", "tab_event", "EVENT", Vector2(10, y), show_tab.bind(&"event"))
		if not GameData.is_unlocked(&"event"):
			ev.modulate = Color(0.7, 0.7, 0.7)
		UiKit.trim(ev)
		page.add_child(ev)
		y += 72.0
	page.add_child(_side_button("Quests", "quests", "DAILY QUEST", Vector2(10, y), _coming("Daily quests")))
	# World name on a ribbon.
	var world: WorldData = GameData.world
	# World name on a small wood plate, centred at the top under the currency bar (owner 2026-12-04).
	var rib := PanelContainer.new()
	rib.name = "WorldPlate"
	var rsb := UiKit.panel(&"wood")
	rsb.content_margin_left = 12
	rsb.content_margin_right = 12
	rsb.content_margin_top = 3
	rsb.content_margin_bottom = 5
	rib.add_theme_stylebox_override("panel", rsb)
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", -4)
	var rn := UiKit.label("WORLD %d" % world.number, 11, UiKit.GOLD)
	rn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rn)
	var rl := UiKit.label(world.display_name.to_upper(), 16)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rl)
	rib.add_child(rv)
	page.add_child(rib)
	# Anchored to the page's centre and growing both ways, so it stays centred whatever width
	# the text ends up at (top centre, under the gems).
	rib.anchor_left = 0.5
	rib.anchor_right = 0.5
	rib.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rib.offset_top = 6
	UiKit.trim(rib)
	# The favourite beast (or the squad leader), big, sitting in the clearing; tap it to pet it.
	var fav := GameData.favorite_creature()
	if fav:
		var shadow := ColorRect.new()
		shadow.color = Color(0.1, 0.2, 0.05, 0.35)
		shadow.size = Vector2(96, 14)
		shadow.position = Vector2((W - 96) / 2.0, ph * 0.72 + 4)
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(shadow)
		var pet := PetBeast.make(fav.art(home_form()), 192)
		pet.position = Vector2((W - 192) / 2.0, ph * 0.72 - 180)
		page.add_child(pet)
	if GameData.is_unlocked(&"home_beast"):
		page.add_child(_side_button("Favorite", "heart", "HOME BEAST", Vector2(W - 60, 118), open_favorite_picker))
	var play := UiKit.primary("PLAY", 60)
	play.name = "Play"
	play.position = Vector2(70, ph - 78.0)
	play.size = Vector2(W - 140, 60)
	play.pressed.connect(open_world_map)
	UiKit.trim(play)
	page.add_child(play)
	return page


## The form the home beast shows: the favourite's chosen form, never past the form it has
## reached; else the leader's own form.
func home_form() -> int:
	if GameData.owned.has(GameData.favorite):
		return mini(GameData.favorite_form, GameData.beast_form(GameData.favorite))
	var leader := GameData.favorite_creature()
	return GameData.beast_form(leader.id) if leader else 1


## Rebuilds the Play page in place (after the world or the home beast changes).
func rebuild_play_page() -> void:
	var old: Control = pages[&"play"]
	var area := old.get_parent()
	var page := _play_page()
	page.size = old.size
	page.visible = old.visible
	page.process_mode = old.process_mode
	area.add_child(page)
	area.move_child(page, old.get_index())
	old.free()
	pages[&"play"] = page


## Pick the beast (and its form) that lives on the home screen. Only forms with art can be
## picked; the choice is kept in the prefs file.
func open_favorite_picker() -> void:
	var box := popup("HOME BEAST")
	(box.get_parent() as Control).position = Vector2(14, maxf(40.0, (H - 560.0) / 2.0))
	(box.get_parent() as Control).size.x = W - 28
	var hint := UiKit.label("Pick a beast and a form. Pat it on the head!", 11)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var sel := {"c": GameData.favorite_creature(), "form": home_form()}
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	var forms := HBoxContainer.new()
	forms.name = "Forms"
	forms.add_theme_constant_override("separation", 6)
	box.add_child(forms)
	var refresh := func() -> void: pass
	refresh = func() -> void:
		for b: Button in grid.get_children():
			var on: bool = sel.c and b.name == String(sel.c.id)
			for st in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(st, UiKit.box(UiKit.CREAM, UiKit.GREEN if on else UiKit.CREAM_DARK, 3 if on else 2, 4))
		for i in forms.get_child_count():
			var fb: Button = forms.get_child(i)
			var c: CreatureData = sel.c
			fb.disabled = c == null or not c.has_form_art(i + 1) or i + 1 > GameData.beast_form(c.id)   # reached forms with art
			fb.text = c.form_name(i + 1) if c and not fb.disabled else "Form %d" % (i + 1)
			var on: Color = UiKit.GREEN if sel.form == i + 1 and not fb.disabled else UiKit.WOOD
			for st in [&"normal", &"hover", &"pressed", &"disabled"]:
				fb.add_theme_stylebox_override(st, UiKit.plate(on, st))
	for c in owned_beasts():
		var b := Button.new()
		b.name = String(c.id)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(56, 56)
		var pic := UiKit.pic(c.art(1).icon(), 1)
		pic.custom_minimum_size = Vector2.ZERO
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size = Vector2(48, 48)
		pic.position = Vector2(4, 4)
		b.add_child(pic)
		b.pressed.connect(func() -> void:
			sel.c = c
			if not c.has_form_art(sel.form) or sel.form > GameData.beast_form(c.id):
				sel.form = 1
			refresh.call())
		grid.add_child(b)
	for f in 3:
		var fb := UiKit.button("", 40, UiKit.WOOD, 11)
		fb.name = "Form%d" % (f + 1)
		fb.focus_mode = Control.FOCUS_NONE
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.clip_text = true
		fb.pressed.connect(func() -> void:
			sel.form = f + 1
			refresh.call())
		forms.add_child(fb)
	refresh.call()
	var ok := UiKit.button("SET", 48, UiKit.GREEN, 22)
	ok.name = "Set"
	ok.pressed.connect(func() -> void:
		if sel.c:
			GameData.set_favorite(sel.c.id, sel.form)
		pop()
		rebuild_play_page())
	box.add_child(ok)
	var close := UiKit.button("Close", 40, UiKit.WOOD, 16)
	close.pressed.connect(pop)
	box.add_child(close)


func _leader() -> CreatureData:
	var squad := GameData.squad_for(GameData.world.stages[0].config)
	return GameData.creatures.get(squad[0]) if not squad.is_empty() else null


## Stage select (pushed from PLAY): a tall painted map of the world that scrolls up and down,
## stage 1 at the bottom, stage 10 at the top; wooden stage discs on the painted road, the
## current stage green with the team leader beside it, boss stages badged with their boss.
func open_world_map() -> void:
	var screen := Control.new()
	screen.name = "WorldMap"
	var world: WorldData = GameData.world
	var bg := ColorRect.new()
	bg.color = UiKit.WOOD_DARK
	bg.size = Vector2(W, H)
	screen.add_child(bg)
	var head := _header(screen, "WORLD %d: %s" % [world.number, world.display_name.to_upper()])
	# The world tabs take the bottom strip when there is more than one world.
	var tabs_h := 56.0 if GameData.worlds.size() > 1 else 0.0
	var scroll := ScrollContainer.new()
	scroll.name = "MapScroll"
	scroll.position = Vector2(0, 46)
	scroll.size = Vector2(W, H - 46 - tabs_h)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	screen.add_child(scroll)
	var map_h := maxf(world.map_art.get_height() if world.map_art else 0.0, scroll.size.y)
	var content := Control.new()
	content.name = "MapContent"
	content.custom_minimum_size = Vector2(W, map_h)
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(content)
	if world.map_art:
		var art := TextureRect.new()
		art.name = "MapArt"
		art.texture = world.map_art
		# Ignore the texture's size, or the rect grows to it and the map spills off screen;
		# a map wider than the screen is cropped evenly on both sides.
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		art.clip_contents = true
		art.size = Vector2(W, map_h)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(art)
	var pts := stage_points(world, Vector2(W, map_h))
	if world.map_stops.is_empty():
		var path := _Dots.new()
		path.points = pts
		path.size = Vector2(W, map_h)
		content.add_child(path)
	for i in pts.size():
		content.add_child(_stage_node(i, pts[i]))
	var cur := current_stage()
	var leader := GameData.favorite_creature()
	if leader and cur < pts.size():
		var art := leader.art(home_form())
		var on := UiKit.pic(art.icon(), 1)
		on.name = "Leader"
		on.size = Vector2(48, 48)
		# Beside the disc, on the side away from its name tag.
		# Beside the disc, on the side away from its name tag; past the boss on a boss stage.
		var cur_stage: StageData = world.stages[cur]
		var gap := 26.0 + (boss_px(cur_stage.boss_rank) + 4.0 if stage_boss(cur_stage) else 0.0)
		on.position = pts[cur] + Vector2(-gap - 48.0 if _tag_right(pts[cur]) else gap, -26)
		on.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(on)
		_anim.append([on, art, 0.0])
	if tabs_h > 0.0:
		# Same wood board as the header, so the strip matches the top of the screen.
		var strip := Panel.new()
		strip.name = "WorldStrip"
		strip.add_theme_stylebox_override("panel", UiKit.panel(&"wood"))
		strip.position = Vector2(0, H - tabs_h)
		strip.size = Vector2(W, tabs_h)
		screen.add_child(strip)
		UiKit.trim(strip)
	_world_tabs(screen, Rect2(0, 0, W, H))
	head.move_to_front()
	push(screen)
	# Start with the current stage in view.
	scroll.scroll_vertical = int(clampf(pts[cur].y - scroll.size.y * 0.6, 0.0, map_h - scroll.size.y)) if cur < pts.size() else int(map_h)


## Stage disc centres in map content pixels: the world's painted stops (a map wider than the
## screen is cropped evenly on both sides), else a wave winding up the map.
static func stage_points(world: WorldData, area: Vector2) -> Array[Vector2]:
	if world.map_stops.is_empty():
		return map_points(world.planned_stages, Rect2(Vector2(0, 70), area - Vector2(0, 130)))
	var crop: float = ((world.map_art.get_width() if world.map_art else W) - W) / 2.0
	var pts: Array[Vector2] = []
	for p in world.map_stops:
		pts.append(Vector2(p.x - crop, p.y))
	return pts


## One tab per world along the bottom of the map; the shown world is green.
func _world_tabs(screen: Control, frame: Rect2) -> void:
	var n := GameData.worlds.size()
	if n < 2:
		return
	var w := 104.0
	var x := (W - n * w - (n - 1) * 8.0) / 2.0
	for i in n:
		var wd: WorldData = GameData.worlds[i]
		var b := UiKit.button("WORLD %d" % wd.number, 40, UiKit.GREEN if wd == GameData.world else UiKit.WOOD, 16)
		b.name = "World%d" % wd.number
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(x + i * (w + 8.0), frame.end.y - 48)
		b.size = Vector2(w, 40)
		if GameData.world_open(wd):
			b.pressed.connect(show_world.bind(wd))
		else:
			var lk := UiKit.icon_pic("lock", 16)
			lk.position = Vector2(w - 20, 4)
			lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(lk)
			var before: WorldData = GameData.worlds[i - 1]
			b.pressed.connect(func() -> void:
				UiKit.toast(self, "Clear %d-%d %s to open World %d." % [before.number, before.stages.size(), before.stages[-1].display_name, wd.number]))
		screen.add_child(b)


## Switches the stage map (and the Play tab's world) to w.
func show_world(wd: WorldData) -> void:
	if wd == GameData.world:
		return
	GameData.world = wd
	# The home screen behind the map follows: its backdrop and the Play page's world ribbon.
	get_node("BackdropLayer").free()
	_build_backdrop()
	rebuild_play_page()
	pop()
	open_world_map()


## Index of the stage to play next: the first one not cleared yet (the last one once all are).
static func current_stage() -> int:
	var stages := GameData.world.stages
	for i in stages.size():
		if not GameData.cleared.has(stages[i].id):
			return i
	return maxi(stages.size() - 1, 0)


## Stage disc centres, stage 1 at the bottom, winding left and right up the map in a gentle wave.
static func map_points(n: int, area: Rect2) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for i in n:
		var k := float(i) / maxf(n - 1, 1)
		var x := area.get_center().x + area.size.x * 0.3 * sin(k * PI * 2.2 + 0.4)
		pts.append(Vector2(x, area.end.y - k * area.size.y).round())
	return pts


## Wood header strip with a back button and a title; returns it.
func _header(screen: Control, text: String) -> Control:
	var head := Panel.new()
	head.add_theme_stylebox_override("panel", UiKit.panel(&"wood"))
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
	# Between the back button and the right edge; a long title drops to the next text size.
	var l := UiKit.label(text, 22, UiKit.GOLD, 6)
	if l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x > W - 100.0:
		l.add_theme_font_size_override("font_size", 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(W - 96.0, 40)
	l.position = Vector2(48, 4)
	head.add_child(l)
	UiKit.trim(head)
	return head


## Stage name tags go on the side of the disc with more room.
static func _tag_right(at: Vector2) -> bool:
	return at.x < W / 2.0


## A stage disc: wood with a cream number, its name on a cream tag beside it; green for the
## stage to play next, gold-rimmed with a tick once cleared; dim with a lock for stages not
## built yet (tapping says so). A boss stage shows its boss over the disc, the final boss
## bigger and on a red disc.
func _stage_node(i: int, at: Vector2) -> Control:
	var world: WorldData = GameData.world
	var built := i < world.stages.size()
	var stage: StageData = world.stages[i] if built else null
	var open := built and GameData.stage_open(stage)
	var current_node := open and i == current_stage()
	var done := open and GameData.cleared.has(stage.id)
	var rank := stage.boss_rank if open else 0
	var b := Button.new()
	b.name = "Stage%d" % (i + 1)
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(44, 44)
	b.position = at - b.size / 2.0
	b.pivot_offset = b.size / 2.0
	var fill := UiKit.GREEN if current_node else (UiKit.RED if rank == 2 else (UiKit.WOOD if open else Color("9c7a5c")))
	for st in ["normal", "hover", "pressed", "focus"]:
		var box := UiKit.box(fill, UiKit.GOLD if done else UiKit.OUTLINE, 3, 22)
		box.border_width_bottom = 5
		b.add_theme_stylebox_override(st, box)
	b.text = "%d" % (i + 1)
	b.add_theme_font_size_override("font_size", 22)
	var right := _tag_right(at)
	if built:
		var tag := _map_label("Tag", "%s  Lv %d" % [stage.display_name, stage.rec_level], UiKit.CREAM, UiKit.WOOD, UiKit.INK, 0)
		b.add_child(tag)
		# Centred on the disc's height, beside it.
		tag.position = Vector2(48.0 if right else -4.0 - tag.size.x, 22.0 - tag.size.y / 2.0)
		if done:
			# Icons, not symbol characters: the UI font has no ✔ or ★ glyphs.
			var star := UiKit.icon_pic("star", 16)
			star.name = "Cleared"
			star.position = Vector2(30, -6)
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(star)
		if rank > 0:
			_boss_badge(b, stage, rank, right)
		if open:
			b.pressed.connect(open_prebattle.bind(stage))
		else:
			b.modulate = Color(0.85, 0.85, 0.85)
			var lk := UiKit.icon_pic("lock", 24)
			lk.name = "Lock"
			lk.position = Vector2(26, 24)
			lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(lk)
			b.pressed.connect(func() -> void:
				UiKit.toast(self, "Clear stage %d-%d first." % [world.number, i]))
	else:
		b.modulate = Color(1, 1, 1, 0.85)
		var lk := UiKit.icon_pic("lock", 24)
		lk.position = Vector2(26, 24)
		b.add_child(lk)
		b.pressed.connect(func() -> void:
			UiKit.toast(self, "Stage %d-%d is coming soon!" % [world.number, i + 1]))
	if current_node:
		_pulse = b
	return b


## The stage's boss standing behind the disc with a MINI BOSS / BOSS plate under its name tag.
func _boss_badge(b: Button, stage: StageData, rank: int, right: bool) -> void:
	var boss := stage_boss(stage)
	if boss:
		# Beside the disc on the side away from the name tag, centred on it, so the stages above
		# and below never cover it (test_map_nothing_overlaps).
		var px := boss_px(rank)
		var face := UiKit.pic(boss.icon(), 1)
		face.name = "Boss"
		face.custom_minimum_size = Vector2.ZERO
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.size = Vector2(px, px)
		face.position = Vector2(-4.0 - px if right else 48.0, 22.0 - px / 2.0)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(face)
	var plate := _map_label("BossPlate", "MINI BOSS" if rank == 1 else "WORLD BOSS", UiKit.RED, UiKit.OUTLINE, UiKit.GOLD, 2)
	# Right under the name tag.
	var tag: Control = b.find_child("Tag", false, false)
	plate.position = Vector2(48.0 if right else -4.0 - plate.size.x, tag.position.y + tag.size.y + 1.0)
	b.add_child(plate)


## A small label plate on the map (stage name, boss plate), sized to its text now so the
## layout and test_map_nothing_overlaps see its real size.
func _map_label(id: String, text: String, fill: Color, border: Color, color: Color, outline: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = id
	var sb := UiKit.box(fill, border, 2, 4)
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label(text, 11, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.size = p.get_combined_minimum_size()
	return p


## Size of a boss's picture on the map: mini boss smaller than the world boss.
static func boss_px(rank: int) -> float:
	return 40.0 if rank == 1 else 52.0


## The boss that ends a stage (its last boss wave's monster), or null.
static func stage_boss(stage: StageData) -> MonsterData:
	for w in range(stage.config.waves.size() - 1, -1, -1):
		var wd: WaveData = stage.config.waves[w]
		if wd.boss and wd.boss_monster:
			return wd.boss_monster
	return null


const FRAME_ART := preload("res://assets/ui/summon/frame.png")
var _summon_refresh: Callable


## Summon tab: a scrolling list of banners (the running event's on top, the standard one under
## it), each with its own art, buttons, pity counter and odds, all read from the banner file the
## roll uses (gacha-economy rules 2 and 3). On top, one chip per ticket kind the banners take
## (Pull Tickets, Limited Tickets): its icon and count; tap says where it comes from.
func _summon_page() -> Control:
	var page := Control.new()
	page.name = "Summon"
	var scroll := ScrollContainer.new()
	scroll.name = "SummonScroll"
	scroll.size = Vector2(W, H - TOP_H - BAR_H)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(scroll)
	var pad := MarginContainer.new()
	pad.custom_minimum_size = Vector2(W, 0)
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(pad)
	var list := VBoxContainer.new()
	list.name = "Banners"
	list.add_theme_constant_override("separation", 12)
	pad.add_child(list)
	var tix := HBoxContainer.new()
	tix.name = "Tickets"
	tix.alignment = BoxContainer.ALIGNMENT_CENTER
	tix.add_theme_constant_override("separation", 10)
	list.add_child(tix)
	var banners: Array[BannerData] = []
	if event and event.banner:
		banners.append(event.banner)
	banners.append(GameData.banners[&"standard"])
	var kinds: Array[TicketData] = []
	for b in banners:
		if not kinds.any(func(k: TicketData) -> bool: return k.id == b.ticket.id):
			kinds.append(b.ticket)
	kinds.sort_custom(func(a: TicketData, b: TicketData) -> bool: return a.id == &"tickets")  # Pull Tickets first
	var counts: Array[Label] = []
	for k in kinds:
		var chip := UiKit.chip(k.icon_name, "", 112)
		chip.name = "Chip_%s" % k.id
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				UiKit.toast(self, k.sources))
		tix.add_child(chip)
		counts.append(chip.get_node("Value"))
	var refreshers: Array[Callable] = []
	for banner in banners:
		refreshers.append(_banner_block(list, banner, banner.pity_group == &"limited"))
	_summon_refresh = func() -> void:
		for i in kinds.size():
			counts[i].text = str(GameData.tickets(kinds[i].id))
		for f in refreshers:
			f.call()
	_summon_refresh.call()
	return page


## One banner on the Summon tab: framed art with its buttons, then a card with its pity counter
## and odds. Returns the function that refreshes its pity line.
func _banner_block(list: VBoxContainer, banner: BannerData, limited: bool) -> Callable:
	var w := W - 24
	var ev: EventData = event if event and event.banner == banner else null
	var show: ShowcaseData = banner.showcase
	var fc: CreatureData = GameData.creatures.get(banner.featured[0]) if not banner.featured.is_empty() else null
	var frame_h := 260.0 if show and fc else 196.0
	# The picture (or the showcase) inside a painted 9-slice frame, the summon buttons on their
	# plates below it.
	var block := Control.new()
	block.name = "Banner_%s" % banner.id
	block.custom_minimum_size = Vector2(w, frame_h + 56)
	list.add_child(block)
	var frame := Control.new()
	frame.name = "Frame"
	frame.size = Vector2(w, frame_h)
	frame.clip_contents = true
	block.add_child(frame)
	if show and fc:
		var sc := BannerShowcase.make(show, fc, frame.size - Vector2(16, 16))
		sc.position = Vector2(8, 8)
		sc.uncovered = func() -> bool: return stack.is_empty()
		frame.add_child(sc)
	else:
		var sky: Control
		if banner.art:
			sky = UiKit.pic(banner.art, 1)
			sky.name = "BannerArt"
			(sky as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		else:
			sky = ColorRect.new()
			(sky as ColorRect).color = Color("3d5f9a") if limited else Color("6f9a4a")
		sky.position = Vector2(8, 8)
		sky.size = frame.size - Vector2(16, 16)
		sky.custom_minimum_size = Vector2.ZERO
		sky.clip_contents = true
		frame.add_child(sky)
		if fc:
			var art := fc.art(1)
			var pic := UiKit.pic(art.icon(), 3)
			pic.size = Vector2(144, 144)
			pic.position = Vector2(w - 160, 30)
			frame.add_child(pic)
			_anim.append([pic, art, 0.5])
	var border := NinePatchRect.new()
	border.name = "Border"
	border.texture = FRAME_ART
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		border.set_patch_margin(side, 14)
	border.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	border.size = frame.size
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(border)
	var top := 12.0
	if banner.name_art:
		var sign := UiKit.pic(banner.name_art, 1)
		sign.name = "BannerName"
		sign.position = Vector2(12, top)
		sign.size = banner.name_art.get_size()
		frame.add_child(sign)
		top += banner.name_art.get_height()
	else:
		var title := UiKit.title(banner.display_name.to_upper(), 33)
		title.position = Vector2(14, 18)
		title.size = Vector2(170, 80)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		frame.add_child(title)
		top = 98.0
	if limited:
		var badge := PanelContainer.new()
		badge.name = "LimitedBadge"
		badge.add_theme_stylebox_override("panel", UiKit.box(Color("7a3c8c", 0.92), UiKit.OUTLINE, 2, 6))
		badge.position = Vector2(16, top + 2)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(UiKit.label("LIMITED %s" % UiKit.RARITY_NAMES[UiKit.RARITY_NAMES.size() - 1].to_upper(), 11))
		frame.add_child(badge)
	var timer_l: Label
	if ev:
		var chip := PanelContainer.new()
		chip.name = "TimerChip"
		chip.add_theme_stylebox_override("panel", UiKit.panel(&"well"))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		timer_l = UiKit.label("", 16)
		timer_l.name = "Timer"
		chip.add_child(timer_l)
		frame.add_child(chip)
		chip.position = Vector2(w - 12 - 150, 12)
		chip.size = Vector2(150, 30)
		timer_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var tick := func() -> void:
			var preview := GameData.event_is_preview(ev)
			var tt: Array = ev.timer_text(int(Time.get_unix_time_from_system()), preview)
			timer_l.text = tt[0]
			timer_l.add_theme_font_size_override("font_size", 11 if preview else 16)
			timer_l.add_theme_color_override("font_color", Color("ff6a5a") if tt[1] else UiKit.TEXT)
		tick.call()
		var clock := Timer.new()
		clock.wait_time = 1.0
		clock.autostart = true
		clock.timeout.connect(tick)
		frame.add_child(clock)
	# INFO: everything this banner can give. FEATURED (banners with a featured beast): its info.
	var info := UiKit.button("INFO", 28, UiKit.WOOD, 16)
	info.name = "Info"
	info.size = Vector2(70, 28)
	info.position = Vector2(w - 12 - 70, 48 if ev else 12)
	info.pressed.connect(open_banner_pool.bind(banner))
	frame.add_child(info)
	if fc:
		var feat := UiKit.button("FEATURED", 28, UiKit.GOLD_DARK, 16)
		feat.name = "Featured"
		feat.size = Vector2(104, 28)
		feat.position = info.position - Vector2(104 + 6, 0)
		feat.pressed.connect(open_beast_info.bind(fc, 1))
		frame.add_child(feat)
	UiKit.trim(frame)
	for i in 2:
		var n := 1 if i == 0 else banner.multi_count
		var plate: Texture2D = banner.button_art[i] if banner.button_art.size() > i else null
		var b: Button
		if plate:
			b = UiKit.art_button("%dx SUMMON" % n, plate, 50, 16, banner.ticket.icon())
		else:
			b = UiKit.button("%dx SUMMON" % n, 50, [UiKit.RED, UiKit.GOLD_DARK][i], 16)
		b.name = "Summon%d" % n
		b.position = Vector2(2 + i * (w / 2.0 + 2), frame_h + 4)
		b.size = Vector2(w / 2.0 - 4, 50)
		b.pressed.connect(summon.bind(banner, n))
		block.add_child(b)
	# Pity and odds, read from the banner file (gacha-economy rule 3).
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card())
	var box := VBoxContainer.new()
	card.add_child(box)
	var odds := ""
	for r in range(banner.base_rates.size() - 1, -1, -1):
		odds += "%s %.1f%%   " % [UiKit.RARITY_NAMES[r], banner.base_rates[r] * 100.0]
	var pity_l := UiKit.label("", 16, UiKit.INK, 0)
	pity_l.name = "Pity"
	pity_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pity_l.custom_minimum_size = Vector2(w - 40, 0)
	pity_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(pity_l)
	var featured_line := "Every beast you already have gives shards for its stars."
	if fc and banner.featured_chance >= 1.0:
		featured_line = "Every Legendary here is %s." % fc.display_name
	elif fc:
		featured_line = "%s is %d%% of Legendaries here, the rest are Standard Den Legendaries. Miss once and the next Legendary is %s." % [
				fc.display_name, roundi(banner.featured_chance * 100.0), fc.display_name]
	var lines := [odds.strip_edges(),
			"With pity, Legendaries come at %.2f%% overall. Chance rises from pull %d; certain by pull %d. Pity carries over to the next %s banner." % [
				Gacha.effective_top_rate(banner) * 100.0, banner.soft_pity_start, banner.hard_pity, banner.pity_group],
			featured_line]
	if ev:
		var after := Time.get_date_string_from_unix_time(ev.end_unix())
		lines.append("Last day %s (ends %s, 00:00 UTC)." % [EventData.short_date(ev.end_date), EventData.short_date(after)])
	for line in lines:
		var l := UiKit.label(line, 11, UiKit.INK, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w - 40, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	list.add_child(card)
	return func() -> void:
		var st := GameData.pity_for(banner)
		pity_l.text = "Legendary certain within %d pulls" % Gacha.pulls_to_hard_pity(banner, st.pulls_since_top)
		if st.featured_guaranteed and not banner.featured.is_empty():
			pity_l.text += " - and it will be %s" % (fc.display_name if fc else "the featured one")


## Summons on a banner. The pull is granted and saved first, then the reveal plays (a tap
## skips it). Too few tickets: says where free tickets come from, never pushes the shop.
func summon(banner: BannerData, count: int) -> void:
	var res := GameData.summon(banner, count)
	if res.is_empty():
		UiKit.toast(self, "Not enough %s (%d needed). %s" % [banner.ticket.display_name, banner.ticket_cost * count, banner.ticket.sources])
		return
	if _summon_refresh.is_valid():
		_summon_refresh.call()
	if _beasts_refresh.is_valid():
		_beasts_refresh.call()
	push(SummonReveal.make(res, GameData.creatures, pop))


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
		"Win a run while the event is on: +%d %s (daily event quests come later)." % [event.tokens_per_win, event.currency_name],
		"Trade %d %s for 1 %s (up to %d). Enough for a guaranteed %s, free. %s never expire." % [
			event.ticket_price, event.currency_name, event.banner.ticket.display_name.trim_suffix("s"), event.ticket_cap,
			c.display_name if c else "creature", event.banner.ticket.display_name],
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
	# Ticket exchange: event currency for the event banner's tickets (limited_events.md).
	var y := H - TOP_H - BAR_H - 104
	var have := UiKit.label("", 16, UiKit.TEXT, 3)
	have.name = "ExchangeInfo"
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	have.position = Vector2(0, y)
	have.size = Vector2(W, 22)
	page.add_child(have)
	var kind := event.banner.ticket
	var refresh := func() -> void:
		have.text = "%s: %d   ·   traded %d/%d" % [event.currency_name, GameData.event_tokens(event), GameData.tickets_bought(event), event.ticket_cap]
	refresh.call()
	for i in 2:
		var n := 1 if i == 0 else 10
		var b := UiKit.button("GET %d FOR %d" % [n, event.ticket_price * n], 48, UiKit.GREEN, 16)
		b.name = "Trade%d" % n
		b.icon = kind.icon()
		b.expand_icon = false
		b.position = Vector2(20 + i * (W - 40) / 2.0, y + 28)
		b.size = Vector2((W - 40) / 2.0 - 6, 48)
		b.pressed.connect(func() -> void:
			if GameData.exchange_tickets(event, n):
				UiKit.toast(self, "+%d %s" % [n, kind.display_name])
				refresh.call()
				if _summon_refresh.is_valid():
					_summon_refresh.call()
			elif GameData.tickets_bought(event) + n > event.ticket_cap:
				UiKit.toast(self, "That is the most %s this event can give." % kind.display_name)
			else:
				UiKit.toast(self, "Not enough %s. Win runs while the event is on." % event.currency_name))
		page.add_child(b)
	return page


var _beasts_refresh: Callable


## Beasts tab: every creature the player owns, to look at and (with save) level up and evolve.
## The team for a stage is picked on the pre-battle screen, from these.
func _beasts_page() -> Control:
	var page := Control.new()
	page.name = "Beasts"
	var ph := H - TOP_H - BAR_H
	var rib := UiKit.ribbon("MY BEASTS", 180)
	rib.position = Vector2((W - 180) / 2.0, 4)
	page.add_child(rib)
	var count := UiKit.label("", 11)
	count.name = "Count"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.position = Vector2(0, 42)
	count.size = Vector2(W, 16)
	page.add_child(count)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 62)
	scroll.size = Vector2(W - 24, ph - 62 - 8)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	_beasts_refresh = func() -> void:
		for n in grid.get_children():
			n.queue_free()
		_anim = _anim.filter(func(e: Array) -> bool:
			return is_instance_valid(e[0]) and not (e[0] as Node).is_queued_for_deletion())
		for c in owned_beasts():
			grid.add_child(_beast_tile(c, GameData.beast_form(c.id)))
		count.text = "%d of %d beasts found. Tap one to see it." % [GameData.owned.size(), GameData.creatures.size()]
	_beasts_refresh.call()
	return page


## Owned creatures, rarest first, then by name.
static func owned_beasts() -> Array[CreatureData]:
	var out: Array[CreatureData] = []
	for id in GameData.owned:
		if GameData.creatures.has(id):
			out.append(GameData.creatures[id])
	out.sort_custom(func(x: CreatureData, y: CreatureData) -> bool:
		return x.rarity > y.rarity if x.rarity != y.rarity else x.display_name < y.display_name)
	return out


## A beast in the collection grid: a cream card framed in its rarity colour, the rarity name on
## a glowing badge in its own strip at the top, the beast in the middle (nothing drawn over it),
## then its name and level.
func _beast_tile(c: CreatureData, form: int) -> Control:
	var b := Button.new()
	b.name = String(c.id)
	b.custom_minimum_size = Vector2(78, 104)
	var rc: Color = UiKit.RARITY_COLORS[c.rarity]
	var box := UiKit.box(UiKit.CREAM.lerp(rc, 0.12), rc.darkened(0.25), 3, 4)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, box)
	b.pressed.connect(func() -> void: open_beast(c))
	var badge := RarityBadge.make(c.rarity, 70)
	badge.position = Vector2(4, 4)
	b.add_child(badge)
	var art := c.art(form)
	var pic := UiKit.pic(art.icon(), 1)
	pic.name = "Pic"
	pic.custom_minimum_size = Vector2.ZERO
	pic.size = Vector2(78, 48)
	pic.position = Vector2(0, 24)
	b.add_child(pic)
	var n := UiKit.label(c.form_name(form), 11, UiKit.INK, 0)
	n.name = "BeastName"
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.position = Vector2(0, 72)
	n.size = Vector2(78, 16)
	b.add_child(n)
	var lv := UiKit.label("Lv %d" % int(GameData.beast(c.id).get("level", 1)), 11, Color(UiKit.INK, 0.7), 0)
	lv.name = "Level"
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.position = Vector2(0, 86)
	lv.size = Vector2(78, 14)
	b.add_child(lv)
	return b


## A beast's page (progression.md section 3): the beast in its saved form, its level, stars and
## shards, and the three ways to grow it. Each button shows its price, or what it still needs
## when it can't be used yet; an action spends, saves, then redraws the page.
func open_beast(c: CreatureData) -> void:
	var b: Dictionary = GameData.beast(c.id)
	var form := GameData.beast_form(c.id)
	var level := int(b.get("level", 1))
	var stars := int(b.get("stars", 1))
	var shards := int(b.get("shards", 0))
	var rules := GameData.progression
	var box := popup(c.form_name(form).to_upper())
	box.get_parent().name = "BeastPage"
	box.add_theme_constant_override("separation", 6)
	var rc: Color = UiKit.RARITY_COLORS[c.rarity]
	var badge_row := CenterContainer.new()
	badge_row.add_child(RarityBadge.make(c.rarity, 110, 16))
	box.add_child(badge_row)
	var tags := UiKit.label("%s  ·  %s  ·  Form %d of 3" % [String(c.element).capitalize(), String(c.role).capitalize(), form], 16, rc)
	tags.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tags)
	var art := c.art(form)
	var pic := UiKit.pic(art.icon(), 3)
	pic.custom_minimum_size = Vector2(0, 120)
	box.add_child(pic)
	_anim.append([pic, art, 0.0])
	# Level and stars on one line: "Lv 7 / 10" and five star icons, lit up to its stars.
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 2)
	var lv := UiKit.label("Lv %d / %d   " % [level, rules.level_cap(form)], 22, UiKit.GOLD)
	lv.name = "LevelText"
	line.add_child(lv)
	for i in rules.max_stars():
		var st := UiKit.icon_pic("star", 16)
		st.modulate = Color.WHITE if i < stars else Color(0.2, 0.1, 0.05, 0.6)
		line.add_child(st)
	box.add_child(line)
	var power := UiKit.label("Damage x%.2f from level and stars" % GameData.beast_power(c.id), 11, UiKit.TEXT)
	power.name = "Power"
	power.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(power)
	# Shards toward the next star.
	var next_star := GameData.star_cost(c.id)
	var meter := Meter.make(maxi(1, next_star), UiKit.RARITY_COLORS[c.rarity] if c.rarity > 0 else UiKit.GREEN,
			"SHARDS" if next_star > 0 else "MAX STARS", W - 84, 22)
	meter.name = "ShardMeter"
	box.add_child(meter)
	meter.set_instant.call_deferred(mini(shards, maxi(1, next_star)) if next_star > 0 else 1)
	# The three ways to grow: a price when it can be used, else the reason.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var lcost := GameData.level_cost(c.id)
	var ltreats := GameData.level_treats(c.id)
	var can_level := lcost > 0 and GameData.currency("coins") >= lcost and GameData.currency("treats") >= ltreats
	var missing := GameData.evolve_missing(c.id)
	var specs := [
		["LevelUp", "LEVEL UP", UiKit.GREEN, "coin", lcost, can_level,
			"Max level for this form" if lcost == 0 else "Need %d Coins and %d Treats (from stages)" % [lcost, ltreats], GameData.level_up],
		["StarUp", "STAR UP", UiKit.GOLD_DARK, "star", next_star, next_star > 0 and shards >= next_star,
			"Max stars" if next_star == 0 else "Need %d shards (duplicate summons)" % next_star, GameData.star_up],
		["Evolve", "EVOLVE", UiKit.RED, "sunseed", 0, missing.is_empty(),
			"Needs " + ", ".join(missing), GameData.evolve],
	]
	for sp in specs:
		var btn := UiKit.button(sp[1], 44, sp[2] if sp[5] else UiKit.WOOD, 16)
		btn.name = sp[0]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if sp[0] == "LevelUp" and lcost > 0:
			btn.text = "LEVEL UP\n%d c  ·  %d t" % [lcost, ltreats]
			btn.add_theme_font_size_override("font_size", 11)
		elif int(sp[4]) > 0:
			btn.text = "%s\n%d" % [sp[1], sp[4]]
			btn.add_theme_font_size_override("font_size", 11)
		if sp[5]:
			btn.pressed.connect(_grow.bind(c, sp[0], sp[7]))
		else:
			var why: String = sp[6]
			btn.pressed.connect(func() -> void: UiKit.toast(self, why))
		row.add_child(btn)
	box.add_child(row)
	var hint := UiKit.label("Ready to evolve!" if missing.is_empty() else "Evolve: " + ", ".join(missing), 11,
			UiKit.GOLD if missing.is_empty() else UiKit.TEXT)
	hint.name = "EvolveHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(W - 84, 0)
	box.add_child(hint)
	var wallet := UiKit.label("Coins %d  ·  Treats %d  ·  Sunseeds %d  ·  Shards %d" % [GameData.currency("coins"), GameData.currency("treats"), GameData.currency("sunseeds"), shards], 11, UiKit.TEXT)
	wallet.name = "Wallet"
	wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(wallet)
	var info := UiKit.button("INFO: FORMS AND ABILITIES", 36, UiKit.WOOD, 16)
	info.name = "Info"
	info.pressed.connect(open_beast_info.bind(c, form))
	box.add_child(info)
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 6)
	var fav := UiKit.button("HOME BEAST", 36, UiKit.WOOD, 16)
	fav.name = "SetFavorite"
	fav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fav.pressed.connect(func() -> void:
		GameData.set_favorite(c.id, form)
		rebuild_play_page()
		UiKit.toast(self, "%s now lives on the home screen!" % c.form_name(form)))
	two.add_child(fav)
	var close := UiKit.button("Close", 36, UiKit.WOOD, 16)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(pop)
	two.add_child(close)
	box.add_child(two)
	(box.get_parent() as Control).position.y = maxf(20.0, (H - 640.0) / 2.0 + 10.0)


## Spends and saves first (one action, one write), then redraws the page and the counters;
## an evolution plays its moment on top.
func _grow(c: CreatureData, what: String, action: Callable) -> void:
	var before := GameData.beast_form(c.id)
	if not action.call(c.id):
		return
	pop()
	open_beast(c)
	_refresh_top_bar()
	if _beasts_refresh.is_valid():
		_beasts_refresh.call()
	match what:
		"LevelUp":
			UiKit.toast(self, "%s is now level %d!" % [c.form_name(before), int(GameData.beast(c.id).level)])
		"StarUp":
			UiKit.toast(self, "%s gained a star!" % c.form_name(before))
		"Evolve":
			push(EvolveMoment.make(c, before, GameData.beast_form(c.id),
					GameData.progression.level_cap(GameData.beast_form(c.id)), GameData.reduce_flashing, pop))


## The full info screen of a beast: every form, its ability and numbers, where to get it.
func open_beast_info(c: CreatureData, form := 1) -> void:
	var info := BeastInfo.make(c, form, GameData.owned.has(c.id), beast_source(c), pop)
	info.on_try = try_in_battle.bind(c)
	push(info)


## The practice battle: this beast leads a squad against dummy monsters that never die, in the
## form picked (switchable there). Costs nothing and pays nothing; leaving comes back here.
func try_in_battle(form: int, c: CreatureData) -> void:
	GameData.practice = {"creature": c.id, "form": form}
	get_tree().change_scene_to_file(RUN_SCENE)


## A banner's whole pool by rarity, with its rates; a beast opens its info screen on top.
func open_banner_pool(banner: BannerData) -> void:
	push(BannerPool.make(banner, GameData.pool_by_rarity(banner), pop, func(c: CreatureData) -> void: open_beast_info(c, 1)))


## Where a beast comes from, in one line, from the same banner and event data the roll uses.
static func beast_source(c: CreatureData) -> String:
	var rarity: String = UiKit.RARITY_NAMES[c.rarity]
	if c.event_id != &"" and GameData.events.has(c.event_id):
		var ev: EventData = GameData.events[c.event_id]
		var b := ev.banner
		return "Limited: only on the %s banner (%s, last day %s). It is %d%% of the Legendaries there; miss once and the next is %s. Certain within %d pulls of a Legendary." % [
			b.display_name, ev.display_name, EventData.short_date(ev.end_date), roundi(b.featured_chance * 100.0), c.display_name, b.hard_pity]
	var standard: BannerData = GameData.banners.get(&"standard")
	if standard:
		return "Summon on the %s (%s, %.0f%% chance per pull for any %s), and on limited banners. Duplicates give shards." % [
			standard.display_name, rarity, standard.base_rates[c.rarity] * 100.0, rarity]
	return rarity


func _soon_page(icon: String, title_text: String, text: String) -> Control:
	var page := Control.new()
	page.name = title_text.capitalize()
	var rib := UiKit.ribbon(title_text, 200)
	rib.position = Vector2((W - 200) / 2.0, 30)
	page.add_child(rib)
	var pic := UiKit.icon_pic(icon, 96)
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


## Event tab with no event running: it stays in the tab bar and says more events are coming.
func _no_event_page() -> Control:
	var page := _soon_page("tab_event", "EVENTS", "No event is running right now. Limited events bring their own beast, banner and rewards - check back soon!")
	page.name = "Event"
	var soon: Label = page.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "COMING IN THE NEXT UPDATE")[0]
	soon.text = "STAY TUNED FOR UPCOMING EVENTS"
	soon.name = "StayTuned"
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
	if stack.is_empty():
		maybe_guide.call_deferred()


## Pre-battle for a stage; a stage's story plays first, once (onboarding.md 3.1).
func open_prebattle(stage: StageData) -> void:
	if stage.story_before and not GameData.seen("stories", stage.story_before.id):
		play_story(stage.story_before, _open_prebattle.bind(stage))
		return
	_open_prebattle(stage)


func _open_prebattle(stage: StageData) -> void:
	var forms := {}
	for id in GameData.owned:
		forms[id] = GameData.beast_form(id)
	var pb := PreBattle.make(stage, GameData.world, GameData.creatures, forms,
			func(team: Array[StringName]) -> void:
				GameData.squad = team
				start_stage(stage), pop, GameData.squad_for(stage.config), GameData.owned)
	for id in GameData.owned:
		pb.levels[id] = int(GameData.beast(id).get("level", 1))
	pb.guest_level = GameData.guest_level()
	pb.cost = GameData.run_cost(stage)
	push(pb)


## The new player's start: the intro comic, then the tutorial battle.
func begin_story() -> void:
	if get_tree().current_scene != self:   # a hub built in a test or preview never leaves
		return
	play_story(GameData.new_player.intro, start_stage.bind(GameData.new_player.tutorial))


## Plays a comic scene over the hub, then `after`. With no scene, or one already seen (and
## `again` false), goes straight to `after`.
func play_story(s: StoryData, after: Callable = Callable(), again := false) -> void:
	if s == null or (GameData.seen("stories", s.id) and not again):
		if after.is_valid():
			after.call()
		return
	var v := StoryView.make(s, GameData.creatures)
	v.finished.connect(GameData.mark_seen.bind("stories", s.id))
	if after.is_valid():
		v.finished.connect(after, CONNECT_DEFERRED)
	add_child(v)


## Pays the run's energy (none for a World 1 first clear) and starts it; short of energy, says
## when the next point comes.
func start_stage(stage: StageData) -> void:
	if not GameData.start_run(stage):
		var wait := GameData.energy_wait()
		UiKit.toast(self, "Not enough energy. Next point in %d:%02d." % [wait / 60, wait % 60])
		return
	GameData.current_stage = stage
	GameData.hub_tab = &"play"
	get_tree().change_scene_to_file(RUN_SCENE)


## The beginner login gift: seven days of gifts in a row, today's lit; CLAIM grants and saves
## first, then the popup shows what came (mobile-meta-ui claim moment).
func open_login_gift() -> void:
	var box := popup("DAILY GIFT")
	box.get_parent().get_parent().name = "LoginGift"
	(box.get_parent() as Control).position.y = 120
	var today := int(GameData.login.day)
	var grid := GridContainer.new()
	grid.name = "Days"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	var days: Array[Dictionary] = GameData.login_rules.days
	for i in days.size():
		var card := PanelContainer.new()
		card.name = "Day%d" % (i + 1)
		var lit := i == today and GameData.login_claimable()
		card.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM if lit else UiKit.WOOD_DARK, UiKit.GOLD if lit else UiKit.EDGE, 3 if lit else 2, 6))
		card.custom_minimum_size = Vector2(66, 78)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.add_child(UiKit.label("DAY %d" % (i + 1), 11, UiKit.INK if lit else UiKit.CREAM, 0 if lit else 2))
		for k: String in days[i]:
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 0)
			r.add_child(UiKit.icon_pic(reward_icon(k), 16))
			r.add_child(UiKit.label(str(days[i][k]), 11, UiKit.INK if lit else UiKit.CREAM, 0 if lit else 2))
			v.add_child(r)
		if i < today:
			v.modulate = Color(1, 1, 1, 0.45)
		card.add_child(v)
		grid.add_child(card)
	box.add_child(grid)
	var claim := UiKit.primary("CLAIM", 48)
	claim.name = "Claim"
	claim.disabled = not GameData.login_claimable()
	claim.pressed.connect(func() -> void:
		var got := GameData.claim_login()
		pop()
		_refresh_top_bar()
		var parts: Array[String] = []
		for k: String in got:
			parts.append("+%d %s" % [got[k], reward_name(k)])
		UiKit.toast(self, "  ".join(parts)))
	box.add_child(claim)


## Icon for a reward key (a currency id or "shards:<creature id>").
static func reward_icon(key: String) -> String:
	if key.begins_with("shards:"):
		return "shard"
	return {"coins": "coin", "gems_free": "gem", "tickets": "ticket", "sunseeds": "sunseed", "treats": "treat"}.get(key, "star")


func reward_name(key: String) -> String:
	if key.begins_with("shards:"):
		var c: CreatureData = GameData.creatures.get(StringName(key.trim_prefix("shards:")))
		return "%s shards" % (c.display_name if c else "beast")
	return {"coins": "Coins", "gems_free": "Gems", "tickets": "Pull Tickets", "sunseeds": "Sunseeds", "treats": "Treats"}.get(key, key)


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
	var sb := UiKit.panel(&"wood")
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(30, 200)
	panel.size = Vector2(W - 60, 0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UiKit.title(title_text, 33))
	push(layer)
	return box


## Settings > Story: every comic scene seen so far, to watch again.
func open_story_list() -> void:
	var box := popup("STORY")
	var any := false
	for st in story_scenes():
		if GameData.seen("stories", st.id):
			any = true
			var b := UiKit.button(st.title, 44, UiKit.WOOD, 16)
			b.name = "Story_" + String(st.id)
			b.pressed.connect(play_story.bind(st, Callable(), true))
			box.add_child(b)
	if not any:
		box.add_child(UiKit.label("No story scenes yet.", 16))
	var close := UiKit.button("Close", 40, UiKit.WOOD, 16)
	close.pressed.connect(pop)
	box.add_child(close)


## The game's comic scenes in story order: the intro, then each stage's scene.
func story_scenes() -> Array[StoryData]:
	var out: Array[StoryData] = []
	if GameData.new_player.intro:
		out.append(GameData.new_player.intro)
	for w in GameData.worlds:
		for st: StageData in w.stages:
			if st.story_before and not out.has(st.story_before):
				out.append(st.story_before)
	return out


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
	var flash := UiKit.button("", 48)
	flash.name = "Flashing"
	var flash_label := func() -> void: flash.text = "Flashing: %s" % ("REDUCED" if GameData.reduce_flashing else "FULL")
	flash_label.call()
	flash.pressed.connect(func() -> void:
		GameData.reduce_flashing = not GameData.reduce_flashing
		flash_label.call())
	box.add_child(flash)
	var story := UiKit.button("Story", 48)
	story.name = "Story"
	story.pressed.connect(open_story_list)
	box.add_child(story)
	if GameData.testing_tools_shown():
		var t := UiKit.label("Testing (until launch)", 11)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(t)
		var unlock := UiKit.button("UNLOCK ALL", 44, UiKit.GREEN, 16)
		unlock.name = "UnlockAll"
		unlock.pressed.connect(func() -> void:
			GameData.unlock_all()
			_reload_hub())
		box.add_child(unlock)
		var reset := UiKit.button("RESET ALL", 44, UiKit.DANGER, 16)
		reset.name = "ResetAll"
		reset.pressed.connect(confirm_reset)
		box.add_child(reset)
	var close := UiKit.button("Close", 44, UiKit.WOOD, 16)
	close.pressed.connect(pop)
	box.add_child(close)


func confirm_reset() -> void:
	var box := popup("RESET?")
	var l := UiKit.label("Erase all progress and start as a new player?", 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(l)
	var keep := UiKit.button("Keep progress", 48)
	keep.pressed.connect(pop)
	box.add_child(keep)
	var erase := UiKit.button("Erase", 44, UiKit.DANGER, 16)
	erase.name = "Erase"
	erase.pressed.connect(func() -> void:
		GameData.reset_all()
		_reload_hub())
	box.add_child(erase)


## Rebuilds the hub so every tab shows the new progress (after UNLOCK ALL / RESET ALL).
func _reload_hub() -> void:
	get_tree().change_scene_to_file(scene_file_path)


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
			var steps := int(a.distance_to(b) / 14.0)
			for k in range(1, steps):
				var p := a.lerp(b, float(k) / steps)
				draw_rect(Rect2(p.round() - Vector2(3, 3), Vector2(6, 6)), UiKit.OUTLINE)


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
