## Title screen: the first world's meadow, the logo, the three starters idling, Play.
extends Control

const RUN_SCENE := "res://scenes/run/run.tscn"
const CONFIG_PATH := "res://data/run/run_config.tres"
## Same arena frame as a run (run.gd SIDE, TOP_Y, BOTTOM_UI) so the meadow lines up.
const FLOOR_RECT := Rect2(8, 44, 344, 526)
const LOGO_GOLD := Color("ffd84a")
const OUTLINE := Color("1b2236")

@onready var _info: Label = %Info
@onready var _play: Button = %Play
@onready var _menu: VBoxContainer = %Menu

var cfg: RunConfig
var t := 0.0
var _logo: Control
var _starters: Array[TextureRect] = []
var _looks: Array[CreatureArt] = []


func _ready() -> void:
	cfg = load(CONFIG_PATH)
	_build_backdrop()
	_build_logo()
	_build_starters()
	_info.text = "Playtest build - %d creature lines\n%s" % [GameData.creatures.size(), _build_id()]
	_play.pressed.connect(func() -> void: get_tree().change_scene_to_file(RUN_SCENE))
	_play.grab_focus.call_deferred()
	_build_form_toggle()


func _process(delta: float) -> void:
	t += delta
	# Logo bobs gently on whole pixels.
	_logo.position.y = 96.0 + roundf(sin(t * 2.0) * 2.0)
	for i in _starters.size():
		var look := _looks[i]
		var r := _starters[i]
		r.texture = look.anim_frame(&"idle", t + i * 0.37)
		# One starter at a time does a little hop.
		var k := fposmod(t - i * 0.6, 1.8) / 0.3
		r.position.y = 300.0 - (roundf(sin(k * PI) * 6.0) if k < 1.0 else 0.0)


func _build_backdrop() -> void:
	var biome := cfg.biome
	var bg := ColorRect.new()
	bg.color = biome.edge
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	var floor_node: Control
	if biome.background:
		var tr := TextureRect.new()
		tr.texture = biome.background
		tr.stretch_mode = TextureRect.STRETCH_TILE
		floor_node = tr
	else:
		var cr := ColorRect.new()
		cr.color = biome.floor
		floor_node = cr
	floor_node.position = FLOOR_RECT.position
	floor_node.size = FLOOR_RECT.size
	floor_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor_node)
	move_child(floor_node, 1)
	# Navy fade behind the menu so the buttons sit on calm ground.
	var fade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(OUTLINE, 0.0))
	grad.set_color(1, Color(OUTLINE, 0.85))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	fade.texture = gt
	fade.position = Vector2(0, 400)
	fade.size = Vector2(360, 240)
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	move_child(fade, 2)


func _build_logo() -> void:
	_logo = VBoxContainer.new()
	_logo.position = Vector2(0, 96)
	_logo.size = Vector2(360, 0)
	_logo.add_theme_constant_override("separation", -10)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	for word in ["BOUNCE", "BEASTS"]:
		var l := Label.new()
		l.text = word
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 44)
		l.add_theme_color_override("font_color", LOGO_GOLD)
		l.add_theme_color_override("font_outline_color", OUTLINE)
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_shadow_color", Color(OUTLINE, 0.6))
		l.add_theme_constant_override("shadow_offset_y", 4)
		_logo.add_child(l)


func _build_starters() -> void:
	var n := cfg.squad.size()
	for i in n:
		var c: CreatureData = GameData.creatures.get(cfg.squad[i])
		if c == null:
			continue
		var x := 180.0 + (i - (n - 1) / 2.0) * 72.0
		var shadow := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.25)
		sb.set_corner_radius_all(8)
		shadow.add_theme_stylebox_override("panel", sb)
		shadow.size = Vector2(30, 8)
		shadow.position = Vector2(x - 15, 344)
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shadow)
		var r := TextureRect.new()
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		r.size = Vector2(48, 48)
		r.position = Vector2(x - 24, 300)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_starters.append(r)
		_looks.append(c.art(_form()))


func _form() -> int:
	return GameData.preview_form if GameData.preview_form > 0 else cfg.squad_forms[0]


## Playtest only (until the evolve screen exists): switch the squad between forms 1-3.
func _build_form_toggle() -> void:
	var forms := Button.new()
	forms.custom_minimum_size = Vector2(0, 36)
	forms.add_theme_font_size_override("font_size", 11)
	_menu.add_child(forms)
	_menu.move_child(forms, 1)
	var show := func() -> void:
		var f := _form()
		var names: PackedStringArray = []
		for id in cfg.squad:
			if GameData.creatures.has(id):
				names.append(GameData.creatures[id].form_name(f))
		forms.text = "Forms: %d  (%s)" % [f, ", ".join(names)]
		for i in _looks.size():
			_looks[i] = GameData.creatures[cfg.squad[i]].art(f)
	forms.pressed.connect(func() -> void:
		GameData.preview_form = _form() % 3 + 1
		show.call())
	show.call()


## Android back on the title screen leaves the game (in a run it opens the pause menu).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


## The commit and time the web workflow wrote into build_id.txt, so playtesters can tell
## whether the browser loaded the newest build ("local build" when run from the editor).
func _build_id() -> String:
	var f := FileAccess.open("res://build_id.txt", FileAccess.READ)
	return f.get_as_text().strip_edges() if f else "local build"
