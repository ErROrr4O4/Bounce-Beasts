## How beasts grow outside runs (docs/design/progression.md section 3): levels for Coins, stars
## for the beast's own shards, and what runs pay. Evolution itself is EvolutionRules
## (data/economy/evolution.tres). One file: data/economy/progression.tres.
class_name ProgressionRules
extends Resource

@export_group("Level")
## Highest level in each form (index 0 = Form 1). Evolving raises the cap.
@export var level_caps: Array[int] = [10, 20, 30]
## Coins to go from level L to L+1: round(level_cost_base * L ^ level_cost_growth).
@export var level_cost_base: float = 15.0
@export var level_cost_growth: float = 1.25
## Base damage added per level above 1 (0.04 = +4%).
@export var damage_per_level: float = 0.04

@export_group("Stars")
## Shards to reach each star (index 0 = ★2, ... index 3 = ★5). ★1 comes with the beast.
@export var star_costs: Array[int] = [10, 30, 60, 100]
## Damage bonus at each star (index 0 = ★1); the design's +5% at ★2 and again at ★4.
@export var star_damage: Array[float] = [0.0, 0.05, 0.05, 0.10, 0.10]

@export_group("Run rewards")
## Coins per wave cleared (a loss still pays for the waves it cleared) and on a win.
@export var coins_per_wave: int = 10
@export var coins_win_bonus: int = 50
## Sunseeds for a stage's first clear, by its boss rank (0 plain, 1 mini boss, 2 world boss).
## Sunseeds come from play only and are never sold.
@export var first_clear_sunseeds: Array[int] = [2, 4, 6]


func max_stars() -> int:
	return star_costs.size() + 1


func level_cap(form: int) -> int:
	return level_caps[clampi(form - 1, 0, level_caps.size() - 1)]


## Coins for the next level, from `level`.
func level_cost(level: int) -> int:
	return roundi(level_cost_base * pow(level, level_cost_growth))


## Shards for the next star, from `stars` (0 when already at the top).
func star_cost(stars: int) -> int:
	return star_costs[stars - 1] if stars >= 1 and stars <= star_costs.size() else 0


## Damage multiplier from level and stars (1.0 for a fresh beast).
func power(level: int, stars: int) -> float:
	return (1.0 + damage_per_level * (level - 1)) * (1.0 + star_damage[clampi(stars - 1, 0, star_damage.size() - 1)])
