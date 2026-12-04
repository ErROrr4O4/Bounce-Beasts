## Pure gacha logic: no UI, no saving. Pity state is passed in and returned so it can be saved
## and tested. See .claude/skills/gacha-economy for the rules this must follow.
class_name Gacha
extends RefCounted

const TOP := CreatureData.Rarity.LEGENDARY


## Pity state for one banner type. Saved as a Dictionary by the save system.
class PityState:
	var pulls_since_top: int = 0
	var featured_guaranteed: bool = false

	func to_dict() -> Dictionary:
		return {"pulls_since_top": pulls_since_top, "featured_guaranteed": featured_guaranteed}

	static func from_dict(d: Dictionary) -> PityState:
		var s := PityState.new()
		s.pulls_since_top = int(d.get("pulls_since_top", 0))
		s.featured_guaranteed = bool(d.get("featured_guaranteed", false))
		return s


## Top-rarity chance for the Nth pull since the last top-rarity result (1-based).
static func top_rate_for_pull(banner: BannerData, pull_number: int) -> float:
	var base := banner.base_rates[TOP]
	if pull_number >= banner.hard_pity:
		return 1.0
	if pull_number >= banner.soft_pity_start:
		return minf(1.0, base + banner.soft_pity_step * (pull_number - banner.soft_pity_start + 1))
	return base


## The real top-rarity rate including pity (what the odds screen must disclose, not only the
## base rate): 1 / the expected pulls to a top result, worked out exactly from the schedule.
static func effective_top_rate(banner: BannerData) -> float:
	var expected := 0.0
	var reach := 1.0   # chance of still being without a top result before pull n
	for n in range(1, banner.hard_pity + 1):
		expected += reach
		reach *= 1.0 - top_rate_for_pull(banner, n)
	return 1.0 / expected


## Pulls left until a top result is certain, given the pulls already made since the last one.
static func pulls_to_hard_pity(banner: BannerData, pulls_since_top: int) -> int:
	return maxi(1, banner.hard_pity - pulls_since_top)


## Rolls one pull. `pool` maps rarity -> Array[CreatureData]. Mutates `state`.
static func pull(banner: BannerData, pool: Dictionary, state: PityState, rng: RandomNumberGenerator) -> CreatureData:
	state.pulls_since_top += 1
	var rarity := _roll_rarity(banner, state.pulls_since_top, rng)
	if rarity == TOP:
		state.pulls_since_top = 0
		var featured := _featured_in(banner, pool.get(TOP, []))
		if not featured.is_empty():
			if state.featured_guaranteed or rng.randf() < banner.featured_chance:
				state.featured_guaranteed = false
				return featured[rng.randi_range(0, featured.size() - 1)]
			state.featured_guaranteed = true
			var others: Array = pool[TOP].filter(func(c: CreatureData) -> bool: return not featured.has(c))
			if not others.is_empty():
				return others[rng.randi_range(0, others.size() - 1)]
			state.featured_guaranteed = false
			return featured[rng.randi_range(0, featured.size() - 1)]
	return _pick(pool, rarity, rng)


static func _roll_rarity(banner: BannerData, pull_number: int, rng: RandomNumberGenerator) -> int:
	var top := top_rate_for_pull(banner, pull_number)
	var r := rng.randf()
	if r < top:
		return TOP
	# Spread the remaining chance over lower rarities in proportion to their base rates.
	var rest := 0.0
	for i in TOP:
		rest += banner.base_rates[i]
	var x := (r - top) / (1.0 - top) * rest if top < 1.0 else 0.0
	var acc := 0.0
	for i in range(TOP - 1, -1, -1):
		acc += banner.base_rates[i]
		if x < acc:
			return i
	return CreatureData.Rarity.COMMON


static func _featured_in(banner: BannerData, tier: Array) -> Array:
	return tier.filter(func(c: CreatureData) -> bool: return banner.featured.has(c.id))


static func _pick(pool: Dictionary, rarity: int, rng: RandomNumberGenerator) -> CreatureData:
	# Fall back to the nearest lower rarity that has creatures, so a thin pool never breaks.
	for r in range(rarity, -1, -1):
		var tier: Array = pool.get(r, [])
		if not tier.is_empty():
			return tier[rng.randi_range(0, tier.size() - 1)]
	return null
