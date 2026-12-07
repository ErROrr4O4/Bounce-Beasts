## The world's upgrade tree (fire_chapter_prototype.md "Tree screen (step 4d)"): the Heart in the
## centre, branches of square nodes joined by roots around it, a view you drag, zoom and move
## with the keys, a minimap, a hover box with BUY, and the world's effects. Pure drawing on one
## CanvasLayer; buying goes through UpgradeTree and saves at once.
class_name TreeScreen
extends CanvasLayer

signal closed
signal play_pressed

const ZOOMS: Array[float] = [0.5, 0.75, 1.0, 1.5, 2.0]
const DRAG_SLOP := 4.0
const PAN_SPEED := 300.0
const MARGIN := 100.0
const NODE_SIZE := 22.0
const KEY_SIZE := 28.0
const FONT_SIZE := 11
const MINI_SIZE := Vector2(90, 76)
const BOX_W := 160.0

var tree: UpgradeTree
var progress: Dictionary
var world: StringName
var look: WorldTheme
var sfx: Sfx
## The world point (offset from the Heart) at the screen's centre, and the zoom.
var center := Vector2.ZERO
var zoom := 1.0
var hovered: StringName = &""
var view := Vector2(640, 360)
var t := 0.0

var _parents: Dictionary = {}  # id -> parent id, &"" = the Heart
var _roots: Dictionary = {}  # id -> {pts: PackedVector2Array, lets: Array, w: float}
var _links: Array = []  # [from id, to id, PackedVector2Array] dashed cross-branch roots
var _bounds := Rect2()
var _branch_at: Dictionary = {}  # branch -> label position (100 px out, along its first nodes)
var _cracks: Array[PackedVector2Array] = []
var _motes: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _flash: Dictionary = {}  # id -> seconds left
var _runs: Dictionary = {}  # id -> 0..1 light travelling along its root
var _path: Dictionary = {}  # ids lit by "show the path"
var _pressing := false
var _dragging := false
var _press_pos := Vector2.ZERO
var _press_center := Vector2.ZERO
var _glide: Tween
var _font: Font

var _map: Control
var _mini: Control
var _box: PanelContainer
var _box_name: Label
var _box_text: Label
var _box_why: Label
var _buy: Button
var _valor_label: Label


## Builds the screen for one world. `sfx` may be null (no sound).
static func make(world_id: StringName, theme_res: WorldTheme, sound: Sfx = null) -> TreeScreen:
	var s := TreeScreen.new()
	s.world = world_id
	s.look = theme_res
	s.sfx = sound
	s.layer = 10
	return s


func _ready() -> void:
	tree = GameData.tree(world)
	progress = GameData.progress(world)
	_layout()
	_make_fx()
	_build_ui()
	_font = _map.get_theme_default_font()
	view = _map.get_viewport_rect().size
	var saved: Dictionary = GameData.tree_view.get(String(world), {})
	center = saved.get("center", Vector2.ZERO)
	zoom = saved.get("zoom", 1.0)
	_clamp_view()
	_refresh()


# ---------------------------------------------------------------- layout

## Parents, roots with rootlets, dashed links and the bounds, from each node's `pos`.
func _layout() -> void:
	_bounds = Rect2(Vector2.ZERO, Vector2.ZERO)
	for id: StringName in tree.nodes:
		var n: TreeNodeData = tree.nodes[id]
		_bounds = _bounds.expand(n.pos)
		_parents[id] = &""
		for r in n.requires:
			if tree.nodes.has(r) and (tree.nodes[r] as TreeNodeData).branch == n.branch:
				_parents[id] = r
				break
	var dirs := {}
	for id: StringName in tree.nodes:
		if _parents[id] == &"":
			var b: StringName = (tree.nodes[id] as TreeNodeData).branch
			dirs[b] = dirs.get(b, Vector2.ZERO) + _pos(id).normalized()
	for b: StringName in dirs:
		_branch_at[b] = (dirs[b] as Vector2).normalized() * 100.0 + Vector2(0, 4)
	for id: StringName in tree.nodes:
		var n: TreeNodeData = tree.nodes[id]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(String(id))
		var from: Vector2 = Vector2.ZERO if _parents[id] == &"" else _pos(_parents[id])
		var depth := _depth(id)
		var w := 6.0 if _parents[id] == &"" else maxf(4.5 - minf(depth, 3) * 0.6, 2.0)
		_roots[id] = _root_shape(from, n.pos, w, rng)
		for r in n.requires:
			if r != _parents[id] and tree.nodes.has(r):
				var a := _pos(r)
				var mid := (a + n.pos) * 0.45
				_links.append([r, id, _curve(a, mid, mid, n.pos, 20)])


