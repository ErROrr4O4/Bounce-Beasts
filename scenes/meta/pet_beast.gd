## The favourite beast on the home screen (owner request 2026-12-04). It idles, blinks and
## hops now and then. A tap on its head is a pat: hearts float up, it cheers and a chime rises
## with each pat in a row. Too many pats too fast annoy it: an anger mark, "Hmph!", its hit pose
## and a shake, and more pats only make it sulk longer. A tap on its body is a boop: a squash
## and a little hop. Tuning: data/home/pet.tres.
class_name PetBeast
extends Control

signal mood_changed(mood: StringName)

const HEART := "res://assets/ui/icons/heart.png"
const PET_CONFIG := "res://data/home/pet.tres"
const FEEL := "res://data/run/feel.tres"
## Words only: the UI font (Lilita One) has no heart or other symbol glyphs; hearts are icons.
const HAPPY_WORDS := ["Hehe!", "More!", "Yay!", "Purr~"]
const GRUMPY_WORD := "Hmph!"
const CALM_WORD := "..."

var cfg: PetConfig
var art: CreatureArt
## calm, happy (cheering after a pat) or annoyed.
var mood := &"calm"
var pats: Array[float] = []   # times of recent pats
var t := 0.0
var pose := &"idle"
var _pose_t := 0.0
var _sulk := 0.0
var _streak := 0
var _hop_in := 0.0
var _rng := RandomNumberGenerator.new()
var _pic: TextureRect
var _bubble: Label
var _mark: Control
var _sfx: Sfx
var _tw: Tween


static func make(a: CreatureArt, px: float) -> PetBeast:
	var p := PetBeast.new()
	p.name = "Pet"
	p.art = a
	p.size = Vector2(px, px)
	p.cfg = load(PET_CONFIG)
	return p


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = Vector2(size.x / 2.0, size.y)  # squash and hop from the feet
	_rng.randomize()
	_hop_in = _rng.randf_range(cfg.hop_min, cfg.hop_max)
	_pic = UiKit.pic(art.icon(), 1)
	_pic.name = "Sprite"
	_pic.custom_minimum_size = Vector2.ZERO
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.size = size
	_pic.pivot_offset = pivot_offset
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	_bubble = UiKit.label("", 16, UiKit.INK, 0)
	_bubble.name = "Bubble"
	_bubble.add_theme_stylebox_override("normal", UiKit.box(UiKit.CREAM, UiKit.WOOD, 2, 8))
	_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.visible = false
	add_child(_bubble)
	_mark = _AngerMark.new()
	_mark.name = "AngerMark"
	_mark.size = Vector2(20, 20)
	_mark.position = Vector2(size.x * 0.72, size.y * 0.08)
	_mark.visible = false
	add_child(_mark)
	_sfx = Sfx.new()
	add_child(_sfx)
	_sfx.setup(load(FEEL))
	_show_frame()


func _process(delta: float) -> void:
	t += delta
	_pose_t += delta
	if mood == &"annoyed":
		_sulk -= delta
		_mark.scale = Vector2.ONE * 2.0 * (1.0 + 0.15 * sin(t * 12.0))
		if _sulk <= 0.0:
			_mark.visible = false
			_say(CALM_WORD)
			_set_mood(&"calm")
			_set_pose(&"idle")
	elif pose != &"idle" and _pose_t >= maxf(art.anim_length(pose), 0.6):
		_set_pose(&"idle")
		if mood == &"happy":
			_set_mood(&"calm")
	if mood == &"calm":
		_hop_in -= delta
		if _hop_in <= 0.0:
			_hop_in = _rng.randf_range(cfg.hop_min, cfg.hop_max)
			hop()
	_show_frame()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tap(e.position)
		accept_event()


## A tap at a point inside the beast: the head is a pat, the body a boop.
func tap(at: Vector2) -> void:
	if at.y < size.y * cfg.head_share:
		pat()
	else:
		boop()


