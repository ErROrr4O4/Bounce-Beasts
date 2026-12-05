## Pre-battle screen (pushed from the stage map): what the stage throws at you, the team pick
## and START. The team is chosen here from the beasts the player owns: tap a beast to add it to
## the next free slot (launch order = slot order), tap a team slot to take it out. START needs a
## full team and hands it to on_start(team), which remembers it for next time. Monsters and team size come from the stage's config.
class_name PreBattle
extends Control

var stage: StageData
var world: WorldData
var creatures: Dictionary   # id -> CreatureData (GameData.creatures)
## Each beast's saved form (id -> 1-3; missing = 1), so the team shows how far each has grown.
var forms: Dictionary = {}
## The team that will launch, in order. Starts as the last team used (or the config's).
var squad_ids: Array[StringName] = []
## Beasts the player can pick from (GameData.owned).
var owned: Array[StringName] = []
var on_start: Callable
## Each owned beast's level (id -> level) and the level a story guest fights at, for the
## recommended-level line; energy this run costs (0 = free). Set by the hub.
var levels: Dictionary = {}
var guest_level := 1
var cost := 0
var _rec: Label
var _cost: Label
var _team_row: HBoxContainer
var _grid: GridContainer
var _start: Button
var on_back: Callable


static func make(s: StageData, w: WorldData, all: Dictionary, f: Dictionary, start: Callable, back: Callable,
		squad: Array[StringName] = [], have: Array[StringName] = []) -> PreBattle:
	var p := PreBattle.new()
	p.owned = have if not have.is_empty() else Array(all.keys(), TYPE_STRING_NAME, "", null)
	p.stage = s
	var first := squad if not squad.is_empty() else s.config.squad
	for id in first:
		if p.owned.has(id) and id != s.guest and p.squad_ids.size() < p.pick_count():
			p.squad_ids.append(id)
	p.name = "PreBattle"
	p.world = w
	p.creatures = all
	p.forms = f
	p.on_start = start
	p.on_back = back
	return p


## Every distinct monster in the stage, in order of appearance, then the boss (or null).
static func monsters_of(cfg: RunConfig) -> Dictionary:
	var list: Array[MonsterData] = []
	var boss: MonsterData = null
	for w in cfg.waves:
		for g in w.groups():
			_add_monster(list, g.monster)
		if w.boss and w.boss_monster:
			boss = w.boss_monster
			for g in [boss.split, boss.summon]:
				if g:
					_add_monster(list, g.monster)
	return {"monsters": list, "boss": boss}


## Adds m and what it splits into (Puffcap then Spore Puff), once each.
static func _add_monster(list: Array[MonsterData], m: MonsterData) -> void:
	if m == null or list.has(m):
		return
	list.append(m)
	if m.split:
		_add_monster(list, m.split.monster)


