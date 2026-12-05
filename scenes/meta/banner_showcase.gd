## The limited banner's showcase: a looping re-enactment of its beast's ability and evolutions,
## drawn in code inside the banner frame (docs/design/banner_showcase.md). It uses the run's own
## look (pose strips, the light string's wire and bulbs, gold zap rings) and shows only what
## exists: an evolution whose form has no art is skipped. Tap: replay; tap a pip: jump to a form.
class_name BannerShowcase
extends Control

const RAY_COLOR := Color(1.0, 0.92, 0.55, 0.22)
const GLOW := Color(1.0, 0.97, 0.8)
const ZAP := Color(1.0, 0.9, 0.45)
const SPARK_DIRS := 16

var data: ShowcaseData
var creature: CreatureData
## Played beats (evolve beats without art removed) and their start times.
var beats: Array[ShowcaseBeat] = []
var starts: PackedFloat32Array = PackedFloat32Array()
var loop_len := 0.0
var t := 0.0
## False stops the loop (the hub sets it when a screen covers the Summon tab).
var uncovered: Callable = func() -> bool: return true
## Times (loop clock) at which a white flash or tint started, for the flash-rate test.
var flashes: Array[float] = []
var _focused := true
var _stop := 0.0
var _redraw := 0.0
var _pips: Array[Control] = []
var _caption: Label
var _caption_box: PanelContainer


static func make(d: ShowcaseData, c: CreatureData, area: Vector2) -> BannerShowcase:
	var s := BannerShowcase.new()
	s.name = "Showcase"
	s.data = d
	s.creature = c
	s.size = area
	s.clip_contents = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s._build_beats()
	s._build_overlay()
	return s


## The beats this beast plays (those `shows` allows), with their start times.
func _build_beats() -> void:
	beats.clear()
	starts = PackedFloat32Array()
	loop_len = 0.0
	for b in data.beats:
		if not shows(b):
			continue
		starts.append(loop_len)
		beats.append(b)
		loop_len += b.duration
	loop_len += data.fade_time
	t = 0.0


## Whether a beat is played: its form has art, and an evolved ability (twist) is one the beast
## really has in that form (its ability tier), with a squad mate for the relay.
func shows(b: ShowcaseBeat) -> bool:
	if not creature.has_form_art(b.form):
		return false
	if b.twist == "":
		return true
	var fd := creature.form_data(b.form)
	if fd == null or fd.twist != StringName(b.twist):
		return false
	match b.twist:
		"relay":
			return data.relay_ally != null
		"sleigh_ride":
			return data.relay_ally != null and data.second_ally != null
	return true


## Flights of an ability beat as [start, end] shares of its duration: the beast's, and in a
## relay the squad mate's after it. Each ends in a zap.
func passes(b: ShowcaseBeat) -> Array[Vector2]:
	var n := 2 if b.twist == "relay" else 1
	var out: Array[Vector2] = []
	for i in n:
		out.append(Vector2(float(i) / n, (i + data.fly_share) / n))
	return out


## The squad mates that carry strings in relay beats: [creature, home (pixels)].
func _carriers() -> Array:
	return [[data.relay_ally, data.ally_home * size], [data.second_ally, data.second_home * size]]


func _build_overlay() -> void:
	_caption_box = PanelContainer.new()
	_caption_box.name = "CaptionBox"
	# A slim tag in the bottom-left corner, clear of the beast (owner, 2026-12-05).
	var sb := UiKit.box(Color(UiKit.RED, 0.85), UiKit.OUTLINE, 2, 4)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	_caption_box.add_theme_stylebox_override("panel", sb)
	_caption_box.position = Vector2(6, size.y - 22)
	_caption_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption = UiKit.label("", 11)
	_caption.name = "Caption"
	_caption_box.add_child(_caption)
	add_child(_caption_box)
	for f in 3:
		var pip := Button.new()
		pip.name = "Pip%d" % (f + 1)
		pip.text = str(f + 1)
		pip.focus_mode = Control.FOCUS_NONE
		pip.add_theme_font_size_override("font_size", 16)
		pip.size = Vector2(26, 26)
		pip.position = Vector2(size.x - 92 + f * 29, size.y - 32)
		pip.disabled = not creature.has_form_art(f + 1)
		pip.pressed.connect(jump_to_form.bind(f + 1))
		add_child(pip)
		_pips.append(pip)
	_update_overlay()


