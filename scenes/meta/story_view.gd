## A comic scene (docs/design/onboarding.md 3.2): StoryData pages of framed panels with caption
## boxes and speech bubbles. Each tap brings in the next panel; a full page turns to the next.
## SKIP (top right) or back ends it (the hub then saves it as seen).
class_name StoryView
extends Control

signal finished

const PAGE := Rect2(10, 52, 340, 548)
const GAP_COLOR := Color("1d0c06")
const CAPTION_FILL := Color("ffe9a8")
const BUBBLE_FILL := Color("fffaf0")

var story: StoryData
var creatures: Dictionary   # id -> CreatureData, for speaker names
var page := 0
var shown := 0   # panels shown on this page
var _pages: Array[Array] = []
var _page_node: Control
var _hint: Label


static func make(s: StoryData, beasts: Dictionary = {}) -> StoryView:
	var v := StoryView.new()
	v.story = s
	v.creatures = beasts
	v.name = "Story"
	return v


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(360, maxf(get_viewport_rect().size.y, 640.0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 80
	var bg := ColorRect.new()
	bg.color = GAP_COLOR
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var t := UiKit.title(story.title.to_upper(), 22)
	t.position = Vector2(12, 10)
	t.size = Vector2(250, 34)
	add_child(t)
	var skip := UiKit.button("SKIP", 34, UiKit.WOOD, 16)
	skip.name = "Skip"
	skip.position = Vector2(270, 10)
	skip.size = Vector2(80, 34)
	skip.pressed.connect(end)
	add_child(skip)
	_hint = UiKit.label("Tap to continue", 11)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, PAGE.end.y + 8)
	_hint.size = Vector2(360, 20)
	add_child(_hint)
	_pages = story.pages()
	_show_page(0)


func _show_page(i: int) -> void:
	page = i
	shown = 0
	if _page_node:
		_page_node.queue_free()
	_page_node = Control.new()
	_page_node.position = PAGE.position
	_page_node.size = PAGE.size
	_page_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page_node)
	advance()


## Shows the next panel, else turns the page, else ends the scene.
func advance() -> void:
	if _pages.is_empty():
		end()
		return
	var panels: Array = _pages[page]
	if shown < panels.size():
		_page_node.add_child(panel_node(panels[shown]))
		shown += 1
		_hint.text = "Tap to continue" if shown < panels.size() or page + 1 < _pages.size() else "Tap to start"
	elif page + 1 < _pages.size():
		_show_page(page + 1)
	else:
		end()


func end() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()


## One framed panel: its art (or a greybox until the art exists), a caption box on top and a
## speech bubble at the bottom with a tail toward the speaker.
func panel_node(p: StoryPanel) -> Control:
	var r := Rect2(p.frame.position * PAGE.size, p.frame.size * PAGE.size)
	var holder := Control.new()
	holder.name = "Panel"
	holder.position = r.position
	holder.size = r.size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3b5a3a")
	sb.border_color = UiKit.OUTLINE
	sb.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel", sb)
	frame.size = r.size
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)
	if p.art:
		var art := TextureRect.new()
		art.name = "Art"
		art.texture = p.art
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.position = Vector2(3, 3)
		art.size = r.size - Vector2(6, 6)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(art)
	if p.caption != "":
		var cap := PanelContainer.new()
		cap.name = "Caption"
		cap.add_theme_stylebox_override("panel", _box(CAPTION_FILL, 0))
		var l := _ink_label(p.caption, r.size.x - 24)
		cap.add_child(l)
		cap.position = Vector2(6, 6)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(cap)
	if p.speech != "":
		var bubble := PanelContainer.new()
		bubble.name = "Bubble"
		bubble.add_theme_stylebox_override("panel", _box(BUBBLE_FILL, 10))
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		if creatures.has(p.speaker):
			var who := UiKit.label((creatures[p.speaker] as CreatureData).display_name, 11, UiKit.GOLD, 3)
			v.add_child(who)
		v.add_child(_ink_label(p.speech, minf(r.size.x - 30, 200)))
		bubble.add_child(v)
		holder.add_child(bubble)
		var tail := Control.new()
		tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tail)
		holder.move_child(tail, bubble.get_index())
		# Place after layout: bubble at the bottom, shifted away from the speaker's side.
		(func() -> void:
			# A speaker low in the panel gets the bubble on top (under the caption), else at the bottom.
			var top := 8.0
			var cap := holder.get_node_or_null("Caption") as Control
			if cap:
				top = cap.position.y + cap.size.y + 8
			var y := top if p.tail.y >= 0.55 else r.size.y - bubble.size.y - 8
			var at := Vector2(clampf(p.tail.x * r.size.x - bubble.size.x / 2.0, 6, r.size.x - bubble.size.x - 6), y)
			bubble.position = at
			var mouth := p.tail * r.size
			tail.draw.connect(func() -> void:
				var below := mouth.y > bubble.position.y + bubble.size.y   # bubble above the speaker
				var edge := bubble.position.y + bubble.size.y - 3 if below else bubble.position.y + 3
				var base := Vector2(clampf(mouth.x, bubble.position.x + 14, bubble.position.x + bubble.size.x - 14), edge)
				var side := Vector2(7, 0)
				var tip := base + (mouth - base).limit_length(18.0)   # a short tail toward the mouth
				tail.draw_colored_polygon(PackedVector2Array([base - side, base + side, tip]), BUBBLE_FILL)
				tail.draw_polyline(PackedVector2Array([base - side, tip, base + side]), UiKit.OUTLINE, 2.0))
			tail.queue_redraw()).call_deferred()
	if p.art == null:
		var g := UiKit.label("[%s]" % p.resource_path.get_file() if p.resource_path != "" else "art", 11)
		g.position = Vector2(8, r.size.y / 2.0)
		g.modulate.a = 0.4
		frame.add_child(g)
	# Pop in.
	holder.pivot_offset = r.size / 2.0
	holder.scale = Vector2(0.92, 0.92)
	holder.modulate.a = 0.0
	var tw := holder.create_tween().set_parallel()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 1.0, 0.12)
	return holder


func _box(fill: Color, radius: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = UiKit.OUTLINE
	b.set_border_width_all(2)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 7
	b.content_margin_right = 7
	b.content_margin_top = 4
	b.content_margin_bottom = 5
	return b


func _ink_label(text: String, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UiKit.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		advance()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		end()
