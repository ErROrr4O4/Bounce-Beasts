## When and for what a creature evolves. One file: data/economy/evolution.tres.
class_name EvolutionRules
extends Resource

## Creature level needed for each form (index 0 = form 1, always 1).
@export var form_levels: Array[int] = [1, 10, 20]
## Sunseeds spent to reach each form (index 0 = form 1, always 0). Sunseeds are earned by
## play only and are never sold for Gems.
@export var sunseed_cost: Array[int] = [0, 10, 30]


func forms() -> int:
	return form_levels.size()


func can_evolve(current_form: int, level: int, sunseeds: int) -> bool:
	var next := current_form + 1
	return next < forms() and level >= form_levels[next] and sunseeds >= sunseed_cost[next]
