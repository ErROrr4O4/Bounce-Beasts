## State of one run, kept separate from nodes so it can be tested and later saved.
class_name RunState
extends RefCounted

var config: RunConfig
var rng := RandomNumberGenerator.new()
var squad: Array[CreatureData] = []
var hp: int
var max_hp: int
var wave_index := 0
var modifiers: Dictionary = {}  # StringName -> float
var picked_upgrades: Array[StringName] = []
var stats := {"shots": 0, "bounces": 0, "monster_hits": 0, "best_combo": 0, "damage": 0,
	"kills": 0, "leaks": 0, "waves_cleared": 0, "burns": 0, "spreads": 0, "zaps": 0, "splits": 0}


func _init(cfg: RunConfig, creatures: Dictionary, seed_value: int = 0) -> void:
	config = cfg
	rng.seed = seed_value if seed_value != 0 else randi()
	for id in cfg.squad:
		if creatures.has(id):
			squad.append(creatures[id])
	max_hp = cfg.player_max_hp
	hp = max_hp


func current_wave() -> WaveData:
	return config.waves[wave_index]


func is_last_wave() -> bool:
	return wave_index >= config.waves.size() - 1


func mod(key: StringName) -> float:
	return modifiers.get(key, 0.0)


func compute_damage(creature: CreatureData, combo: int, scale := 1.0) -> int:
	var base := (creature.base_damage + mod(&"damage_bonus")) * scale
	var mult := 1.0 + combo * (config.combo_step + mod(&"combo_step_bonus"))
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
	var pool := config.upgrade_pool.duplicate()
	var out: Array[UpgradeData] = []
	while out.size() < config.upgrade_choices and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


func record_combo(combo: int) -> void:
	stats.best_combo = maxi(stats.best_combo, combo)
