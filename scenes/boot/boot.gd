## Title screen (owner concept docs/concept/concept_13_title.jpg): one painted battle scene with
## the drawn BOUNCE BEASTS logo bobbing over its sky and a breathing CLICK TO START plate. A click
## anywhere (or Enter/Space) starts. A running limited event shows its own title (EventData.title,
## e.g. Christmas: snow and Twinkledeer). Look: data/title/title.tres.
extends Control

## The PC build boots straight into the chapter (fire_chapter_prototype.md §2); the phone hub
## stays in the project, unreachable, until the prototype replaces it.
const CHAPTER_SCENE := "res://scenes/run/run.tscn"
const TITLE_PATH := "res://data/title/title.tres"

var data: TitleData
var t := 0.0
var started := false
var _logo: Control
var _start: Control
var _twinkles: Array[Control] = []
var _snow: _Snow
var _info: Label


## The event's title while one runs, else the normal one.
static func current_title() -> TitleData:
	var ev: EventData = GameData.active_event()
	return ev.title if ev and ev.title else load(TITLE_PATH)


func _ready() -> void:
	data = current_title()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var h := _height()
	_build_backdrop(h)
	if data.snow:
		_snow = _Snow.new()
		_snow.name = "Snow"
		_snow.setup(data.snow_flakes, Vector2(_width(), h))
		add_child(_snow)
	_build_logo()
	_build_start(h)
	_info = UiKit.label(_build_id(), 11, Color(UiKit.TEXT, 0.75), 3)
	_info.name = "Info"
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.position = Vector2(0, h - 22)
	_info.size = Vector2(_width(), 16)
	add_child(_info)


## PC (landscape): the screen's own height; the portrait title art is centred and cropped
## until the PC title art is made (art phase).
func _height() -> float:
	return get_viewport_rect().size.y


func _width() -> float:
	return get_viewport_rect().size.x


func _process(delta: float) -> void:
	t += delta
	_logo.position.y = data.logo_y + roundf(sin(t * 2.0) * 2.0)
	for i in _twinkles.size():
		var s := _twinkles[i]
		var a := 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)
		s.modulate.a = a
		s.scale = Vector2.ONE * (1.0 if a > 0.5 else 0.5)
	if not started:
		# A gentle breathing pulse says "tap me" without fading the plate.
		var k := 1.0 + 0.04 * sin(t * 4.0)
		_start.scale = Vector2(k, k)


## Any tap or click on the screen starts the game.
func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		start()
		accept_event()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_accept"):
		start()


func start() -> void:
	if started:
		return
	started = true
	var fade := ColorRect.new()
	fade.name = "Fade"
	fade.color = Color(UiKit.OUTLINE, 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(_start, "scale", Vector2(1.1, 1.1), 0.08)
	tw.tween_property(_start, "scale", Vector2.ONE, 0.08)
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	tw.tween_callback(func() -> void:
		GameData.current_stage = null
		get_tree().change_scene_to_file(CHAPTER_SCENE))


func _build_backdrop(h: float) -> void:
	var sky := ColorRect.new()
	sky.color = data.sky_color
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	var art := data.backdrop
	if art == null:
		return
	# On a 640-tall screen the art's top sits at 0 (the logo needs its sky); taller screens
	# centre it and fill the bands with sky and ground.
	var top := 0.0
	var ground := ColorRect.new()
	ground.color = data.ground_color
	ground.position = Vector2(0, top + art.get_height() - 2)
	ground.size = Vector2(_width(), maxf(h - ground.position.y, 0.0))
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	var bg := UiKit.pic(art, 1)
	bg.name = "Backdrop"
	bg.position = Vector2(roundf((_width() - art.get_width()) / 2.0), top)
	bg.size = art.get_size()
	add_child(bg)


func _build_logo() -> void:
	_logo = Control.new()
	_logo.name = "Logo"
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	var size := Vector2(320, 168)
	if data.logo:
		var p := UiKit.pic(data.logo, data.logo_scale)
		p.name = "LogoArt"
		size = Vector2(data.logo.get_size()) * data.logo_scale
		p.size = size
		_logo.add_child(p)
	_logo.size = size
	_logo.position = Vector2(roundf((_width() - size.x) / 2.0), data.logo_y)
	if not data.twinkles:
		return
	for p in [Vector2(-4, 12), Vector2(size.x - 2, 22), Vector2(30, size.y - 4), Vector2(size.x - 40, size.y + 2), Vector2(size.x / 2.0 + 60, -8), Vector2(-10, size.y - 40)]:
		var s := _Twinkle.new()
		s.name = "Twinkle"
		s.position = p - Vector2(6, 6)
		_logo.add_child(s, true)
		_twinkles.append(s)


func _build_start(h: float) -> void:
	var plate := PanelContainer.new()
	plate.name = "TapToStart"
	# The painted gold plate of the game's main buttons (PLAY, START), so the title matches them.
	var box := UiKit.plate(UiKit.GOLD)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 4
	box.content_margin_bottom = 8
	plate.add_theme_stylebox_override("panel", box)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label("CLICK TO START", 22, UiKit.TEXT, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(l)
	add_child(plate)
	plate.size = plate.get_combined_minimum_size()
	plate.position = Vector2(roundf((_width() - plate.size.x) / 2.0), roundf(h - plate.size.y - 28))
	plate.pivot_offset = plate.size / 2.0
	_start = plate


## Android back on the title screen leaves the game (in a run it opens the pause menu).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


## The commit and time the web workflow wrote into build_id.txt, so playtesters can tell
## whether the browser loaded the newest build ("local build" when run from the editor).
func _build_id() -> String:
	var f := FileAccess.open("res://build_id.txt", FileAccess.READ)
	return f.get_as_text().strip_edges() if f else "local build"


## A small gold four-point sparkle in pixels.
class _Twinkle extends Control:
	func _ready() -> void:
		size = Vector2(12, 12)
		pivot_offset = size / 2.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(4, 0, 4, 12), Color("2a0e06"))
		draw_rect(Rect2(0, 4, 12, 4), Color("2a0e06"))
		draw_rect(Rect2(5, 1, 2, 10), Color("ffd84a"))
		draw_rect(Rect2(1, 5, 10, 2), Color("ffd84a"))
		draw_rect(Rect2(5, 5, 2, 2), Color("fff7c8"))


## Square pixel snowflakes drifting down and swaying, wrapping round at the bottom.
class _Snow extends Control:
	var flakes: Array[Vector3] = []  # x, y, size
	var _rng := RandomNumberGenerator.new()
	var _t := 0.0

	func setup(n: int, area: Vector2) -> void:
		size = area
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 7
		for i in n:
			flakes.append(Vector3(_rng.randf() * area.x, _rng.randf() * area.y, 2.0 if i % 3 else 3.0))

	func _process(delta: float) -> void:
		_t += delta
		for i in flakes.size():
			var f := flakes[i]
			f.y += delta * (14.0 + f.z * 6.0)
			if f.y > size.y:
				f.y = -4.0
				f.x = _rng.randf() * size.x
			flakes[i] = f
		queue_redraw()

	func _draw() -> void:
		for i in flakes.size():
			var f := flakes[i]
			var x := roundf(fposmod(f.x + sin(_t * 1.3 + i) * 6.0, size.x))
			draw_rect(Rect2(x, roundf(f.y), f.z, f.z), Color(1, 1, 1, 0.85))
