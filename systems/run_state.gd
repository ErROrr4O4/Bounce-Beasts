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
	"monster_splits": 0, "summons": 0, "blocked": 0, "skills": 0, "twins": 0, "time_up": false}
## Skill charge: monster hits since the skill last fired, kept between launches and waves
## (docs/design/skills.md).
var charge := 0
## Valor earned this attempt, a decimal (fire_chapter_prototype.md §4).
var valor := 0.0
## The Heart was hurt this attempt (the Untouched challenge).
var heart_hit := false
## Lucky Horn's own dice, so the run's seeded sequence is the same with or without it.
var luck := RandomNumberGenerator.new()
## Attempt time for challenges: counts while playing, not between waves or paused.
var challenge_time := 0.0
## Last Ember (tree) already saved the Heart this attempt.
var last_ember_used := false
## Seconds left on the attempt's timer (RunConfig "Timer").
var time_left := 0.0


## beast: the CreatureData to play (normally creatures[cfg.beast]).
func _init(cfg: RunConfig, beast_data: CreatureData, seed_value: int = 0) -> void:
	config = cfg
	rng.seed = seed_value if seed_value != 0 else randi()
	luck.seed = rng.seed + 1
	beast = beast_data
	form = clampi(cfg.beast_form, 1, 3)
	max_hp = cfg.player_max_hp
	hp = max_hp
	time_left = cfg.time_start


## The upgrade tree's modifiers for this attempt (UpgradeTree.modifiers): the form (Evolve) and
## the Heart's max HP (Ember Heart) follow from them.
func apply_tree(mods: Dictionary) -> void:
	modifiers = mods.duplicate()
	form = clampi(config.beast_form + int(mod(&"form")), 1, 3)
	max_hp = maxi(1, roundi(config.player_max_hp * (1.0 + mod(&"heart_hp_pct"))))
	hp = max_hp
	time_left = config.time_start + mod(&"time_bonus")


## The most the timer holds (Long Fuse adds to it).
func time_cap() -> float:
	return config.time_max + mod(&"time_bonus")


## A kill's seconds back on the timer (Kindling's kill_time_bonus adds to it, elites too), capped.
func add_kill_time(elite: bool) -> void:
	var t := (config.time_per_elite if elite else config.time_per_kill) + mod(&"kill_time_bonus")
	time_left = minf(time_left + t, time_cap())


## Drains the timer; true when it has just run out.
func tick_time(delta: float) -> bool:
	if time_left <= 0.0:
		return false
	time_left = maxf(time_left - config.time_drain * delta, 0.0)
	return time_left <= 0.0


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
	return skill_on() and charge >= beast.skill_charge


## The beast's skill is unlocked (the config's flag or the tree's Flare Burst, "skill").
func skill_on() -> bool:
	return beast.skill != &"" and flag(&"skill", config.skill_unlocked)


## The beast's art in its form.
func art() -> CreatureArt:
	return beast.art(form)


## Damage of a hit, as a decimal (world_look.md §3): small % bonuses always count. At least 0.1.
func compute_damage(combo: int, scale := 1.0) -> float:
	var base := (beast.base_damage + beast.form_damage_bonus(form) + mod(&"damage_bonus")) * scale * (1.0 + mod(&"damage_pct"))
	var mult := (1.0 + combo * (config.combo_step + mod(&"combo_step_bonus"))) * config.combo_tier_bonus(combo)
	return maxf(0.1, base * mult)


## Valor a kill of this kind pays in wave n (1-based): at least 1 before the tree's multipliers.
func kill_valor(kind: MonsterData, n: int, elite := false) -> float:
	var share := (kind.valor_share if kind else 1.0) * (config.elite_hp_mult if elite else 1.0)
	var v := maxf(1.0, config.kill_valor * pow(config.wave_growth, n - 1) * share)
	return v * (1.0 + mod(&"valor")) * (1.0 + mod(&"kill_valor"))


## Valor for taking all of a boss's HP in wave n; each hit pays its share.
func boss_valor(kind: MonsterData, n: int) -> float:
	var share := kind.valor_share if kind else 1.0
	return config.kill_valor * pow(config.wave_growth, n - 1) * share * (1.0 + mod(&"valor")) * (1.0 + mod(&"boss_valor"))


## Hurts the Heart. Last Ember (tree) leaves 1 HP once per attempt, unless `final` (the boss's rage).
func damage_player(amount: int, final := false) -> void:
	if amount > 0:
		heart_hit = true
	if hp - amount <= 0 and not final and mod(&"last_ember") > 0.0 and not last_ember_used and hp > 0:
		last_ember_used = true
		hp = 1
		return
	hp = maxi(0, hp - amount)


func is_dead() -> bool:
	return hp <= 0


func record_combo(combo: int) -> void:
	stats.best_combo = maxi(stats.best_combo, combo)
