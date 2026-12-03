## A progress meter that fills smoothly (mobile-meta-ui pattern 2): a pale "ghost" bar jumps to
## the target, the bright fill eases after it with the number counting up, and the meter pops
## when it reaches max. Built in code: Meter.make(max, colour).
class_name Meter
extends Control

signal filled

@export var max_value := 10.0
## Seconds for a full bar; a partial fill takes its share (at least min_time).
@export var fill_time := 0.8
@export var min_time := 0.2
@export var fill_color := Color("ffd84a")
## Shown before the numbers, e.g. "WAVES".
@export var caption := ""

var value := 0.0
var _track: Panel
var _ghost: ColorRect
var _fill: ColorRect
var _label: Label
var _tw: Tween


static func make(max_v: float, color: Color, cap := "", width := 260.0, height := 22.0) -> Meter:
	var m := Meter.new()
	m.max_value = max_v
	m.fill_color = color
	m.caption = cap
	m.custom_minimum_size = Vector2(width, height)
	m.size = m.custom_minimum_size
	return m


func _ready() -> void:
	_track = Panel.new()
	_track.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY_DARK, UiKit.BORDER, 2, 4))
	_track.size = size
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_track)
	_ghost = _bar(Color(fill_color, 0.35))
	_fill = _bar(fill_color)
	_label = UiKit.label("", 16)
	_label.size = size
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)
	set_instant(value)


func _bar(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.position = Vector2(3, 3)
	r.size = Vector2(0, size.y - 6)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## Show a value with no animation (first display, or progress already seen).
func set_instant(v: float) -> void:
	value = clampf(v, 0.0, max_value)
	if _fill:
		_draw_bar(_ghost, value)
		_draw_bar(_fill, value)
		_set_text(value)


## Fill from the current value to v after a short delay. UI time: ignores hit-stop and pause.
func animate_to(v: float, delay := 0.3) -> void:
	v = clampf(v, 0.0, max_value)
	if _tw:
		_tw.kill()
	_draw_bar(_ghost, v)
	var dur := maxf(min_time, fill_time * absf(v - value) / maxf(max_value, 0.001))
	_tw = create_tween().set_ignore_time_scale(true)
	_tw.tween_interval(delay)
	_tw.tween_method(_step, value, v, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func() -> void:
		if v >= max_value:
			_pop()
			filled.emit())


func is_animating() -> bool:
	return _tw != null and _tw.is_running()


func _step(x: float) -> void:
	value = x
	_draw_bar(_fill, x)
	_set_text(x)


func _draw_bar(bar: ColorRect, x: float) -> void:
	# Whole pixels: no blurry half-pixel edge under integer scaling.
	bar.size.x = roundf((size.x - 6.0) * x / maxf(max_value, 0.001))


func _set_text(x: float) -> void:
	var nums := "%d / %d" % [floori(x + 0.001), int(max_value)]
	_label.text = "%s  %s" % [caption, nums] if caption != "" else nums


func _pop() -> void:
	pivot_offset = size / 2.0
	scale = Vector2(1.06, 1.3)
	create_tween().set_ignore_time_scale(true).tween_property(self, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
