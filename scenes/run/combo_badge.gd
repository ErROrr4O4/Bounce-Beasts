## The "xN BOUNCE" combo badge, top left of the arena. It never grows: as the combo climbs it
## unlocks effect tiers instead. The tiers are the run's combo damage steps (RunConfig
## combo_tiers / combo_tier_mult), so each new look also means more damage, shown under it as "x1.5 DAMAGE":
##   tier 0  cream text on a wood plate
##   tier 1  gold text, gold rim, twinkles around the plate
##   tier 2  fire text that flickers, a pulsing warm glow behind, sparks rising off the plate
##   tier 3  colours cycling through warm hues, a stronger glow, star bursts, the plate shakes
## Every new count pops the badge a little; reaching a new tier pops it harder.
class_name ComboBadge
extends Control

const W := 128.0
const H := 30.0
const FIRE := [Color("ffd84a"), Color("ff9c3a"), Color("ff6a3a")]

var feel: FeelConfig
var run_cfg: RunConfig
var combo := 0
var tier := -1
var hide_at := 0.0
var _t := 0.0
var _pop := 0.0
var _sparks: Array = []   # [pos, vel, life, color, star]


func setup(f: FeelConfig, rc: RunConfig) -> void:
	feel = f
	run_cfg = rc
	size = Vector2(W, H)
	pivot_offset = Vector2(0, H / 2.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Look for a combo count: -1 hidden, then 0..3 (cream, gold, fire, rainbow), one per damage tier.
func tier_of(n: int) -> int:
	return mini(run_cfg.combo_tier(n), 4) - 1


func show_combo(n: int, now: float) -> void:
	var nt := tier_of(n)
	if nt < 0:
		return
	_pop = 1.0 if nt > tier or not visible else maxf(_pop, 0.45)
	combo = n
	tier = nt
	hide_at = now + feel.combo_hold
	visible = true
	if tier >= 1:
		_burst(4 + tier * 3)


func step(delta: float, now: float) -> void:
	if not visible:
		return
	if now > hide_at:
		visible = false
		tier = -1
		_sparks.clear()
		return
	_t += delta
	_pop = maxf(0.0, _pop - delta * 4.0)
	var s := 1.0 + 0.25 * _pop * _pop
	scale = Vector2(s, s)
	position.x = roundf(position.x)
	rotation = sin(_t * 40.0) * 0.03 if tier >= 3 else 0.0
	# Ongoing sparks: rising embers at tier 2, star bursts at tier 3.
	if tier >= 2 and randf() < delta * (10.0 if tier == 2 else 22.0):
		_sparks.append([Vector2(randf_range(6, W - 6), H - 4), Vector2(randf_range(-8, 8), randf_range(-40, -22)),
				0.6, _hot(), tier >= 3 and randf() < 0.35])
	for sp in _sparks:
		sp[0] += sp[1] * delta
		sp[2] -= delta
	_sparks = _sparks.filter(func(sp: Array) -> bool: return sp[2] > 0.0)
	queue_redraw()


func _burst(n: int) -> void:
	for i in n:
		var a := randf() * TAU
		_sparks.append([Vector2(W / 2.0, H / 2.0) + Vector2(cos(a) * W * 0.4, sin(a) * H * 0.4),
				Vector2(cos(a), sin(a)) * randf_range(30, 60), 0.45, _hot() if tier >= 2 else UiKit.tint(UiKit.GOLD), tier >= 3])


func _hot() -> Color:
	if tier >= 3:
		return Color.from_hsv(fposmod(_t * 0.6 + randf() * 0.2, 1.0) * 0.17, 0.75, 1.0)
	return FIRE[randi() % FIRE.size()]


func _text_color() -> Color:
	match tier:
		0: return UiKit.tint(UiKit.TEXT)
		1: return UiKit.tint(UiKit.GOLD)
		2: return FIRE[int(_t * 12.0) % FIRE.size()]
		_: return Color.from_hsv(fposmod(_t * 0.8, 1.0) * 0.17, 0.7, 1.0)


func _draw() -> void:
	if tier < 0:
		return
	# Glow behind the plate (tiers 2-3), pulsing.
	if tier >= 2:
		var g := 0.35 + 0.2 * sin(_t * 9.0)
		var glow := Color(FIRE[1] if tier == 2 else _text_color(), g)
		for i in 3:
			var r := Rect2(Vector2.ZERO, size).grow(3 + i * 3)
			draw_rect(r, Color(glow, glow.a / (i + 1)))
	# Wood plate; gold rim from tier 1.
	draw_rect(Rect2(Vector2.ZERO, size).grow(2), UiKit.tint(UiKit.OUTLINE))
	draw_rect(Rect2(Vector2.ZERO, size).grow(1), UiKit.tint(UiKit.GOLD) if tier >= 1 else UiKit.tint(UiKit.EDGE))
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.tint(UiKit.WOOD_DARK))
	draw_rect(Rect2(0, 0, W, 2), UiKit.tint(UiKit.WOOD))
	var font := ThemeDB.fallback_font
	var txt := "x%d BOUNCE" % combo
	var base := Vector2(0, H - 7)
	draw_string_outline(font, base, txt, HORIZONTAL_ALIGNMENT_CENTER, W, 22, 6, UiKit.tint(UiKit.OUTLINE))
	draw_string(font, base, txt, HORIZONTAL_ALIGNMENT_CENTER, W, 22, _text_color())
	# Twinkles at the corners (tier 1+).
	if tier >= 1:
		for i in 2:
			var on := fposmod(_t * 3.0 + i * 0.5, 1.0) < 0.5
			if on:
				_star(Vector2(4 if i == 0 else W - 4, 2 if i == 0 else H - 2), 3.0, UiKit.tint(UiKit.GOLD))
	for sp in _sparks:
		var c: Color = sp[3]
		c.a = clampf(sp[2] / 0.3, 0.0, 1.0)
		if sp[4]:
			_star(sp[0], 3.0, c)
		else:
			draw_rect(Rect2((sp[0] as Vector2).round(), Vector2(2, 2)), c)
	# Damage line under the plate while the badge shows: the bonus this combo deals.
	if tier >= 0:
		var tag := "x%s DAMAGE" % String.num(run_cfg.combo_tier_bonus(combo), 2)
		var tp := Vector2(4, H + 16)
		draw_string_outline(font, tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, UiKit.tint(UiKit.OUTLINE))
		draw_string(font, tp, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, _text_color())


## A little 4-point pixel star.
func _star(p: Vector2, r: float, c: Color) -> void:
	p = p.round()
	draw_rect(Rect2(p - Vector2(r, 0.5), Vector2(r * 2 + 1, 1)), c)
	draw_rect(Rect2(p - Vector2(0.5, r), Vector2(1, r * 2 + 1)), c)
	draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