func _pos(id: StringName) -> Vector2:
	return (tree.nodes[id] as TreeNodeData).pos


func _depth(id: StringName) -> int:
	var d := 0
	while _parents.get(id, &"") != &"":
		id = _parents[id]
		d += 1
	return d


static func _curve(a: Vector2, c1: Vector2, c2: Vector2, b: Vector2, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		pts.append(a.bezier_interpolate(c1, c2, b, float(i) / steps))
	return pts


## A curved root from `a` to `b` with three short side rootlets.
func _root_shape(a: Vector2, b: Vector2, w: float, rng: RandomNumberGenerator) -> Dictionary:
	var d := b - a
	var nrm := Vector2(-d.y, d.x).normalized()
	var j := rng.randf_range(-0.12, 0.12) * d.length()
	var pts := _curve(a, a + d * 0.33 + nrm * j, a + d * 0.66 - nrm * j * 0.7, b, 16)
	var lets: Array[PackedVector2Array] = []
	for f in [0.3, 0.55, 0.8]:
		var p: Vector2 = pts[int(f * 16)]
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var e := p + nrm * rng.randf_range(7, 14) * side + d.normalized() * 4.0
		lets.append(_curve(p, (p + e) / 2.0 + nrm * 2.0, (p + e) / 2.0 + nrm * 2.0, e, 6))
	return {"pts": pts, "lets": lets, "w": w}


# ---------------------------------------------------------------- state

func level(id: StringName) -> int:
	return UpgradeTree.level(progress, id)


## later, max, owned, goal, locked, buy or poor (spec: first match wins).
func state(id: StringName) -> StringName:
	var n: TreeNodeData = tree.nodes[id]
	if not n.built:
		return &"later"
	var lv := level(id)
	if lv >= n.max_level:
		return &"max"
	if lv > 0:
		return &"owned"
	var why := tree.why_locked(progress, id)
	if why.begins_with("Goal:"):
		return &"goal"
	if why != "":
		return &"locked"
	return &"buy" if tree.can_buy(progress, id) else &"poor"


## The hover box's lock line: why_locked, or the Valor still missing, or "".
func why(id: StringName) -> String:
	var w := tree.why_locked(progress, id)
	if w != "":
		return w
	var short := tree.cost(progress, id) - float(progress.get("valor", 0.0))
	return "Need %d more Valor" % ceili(short) if short > 0.0 else ""


## Buys one level, or as many as the Valor allows. Returns the levels bought.
func buy(id: StringName, all := false) -> int:
	var count := 0
	while tree.buy(progress, id):
		count += 1
		if not all:
			break
	if count > 0:
		GameData.save_now()
		_feedback(id)
		_refresh()
	return count


func _feedback(id: StringName) -> void:
	if not GameData.reduce_flashing:
		_flash[id] = 0.25
	if not GameData.reduce_motion:
		_runs[id] = 0.0
	var rng := RandomNumberGenerator.new()
	for i in (8 if GameData.reduce_motion else 16):
		var a := rng.randf() * TAU
		_bursts.append({"p": _pos(id), "v": Vector2.from_angle(a) * rng.randf_range(30, 90), "life": 0.6})
	if sfx:
		sfx.play(&"chime")


## Missing requirements of `id`, back to owned nodes ("show the path").
func path_to(id: StringName) -> Dictionary:
	var out := {}
	var todo: Array[StringName] = [id]
	while not todo.is_empty():
		var n: TreeNodeData = tree.nodes[todo.pop_back()]
		for r in n.requires:
			if tree.nodes.has(r) and level(r) <= 0 and not out.has(r):
				out[r] = true
				todo.append(r)
	return out


# ---------------------------------------------------------------- view

func to_screen(p: Vector2) -> Vector2:
	return (p - center) * zoom + view / 2.0


func to_world(s: Vector2) -> Vector2:
	return (s - view / 2.0) / zoom + center


func _clamp_view() -> void:
	var r := _bounds.grow(MARGIN)
	center = center.clamp(r.position, r.end)


## Zooms one step in (+1) or out (-1), keeping the world point under `at` still.
func zoom_step(dir: int, at: Vector2) -> void:
	var i := clampi(ZOOMS.find(zoom) + dir, 0, ZOOMS.size() - 1)
	var w := to_world(at)
	zoom = ZOOMS[i]
	center = w - (at - view / 2.0) / zoom
	_clamp_view()
	_remember()


## Space: glide back to the Heart at zoom 1.
func home() -> void:
	if _glide:
		_glide.kill()
	zoom = 1.0
	if GameData.reduce_motion or not is_inside_tree():
		center = Vector2.ZERO
		_remember()
		return
	_glide = create_tween()
	_glide.tween_property(self, "center", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_glide.tween_callback(_remember)


func _remember() -> void:
	GameData.tree_view[String(world)] = {"center": center, "zoom": zoom}


func node_at(s: Vector2) -> StringName:
	var w := to_world(s)
	for id: StringName in tree.nodes:
		var n: TreeNodeData = tree.nodes[id]
		var half := (KEY_SIZE if n.keystone else NODE_SIZE) / 2.0 + 3.0
		if absf(w.x - n.pos.x) <= half and absf(w.y - n.pos.y) <= half:
			return id
	return &""


# ---------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		close()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE:
		home()
	elif e is InputEventKey and _pan_key(e.physical_keycode) != Vector2.ZERO:
		pass
	else:
		return
	_map.get_viewport().set_input_as_handled()


static func _pan_key(k: int) -> Vector2:
	match k:
		KEY_W, KEY_UP: return Vector2.UP
		KEY_S, KEY_DOWN: return Vector2.DOWN
		KEY_A, KEY_LEFT: return Vector2.LEFT
		KEY_D, KEY_RIGHT: return Vector2.RIGHT
	return Vector2.ZERO


func _map_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom_step(1, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom_step(-1, e.position)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_pressing = e.pressed
			if e.pressed:
				_dragging = false
				_press_pos = e.position
				_press_center = center
			elif _dragging:
				_remember()
	elif e is InputEventMouseMotion and _pressing:
		if not _dragging and e.position.distance_to(_press_pos) > DRAG_SLOP:
			_dragging = true
			_hide_box()
		if _dragging:
			center = _press_center - (e.position - _press_pos) / zoom
			_clamp_view()


func _mini_input(e: InputEvent) -> void:
	var down: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed
	var drag: bool = e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if down or drag:
		center = _mini_to_world(e.position)
		_clamp_view()
		_remember()


func close() -> void:
	_remember()
	closed.emit()
	queue_free()


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	t += delta
	var pan := Vector2.ZERO
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		if Input.is_physical_key_pressed(k):
			pan += _pan_key(k)
	if pan != Vector2.ZERO:
		center += pan.normalized() * PAN_SPEED * delta / zoom
		_clamp_view()
		_remember()
	for id in _flash.keys():
		_flash[id] -= delta
		if _flash[id] <= 0.0:
			_flash.erase(id)
	for id in _runs.keys():
		_runs[id] += delta * 2.5
		if _runs[id] >= 1.0:
			_runs.erase(id)
	for b in _bursts:
		b.p += b.v * delta
		b.v *= 0.92
		b.life -= delta
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.life > 0.0)
	var drift := 0.4 if GameData.reduce_motion else 1.0
	for m in _motes:
		m.p += m.v * delta * drift
		if m.p.y < _bounds.position.y - MARGIN * 2:
			m.p.y = _bounds.end.y + MARGIN * 2
	_update_hover()
	_map.queue_redraw()
	_mini.queue_redraw()


func _update_hover() -> void:
	var mouse := _map.get_local_mouse_position()
	var over_ui := mouse.y < 28.0 or _mini.get_rect().has_point(mouse)
	var id := &"" if _dragging or over_ui else node_at(mouse)
	if id != &"":
		if id != hovered:
			hovered = id
			_path = path_to(id)
			_show_box()
	elif hovered != &"" and not (_box.visible and _box.get_rect().grow(8).has_point(mouse)):
		_hide_box()


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	_map = Control.new()
	_map.name = "Map"
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_map_input)
	add_child(_map)
	var top := HBoxContainer.new()
	top.name = "Top"
	top.position = Vector2(6, 5)
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	var back := _btn("RESULTS", UiKit.WOOD)
	back.name = "Back"
	back.pressed.connect(close)
	top.add_child(back)
	var title := UiKit.title(look.tree_title, 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var chip := PanelContainer.new()
	var csb := UiKit.panel(&"wood")
	csb.content_margin_left = 6
	csb.content_margin_right = 6
	csb.content_margin_top = 0
	csb.content_margin_bottom = 0
	chip.add_theme_stylebox_override("panel", csb)
	_valor_label = UiKit.label("", 16, UiKit.GOLD)
	_valor_label.name = "Valor"
	chip.add_child(_valor_label)
	top.add_child(chip)
	var play := _btn("PLAY", UiKit.GOLD_DARK)
	play.name = "Play"
	play.pressed.connect(func() -> void:
		_remember()
		play_pressed.emit())
	top.add_child(play)
	top.size = Vector2(_map.get_viewport_rect().size.x - 12, 22)
	var hint := UiKit.label("Drag or WASD to move   Wheel to zoom   Space: back to the Heart   Shift-click BUY: buy max", 11, Color(UiKit.TEXT, 0.7))
	hint.name = "Hint"
	hint.position = Vector2(8, _map.get_viewport_rect().size.y - 20)
	add_child(hint)
	_mini = Control.new()
	_mini.name = "Minimap"
	_mini.size = MINI_SIZE
	_mini.position = _map.get_viewport_rect().size - MINI_SIZE - Vector2(6, 6)
	_mini.mouse_filter = Control.MOUSE_FILTER_STOP
	_mini.draw.connect(_draw_mini)
	_mini.gui_input.connect(_mini_input)
	add_child(_mini)
	_box = PanelContainer.new()
	_box.name = "Box"
	var sb := UiKit.panel(&"wood")
	sb.set_content_margin_all(5)
	_box.add_theme_stylebox_override("panel", sb)
	_box.custom_minimum_size = Vector2(BOX_W, 0)
	_box.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	_box.add_child(col)
	_box_name = UiKit.label("", 16, UiKit.GOLD)
	_box_text = UiKit.label("", 11)
	_box_why = UiKit.label("", 11, Color(UiKit.TEXT, 0.75))
	for l in [_box_text, _box_why]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = BOX_W - 10
	col.add_child(_box_name)
	col.add_child(_box_text)
	col.add_child(_box_why)
	_buy = _btn("BUY", UiKit.GOLD_DARK)
	_buy.name = "Buy"
	_buy.pressed.connect(func() -> void:
		if hovered != &"":
			buy(hovered, Input.is_key_pressed(KEY_SHIFT)))
	col.add_child(_buy)
	add_child(_box)


func _btn(text: String, fill: Color) -> Button:
	var b := UiKit.button(text, 22, fill, 16)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _show_box() -> void:
	var n: TreeNodeData = tree.nodes[hovered]
	var lv := level(hovered)
	_box_name.text = n.display_name + ("  %d/%d" % [lv, n.max_level] if n.max_level > 1 else "")
	_box_text.text = n.text.substr(0, 1).to_upper() + n.text.substr(1)
	var w := why(hovered)
	_box_why.text = w
	_box_why.visible = w != ""
	_buy.visible = tree.can_buy(progress, hovered)
	_buy.text = "BUY %s" % UiKit.num(tree.cost(progress, hovered)) if lv < n.max_level else "BUY"
	_box.size = Vector2(BOX_W, 0)
	_box.reset_size()
	var half := (KEY_SIZE if n.keystone else NODE_SIZE) / 2.0 * zoom
	var at := to_screen(n.pos) + Vector2(half + 6.0, -half)
	if at.x + BOX_W > view.x - 4:
		at.x = to_screen(n.pos).x - half - 6.0 - BOX_W
	at.y = clampf(at.y, 30.0, view.y - _box.get_combined_minimum_size().y - 4.0)
	_box.position = at.round()
	_box.visible = true


func _hide_box() -> void:
	hovered = &""
	_path = {}
	_box.visible = false


func _refresh() -> void:
	_valor_label.text = "Valor %s" % UiKit.num(float(progress.get("valor", 0.0)))
	if hovered != &"":
		_show_box()


# ---------------------------------------------------------------- effects

func _make_fx() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(world))
	var r := _bounds.grow(MARGIN * 3)
	for i in 90:
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		var a := rng.randf() * TAU
		var q := p + Vector2.from_angle(a) * rng.randf_range(20, 70)
		_cracks.append(PackedVector2Array([p, q, q + Vector2(rng.randf_range(-18, 18), rng.randf_range(-18, 18))]))
	for i in 140:
		_motes.append({"p": Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y)),
				"v": Vector2(rng.randf_range(-4, 4), -rng.randf_range(6, 16)),
				"c": [look.accent, look.ember_color, look.spark_color][i % 3], "r": [0.8, 1.0, 1.4][i % 3],
				"ph": rng.randf() * TAU})