## Replay from the start.
func replay() -> void:
	t = 0.0
	_stop = 0.0
	flashes.clear()
	_update_overlay()
	queue_redraw()


## Jump to the moment a form appears (form 1: the start).
func jump_to_form(f: int) -> void:
	t = 0.0
	for i in beats.size():
		if beats[i].kind == "evolve" and beats[i].form == f:
			t = starts[i]
	_update_overlay()
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		replay()
		accept_event()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_focused = false
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_focused = true


## Plays only while someone can see it: visible, on screen, nothing covering it, app focused.
func active() -> bool:
	return _focused and is_visible_in_tree() and uncovered.call() \
			and get_global_rect().intersects(get_viewport_rect())


func _process(delta: float) -> void:
	if not active():
		return
	step(delta)
	_redraw += delta
	if _redraw >= 1.0 / maxf(data.max_fps, 1.0):
		_redraw = 0.0
		_update_overlay()
		queue_redraw()


## Advances the loop clock (hit-stop freezes it briefly). Separate from _process for tests.
func step(delta: float) -> void:
	if _stop > 0.0:
		_stop -= delta
		return
	var before := t
	t += delta
	_events(before, t)
	if t >= loop_len:
		t = fmod(t, loop_len)
		flashes.clear()


# ---------------------------------------------------------------- beat maths

func beat_index(at: float) -> int:
	for i in range(beats.size() - 1, -1, -1):
		if at >= starts[i]:
			return i
	return 0


## The form on screen at a moment: the latest evolve reached (or the first beat's form).
func form_at(at: float) -> int:
	var f := beats[0].form if not beats.is_empty() else 1
	for i in beats.size():
		var b := beats[i]
		if b.kind == "evolve" and at >= starts[i] + b.duration * 0.55:
			f = b.form
	return f


## Hits, zaps and evolution flashes crossed between two clock times.
func _events(a: float, b: float) -> void:
	for i in beats.size():
		var bt := beats[i]
		var s := starts[i]
		if bt.kind == "ability":
			var n := data.monsters.size()
			if bt.twist == "sleigh_ride":
				for k in n:
					var hit := s + bt.duration * (data.charge_start + (data.charge_end - data.charge_start) * float(k + 1) / float(n + 2))  # path: home, monsters, turn, home
					if a < hit and b >= hit:
						_stop = data.hit_stop
				var zap := s + bt.duration * data.fly_share
				if a < zap and b >= zap:
					flashes.append(zap)
				continue
			for ps in passes(bt):
				var fly := bt.duration * (ps.y - ps.x)
				var from := s + bt.duration * ps.x
				for k in n:
					var hit := from + fly * float(k + 1) / float(n + 1)
					if a < hit and b >= hit:
						_stop = data.hit_stop
				var zap := from + fly
				if a < zap and b >= zap:
					flashes.append(zap)
		elif bt.kind == "evolve":
			var flash := s + bt.duration * 0.55
			if a < flash and b >= flash:
				flashes.append(flash)


func _update_overlay() -> void:
	if beats.is_empty():
		return
	_caption.text = caption_at(t)
	_caption_box.visible = _caption.text != ""
	_caption_box.size = Vector2.ZERO
	var f := form_at(t)
	for i in _pips.size():
		var on := i + 1 == f
		var pip := _pips[i]
		var fill := UiKit.GOLD if on else UiKit.WOOD_DARK
		pip.add_theme_stylebox_override("normal", UiKit.box(fill, UiKit.OUTLINE, 2, 13))
		pip.add_theme_stylebox_override("hover", UiKit.box(fill, UiKit.OUTLINE, 2, 13))
		pip.add_theme_stylebox_override("pressed", UiKit.box(fill.darkened(0.2), UiKit.OUTLINE, 2, 13))
		pip.add_theme_stylebox_override("disabled", UiKit.box(Color(0.2, 0.15, 0.15, 0.6), UiKit.OUTLINE, 2, 13))
		pip.add_theme_color_override("font_color", UiKit.OUTLINE if on else UiKit.TEXT)


