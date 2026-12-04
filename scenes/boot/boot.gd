## Title screen (owner concept docs/concept/concept_13_title.jpg): a sunny forest clearing, the
## wooden BOUNCE BEASTS sign bobbing under twinkles, beasts on the left facing Gloom monsters on
## the right, and a pulsing TAP TO START plate. A tap anywhere (or Enter/Space) starts.
## Look and line-up: data/title/title.tres.
extends Control

const HUB_SCENE := "res://scenes/meta/hub.tscn"
const TITLE_PATH := "res://data/title/title.tres"
const BEASTS_RED := Color("e8563a")
const LOGO_Y := 36.0

var data: TitleData
var t := 0.0
var started := false
var _logo: Control
var _start: Control
var _beasts: Array[TextureRect] = []
var _beast_looks: Array[CreatureArt] = []
var _monsters: Array[TextureRect] = []
var _twinkles: Array[Control] = []
var _spots: Array[Vector2] = []
var _info: Label


func _ready() -> void:
	data = load(TITLE_PATH)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var h := _height()
	_build_backdrop(h)
	_build_cast()
	_build_logo()
	_build_start(h)
	_info = UiKit.label(_build_id(), 11, Color(UiKit.TEXT, 0.75), 3)
	_info.name = "Info"
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.position = Vector2(0, h - 22)
	_info.size = Vector2(360, 16)
	add_child(_info)


func _height() -> float:
	return maxf(get_viewport_rect().size.y, 640.0)


func _process(delta: float) -> void:
	t += delta
	_logo.position.y = LOGO_Y + roundf(sin(t * 2.0) * 2.0)
	for i in _beasts.size():
		var r := _beasts[i]
		r.texture = _beast_looks[i].anim_frame(&"idle", t + i * 0.37)
		# One beast at a time does a little hop.
		var k := fposmod(t - i * data.hop_every, data.hop_every * _beasts.size()) / 0.3
		_place(r, _spots[i], roundf(sin(k * PI) * 8.0) if k < 1.0 else 0.0)
	for i in _monsters.size():
		var m := _monsters[i]
		m.texture = data.monsters[i].anim_frame(&"idle", t + i * 0.29)
		_place(m, data.monster_spots[i], roundf(absf(sin(t * 3.0 + i)) * 2.0))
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
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(HUB_SCENE))


func _build_backdrop(h: float) -> void:
	var sky := ColorRect.new()
	sky.color = data.sky_color
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	var art := data.backdrop
	var top := 0.0
	if art:
		# The art's middle 360x640 fills a 640-tall screen; taller screens show more of it.
		top = roundf((h - art.get_height()) / 2.0)
		var ground := ColorRect.new()
		ground.color = data.ground_color
		ground.position = Vector2(0, top + art.get_height() - 2)
		ground.size = Vector2(360, maxf(h - ground.position.y, 0.0))
		ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ground)
		var bg := UiKit.pic(art, 1)
		bg.name = "Backdrop"
		bg.position = Vector2(roundf((360 - art.get_width()) / 2.0), top)
		bg.size = art.get_size()
		add_child(bg)


func _build_cast() -> void:
	for i in data.beasts.size():
		var c: CreatureData = GameData.creatures.get(data.beasts[i])
		if c == null or i >= data.beast_spots.size():
			continue
		var look := c.art(1)
		_shadow(data.beast_spots[i])
		var r := _sprite(look.icon(), "Beast")
		_beasts.append(r)
		_beast_looks.append(look)
		_spots.append(data.beast_spots[i])
	for i in mini(data.monsters.size(), data.monster_spots.size()):
		_shadow(data.monster_spots[i])
		var m := _sprite(data.monsters[i].icon(), "Monster")
		m.flip_h = true  # they face the beasts
		_monsters.append(m)


func _sprite(tex: Texture2D, id: String) -> TextureRect:
	var r := UiKit.pic(tex, data.sprite_scale)
	r.name = id
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(r, true)
	return r


## Feet on the spot, raised by lift pixels.
func _place(r: TextureRect, spot: Vector2, lift: float) -> void:
	if r.texture == null:
		return
	r.size = Vector2(r.texture.get_size()) * data.sprite_scale
	r.position = Vector2(roundf(spot.x - r.size.x / 2.0), roundf(spot.y - r.size.y - lift))


func _shadow(spot: Vector2) -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.22)
	sb.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", sb)
	p.size = Vector2(40, 10)
	p.position = spot - Vector2(20, 5)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)


func _build_logo() -> void:
	_logo = Control.new()
	_logo.name = "Logo"
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	var size := Vector2(320, 168)
	if data.plaque:
		var p := UiKit.pic(data.plaque, data.plaque_scale)
		p.name = "Plaque"
		size = Vector2(data.plaque.get_size()) * data.plaque_scale
		p.size = size
		_logo.add_child(p)
	_logo.size = size
	_logo.position = Vector2(roundf((360 - size.x) / 2.0), LOGO_Y)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -14)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size = size
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.add_child(words)
	for w in [["BOUNCE", UiKit.GOLD], ["BEASTS", BEASTS_RED]]:
		var l := UiKit.label(w[0], 44, w[1], 10)
		l.name = w[0].capitalize()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", UiKit.OUTLINE)
		l.add_theme_color_override("font_shadow_color", Color(UiKit.OUTLINE, 0.6))
		l.add_theme_constant_override("shadow_offset_y", 4)
		words.add_child(l)
	# Gold twinkles around the sign.
	for p in [Vector2(-6, 10), Vector2(size.x - 4, 22), Vector2(30, size.y - 6), Vector2(size.x - 40, size.y + 2), Vector2(size.x / 2.0 + 60, -10), Vector2(-14, size.y - 40)]:
		var s := _Twinkle.new()
		s.name = "Twinkle"
		s.position = p - Vector2(6, 6)
		_logo.add_child(s, true)
		_twinkles.append(s)


func _build_start(h: float) -> void:
	var plate := PanelContainer.new()
	plate.name = "TapToStart"
	var box := UiKit.box(UiKit.CREAM, UiKit.WOOD, 4, 8)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 6
	box.content_margin_bottom = 8
	box.shadow_color = Color(UiKit.OUTLINE, 0.5)
	box.shadow_offset = Vector2(0, 4)
	box.shadow_size = 1
	plate.add_theme_stylebox_override("panel", box)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label("TAP TO START", 33, UiKit.INK, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(l)
	add_child(plate)
	plate.size = plate.get_combined_minimum_size()
	plate.position = Vector2(roundf((360 - plate.size.x) / 2.0), roundf(h - 118))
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
		var o := Color("2a0e06")
		var g := Color("ffd84a")
		var w := Color("fff7c8")
		draw_rect(Rect2(4, 0, 4, 12), o)
		draw_rect(Rect2(0, 4, 12, 4), o)
		draw_rect(Rect2(5, 1, 2, 10), g)
		draw_rect(Rect2(1, 5, 10, 2), g)
		draw_rect(Rect2(5, 5, 2, 2), w)