# ---------------------------------------------------------------- drawing

func _draw_map() -> void:
	var c := _map
	c.draw_rect(Rect2(Vector2.ZERO, view), look.tree_bg)
	c.draw_set_transform(view / 2.0 - center * zoom, 0.0, Vector2(zoom, zoom))
	# Warm glow at the Heart fading out.
	for i in 32:
		c.draw_circle(Vector2.ZERO, 700.0 * (1.0 - i / 32.0), Color(look.tree_glow, 0.05))
	var pulse := 0.4 + 0.15 * sin(t * 1.3)
	for cr in _cracks:
		c.draw_polyline(cr, Color(look.crack_color, pulse), 1.5)
	# Roots.
	for id: StringName in tree.nodes:
		var lit := level(id) > 0
		var on_path := _path.has(id) or (id == hovered and not _path.is_empty())
		_draw_root(_roots[id], lit, on_path, _runs.get(id, -1.0))
	for l in _links:
		var col := look.accent if _path.has(l[0]) and (_path.has(l[1]) or l[1] == hovered) else look.root_lit
		var pts: PackedVector2Array = l[2]
		for i in range(0, pts.size() - 1, 2):
			c.draw_line(pts[i], pts[i + 1], Color(col, 0.75), 1.6)
	_draw_heart()
	for b: StringName in _branch_at:
		_text("CHALLENGES" if b == &"challenge" else String(b).to_upper(), _branch_at[b], Color(look.rim_light, 0.8))
	for id: StringName in tree.nodes:
		_draw_node(id)
	for b in _bursts:
		c.draw_rect(Rect2(b.p - Vector2.ONE, Vector2(2, 2)), Color(look.spark_color, b.life / 0.6))
	for m in _motes:
		var a := 0.3 + 0.6 * (0.5 + 0.5 * sin(t * 2.0 + m.ph))
		c.draw_circle(m.p, m.r, Color(m.c, a))
	c.draw_set_transform(Vector2.ZERO)