## The caption on screen: the beat's own; after an evolution's flash, and on a pose with no
## caption, the name of the form now shown (Tinselbuck, Yulestag).
func caption_at(at: float) -> String:
	var i := beat_index(at)
	var b := beats[i]
	var named := creature.form_name(form_at(at)).to_upper()
	if b.kind == "evolve" and at >= starts[i] + b.duration * 0.55:
		return named
	if b.kind == "pose" and b.caption == "":
		return named
	return b.caption


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if beats.is_empty():
		return
	var i := beat_index(t)
	var b := beats[i]
	var k := clampf((t - starts[i]) / b.duration, 0.0, 1.0) if t < loop_len - data.fade_time else 1.0
	var shake := Vector2.ZERO
	var since_flash := _since_flash()
	if b.kind == "ability" and since_flash < 0.3:
		shake = Vector2(sin(t * 90.0), cos(t * 70.0)) * data.shake * (1.0 - since_flash / 0.3)
	# The whole stage, no zoom (owner, 2026-12-05); only the zap's shake moves it.
	_set_cam(Transform2D(0.0, shake))
	if data.backdrop:
		draw_texture(data.backdrop, Vector2.ZERO)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("2a2d5a"))
	match b.kind:
		"intro":
			_draw_monsters(1.0, false)
			var hop := clampf(k / 0.4, 0.0, 1.0)
			var p := Vector2(lerpf(-0.15, data.home.x, _ease(hop)), data.home.y) * size
			p.y -= absf(sin(hop * PI * 2.0)) * 14.0 * (1.0 - hop)
			_draw_beast(form_at(t), b.pose, p, 0.0)
		"ability":
			_draw_ability(b, k)
		"evolve":
			_draw_evolve(i, b, k)
		"pose":
			_draw_rays(0.5, t * 0.4)
			_draw_beast(form_at(t), b.pose, data.home * size, 0.0)
			_draw_twinkles(1.0)
	_set_cam(Transform2D.IDENTITY)
	# Flash (white, or a soft gold tint with Reduce flashing) and the fade between loops.
	if since_flash < data.flash_time:
		var a := 1.0 - since_flash / data.flash_time
		var gd := get_node_or_null("/root/GameData")
		var reduce: bool = gd != null and gd.reduce_flashing
		var col := Color(1, 0.85, 0.4, 0.35 * a) if reduce else Color(1, 1, 1, 0.85 * a)
		draw_rect(Rect2(Vector2.ZERO, size), col)
	var fade := 0.0
	if t > loop_len - data.fade_time:
		fade = (t - (loop_len - data.fade_time)) / data.fade_time
	elif t < data.fade_time:
		fade = 1.0 - t / data.fade_time
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.12, fade))


func _since_flash() -> float:
	var best := INF
	for f in flashes:
		if t >= f:
			best = minf(best, t - f)
	return best


func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


## The beast at a stage point (its feet on p), in a pose, rotated (radians; flight spins).
func _draw_beast(form: int, pose: StringName, p: Vector2, spin: float, glow := 0.0) -> void:
	var art := creature.art(form)
	var tex := art.anim_frame(pose, t)
	if tex == null:
		return
	var s := float(data.creature_scale)
	var sz := tex.get_size() * s
	draw_set_transform_matrix(_cam_xf * Transform2D(spin, p - Vector2(0, sz.y / 2.0)))
	draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false)
	if glow > 0.0:
		draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false, Color(GLOW, glow))
	draw_set_transform_matrix(_cam_xf)


## The camera transform (set in _draw), kept so sprites can spin inside it.
var _cam_xf := Transform2D.IDENTITY


func _set_cam(xf: Transform2D) -> void:
	_cam_xf = xf
	draw_set_transform_matrix(xf)


func _monster_pos(m: int) -> Vector2:
	return data.monster_spots[m] * size if m < data.monster_spots.size() else Vector2(size.x * (m + 1) / 4.0, size.y * 0.3)


## Monsters in their spots; offs (optional) jolts each one (the sleigh's knock-back).
func _draw_monsters(alpha: float, hit: bool, offs := PackedVector2Array()) -> void:
	if alpha <= 0.0:
		return
	for m in data.monsters.size():
		var a := alpha
		var art := data.monsters[m]
		var tex := art.anim_frame(&"hit" if hit else &"idle", t + m * 0.3)
		if tex == null:
			continue
		var sz := tex.get_size() * float(data.monster_scale)
		var p := _monster_pos(m) + (offs[m] if m < offs.size() else Vector2.ZERO)
		draw_texture_rect(tex, Rect2(p - Vector2(sz.x / 2.0, sz.y), sz), false, Color(1, 1, 1, a))