func _ready() -> void:
	var cfg := stage.config
	var h := maxf(get_viewport_rect().size.y, 640.0)
	var bg := ColorRect.new()
	bg.color = UiKit.WOOD_DARK
	bg.size = Vector2(360, h)
	add_child(bg)
	UiKit.floor(self, cfg.biome, Rect2(0, 44, 360, h - 44), Color(0.55, 0.6, 0.7))
	# Header with a back button (top left, as everywhere).
	var head := Panel.new()
	head.add_theme_stylebox_override("panel", UiKit.panel(&"wood"))
	head.size = Vector2(360, 44)
	add_child(head)
	var back := UiKit.button("", 36)
	back.name = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(8, 4)
	back.size = Vector2(36, 36)
	var arrow := UiKit.pic(UiKit.icon("back"), 1)
	arrow.size = Vector2(16, 16)
	arrow.position = Vector2(10, 10)
	back.add_child(arrow)
	back.pressed.connect(func() -> void: on_back.call())
	head.add_child(back)
	var stage_no := world.stages.find(stage) + 1
	var title := UiKit.label("STAGE %d-%d" % [world.number, stage_no], 22, UiKit.GOLD, 6)
	title.position = Vector2(52, 8)
	head.add_child(title)

	var col := VBoxContainer.new()
	col.position = Vector2(16, 50)
	col.size = Vector2(328, 0)
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	col.add_child(UiKit.title(stage.display_name, 22))
	var blurb := UiKit.label(stage.blurb, 11)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.custom_minimum_size = Vector2(328, 0)
	col.add_child(blurb)

	var found := monsters_of(cfg)
	var waves := cfg.waves.size()
	var boss_word: String = ["BOSS", "MINI BOSS", "WORLD BOSS"][stage.boss_rank]
	col.add_child(_section("MONSTERS  ·  %d WAVES%s" % [waves, (" + " + boss_word) if found.boss else ""]))
	var row := HBoxContainer.new()
	row.name = "Monsters"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	# Tiles narrow when a stage has many monster kinds, so the row never runs off screen.
	var kinds: int = found.monsters.size() + (1 if found.boss else 0)
	var tw := minf(68.0, floorf((328.0 - 4.0 * (kinds - 1)) / maxi(kinds, 1)))
	for m: MonsterData in found.monsters:
		row.add_child(_tile(m.icon(), m.display_name, Color("8f73c0"), false, "", tw))
	if found.boss:
		row.add_child(_tile(found.boss.icon(), found.boss.display_name, UiKit.GOLD, true, "", tw))
	col.add_child(row)

	_rec = UiKit.label("", 16, UiKit.CREAM, 4)
	_rec.name = "RecLevel"
	_rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_rec)
	col.add_child(_section("YOUR TEAM  ·  launches in this order"))
	_team_row = HBoxContainer.new()
	_team_row.name = "Team"
	_team_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_team_row.add_theme_constant_override("separation", 8)
	col.add_child(_team_row)
	col.add_child(_section("YOUR BEASTS  ·  tap to add or remove"))

	_start = UiKit.primary("START", 60)
	_start.name = "Start"
	_start.position = Vector2(50, h - 76)
	_start.size = Vector2(260, 60)
	_start.pressed.connect(start)
	add_child(_start)
	_cost = UiKit.label("FREE: first clear" if cost == 0 else "Costs %d energy (given back if you lose)" % cost, 11, UiKit.CREAM, 3)
	_cost.name = "Cost"
	_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost.position = Vector2(0, h - 94)
	_cost.size = Vector2(360, 16)
	add_child(_cost)

	var scroll := ScrollContainer.new()
	scroll.name = "BeastScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "Beasts"
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_grid)
	_refresh()
	# The list fills the space between the headings and START, whatever the screen height.
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var top := col.position.y + col.get_combined_minimum_size().y + 4
	scroll.position = Vector2(14, top)
	scroll.size = Vector2(332, maxf(80.0, h - 100 - top))


## Beasts this stage fields (the story keeps early stages small).
func team_size() -> int:
	return mini(stage.team_size, stage.config.squad.size())


## Slots the player fills (a story guest takes the last one).
func pick_count() -> int:
	return team_size() - (1 if stage.guest != &"" else 0)


## Team level: rounded mean, the guest at its level (GameData.team_level does the same).
func team_level() -> int:
	if squad_ids.is_empty():
		return 1
	var sum := 0
	for id in squad_ids:
		sum += int(levels.get(id, 1))
	var n := squad_ids.size()
	if stage.guest != &"":
		sum += guest_level
		n += 1
	return roundi(float(sum) / n)


## Tap on a beast: in the team -> out; otherwise into the next free slot.
func pick(id: StringName) -> void:
	if squad_ids.has(id):
		squad_ids.erase(id)
	elif squad_ids.size() < pick_count() and id != stage.guest:
		squad_ids.append(id)
	_refresh()


func start() -> void:
	if squad_ids.size() != pick_count():
		return
	on_start.call(squad_ids.duplicate())


func _refresh() -> void:
	for n in _team_row.get_children() + _grid.get_children():
		n.queue_free()
	for i in pick_count():
		var c: CreatureData = creatures.get(squad_ids[i]) if i < squad_ids.size() else null
		_team_row.add_child(_slot(c, i))
	if stage.guest != &"" and creatures.has(stage.guest):
		_team_row.add_child(_slot(creatures[stage.guest], pick_count(), true))
	var list: Array[CreatureData] = []
	for id in owned:
		if creatures.has(id):
			list.append(creatures[id])
	list.sort_custom(func(x: CreatureData, y: CreatureData) -> bool:
		return x.rarity > y.rarity if x.rarity != y.rarity else x.display_name < y.display_name)
	for c in list:
		if c.id != stage.guest:
			_grid.add_child(_pick_tile(c))
	var full := squad_ids.size() == pick_count()
	_start.disabled = not full
	_start.text = "START" if full else "PICK %d MORE" % (pick_count() - squad_ids.size())
	var lv := team_level()
	_rec.text = "Recommended Lv %d  ·  Your team Lv %d" % [stage.rec_level, lv]
	_rec.add_theme_color_override("font_color", UiKit.RED.lightened(0.3) if lv <= stage.rec_level - 3 else UiKit.CREAM)