func _draw_root(r: Dictionary, lit: bool, on_path: bool, run: float) -> void:
	var c := _map
	var pts: PackedVector2Array = r.pts
	var w: float = r.w
	var col := look.root_lit if lit else look.root_color
	if on_path:
		col = look.accent
	if lit:
		c.draw_polyline(pts, Color(look.ember_color, 0.3), w + 7.0)
	c.draw_polyline(pts, look.tree_bg, w + 2.5)
	c.draw_polyline(pts, col, w)
	c.draw_polyline(pts, Color(look.rim_light, 0.25), maxf(w * 0.3, 0.8))
	for let: PackedVector2Array in r.lets:
		c.draw_polyline(let, Color(col, 0.85), 1.3)
	if lit:
		for i in 4:
			var f := fposmod(t * 0.35 + i / 4.0, 1.0)
			c.draw_circle(_along(pts, f), 1.2, look.spark_color)
	if run >= 0.0:
		c.draw_circle(_along(pts, run), 3.0, Color(look.spark_color, 0.9))


static func _along(pts: PackedVector2Array, f: float) -> Vector2:
	var x := f * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], x - i)


func _draw_heart() -> void:
	var c := _map
	var g := 0.7 + 0.1 * sin(t * 2.0)
	for i in 18:
		c.draw_circle(Vector2.ZERO, 90.0 - i * 4.5, Color(look.ember_color, 0.03 * g))
	for i in 8:
		var a := deg_to_rad(i * 45.0 + 8.0 * sin(t * 0.5 + i))
		c.draw_line(Vector2.from_angle(a) * 30.0, Vector2.from_angle(a) * (60.0 + 8.0 * sin(t + i)), Color(look.accent, 0.4), 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, -34), Vector2(25, 0), Vector2(0, 34), Vector2(-25, 0)]), look.main)
	c.draw_polyline(PackedVector2Array([Vector2(0, -34), Vector2(25, 0), Vector2(0, 34), Vector2(-25, 0), Vector2(0, -34)]), look.spark_color, 2.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, -20), Vector2(12, 0), Vector2(0, 20), Vector2(-12, 0)]), Color(look.spark_color, 0.85))
	_text(look.heart_name, Vector2(0, 52), look.accent)