## Flies home -> each monster -> home, stringing them; then the string flashes and zaps them.
## In a relay the squad mate then flies with a new string, and its zap finishes them.
func _draw_ability(b: ShowcaseBeat, k: float) -> void:
	var n := data.monsters.size()
	var ps := passes(b)
	var pi := 0
	for i in ps.size():
		if k >= ps[i].x:
			pi = i
	var allies := _carriers()
	# Pass 0 is the beast; pass i > 0 is squad mate i - 1, flying from where it stands.
	var home := data.home * size if pi == 0 else allies[pi - 1][1] as Vector2
	var form := form_at(t)
	var fly := ps[pi]
	var last := pi == ps.size() - 1
	if pi > 0:
		_draw_beast(form, &"cheer", data.home * size, 0.0)
	for a in ps.size() - 1:
		if a + 1 != pi:  # the others wait (or cheer, done) where they stand
			_draw_ally(allies[a][0], allies[a][1], 0.0)
	if b.twist == "sleigh_ride":
		_draw_sleigh(k, form)
		return
	if k < fly.y:
		var pts: Array[Vector2] = [home]
		for m in n:
			pts.append(_monster_pos(m) - Vector2(0, 10))
		pts.append(home)
		var seg_f := (k - fly.x) / (fly.y - fly.x) * float(n + 1)
		var seg := mini(int(seg_f), n)
		var p := pts[seg].lerp(pts[seg + 1], seg_f - float(seg))
		_draw_monsters(1.0, false)
		_draw_string(p, seg)
		for m in seg:
			_draw_sparks(_monster_pos(m) - Vector2(0, 10), clampf((seg_f - float(m + 1)) * 2.0, 0.0, 1.0), ZAP, 14.0)
		if pi > 0:
			_draw_ally(allies[pi - 1][0], p, t * 14.0)
		else:
			_draw_beast(form, &"ready", p, t * 14.0)
		return
	var end := ps[pi + 1].x if not last else 1.0
	var z := (k - fly.y) / maxf(end - fly.y, 0.001)
	_draw_monsters(1.0 - clampf((z - 0.45) / 0.4, 0.0, 1.0) if last else 1.0, z < 0.45)
	for m in n:
		var p := _monster_pos(m) - Vector2(0, 10)
		var r := 10.0 + 30.0 * _ease(clampf(z * 1.6, 0.0, 1.0))
		draw_arc(p, r, 0.0, TAU, 24, Color(ZAP, 1.0 - clampf(z * 1.3, 0.0, 1.0)), 3.0)
		_draw_sparks(p, z, ZAP, 26.0)
	if z < 0.25:
		_draw_string(home, n)
	if pi > 0:
		_draw_ally(allies[pi - 1][0], home, 0.0)
	else:
		_draw_beast(form, &"cheer", home, 0.0)


