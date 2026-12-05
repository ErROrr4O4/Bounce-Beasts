## State of one run, kept separate from nodes so it can be tested and later saved.
class_name RunState
extends RefCounted

var config: RunConfig
var rng := RandomNumberGenerator.new()
var squad: Array[CreatureData] = []
## Evolution form (1-3) per squad slot.
var forms: Array[int] = []
## Damage multiplier per squad slot from the saved level and stars (1.0 = fresh; ProgressionRules).
var power: Array[float] = []
var hp: int
var max_hp: int
var wave_index := 0
var modifiers: Dictionary = {}  # StringName -> float
var picked_upgrades: Array[StringName] = []
var stats := {"shots": 0, "bounces": 0, "monster_hits": 0, "best_combo": 0, "damage": 0,
	"kills": 0, "leaks": 0, "waves_cleared": 0, "burns": 0, "spreads": 0, "zaps": 0, "splits": 0,
	"knockbacks": 0, "glows": 0, "quills": 0, "flashes": 0, "pierces": 0, "bubbles": 0, "whirls": 0, "strings": 0, "relays": 0, "sleighs": 0,
	"monster_splits": 0, "summons": 0, "blocked": 0, "skills": 0}
## Skill charge per squad slot: monster hits since its skill last fired. Kept between launches
## and waves for the whole battle (docs/design/skills.md).
var charge: Array[int] = []


## squad_ids: the player's chosen squad (GameData.squad); empty uses the config's squad.
func _init(cfg: RunConfig, creatures: Dictionary, seed_value: int = 0,
		squad_ids: Array[StringName] = []) -> void:
	config = cfg
	rng.seed = seed_value if seed_value != 0 else randi()
	var ids: Array[StringName] = squad_ids if not squad_ids.is_empty() else cfg.squad
	for i in ids.size():
		var id := ids[i]
		if creatures.has(id):
			squad.append(creatures[id])
			forms.append(clampi(cfg.squad_forms[i] if i < cfg.squad_forms.size() else 1, 1, 3))
			power.append(1.0)
			charge.append(0)
	max_hp = cfg.player_max_hp
	hp = max_hp


func current_wave() -> WaveData:
	return config.waves[wave_index]


func is_last_wave() -> bool:
	return wave_index >= config.waves.size() - 1


func mod(key: StringName) -> float:
	return modifiers.get(key, 0.0)


## A creature's ability number plus what upgrades added to it. An upgrade raises one number
## with the modifier "<creature id>.<key>", e.g. &"pebblepup.knockback".
func ability(c: CreatureData, key: String) -> float:
	return c.param(key) + mod(StringName("%s.%s" % [c.id, key]))


## A skill number plus what upgrades added to it ("<creature id>.skill.<key>").
func skill(c: CreatureData, key: String) -> float:
	return c.skill_param(key) + mod(StringName("%s.skill.%s" % [c.id, key]))


## The skill meter of a slot is full: its next monster hit fires the skill.
func skill_ready(slot: int) -> bool:
	return slot >= 0 and slot < charge.size() and squad[slot].skill != &"" and charge[slot] >= squad[slot].skill_charge


## Form of a creature in this squad (1 when it is not in the squad).
func form_of(creature: CreatureData) -> int:
	var i := squad.find(creature)
	return forms[i] if i >= 0 else 1


## Art for a squad slot, in that slot's form.
func art(slot: int) -> CreatureArt:
	return squad[slot].art(forms[slot])


func compute_damage(creature: CreatureData, combo: int, scale := 1.0) -> int:
	var i := squad.find(creature)
	var grown := power[i] if i >= 0 else 1.0
	var base := (creature.base_damage + creature.form_damage_bonus(form_of(creature)) + mod(&"damage_bonus")) * scale * grown
	var mult := (1.0 + combo * (config.combo_step + mod(&"combo_step_bonus"))) * config.combo_tier_bonus(combo)
	return maxi(1, roundi(base * mult))


func damage_player(amount: int) -> void:
	hp = maxi(0, hp - amount)


func is_dead() -> bool:
	return hp <= 0


func apply_upgrade(u: UpgradeData) -> void:
	picked_upgrades.append(u.id)
	match u.modifier:
		&"heal":
			hp = mini(max_hp, hp + int(u.amount))
		&"max_hp":
			max_hp += int(u.amount)
			hp += int(u.amount)
		_:
			modifiers[u.modifier] = mod(u.modifier) + u.amount


func roll_upgrade_choices() -> Array[UpgradeData]:
	# Upgrades for one creature only show up when that creature is in the squad.
	var ids := squad.map(func(c: CreatureData) -> StringName: return c.id)
	var pool := config.upgrade_pool.filter(func(u: UpgradeData) -> bool:
		return u.creature == &"" or ids.has(u.creature))
	var out: Array[UpgradeData] = []
	while out.size() < config.upgrade_choices and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


func record_combo(combo: int) -> void:
	stats.best_combo = maxi(stats.best_combo, combo)
