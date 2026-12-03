## Home hub (mobile-meta-ui): top bar, five tab pages, bottom tab bar, and a stack for pushed
## screens and popups. Back: closes the top of the stack; on another tab goes to Battle; on
## Battle asks to quit.
extends Control

const RUN_SCENE := "res://scenes/run/run.tscn"
const W := 360.0
## Screen height: 640 on a 16:9 phone, up to ~800 on a 20:9 one (the width is always 360).
var H := 640.0
const TOP_H := 44.0
const BAR_H := 72.0
## id, label, icon. Battle sits in the middle and is the default.
const TABS := [
	[&"squad", "Squad", "paw"],
	[&"pulls", "Pulls", "egg"],
	[&"battle", "Battle", "ball"],
	[&"beasts", "Beasts", "book"],
	[&"shop", "Shop", "bag"],
]

var current := &""
var pages := {}          # tab id -> Control
var tab_buttons := {}    # tab id -> Button
## Pushed screens and popups, top last. Back closes the top one.
var stack: Array[Control] = []
var t := 0.0
var _anim: Array = []    # [TextureRect, CreatureArt, phase] idling creatures on pages
var _pulse: Control      # the current stage node, pulsing gently


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	H = maxf(get_viewport_rect().size.y, 640.0)
	_build_backdrop()
	var page_area := Control.new()
	page_area.position = Vector2(0, TOP_H)
	page_area.size = Vector2(W, H - TOP_H - BAR_H)
	add_child(page_area)
	pages[&"battle"] = _battle_page()
	pages[&"squad"] = _squad_page()
	pages[&"pulls"] = _soon_page("egg", "PULLS", "Hatch new creatures from banners with the odds always shown and pity that never resets unfairly.")
	pages[&"beasts"] = _soon_page("book", "BEASTS", "Your creature book: every creature you have met, their forms, stars and relay links.")
	pages[&"shop"] = _soon_page("bag", "SHOP", "Pull Tickets and cosmetics. Nothing you pay for ever expires.")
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
	if _pulse:
		var k := 1.0 + 0.06 * sin(t * 4.0)
		_pulse.scale = Vector2(k, k)


# ---------------------------------------------------------------- tabs

func show_tab(id: StringName) -> void:
	if not pages.has(id):
		id = &"battle"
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
	bar.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY_DARK, UiKit.BORDER, 0))
	bar.position = Vector2(0, H - BAR_H)
	bar.size = Vector2(W, BAR_H)
	add_child(bar)
	var line := ColorRect.new()
	line.color = UiKit.BORDER
	line.size = Vector2(W, 2)
	bar.add_child(line)
	var tw := W / TABS.size()
	for i in TABS.size():
		var tab: Array = TABS[i]
		var b := Button.new()
		b.name = "Tab_" + String(tab[0])
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(i * tw + 2, H - BAR_H + 6)
		b.size = Vector2(tw - 4, BAR_H - 10)
		var icon := UiKit.pic(UiKit.icon(tab[2]), 2)
		icon.name = "Icon"
		icon.size = Vector2(32, 32)
		icon.position = Vector2((b.size.x - 32) / 2.0, 6)
		b.add_child(icon)
		var l := UiKit.label(tab[1], 11)
		l.name = "Label"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(b.size.x, 16)
		l.position = Vector2(0, 40)
		b.add_child(l)
		b.pressed.connect(show_tab.bind(tab[0]))
		add_child(b)
		tab_buttons[tab[0]] = b


## Selected tab: raised, gold-edged, bigger label. Others: flat and dimmed.
func _style_tab(b: Button, on: bool) -> void:
	var base_y := H - BAR_H + 6
	var fill := UiKit.NAVY.lightened(0.08) if on else Color.TRANSPARENT
	var border := UiKit.GOLD if on else Color.TRANSPARENT
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, UiKit.box(fill, border, 3, 8))
	var l: Label = b.get_node("Label")
	l.add_theme_font_size_override("font_size", 16 if on else 11)
	l.add_theme_color_override("font_color", UiKit.GOLD if on else Color(UiKit.TEXT, 0.7))
	l.position.y = 42 if on else 40
	(b.get_node("Icon") as CanvasItem).modulate = Color.WHITE if on else Color(1, 1, 1, 0.6)
	var target_y := base_y - 10.0 if on else base_y
	var h := BAR_H - 10.0 + (10.0 if on else 0.0)
	var tw := b.create_tween().set_parallel().set_ignore_time_scale(true)
	tw.tween_property(b, "position:y", target_y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "size:y", h, 0.18)


# ---------------------------------------------------------------- frame

func _build_backdrop() -> void:
	var biome: BiomeData = GameData.world.biome
	var bg := ColorRect.new()
	bg.color = biome.edge
	bg.size = Vector2(W, H)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# World art behind the pages; controls stay inset.
	UiKit.floor(self, biome, Rect2(8, TOP_H, W - 16, H - TOP_H - BAR_H))


