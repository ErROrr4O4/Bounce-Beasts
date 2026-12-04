## A beast's info screen (pushed from its beast page or a banner's info button): everything
## about it on one scrolling page. Form tabs 1-2-3 switch the big picture; then its stats, its
## ability with the real numbers from data, each form and what it adds (marked "in battle" only
## when it really works in a run), and where to get it. Read-only: power-ups live on the beast page.
class_name BeastInfo
extends Control

## Friendly names for ability_params keys; a key missing here shows its own name capitalised.
const PARAM_NAMES := {
	"share": "Flash damage (share of its hit)", "max_links": "Monsters per string",
	"dazzle_time": "Dazzle (seconds)", "relay_links": "Monsters per relay string",
	"knockback": "Knockback", "per_wall": "Damage per wall bounce", "max_bonus": "Bonus cap",
	"per_hit": "Glow per hit", "every": "Every Nth", "bursts": "Bursts per launch",
	"count": "Thorns", "speed": "Thorn speed", "damage_scale": "Thorn damage (share)",
	"radius": "Radius", "pierce": "Monsters passed through", "weak_time": "Weakened (seconds)",
	"weak_mult": "Damage taken when Weakened", "bubble_scale": "Bubble size",
	"bubble_life": "Bubble life (seconds)", "bubble_damage": "Bubble damage (share)",
	"pop_radius": "Pop radius", "pop_damage": "Pop damage", "pull_speed": "Pull speed",
	"duration": "Duration (seconds)", "squad_speed_aura": "Squad launch speed aura",
	"chain_share": "Chain flash damage (share)", "chain_max": "Extra chain flashes",
	"festive_zap": "Festive lightning damage", "festive_weak_time": "Festive weaken (seconds)",
	"festive_weak_mult": "Festive weaken", "festive_stun": "Festive dazzle (seconds)",
	"festive_push": "Festive knockback",
}
const SHARES := ["share", "damage_scale", "bubble_damage", "per_hit", "squad_speed_aura", "chain_share"]

var creature: CreatureData
var form := 1
var owned := false
## Where to get it, one line (the hub passes the banner or event that has it).
var source := ""
var on_back: Callable
var _pic: TextureRect
var _form_name: Label
var _tabs: Array[Button] = []
var _t := 0.0


static func make(c: CreatureData, f: int, have: bool, where: String, back: Callable) -> BeastInfo:
	var s := BeastInfo.new()
	s.name = "BeastInfo"
	s.creature = c
	s.form = clampi(f, 1, 3) if c.has_form_art(f) else 1
	s.owned = have
	s.source = where
	s.on_back = back
	return s


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var w := size.x if size.x > 0.0 else 360.0
	var h := size.y if size.y > 0.0 else 640.0
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.05, 0.03, 0.92)
	bg.size = Vector2(w, h)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var rc: Color = UiKit.RARITY_COLORS[creature.rarity]
	var rib := UiKit.ribbon(creature.display_name.to_upper(), 220)
	rib.position = Vector2((w - 220) / 2.0, 8)
	add_child(rib)
	var back := UiKit.button("Back", 40, UiKit.WOOD, 16)
	back.name = "Back"
	back.position = Vector2(12, h - 52)
	back.size = Vector2(w - 24, 40)
	back.pressed.connect(func() -> void: on_back.call())
	add_child(back)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.position = Vector2(12, 50)
	scroll.size = Vector2(w - 24, h - 50 - 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(w - 36, 0)  # room for the scroll bar
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	# Hero card: rarity, element and role, the beast in the chosen form, form tabs.
	var hero := _card(col, rc)
	var badge_row := CenterContainer.new()
	badge_row.add_child(RarityBadge.make(creature.rarity, 110, 16))
	hero.add_child(badge_row)
	hero.add_child(_line("%s  ·  %s%s" % [String(creature.element).capitalize(), String(creature.role).capitalize(),
			"  ·  LIMITED" if creature.event_id != &"" else ""], 16, UiKit.INK, true))
	_pic = UiKit.pic(creature.art(form).icon(), 3)
	_pic.name = "Pic"
	_pic.custom_minimum_size = Vector2(0, 140)
	hero.add_child(_pic)
	_form_name = _line("", 22, UiKit.INK, true)
	_form_name.name = "FormName"
	hero.add_child(_form_name)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 6)
	for f in 3:
		var b := UiKit.button("Form %d" % (f + 1), 36, UiKit.WOOD, 16)
		b.name = "FormTab%d" % (f + 1)
		b.custom_minimum_size = Vector2(90, 36)
		b.pressed.connect(show_form.bind(f + 1))
		tabs.add_child(b)
		_tabs.append(b)
	hero.add_child(tabs)
	hero.add_child(_line("You have it" if owned else "Not found yet", 11, Color(UiKit.INK, 0.75), true))
	# Ability, with every number the run reads.
	var ab := _card(col, rc)
	ab.name = "Ability"
	ab.add_child(_head("ABILITY"))
	ab.add_child(_line(creature.description, 16, UiKit.INK))
	var keys := creature.ability_params.keys()
	if not keys.is_empty():
		var grid := GridContainer.new()
		grid.name = "Numbers"
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		for k in keys:
			var n := _line(PARAM_NAMES.get(k, String(k).capitalize()), 11, UiKit.INK)
			n.custom_minimum_size = Vector2(w - 150, 0)
			grid.add_child(n)
			var v := _line(_fmt(k, float(creature.ability_params[k])), 11, UiKit.GOLD_DARK)
			v.autowrap_mode = TextServer.AUTOWRAP_OFF
			grid.add_child(v)
		ab.add_child(grid)
	# Stats (Form 1; each form adds to it below).
	var st := _card(col, rc)
	st.add_child(_head("STATS"))
	st.add_child(_line("Damage %d   ·   Bounce %.1f   ·   Weight %.1f" % [creature.base_damage, creature.bounciness, creature.mass], 16, UiKit.INK, true))
	# Every form and what it adds.
	var fm := _card(col, rc)
	fm.name = "Forms"
	fm.add_child(_head("FORMS" + ((" (playtest set %s)" % ("B" if CreatureForm.use_alt else "A")) if creature.has_alt_twists() else "")))
	var rules: EvolutionRules = load("res://data/economy/evolution.tres")
	for f in range(1, 4):
		fm.add_child(_form_row(f, rules, w))
	# Where it comes from.
	var gt := _card(col, rc)
	gt.add_child(_head("HOW TO GET IT"))
	gt.add_child(_line(source, 16, UiKit.INK))
	show_form(form)