func pat() -> void:
	pats.append(t)
	pats = pats.filter(func(x: float) -> bool: return x > t - cfg.annoy_window)
	if mood == &"annoyed":
		_sulk = minf(_sulk + cfg.sulk_extra, cfg.sulk_max)
		_say(GRUMPY_WORD)
		_shake()
		return
	if pats.size() > cfg.annoy_pats:
		_annoy()
		return
	_streak = pats.size()
	_set_mood(&"happy")
	_set_pose(&"cheer")
	for i in cfg.hearts_per_pat:
		_heart(i)
	_sfx.play(&"chime", minf(cfg.pitch_step * (_streak - 1), cfg.pitch_max))
	if _streak >= 3:
		_say(HAPPY_WORDS[_rng.randi() % HAPPY_WORDS.size()])


func boop() -> void:
	_squash()
	if mood != &"annoyed":
		_sfx.play(&"wall")
		hop()


## A small hop (idle life, or after a boop).
func hop() -> void:
	var tw := create_tween()
	tw.tween_property(_pic, "position:y", -cfg.hop_height, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pic, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _annoy() -> void:
	_streak = 0
	_sulk = cfg.sulk_time
	_set_mood(&"annoyed")
	_set_pose(&"hit")
	_mark.visible = true
	_say(GRUMPY_WORD)
	_sfx.play(&"hit")
	_shake()


func _set_mood(m: StringName) -> void:
	if m != mood:
		mood = m
		mood_changed.emit(m)


func _set_pose(p: StringName) -> void:
	pose = p
	_pose_t = 0.0


func _show_frame() -> void:
	if art.has_anim(pose):
		_pic.texture = art.anim_frame(pose, _pose_t)
	else:
		_pic.texture = art.anim_frame(&"idle", t)


func _say(text: String) -> void:
	_bubble.text = " %s " % text
	_bubble.size = Vector2.ZERO
	_bubble.reset_size()
	_bubble.position = Vector2((size.x - _bubble.size.x) / 2.0, -18)
	_bubble.visible = true
	_bubble.modulate.a = 1.0
	var tw := _bubble.create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(_bubble, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void: _bubble.visible = false)


func _heart(i: int) -> void:
	var h := UiKit.pic(load(HEART), 1)
	h.name = "Heart"
	h.custom_minimum_size = Vector2.ZERO
	h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.size = Vector2(16, 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := size.x / 2.0 + _rng.randf_range(-size.x * 0.25, size.x * 0.25) - 8.0
	h.position = Vector2(x, size.y * 0.2)
	h.pivot_offset = Vector2(8, 8)
	h.scale = Vector2(0.3, 0.3)
	add_child(h, true)
	var tw := h.create_tween().set_parallel()
	tw.tween_property(h, "scale", Vector2.ONE, 0.2).set_delay(i * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "position:y", h.position.y - cfg.heart_rise, cfg.heart_time).set_delay(i * 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "position:x", x + _rng.randf_range(-10.0, 10.0), cfg.heart_time).set_delay(i * 0.1)
	tw.tween_property(h, "modulate:a", 0.0, cfg.heart_time * 0.5).set_delay(i * 0.1 + cfg.heart_time * 0.5)
	tw.chain().tween_callback(h.queue_free)


func _squash() -> void:
	if _tw:
		_tw.kill()
	_pic.scale = Vector2(1.25, 0.75)
	_tw = create_tween()
	_tw.tween_property(_pic, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shake() -> void:
	var tw := create_tween()
	var steps := 6
	for i in steps:
		tw.tween_property(_pic, "position:x", cfg.shake_px * (1.0 if i % 2 == 0 else -1.0), cfg.shake_time / steps)
	tw.tween_property(_pic, "position:x", 0.0, cfg.shake_time / steps)


## A red cross-vein mark, the comic sign for "annoyed", drawn in pixels.
class _AngerMark extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		pivot_offset = size / 2.0

	func _draw() -> void:
		# Four L-shaped veins, one per quadrant, corners toward the centre: dark outline, red fill.
		for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var c: Vector2 = size / 2.0 - q * 3.0  # the L's corner, 3 px from the centre
			var arm_x := Rect2(Vector2(minf(c.x, c.x - q.x * 6.0), c.y - 1.0), Vector2(7, 2))
			var arm_y := Rect2(Vector2(c.x - 1.0, minf(c.y, c.y - q.y * 6.0)), Vector2(2, 7))
			for r in [arm_x, arm_y]:
				draw_rect((r as Rect2).grow(1.0), Color("6a1410"))
			for r in [arm_x, arm_y]:
				draw_rect(r, Color("e0443a"))