## Sleigh Ride as a charge: the team lines up behind the beast, crouches, then rushes in a
## tight line through every monster (piercing: no bouncing, each one knocked back with sparks
## as they burst through it) and off the stage; they run back in to their spots and the one
## big string flashes. Speed lines behind every runner, no spinning.
func _draw_sleigh(k: float, form: int) -> void:
	var n := data.monsters.size()
	var home := data.home * size
	var team := [null, data.relay_ally, data.second_ally]
	var spots: Array[Vector2] = [home, data.ally_home * size, data.second_home * size]
	var pts := _charge_path()
	var c0 := data.charge_start
	var c1 := data.charge_end
	var lag := data.sleigh_lag
	var u0 := (k - c0) / (c1 - c0)  # the leader's progress along the path (0-1)
	# Knock-back: a monster jolts along the charge as the leader bursts through it.
	var offs := PackedVector2Array()
	var hit := false
	var segs := float(pts.size() - 1)
	for m in n:
		var since := u0 - float(m + 1) / segs
		var dir := (pts[m + 2] - pts[m + 1]).normalized()
		offs.append(dir * 10.0 * exp(-since * 12.0) if since > 0.0 else Vector2.ZERO)
		hit = hit or (since > 0.0 and since < 0.08)
	var zap := clampf((k - data.fly_share) / (1.0 - data.fly_share), 0.0, 1.0)
	var alpha := 1.0 - clampf((zap - 0.45) / 0.4, 0.0, 1.0)
	_draw_monsters(alpha, hit or (zap > 0.0 and zap < 0.45), offs)
	var reached := clampi(int(u0 * segs), 0, n)
	if k < c0:
		# Line up and crouch: the team shuffles back, ready to run.
		var crouch := sin(clampf(k / c0, 0.0, 1.0) * PI) * 4.0
		for i in range(2, 0, -1):
			_draw_ally(team[i], home - Vector2(26.0 * i, -crouch * 0.5), 0.0)
		_draw_beast(form, &"ready", home + Vector2(0, crouch * 0.5), 0.0)
		return
	if k < c1 + lag * 2.0:
		var pos: Array[Vector2] = []
		for i in 3:
			pos.append(_along(pts, clampf(u0 - lag * i / (c1 - c0), 0.0, 1.0)))
		_draw_string(pos[0], reached)
		draw_polyline(PackedVector2Array([pos[0] - Vector2(0, 14), pos[1] - Vector2(0, 10), pos[2] - Vector2(0, 10)]),
				Color(UiKit.GOLD, 0.9), 2.0)
		for m in reached:
			_draw_sparks(_monster_pos(m) - Vector2(0, 10), clampf((u0 - float(m + 1) / segs) * 4.0, 0.0, 1.0), ZAP, 22.0)
		var tilt := 0.18
		for i in range(2, -1, -1):
			var ahead := _along(pts, clampf(u0 - lag * i / (c1 - c0) + 0.02, 0.0, 1.0))
			var d := (ahead - pos[i]).normalized()
			_draw_speed_lines(pos[i] - Vector2(0, 12), d)
			if i == 0:
				_draw_beast(form, &"ready", pos[0], tilt * signf(d.x))
			else:
				_draw_ally(team[i], pos[i], tilt * signf(d.x))
		return
	# Home again: the squad mates step from the stag's side back to their spots; then the flash.
	var back := clampf((k - c1 - lag * 2.0) / maxf(data.fly_share - c1 - lag * 2.0, 0.01), 0.0, 1.0)
	for i in range(2, -1, -1):
		var p := home.lerp(spots[i], _ease(back))
		if i == 0:
			_draw_beast(form, &"cheer" if back >= 1.0 else &"ready", p, 0.0)
		else:
			_draw_ally(team[i], p, 0.0)
	if zap > 0.0:
		for m in n:
			var p := _monster_pos(m) - Vector2(0, 10)
			draw_arc(p, 10.0 + 34.0 * _ease(clampf(zap * 1.6, 0.0, 1.0)), 0.0, TAU, 24, Color(ZAP, 1.0 - clampf(zap * 1.3, 0.0, 1.0)), 3.0)
			_draw_sparks(p, zap, ZAP, 30.0)
		_draw_twinkles(1.0 - zap)
	if zap < 0.25:
		_draw_string(home, n)


## The charge: home, through every monster, a turn short of the stage edge, and home again.
## The whole run stays on screen.
func _charge_path() -> Array[Vector2]:
	var home := data.home * size
	var pts: Array[Vector2] = [home]
	for m in data.monsters.size():
		pts.append(_monster_pos(m) - Vector2(0, 10))
	var last := pts[pts.size() - 1]
	var turn := last + (last - pts[pts.size() - 2]).normalized() * 40.0
	pts.append(Vector2(clampf(turn.x, 28.0, size.x - 28.0), clampf(turn.y, 40.0, size.y - 16.0)))
	pts.append(home)
	return pts


## A point along a path of evenly timed segments (u 0-1).
func _along(pts: Array[Vector2], u: float) -> Vector2:
	var f := u * float(pts.size() - 1)
	var seg := mini(int(f), pts.size() - 2)
	return pts[seg].lerp(pts[seg + 1], f - float(seg))


## White streaks trailing a runner (p: its middle, d: its direction).
func _draw_speed_lines(p: Vector2, d: Vector2) -> void:
	var side := Vector2(-d.y, d.x)
	for i in 3:
		var o := p + side * (float(i) - 1.0) * 6.0 - d * 10.0
		var l := 10.0 + 6.0 * absf(sin(t * 20.0 + i))
		draw_line(o, o - d * l, Color(1, 1, 1, 0.75), 1.0)


