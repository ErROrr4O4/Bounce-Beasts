## One collectible creature. Every number lives in data/creatures/*.tres, never in code.
class_name CreatureData
extends CreatureArt

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

@export var id: StringName = &""
@export var display_name: String = ""
@export var rarity: Rarity = Rarity.COMMON
@export var element: StringName = &"neutral"
## striker, splitter, controller or support (docs/design/progression.md).
@export var role: StringName = &"striker"
## Physics feel when launched.
@export_range(0.0, 1.5) var bounciness: float = 0.8
@export_range(0.1, 10.0) var mass: float = 1.0
@export var base_damage: int = 1
## Id of the on-hit ability the run code looks up (e.g. &"ignite_peg", &"split").
@export var on_hit_ability: StringName = &""
## The ability's tuning numbers (e.g. {"knockback": 24.0}); keys per ability are listed in
## docs/design/creatures_batch2.md. Read with param(); a missing key is a data error.
@export var ability_params: Dictionary = {}
@export_multiline var description: String = ""
## Charged skill (docs/design/skills.md): every monster hit by this beast adds 1 charge;
## skill_charge hits fill it and the next hit fires `skill` (run.gd _fire_skill).
@export var skill: StringName = &""
@export var skill_name: String = ""
@export_multiline var skill_text: String = ""
@export var skill_charge: int = 8
## The skill's numbers (keys per skill in docs/design/skills.md). Read with skill_param().
@export var skill_params: Dictionary = {}
## How it looks in flight, matching its ability (data/fx/trails/). Every new creature gets one.
@export var trail: TrailStyle
## Forms 2 and 3 of this line (form 1 is this resource). See docs/design/theme_and_evolution.md.
@export var evolutions: Array[CreatureForm] = []
## Placeholder colour used for greybox shapes until art exists.
@export var placeholder_color: Color = Color.WHITE
## Limited event this creature belongs to (data/events/). Empty for normal creatures. A limited
## creature is only in its own event banner, never in any other (docs/design/limited_events.md).
@export var event_id: StringName = &""

## Name of form 1, 2 or 3 (clamped to the forms that exist).
func form_name(form: int) -> String:
	if form <= 1 or evolutions.is_empty():
		return display_name
	return evolutions[mini(form - 2, evolutions.size() - 1)].display_name


## The form (1-3) as stored data: null for form 1.
func form_data(form: int) -> CreatureForm:
	if form <= 1 or evolutions.is_empty():
		return null
	return evolutions[mini(form - 2, evolutions.size() - 1)]


## Art of a form, falling back to form 1 while a form has no art yet.
func art(form: int) -> CreatureArt:
	var f := form_data(form)
	return f if f and f.sprite else self


## The flight trail of a form (1-3): the nearest form at or below it that has one.
func trail_for(form: int) -> TrailStyle:
	for f in range(mini(form, evolutions.size() + 1), 1, -1):
		var fd := form_data(f)
		if fd and fd.trail:
			return fd.trail
	return trail


## True when a form (1-3) has its own art (form 1 always does).
func has_form_art(form: int) -> bool:
	if form <= 1:
		return true
	var f := form_data(form)
	return f != null and f.sprite != null and form - 2 < evolutions.size()


## What forms 2..form add in a run (a Form 3 keeps Form 2's too).
func twists(form: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for f in range(2, form + 1):
		var fd := form_data(f)
		if fd and fd.twist != &"":
			out.append(fd.twist)
	return out


## Ability tier of a form: 1 = the base ability, 2 = its twist, 3 = its relay link.
func ability_tier(form: int) -> int:
	var f := form_data(form)
	return f.ability_tier if f else 1


func form_damage_bonus(form: int) -> int:
	var f := form_data(form)
	return f.damage_bonus if f else 0


func form_radius_scale(form: int) -> float:
	var f := form_data(form)
	return f.radius_scale if f else 1.0


## One skill number from skill_params. A missing key warns and returns 0.
func skill_param(key: String) -> float:
	if not skill_params.has(key):
		push_warning("%s: skill_params has no '%s'" % [id, key])
		return 0.0
	return float(skill_params[key])


## One ability number from ability_params. A missing key warns and returns 0 so a typo shows up.
func param(key: String) -> float:
	if not ability_params.has(key):
		push_warning("%s: ability_params has no '%s'" % [id, key])
		return 0.0
	return float(ability_params[key])
