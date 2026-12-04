## The summon reveal (STYLE.md "Rarity look"): a glowing orb builds and takes the colour of the
## best rarity in the pull, bursts, then the cards pop in one by one in their rarity look. The
## pull is already granted and saved before this opens; a tap skips to every card, never cancels.
class_name SummonReveal
extends Control

const W := 360.0
const H := 640.0

var results: Array[Dictionary] = []
var creatures: Dictionary = {}
var look: SummonLook
var t := 0.0
var shown := 0
var _cards: Array[Control] = []
var _flash: ColorRect
var _ok: Button
var _skip: Label
var _best := 0
var _fx: Control
var on_close: Callable


static func make(res: Array[Dictionary], all: Dictionary, close: Callable) -> SummonReveal:
	var r := SummonReveal.new()
	r.name = "SummonReveal"
	r.results = res
	r.creatures = all
	r.on_close = close
	r.look = load("res://data/economy/summon_look.tres")
	r.size = Vector2(W, H)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	for x in res:
		r._best = maxi(r._best, int(x.rarity))
	r._build()
	return r


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.05, 0.12, 0.92)
	dim.size = Vector2(W, H)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	# The orb and the glows behind cards draw on their own layer, above the dim backdrop.
	_fx = Control.new()
	_fx.name = "Fx"
	_fx.size = Vector2(W, H)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	var big := results.size() == 1
	var cw := 150.0 if big else 64.0
	var ch := 200.0 if big else 96.0
	var cols := 1 if big else 5
	var gap := 6.0
	var rows := ceili(results.size() / float(cols))
	var top := (H - rows * ch - (rows - 1) * gap) / 2.0 - 20.0
	var left := (W - cols * cw - (cols - 1) * gap) / 2.0
	for i in results.size():
		var card := _card(results[i], Vector2(cw, ch), big)
		card.position = Vector2(left + (i % cols) * (cw + gap), top + (i / cols) * (ch + gap))
		card.pivot_offset = card.size / 2.0
		card.visible = false
		add_child(card)
		_cards.append(card)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.size = Vector2(W, H)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_skip = UiKit.label("Tap to skip", 11)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip.position = Vector2(0, H - 40)
	_skip.size = Vector2(W, 16)
	add_child(_skip)
	_ok = UiKit.primary("OK", 52)
	_ok.name = "Ok"
	_ok.position = Vector2(90, H - 84)
	_ok.size = Vector2(180, 52)
	_ok.visible = false
	_ok.pressed.connect(func() -> void: on_close.call())
	add_child(_ok)


## One revealed beast: framed and tinted in its rarity colour, the rarity badge, the beast, its
## name, then NEW! or the shards a duplicate gave.
func _card(r: Dictionary, sz: Vector2, big: bool) -> Control:
	var c: CreatureData = creatures.get(r.id)
	var rar := int(r.rarity)
	var rc: Color = UiKit.RARITY_COLORS[rar]
	var card := Panel.new()
	card.name = "Card_" + String(r.id)
	card.size = sz
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.CREAM.lerp(rc, 0.18 + 0.06 * rar), rc.darkened(0.2), 3 if big else 2, 4))
	var badge := RarityBadge.make(rar, sz.x - 8, 16 if big else 11)
	badge.position = Vector2(4, 4)
	card.add_child(badge)
	if c:
		var pic := UiKit.pic(c.art(1).icon(), 1)
		var name_h := 20.0 if big else 14.0
		var tag_h := 24.0 if big else 16.0
		pic.position = Vector2(0, badge.size.y + 6)
		pic.size = Vector2(sz.x, sz.y - pic.position.y - name_h - tag_h - 4)
		card.add_child(pic)
		var n := UiKit.label(c.display_name, 16 if big else 11, UiKit.INK, 0)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.position = Vector2(0, sz.y - name_h - tag_h - 2)
		n.size = Vector2(sz.x, 18)
		n.clip_text = true
		card.add_child(n)
	var tag := UiKit.label("NEW!" if r.new else "+%d shards" % int(r.shards), 16 if big else 11, UiKit.GOLD if r.new else UiKit.TEXT, 3)
	tag.name = "New" if r.new else "Shards"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(0, sz.y - (24 if big else 16) - 2)
	tag.size = Vector2(sz.x, 16)
	card.add_child(tag)
	return card


func orb_end() -> float:
	return look.orb_time + (look.legendary_hold if _best >= 3 else 0.0)


func _process(delta: float) -> void:
	t += delta
	var start := orb_end()
	if t >= start and t - delta < start:
		_flash.color.a = 1.0
		create_tween().tween_property(_flash, "color:a", 0.0, look.flash_time)
	while shown < _cards.size() and t >= start + shown * look.card_interval:
		_show_card(shown)
	if shown >= _cards.size() and not _ok.visible:
		_ok.visible = true
		_skip.visible = false
	_fx.queue_redraw()


func _show_card(i: int) -> void:
	var card := _cards[i]
	card.visible = true
	card.scale = Vector2(0.2, 0.2)
	create_tween().tween_property(card, "scale", Vector2.ONE, look.card_pop).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shown = i + 1


## A tap shows every card at once; it never cancels or re-rolls the pull.
func skip() -> void:
	if t < orb_end():
		t = orb_end()
	while shown < _cards.size():
		_show_card(shown)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and shown < _cards.size():
		skip()
		accept_event()


func _draw_fx() -> void:
	var start := orb_end()
	if t < start:
		# The orb: white, then the best rarity's colour, growing and pulsing faster.
		var k := t / start
		var col := Color.WHITE.lerp(UiKit.RARITY_COLORS[_best], clampf((k - look.orb_color_at) / 0.2, 0.0, 1.0))
		var r := look.orb_radius * (0.4 + 0.6 * k) * (1.0 + 0.08 * sin(t * (8.0 + 14.0 * k)))
		var c := Vector2(W / 2.0, H / 2.0 - 20.0)
		for i in 4:
			_fx.draw_circle(c, r * (1.0 + i * 0.35), Color(col, 0.5 / (i + 1.5)))
		_fx.draw_circle(c, r * 0.7, col.lightened(0.5))
		return
	# Behind the cards: a glow in the colour of each Rare+ card; Legendary also twinkles.
	for i in shown:
		var rar := int(results[i].rarity)
		if rar < 1:
			continue
		var card := _cards[i]
		var rect := Rect2(card.position, card.size).grow(3.0 + rar * 2.0)
		var pulse := 0.5 + 0.5 * sin(t * 3.0 + i)
		_fx.draw_rect(rect, Color(UiKit.RARITY_COLORS[rar], 0.18 + 0.12 * pulse * rar / 3.0))
		if rar >= 3:
			for j in 4:
				var a := t * 1.7 + j * TAU / 4.0
				var p := card.position + card.size / 2.0 + Vector2(cos(a) * card.size.x * 0.62, sin(a) * card.size.y * 0.55)
				_fx.draw_rect(Rect2(p - Vector2(2, 0), Vector2(5, 1)), Color("fff7c8"))
				_fx.draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), Color("fff7c8"))
