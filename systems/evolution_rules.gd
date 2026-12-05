## When and for what a creature evolves. One file: data/economy/evolution.tres.
class_name EvolutionRules
extends Resource

## Creature level needed for each form (index 0 = form 1, always 1).
@export var form_levels: Array[int] = [1, 10, 20]
## Sunseeds spent to reach each form (index 0 = form 1, always 0). Sunseeds are earned by
## play only and are never sold for Gems.
@export var sunseed_cost: Array[int] = [0, 10, 30]
## Stars needed for each form (index 0 = form 1): ★2 gates Form 2, ★4 gates Form 3.
@export var star_gate: Array[int] = [1, 2, 4]


func forms() -> int:
	return form_levels.size()


func can_evolve(current_form: int, level: int, sunseeds: int, stars := 99) -> bool:
	return missing(current_form, level, sunseeds, stars).is_empty()


## What still stands between a beast and its next form, as short lines for the beast page
## (empty: it can evolve). `current_form` is 1-based.
func missing(current_form: int, level: int, sunseeds: int, stars: int) -> Array[String]:
	var out: Array[String] = []
	var next := current_form   # index of the next form
	if next >= forms():
		out.append("Final form")
		return out
	if level < form_levels[next]:
		out.append("Level %d" % form_levels[next])
	if stars < star_gate[next]:
		out.append("%d stars" % star_gate[next])
	if sunseeds < sunseed_cost[next]:
		out.append("%d Sunseeds" % sunseed_cost[next])
	return out