## A team slot: number, creature and name; empty slots are dashed cream. Tap to take it out.
## A story guest's slot says GUEST and stays.
func _slot(c: CreatureData, i: int, guest := false) -> Control:
	var b := Button.new()
	b.name = "Slot%d" % (i + 1)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(92, 84)
	var fill := UiKit.WOOD.lerp(c.placeholder_color, 0.15) if c else UiKit.WOOD_DARK
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, UiKit.box(fill, UiKit.GOLD if c else UiKit.EDGE, 3, 6))
	var num := UiKit.label(str(i + 1), 16, UiKit.GOLD)
	num.position = Vector2(6, 0)
	b.add_child(num)
	if c:
		var pic := UiKit.pic(c.art(forms.get(c.id, 1)).icon(), 1)
		pic.size = Vector2(92, 56)
		pic.position = Vector2(0, 4)
		b.add_child(pic)
		var n := UiKit.label(c.form_name(forms.get(c.id, 1)), 11)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.size = Vector2(92, 16)
		n.position = Vector2(0, 62)
		b.add_child(n)
		if guest:
			b.name = "Guest"
			var g := UiKit.label("GUEST", 11, UiKit.GOLD, 3)
			g.position = Vector2(46, 0)
			b.add_child(g)
		else:
			b.pressed.connect(pick.bind(c.id))
	else:
		var e := UiKit.label("empty", 11, Color(UiKit.TEXT, 0.6))
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.size = Vector2(92, 84)
		e.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(e)
	return b


## An owned beast to pick: cream card; once in the team it shows its slot number in gold.
func _pick_tile(c: CreatureData) -> Control:
	var b := Button.new()
	b.name = String(c.id)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(63, 70)
	var at := squad_ids.find(c.id)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, UiKit.box(UiKit.CREAM, UiKit.GOLD if at >= 0 else UiKit.CREAM_DARK, 3, 4))
	var pic := UiKit.pic(c.art(forms.get(c.id, 1)).icon(), 1)
	pic.size = Vector2(63, 50)
	pic.position = Vector2(0, 2)
	b.add_child(pic)
	var n := UiKit.label(c.form_name(forms.get(c.id, 1)), 11, UiKit.INK, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.size = Vector2(63, 16)
	n.position = Vector2(0, 52)
	n.clip_text = true
	b.add_child(n)
	if at >= 0:
		b.modulate = Color(0.75, 0.75, 0.75)
		var badge := Panel.new()
		badge.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, UiKit.WOOD_DARK, 2, 10))
		badge.position = Vector2(43, 2)
		badge.size = Vector2(18, 18)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k := UiKit.label(str(at + 1), 11, UiKit.WOOD_DARK, 0)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k.size = Vector2(18, 18)
		badge.add_child(k)
		b.add_child(badge)
	b.pressed.connect(pick.bind(c.id))
	return b


func _section(text: String) -> Label:
	var l := UiKit.label(text, 11, UiKit.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _tile(tex: Texture2D, label_text: String, accent: Color, boss: bool, extra := "", tw := 68.0) -> Control:
	var t := Panel.new()
	t.custom_minimum_size = Vector2(tw, 74)
	t.clip_contents = false
	t.add_theme_stylebox_override("panel", UiKit.box(UiKit.WOOD.lerp(accent, 0.18), accent.darkened(0.1), 3 if boss else 2, 6))
	var pic := UiKit.pic(tex, 1)
	pic.custom_minimum_size = Vector2.ZERO  # a 96 px boss shrinks into the tile instead of widening it
	pic.size = Vector2(tw, 50)
	pic.position = Vector2(0, 2)
	t.add_child(pic)
	var l := UiKit.label(label_text, 11)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(tw, 16)
	l.position = Vector2(0, 54)
	l.clip_text = true
	t.add_child(l)
	if extra != "":
		var e := UiKit.label(extra, 11, accent.lightened(0.3))
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.size = Vector2(tw, 16)
		e.position = Vector2(0, 70)
		t.add_child(e)
	if boss:
		var tag := UiKit.label("BOSS", 11, UiKit.WOOD_DARK, 0)
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, UiKit.GOLD, 0, 4))
		chip.add_child(tag)
		chip.position = Vector2(tw / 2.0 - 18.0, -8)
		t.add_child(chip)
	return t