func _build_top_bar() -> void:
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY_DARK, UiKit.BORDER, 0))
	bar.size = Vector2(W, TOP_H)
	add_child(bar)
	var line := ColorRect.new()
	line.color = UiKit.BORDER
	line.position = Vector2(0, TOP_H - 2)
	line.size = Vector2(W, 2)
	bar.add_child(line)
	var logo := UiKit.label("BOUNCE BEASTS", 22, UiKit.GOLD, 6)
	logo.position = Vector2(12, 7)
	bar.add_child(logo)
	var gear := UiKit.button("", 36)
	gear.name = "Settings"
	gear.focus_mode = Control.FOCUS_NONE
	gear.position = Vector2(W - 44, 4)
	gear.size = Vector2(36, 36)
	var g := UiKit.pic(UiKit.icon("gear"), 1)
	g.size = Vector2(16, 16)
	g.position = Vector2(10, 10)
	gear.add_child(g)
	gear.pressed.connect(open_settings)
	bar.add_child(gear)


# ---------------------------------------------------------------- pages

func _page_title(page: Control, text: String, y := 10.0) -> Label:
	var l := UiKit.title(text, 33)
	l.position = Vector2(0, y)
	l.size = Vector2(W, 40)
	page.add_child(l)
	return l


func _battle_page() -> Control:
	var page := Control.new()
	page.name = "Battle"
	var world: WorldData = GameData.world
	_page_title(page, "WORLD %d" % world.number, 6)
	var sub := UiKit.label(world.display_name, 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 46)
	sub.size = Vector2(W, 26)
	page.add_child(sub)
	# Stage path from the bottom (stage 1) upwards, zigzagging.
	var n := world.planned_stages
	var page_h := H - TOP_H - BAR_H
	var pts: Array[Vector2] = []
	# Path from just above PLAY up to below the title, on any screen height.
	var low := page_h - 194.0
	for i in n:
		var y := low - i * ((low - 110.0) / maxf(n - 1, 1))
		pts.append(Vector2(110.0 if i % 2 == 0 else 250.0, y))
	var path := _Dots.new()
	path.points = pts
	path.size = Vector2(W, 400)
	page.add_child(path)
	for i in n:
		page.add_child(_stage_node(i, pts[i]))
	var play := UiKit.primary("PLAY", 60)
	play.name = "Play"
	play.position = Vector2(60, page_h - 104.0)
	play.size = Vector2(W - 120, 60)
	play.pressed.connect(func() -> void: open_prebattle(world.stages[0]))
	page.add_child(play)
	return page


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
	var fill := Color("e0a92e") if current_node else (UiKit.NAVY if open else Color("3a4152"))
	var border := UiKit.GOLD if current_node else (UiKit.BORDER if open else Color("59617a"))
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


## Squad tab: the three launch slots on top, every beast below. Tap a slot to pick it, tap a
## beast to see it and put it in that slot (a beast already in the squad swaps places).
var squad_slot := 0
var _squad_refresh: Callable


func _squad_page() -> Control:
	var page := Control.new()
	page.name = "Squad"
	var ph := H - TOP_H - BAR_H
	_page_title(page, "YOUR SQUAD", 4)
	var hint := UiKit.label("Launch order. Tap a slot, then a beast.", 11, Color(UiKit.TEXT, 0.85))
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
	var all_title := UiKit.label("ALL BEASTS (%d)" % GameData.creatures.size(), 16, UiKit.GOLD)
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
	var form_btn := UiKit.button("", 36, UiKit.NAVY, 16)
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
	var accent := c.placeholder_color if c else UiKit.BORDER
	var sel := i == squad_slot
	var box := UiKit.box(UiKit.NAVY.lerp(accent, 0.18), UiKit.GOLD if sel else accent.darkened(0.15), 4 if sel else 2, 8)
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
	var box := UiKit.box(UiKit.NAVY.lerp(rc, 0.12), rc, 2, 6)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, box)
	b.pressed.connect(func() -> void: open_beast(c))
	var art := c.art(form)
	var pic := UiKit.pic(art.icon(), 1)
	pic.size = Vector2(78, 60)
	pic.position = Vector2(0, 6)
	b.add_child(pic)
	var n := UiKit.label(c.form_name(form), 11)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.position = Vector2(0, 68)
	n.size = Vector2(78, 16)
	b.add_child(n)
	if in_slot >= 0:
		var badge := Panel.new()
		badge.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, UiKit.NAVY_DARK, 2, 10))
		badge.position = Vector2(56, 4)
		badge.size = Vector2(18, 18)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k := UiKit.label(str(in_slot + 1), 11, UiKit.NAVY_DARK, 0)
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
	var close := UiKit.button("Close", 40, UiKit.NAVY, 16)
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
	_page_title(page, title_text, 40)
	var pic := UiKit.pic(UiKit.icon(icon), 6)
	pic.size = Vector2(96, 96)
	pic.position = Vector2((W - 96) / 2.0, 110)
	page.add_child(pic)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NAVY, 0.92), UiKit.BORDER, 2, 8))
	panel.position = Vector2(30, 240)
	panel.size = Vector2(W - 60, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var soon := UiKit.label("COMING IN THE NEXT UPDATE", 16, UiKit.GOLD)
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(soon)
	var l := UiKit.label(text, 16)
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
	GameData.hub_tab = &"battle"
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
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, UiKit.BORDER, 3, 10))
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
	var close := UiKit.button("Close", 44, UiKit.NAVY, 16)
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
	elif current != &"battle":
		show_tab(&"battle")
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
