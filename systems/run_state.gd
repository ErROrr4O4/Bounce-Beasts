## State of one attempt, kept separate from nodes so it can be tested and later saved.
## One beast per world (Fire: Emberhorn); the Heart's HP; the wave reached.
class_name RunState
extends RefCounted

var config: RunConfig
var rng := RandomNumberGenerator.new()
## The world's beast and its form (1-3).
var beast: CreatureData
var form := 1
## The Elemental Heart's HP.
var hp: int
var max_hp: int
var wave_index := 0
## Run-wide bonuses by name (the upgrade tree fills these, fire_chapter_prototype.md §5).
var modifiers: Dictionary = {}  # StringName -> float
var stats := {"shots": 0, "bounces": 0, "monster_hits": 0, "best_combo": 0, "damage": 0.0, "aimed_hits": 0, "elites": 0,
	"kills": 0, "leaks": 0, "waves_cleared": 0, "burns": 0, "spreads": 0,
	"monster_splits": 0, "summons": 0, "blocked": 0, "skills": 0}
## Skill charge: monster hits since the skill last fired, kept between launches and waves
## (docs/design/skills.md).
var charge := 0
## Valor earned this attempt, a decimal (fire_chapter_prototype.md §4).
var valor := 0.0


## beast: the CreatureData to play (normally creatures[cfg.beast]).
func _init(cfg: RunConfig, beast_data: CreatureData, seed_value: int = 0) -> void:
	config = cfg
	rng.seed = seed_value if seed_value != 0 else randi()
	beast = beast_data
	form = clampi(cfg.beast_form, 1, 3)
	max_hp = cfg.player_max_hp
	hp = max_hp


func current_wave() -> WaveData:
	return config.waves[wave_index]


func is_last_wave() -> bool:
	return wave_index >= config.waves.size() - 1


func mod(key: StringName) -> float:
	return modifiers.get(key, 0.0)


## A rule the tree can switch on: the config's flag or a modifier above 0 ("fire_spread",
## "auto_launch"); the shared run_config.tres is never edited.
func flag(key: StringName, base: bool) -> bool:
	return base or mod(key) > 0.0


## A skill number plus what the tree added to it ("skill.<key>").
func skill(key: String) -> float:
	return beast.skill_param(key) + mod(StringName("skill.%s" % key))


## The skill meter is full: the next monster hit fires the skill.
func skill_ready() -> bool:
	return beast.skill != &"" and charge >= beast.skill_charge


## The beast's art in its form.
func art() -> CreatureArt:
	return beast.art(form)


## Damage of a hit, as a decimal (world_look.md §3): small % bonuses always count. At least 0.1.
func compute_damage(combo: int, scale := 1.0) -> float:
	var base := (beast.base_damage + beast.form_damage_bonus(form) + mod(&"damage_bonus")) * scale
	var mult := (1.0 + combo * (config.combo_step + mod(&"combo_step_bonus"))) * config.combo_tier_bonus(combo)
	return maxf(0.1, base * mult)


## Valor wave n (1-based) pays when it starts. The boss wave pays none (its boss pays instead).
func wave_valor(n: int) -> float:
	if config.waves[n - 1].boss:
		return 0.0
	return config.valor_per_wave * pow(config.valor_growth, n - 1) * (1.0 + mod(&"valor")) * (1.0 + mod(&"wave_valor"))


## Valor for taking all of the boss's HP (boss wave n); each hit pays its share.
func boss_valor(n: int) -> float:
	return config.valor_per_wave * pow(config.valor_growth, n - 1) * config.boss_valor_mult \
		* (1.0 + mod(&"valor")) * (1.0 + mod(&"boss_valor"))


func damage_player(amount: int) -> void:
	hp = maxi(0, hp - amount)


func is_dead() -> bool:
	return hp <= 0


func record_combo(combo: int) -> void:
	stats.best_combo = maxi(stats.best_combo, combo)
