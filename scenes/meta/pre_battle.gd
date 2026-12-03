## Pre-battle screen (pushed from the Battle tab): what the stage throws at you, your squad,
## and START. Everything shown is read from the stage's own run config.
class_name PreBattle
extends Control

var stage: StageData
var world: WorldData
var creatures: Dictionary   # id -> CreatureData (GameData.creatures)
var form := 1
## The squad that will launch, in order (GameData.squad_for(config)).
var squad_ids: Array[StringName] = []
var on_start: Callable
var on_back: Callable


static func make(s: StageData, w: WorldData, all: Dictionary, f: int, start: Callable, back: Callable,
		squad: Array[StringName] = []) -> PreBattle:
	var p := PreBattle.new()
	p.squad_ids = squad if not squad.is_empty() else s.config.squad
	p.name = "PreBattle"
	p.stage = s
	p.world = w
	p.creatures = all
	p.form = f
	p.on_start = start
	p.on_back = back
	return p


## Every distinct monster in the stage, in order of appearance, then the boss (or null).
static func monsters_of(cfg: RunConfig) -> Dictionary:
	var list: Array[MonsterData] = []
	var boss: MonsterData = null
	for w in cfg.waves:
		if w.monster and not list.has(w.monster):
			list.append(w.monster)
		if w.boss and w.boss_monster:
			boss = w.boss_monster
	return {"monsters": list, "boss": boss}


func _ready() -> void:
	var cfg := stage.config
	var h := maxf(get_viewport_rect().size.y, 640.0)
	var bg := ColorRect.new()
	bg.color = UiKit.NAVY_DARK
	bg.size = Vector2(360, h)
	add_child(bg)
	UiKit.floor(self, cfg.biome, Rect2(8, 44, 344, h - 44), Color(0.55, 0.6, 0.7))
	# Header with a back button (top left, as everywhere).
	var head := Panel.new()
	head.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY_DARK, UiKit.BORDER, 0))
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
	col.position = Vector2(16, 56)
	col.size = Vector2(328, 0)
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	col.add_child(UiKit.title(stage.display_name, 33))
	var blurb := UiKit.label(stage.blurb, 16)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.custom_minimum_size = Vector2(328, 0)
	col.add_child(blurb)

	var found := monsters_of(cfg)
	var waves := cfg.waves.size()
	col.add_child(_section("MONSTERS  ·  %d WAVES%s" % [waves, " + BOSS" if found.boss else ""]))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	for m: MonsterData in found.monsters:
		row.add_child(_tile(m.icon(), m.display_name, Color("8f73c0"), false))
	if found.boss:
		row.add_child(_tile(found.boss.icon(), found.boss.display_name, UiKit.GOLD, true))
	col.add_child(row)

	col.add_child(_section("YOUR SQUAD"))
	var squad := HBoxContainer.new()
	squad.alignment = BoxContainer.ALIGNMENT_CENTER
	squad.add_theme_constant_override("separation", 6)
	for id in squad_ids:
		var c: CreatureData = creatures.get(id)
		if c:
			squad.add_child(_tile(c.art(form).icon(), c.form_name(form), c.placeholder_color, false, String(c.role).capitalize()))
	col.add_child(squad)

	var start := UiKit.primary("START", 64)
	start.name = "Start"
	start.position = Vector2(50, h - 96)
	start.size = Vector2(260, 64)
	start.pressed.connect(func() -> void: on_start.call())
	add_child(start)
	start.grab_focus.call_deferred()


func _section(text: String) -> Label:
	var l := UiKit.label(text, 16, Color("c9d6ea"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _tile(tex: Texture2D, label_text: String, accent: Color, boss: bool, extra := "") -> Control:
	var t := Panel.new()
	t.custom_minimum_size = Vector2(76, 98 if extra != "" else 88)
	t.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY.lerp(accent, 0.18), accent.darkened(0.1), 3 if boss else 2, 6))
	var pic := UiKit.pic(tex, 1)
	pic.size = Vector2(76, 52)
	pic.position = Vector2(0, 4)
	t.add_child(pic)
	var l := UiKit.label(label_text, 11)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(76, 16)
	l.position = Vector2(0, 58)
	t.add_child(l)
	if extra != "":
		var e := UiKit.label(extra, 11, accent.lightened(0.3))
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.size = Vector2(76, 16)
		e.position = Vector2(0, 74)
		t.add_child(e)
	if boss:
		var tag := UiKit.label("BOSS", 11, UiKit.NAVY_DARK, 0)
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, UiKit.GOLD, 0, 4))
		chip.add_child(tag)
		chip.position = Vector2(20, -8)
		t.add_child(chip)
	return t
