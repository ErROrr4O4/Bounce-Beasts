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
## Treats (the level-up material, from stages) for level L to L+1:
## round(treat_cost_base * L ^ treat_cost_growth).
@export var treat_cost_base: float = 1.0
@export var treat_cost_growth: float = 1.0
## Base damage added per level above 1 (0.04 = +4%).
@export var damage_per_level: float = 0.04

@export_group("Stars")
## Shards to reach each star (index 0 = ★2, ... index 3 = ★5). ★1 comes with the beast.
@export var star_costs: Array[int] = [10, 30, 60, 100]
## Damage bonus at each star (index 0 = ★1); the design's +5% at ★2 and again at ★4.
@export var star_damage: Array[float] = [0.0, 0.05, 0.05, 0.10, 0.10]

@export_group("Run rewards")
## Stages pay Coins, Treats and Gems only (owner 2026-12-05). Sunseeds and shards come from
## login gifts, summons, events, the shop, mail and missions (docs/design/onboarding.md).
## Coins per wave cleared (a loss still pays for the waves it cleared) and on a win.
@export var coins_per_wave: int = 10
@export var coins_win_bonus: int = 50
## Treats per wave cleared.
@export var treats_per_wave: int = 1
## Every stage pay above grows by this share per stage index (1-1 is 0, 2-10 is 19).
@export var growth_per_stage: float = 0.03
## Extra on a stage's first clear (Coins and Treats grow with the stage too).
@export var first_clear_coins: int = 50
@export var first_clear_treats: int = 5
## Free Gems on a stage's first clear, by its boss rank (0 plain, 1 mini boss, 2 world boss).
@export var first_clear_gems: Array[int] = [10, 30, 50]


func max_stars() -> int:
	return star_costs.size() + 1


func level_cap(form: int) -> int:
	return level_caps[clampi(form - 1, 0, level_caps.size() - 1)]


## Coins for the next level, from `level`.
func level_cost(level: int) -> int:
	return roundi(level_cost_base * pow(level, level_cost_growth))


## Treats for the next level, from `level`.
func treat_cost(level: int) -> int:
	return roundi(treat_cost_base * pow(level, treat_cost_growth))


## Stage pay multiplier for a stage index (0 = 1-1).
func stage_mult(index: int) -> float:
	return 1.0 + growth_per_stage * maxi(index, 0)


## A run's pay: {coins, treats, gems}. first = a stage's first clear (only on a win).
func run_pay(won: bool, waves: int, index: int, boss_rank: int, first: bool) -> Dictionary:
	var m := stage_mult(index)
	var coins := float(waves * coins_per_wave + (coins_win_bonus if won else 0))
	var treats := float(waves * treats_per_wave)
	var gems := 0
	if won and first:
		coins += first_clear_coins
		treats += first_clear_treats
		gems = first_clear_gems[clampi(boss_rank, 0, first_clear_gems.size() - 1)]
	return {"coins": roundi(coins * m), "treats": roundi(treats * m), "gems": gems}


## Shards for the next star, from `stars` (0 when already at the top).
func star_cost(stars: int) -> int:
	return star_costs[stars - 1] if stars >= 1 and stars <= star_costs.size() else 0


## Damage multiplier from level and stars (1.0 for a fresh beast).
func power(level: int, stars: int) -> float:
	return (1.0 + damage_per_level * (level - 1)) * (1.0 + star_damage[clampi(stars - 1, 0, star_damage.size() - 1)])
