## The evolution moment, pushed over the beast page after EVOLVE (the save is already written):
## the old form glows and pulses, a flash, the new form pops in with sparkles, then its name and
## what the form adds. A tap skips to the end; OK (or back) closes it. Look: data/economy/evolve_look.tres.
class_name EvolveMoment
extends Control

const LOOK_PATH := "res://data/economy/evolve_look.tres"

var creature: CreatureData
var from_form := 1
var to_form := 2
var on_done: Callable
## Its level cap in the new form, and the Reduce flashing setting (the hub passes both).
var next_cap := 20
var reduce := false
var look: EvolveLook
var _t := 0.0
var _pic: TextureRect
var _flash: ColorRect
var _text: VBoxContainer
var _sparks: Array[Dictionary] = []   # {p, v, life}
var _revealed := false


static func make(c: CreatureData, from_f: int, to_f: int, cap: int, reduce_flash: bool, done: Callable) -> EvolveMoment:
	var m := EvolveMoment.new()
	m.next_cap = cap
	m.reduce = reduce_flash
	m.name = "EvolveMoment"
	m.creature = c
	m.from_form = from_f
	m.to_form = to_f
	m.on_done = done
	return m


func _ready() -> void:
	look = load(LOOK_PATH)
	var w := get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(UiKit.WOOD_DARK, 0.97)
	dim.size = w
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_pic = TextureRect.new()
	_pic.name = "Beast"
	_pic.texture = creature.art(from_form).icon()
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var px := _pic.texture.get_size() * look.art_scale
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.size = px
	_pic.position = Vector2((w.x - px.x) / 2.0, w.y * 0.36 - px.y / 2.0)
	_pic.pivot_offset = px / 2.0
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	_flash = ColorRect.new()
	_flash.size = w
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_text = VBoxContainer.new()
	_text.name = "Text"
	_text.position = Vector2(24, w.y * 0.58)
	_text.size = Vector2(w.x - 48, 0)
	_text.add_theme_constant_override("separation", 10)
	_text.modulate.a = 0.0
	add_child(_text)
	var head := UiKit.title("%s evolved into %s!" % [creature.form_name(from_form), creature.form_name(to_form)], 22)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_child(head)
	var fd := creature.form_data(to_form)
	var adds := "Form %d: stronger hits, a bigger body, a richer trail, and room to level to %d." % [
			to_form, next_cap]
	if fd and fd.description != "" and fd.twist_in_battle:
		adds = fd.description
	var body := UiKit.label(adds, 16)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_child(body)
	var ok := UiKit.primary("OK", 56)
	ok.name = "Ok"
	ok.pressed.connect(func() -> void: on_done.call())
	_text.add_child(ok)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not _revealed:
		_t = look.glow_time + look.flash_time   # tap: skip to the reveal
		accept_event()


func _process(delta: float) -> void:
	_t += delta
	var glow_end := look.glow_time
	if _t < glow_end:
		# Glows brighter and pulses faster as the change nears.
		var k := _t / glow_end
		var pulse := 0.5 + 0.5 * sin(_t * lerpf(6.0, 26.0, k))
		_pic.modulate = Color(1, 1, 1).lerp(Color(2.2, 2.0, 1.4), k * pulse)
		_pic.scale = Vector2.ONE * (1.0 + 0.06 * k * pulse)
	elif not _revealed:
		_reveal()
	if _revealed:
		var k := clampf((_t - glow_end) / look.reveal_time, 0.0, 1.0)
		# Back-ease pop: overshoots a little, then settles at 1.
		var c1 := 1.70158
		var e := 1.0 + (c1 + 1.0) * pow(k - 1.0, 3) + c1 * pow(k - 1.0, 2)
		_pic.scale = Vector2.ONE * lerpf(0.6, 1.0, e)
		_pic.modulate = Color(1.6, 1.5, 1.2).lerp(Color.WHITE, k)
		_flash.color.a = maxf(0.0, 1.0 - (_t - glow_end) / look.flash_time) * (0.35 if _reduce() else 0.9)
		_text.modulate.a = clampf((_t - glow_end - look.reveal_time * 0.5) / 0.3, 0.0, 1.0)
	for s in _sparks:
		s.life -= delta
		s.p += s.v * delta
		s.v *= 0.95
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.life > 0.0)
	queue_redraw()


func _reveal() -> void:
	_revealed = true
	_pic.texture = creature.art(to_form).icon()
	if _reduce():
		_flash.color = Color(1.0, 0.85, 0.4, 0.0)
	var at := _pic.position + _pic.size / 2.0
	for i in look.sparkles:
		var v := Vector2.from_angle(TAU * i / look.sparkles + randf() * 0.3) * randf_range(80.0, 220.0)
		_sparks.append({"p": at, "v": v, "life": randf_range(0.6, 1.2)})


func _reduce() -> bool:
	return reduce


func _draw() -> void:
	# Sparkles drawn on top as little gold crosses.
	for s in _sparks:
		var a: float = clampf(s.life, 0.0, 1.0)
		var p: Vector2 = s.p.round()
		draw_rect(Rect2(p - Vector2(3, 0), Vector2(7, 1)), Color(1.0, 0.9, 0.45, a))
		draw_rect(Rect2(p - Vector2(0, 3), Vector2(1, 7)), Color(1.0, 0.9, 0.45, a))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		on_done.call()