## Square, rim, star, name, level and cost of one node, by its state.
func _draw_node(id: StringName) -> void:
	var c := _map
	var n: TreeNodeData = tree.nodes[id]
	var st := state(id)
	var s := KEY_SIZE if n.keystone else NODE_SIZE
	var fill: Color
	var rim: Color
	var alpha := 1.0
	match st:
		&"max": fill = look.accent; rim = look.spark_color
		&"owned": fill = look.main; rim = look.spark_color
		&"buy": fill = look.neutral; rim = look.accent
		&"poor": fill = look.card_fill; rim = Color(look.rim_light, 0.55); alpha = 0.92
		&"goal": fill = look.panel_fill; rim = Color(look.accent, 0.5); alpha = 0.7
		&"locked": fill = look.panel_fill; rim = Color(look.rim_light, 0.35); alpha = 0.6
		_: fill = look.well_fill; rim = Color(look.rim_light, 0.2); alpha = 0.38
	if _path.has(id):
		rim = look.accent
		alpha = maxf(alpha, 0.85)
	var rect := Rect2(n.pos - Vector2(s, s) / 2.0, Vector2(s, s))
	if st in [&"buy", &"owned", &"max"]:
		var glow := 0.14 + 0.05 * sin(t * 3.0)
		for i in 4:
			c.draw_rect(rect.grow(2.0 + i * 2.0), Color(look.ember_color, glow))
	c.draw_rect(rect, Color(fill, alpha))
	c.draw_rect(rect, Color(rim, alpha), false, 2.0 if n.keystone else 1.5)
	if n.keystone:
		c.draw_rect(rect.grow(-3), Color(rim, alpha), false, 0.8)
		var star := PackedVector2Array()
		for i in 10:
			star.append(n.pos + Vector2.from_angle(-PI / 2 + i * PI / 5) * (6.0 if i % 2 == 0 else 2.6))
		c.draw_colored_polygon(star, Color(look.panel_edge, alpha))
	if _flash.has(id):
		c.draw_rect(rect.grow(3), Color(look.spark_color, _flash[id] / 0.25))
	if id == hovered:
		c.draw_rect(rect.grow(3), look.spark_color, false, 1.5)
	var a := Color(1, 1, 1, alpha)
	_text(n.display_name, n.pos + Vector2(0, -s / 2.0 - 4.0), look.text * a)
	if n.max_level > 1:
		_text("%d/%d" % [level(id), n.max_level], n.pos + Vector2(s / 2.0 + 3.0, s / 2.0 + 2.0), look.text * a, HORIZONTAL_ALIGNMENT_LEFT)
	if st == &"buy" or st == &"poor":
		_text(UiKit.num(tree.cost(progress, id)), n.pos + Vector2(0, s / 2.0 + 12.0), (look.accent if st == &"buy" else look.rim_light * Color(1, 1, 1, 0.6)))
	elif st == &"goal":
		_text("goal", n.pos + Vector2(0, s / 2.0 + 12.0), look.rim_light * Color(1, 1, 1, 0.6))