func _process(delta: float) -> void:
	_t += delta
	var tex := creature.art(form).anim_frame(&"idle", _t)
	if tex and _pic.texture != tex:
		_pic.texture = tex


## Shows a form in the hero card (a form without art stays on its tab, disabled).
func show_form(f: int) -> void:
	form = f if creature.has_form_art(f) else form
	_pic.texture = creature.art(form).icon()
	_form_name.text = creature.form_name(form)
	for i in _tabs.size():
		var on := i + 1 == form
		_tabs[i].disabled = not creature.has_form_art(i + 1)
		var fill := UiKit.RED if on else UiKit.WOOD
		for st in ["normal", "hover", "focus"]:
			_tabs[i].add_theme_stylebox_override(st, UiKit.box(fill, UiKit.GOLD if on else UiKit.OUTLINE, 2, 6))


func _form_row(f: int, rules: EvolutionRules, w: float) -> Control:
	var row := HBoxContainer.new()
	row.name = "Form%d" % f
	row.add_theme_constant_override("separation", 8)
	var pic := UiKit.pic(creature.art(f).icon() if creature.has_form_art(f) else null, 1)
	pic.custom_minimum_size = Vector2(56, 56)
	if not creature.has_form_art(f):
		pic.modulate = Color(0, 0, 0, 0.5)
	row.add_child(pic)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var lv: int = rules.form_levels[f - 1] if f - 1 < rules.form_levels.size() else 1
	var cost: int = rules.sunseed_cost[f - 1] if f - 1 < rules.sunseed_cost.size() else 0
	box.add_child(_line("Form %d: %s" % [f, creature.form_name(f)], 16, UiKit.INK))
	var need := "Starting form" if f == 1 else "Level %d + %d Sunseeds" % [lv, cost]
	var fd := creature.form_data(f)
	var dmg := creature.base_damage + creature.form_damage_bonus(f)
	box.add_child(_line("%s   ·   Damage %d   ·   Size x%.1f" % [need, dmg, creature.form_radius_scale(f)], 11, Color(UiKit.INK, 0.8)))
	var what := creature.description if f == 1 else (fd.active_description() if fd else "")
	if f > 1:
		box.add_child(_line(what, 11, UiKit.INK))
		var live := fd != null and fd.twist_in_battle
		var tag := _line("In battle" if live else "Coming with evolution", 11, UiKit.GREEN if live else UiKit.GOLD_DARK)
		tag.name = "Live" if live else "Soon"
		box.add_child(tag)
	if not creature.has_form_art(f):
		box.add_child(_line("Art coming", 11, Color(UiKit.INK, 0.6)))
	return row


func _fmt(key: String, v: float) -> String:
	if key in SHARES:
		return "%d%%" % roundi(v * 100.0)
	if key in ["weak_mult", "festive_weak_mult"]:
		return "+%d%%" % roundi((v - 1.0) * 100.0)
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


func _card(parent: Control, rc: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	var sb := UiKit.box(UiKit.CREAM.lerp(rc, 0.1), rc.darkened(0.25), 3, 6)
	sb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", sb)
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	return box


func _head(text: String) -> Label:
	return _line(text, 16, UiKit.RED, true)


func _line(text: String, px: int, color: Color, center := false) -> Label:
	var l := UiKit.label(text, px, color, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1  # wraps to its container's width
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