## The relay's squad mate (Form 1, its ready pose while flying), feet on p.
func _draw_ally(who: CreatureData, p: Vector2, spin: float) -> void:
	if who == null:
		return
	var tex := who.anim_frame(&"ready" if spin != 0.0 else &"cheer", t)
	if tex == null:
		return
	var sz := tex.get_size() * float(data.creature_scale)
	draw_set_transform_matrix(_cam_xf * Transform2D(spin, p - Vector2(0, sz.y / 2.0)))
	draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false)
	draw_set_transform_matrix(_cam_xf)


## The light string from the beast through the first `count` monsters (newest first), drawn
## like the run's: a dark wire with blinking coloured bulbs.
func _draw_string(from: Vector2, count: int) -> void:
	var pts := PackedVector2Array([from - Vector2(0, 16)])
	for m in range(count - 1, -1, -1):
		pts.append(_monster_pos(m) - Vector2(0, 10))
	if pts.size() < 2:
		return
	draw_polyline(pts, Color(0.1, 0.12, 0.1, 0.9), 1.5)
	var bulbs := CreatureBall.BULB_COLORS
	var n := 0
	for i in pts.size() - 1:
		var seg := pts[i + 1] - pts[i]
		var steps := maxi(1, int(seg.length() / 14.0))
		for s in steps:
			var p := pts[i] + seg * (float(s) + 0.5) / steps
			var on := fmod(t * 4.0 + n * 0.5, 2.0) < 1.4
			draw_circle(p, 2.0, bulbs[n % bulbs.size()] if on else Color(0.3, 0.3, 0.3))
			n += 1


## Glow, flash at 55 %, then the new form with a burst of sparks and light rays.
func _draw_evolve(i: int, b: ShowcaseBeat, k: float) -> void:
	var home := data.home * size
	var before := form_at(starts[i] - 0.001)
	if k < 0.55:
		var g := k / 0.55
		_draw_rays(g, t * 1.5)
		var pulse := 0.5 + 0.5 * sin(t * (8.0 + g * 20.0))
		_draw_beast(before, &"idle", home, 0.0, clampf(g * 0.6 + pulse * g * 0.4, 0.0, 1.0))
	else:
		var g := (k - 0.55) / 0.45
		_draw_rays(1.0 - g * 0.5, t * 1.5)
		_draw_sparks(home - Vector2(0, 30), g, GLOW, 70.0)
		_draw_beast(b.form, &"cheer", home, 0.0, clampf(1.0 - g * 3.0, 0.0, 1.0))
		_draw_twinkles(g)


func _draw_rays(strength: float, angle: float) -> void:
	if strength <= 0.0:
		return
	var c := data.home * size - Vector2(0, 30)
	var r := size.length()
	for i in data.ray_count:
		var a := angle + TAU * i / data.ray_count
		var w := TAU / data.ray_count * 0.3
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - w) * r, c + Vector2.from_angle(a + w) * r]),
				Color(RAY_COLOR, RAY_COLOR.a * strength))


func _draw_sparks(c: Vector2, k: float, col: Color, reach: float) -> void:
	if k <= 0.0 or k >= 1.0:
		return
	for i in SPARK_DIRS:
		var d := Vector2.from_angle(TAU * i / SPARK_DIRS + 0.3)
		var p := (c + d * reach * _ease(k)).floor()
		var s := 3.0 if i % 2 == 0 else 2.0
		draw_rect(Rect2(p, Vector2(s, s)), Color(col, 1.0 - k))


func _draw_twinkles(k: float) -> void:
	var c := data.home * size - Vector2(0, 40)
	for i in 8:
		var a := TAU * i / 8.0 + t * 0.6
		var p := (c + Vector2(cos(a) * 70.0, sin(a) * 40.0)).floor()
		var on := fmod(t * 3.0 + i * 0.4, 1.0) < 0.5
		if on:
			draw_rect(Rect2(p - Vector2(1, 3), Vector2(2, 6)), Color(UiKit.GOLD, k))
			draw_rect(Rect2(p - Vector2(3, 1), Vector2(6, 2)), Color(UiKit.GOLD, k))