## Outlined text at a baseline point, centred unless `align` is LEFT.
func _text(s: String, at: Vector2, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var p := at - Vector2(w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else 0.0, 0.0)
	_map.draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, Color(look.panel_edge, col.a))
	_map.draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, col)


## Every label's box at zoom 1 (name, level, cost), for the no-overlap test.
func label_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var h := _font.get_height(FONT_SIZE)
	for id: StringName in tree.nodes:
		var n: TreeNodeData = tree.nodes[id]
		var s := KEY_SIZE if n.keystone else NODE_SIZE
		var w := _font.get_string_size(n.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		out.append(Rect2(n.pos.x - w / 2.0, n.pos.y - s / 2.0 - 4.0 - h * 0.8, w, h * 0.8))
		if n.max_level > 1:
			var lw := _font.get_string_size("%d/%d" % [n.max_level, n.max_level], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
			out.append(Rect2(n.pos.x + s / 2.0 + 3.0, n.pos.y + s / 2.0 + 2.0 - h * 0.8, lw, h * 0.8))
		var cw := _font.get_string_size(UiKit.num(n.cost_at(n.max_level - 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		out.append(Rect2(n.pos.x - cw / 2.0, n.pos.y + s / 2.0 + 12.0 - h * 0.8, cw, h * 0.8))
	return out


func _mini_scale() -> float:
	var r := _bounds.grow(MARGIN)
	return minf(MINI_SIZE.x / r.size.x, MINI_SIZE.y / r.size.y)


func _mini_to_world(p: Vector2) -> Vector2:
	var r := _bounds.grow(MARGIN)
	var k := _mini_scale()
	return r.position + (p - (MINI_SIZE - r.size * k) / 2.0) / k


func _draw_mini() -> void:
	var c := _mini
	var r := _bounds.grow(MARGIN)
	var k := _mini_scale()
	var off := (MINI_SIZE - r.size * k) / 2.0
	c.draw_rect(Rect2(Vector2.ZERO, MINI_SIZE), look.tree_bg)
	c.draw_rect(Rect2(Vector2.ZERO, MINI_SIZE), look.crack_color, false, 1.0)
	c.draw_rect(Rect2(off - r.position * k - Vector2(1.5, 1.5), Vector2(3, 3)), look.main)
	for id: StringName in tree.nodes:
		var st := state(id)
		var col := look.main if st in [&"owned", &"max"] else look.accent if st == &"buy" else Color(look.rim_light, 0.35)
		c.draw_rect(Rect2(off + (_pos(id) - r.position) * k - Vector2.ONE, Vector2(2, 2)), col)
	var vr := Rect2(off + (to_world(Vector2.ZERO) - r.position) * k, view / zoom * k)
	c.draw_rect(vr, look.accent, false, 1.0)
