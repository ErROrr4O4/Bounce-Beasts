## Energy: paces runs per sitting (economy draft, owner decision 2026-12-04). Spent when a
## run starts, given back when the run is lost, refills over time. Spending comes with save.
class_name EnergyRules
extends Resource

@export var max_energy: int = 9
@export var run_cost: int = 1
## Minutes for one point to refill.
@export var regen_minutes: float = 20.0
## A lost run gives its energy back (you only pay for wins).
@export var refund_on_loss := true


## Energy after `minutes` of refilling from `now`, never above the cap.
func refill(now: int, minutes: float) -> int:
	if now >= max_energy:
		return now
	return mini(max_energy, now + int(minutes / regen_minutes))
