## Headless test runner. Exit code is non-zero if any check fails.
##   godot --headless --path . --import
##   godot --headless --path . --script res://tests/test_runner.gd
extends SceneTree

const TESTS := [
	"test_creatures_load",
	"test_banners_valid",
	"test_soft_pity_curve",
	"test_hard_pity_always_triggers",
	"test_featured_guarantee",
	"test_seeded_pulls_repeat",
	"test_pity_state_round_trip",
	"test_boot_scene_loads",
]

var passed := 0
var failed := 0
var data: Node


func _initialize() -> void:
	data = load("res://systems/game_data.gd").new()
	for t: String in TESTS:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	data.free()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)


func test_creatures_load() -> bool:
	check(data.creatures.size() >= 3, "at least 3 creatures load")
	var seen := {}
	for c: CreatureData in data.creatures.values():
		check(c.id != &"", "creature has id")
		check(c.display_name != "", "%s has a name" % c.id)
		check(c.on_hit_ability != &"", "%s has an on-hit ability" % c.id)
		check(not seen.has(c.id), "%s id is unique" % c.id)
		seen[c.id] = true
	return true


func test_banners_valid() -> bool:
	check(data.banners.has(&"standard"), "standard banner exists")
	for b: BannerData in data.banners.values():
		var total := 0.0
		for r in b.base_rates:
			total += r
		check(absf(total - 1.0) < 0.0001, "%s rates sum to 1 (got %f)" % [b.id, total])
		check(b.base_rates.size() == 4, "%s has 4 rarity rates" % b.id)
		check(b.soft_pity_start < b.hard_pity, "%s soft pity starts before hard pity" % b.id)
		for f in b.featured:
			check(data.creatures.has(f), "%s featured %s exists" % [b.id, f])
	return true


func test_soft_pity_curve() -> bool:
	var b: BannerData = data.banners[&"standard"]
	check(is_equal_approx(Gacha.top_rate_for_pull(b, 1), b.base_rates[3]), "pull 1 uses base rate")
	check(Gacha.top_rate_for_pull(b, b.soft_pity_start) > b.base_rates[3], "soft pity raises rate")
	check(Gacha.top_rate_for_pull(b, b.hard_pity) == 1.0, "hard pity is certain")
	return true


func test_hard_pity_always_triggers() -> bool:
	var b: BannerData = data.banners[&"standard"]
	var pool: Dictionary = data.pool_by_rarity().duplicate()
	var legend: CreatureData = data.creatures.values()[0].duplicate()
	legend.id = &"test_legend"
	legend.rarity = CreatureData.Rarity.LEGENDARY
	pool[CreatureData.Rarity.LEGENDARY] = [legend]
	var rng := RandomNumberGenerator.new()
	var worst := 0
	for s in 300:
		rng.seed = s
		var state := Gacha.PityState.new()
		var n := 0
		while n <= b.hard_pity:
			n += 1
			if Gacha.pull(b, pool, state, rng).rarity == CreatureData.Rarity.LEGENDARY:
				break
		worst = maxi(worst, n)
		check(state.pulls_since_top == 0, "pity counter resets on top rarity (seed %d)" % s)
	check(worst <= b.hard_pity, "top rarity within hard pity (worst %d)" % worst)
	return true


func test_featured_guarantee() -> bool:
	var b: BannerData = data.banners[&"standard"].duplicate(true)
	var fox: CreatureData = data.creatures[&"ember_fox"].duplicate()
	fox.id = &"test_featured"
	fox.rarity = CreatureData.Rarity.LEGENDARY
	var other: CreatureData = fox.duplicate()
	other.id = &"test_other"
	b.featured = [&"test_featured"]
	b.base_rates = PackedFloat32Array([0.0, 0.0, 0.0, 1.0])
	var pool := {CreatureData.Rarity.LEGENDARY: [fox, other]}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var state := Gacha.PityState.new()
	var ok := true
	for i in 200:
		var was_guaranteed := state.featured_guaranteed
		var c := Gacha.pull(b, pool, state, rng)
		if was_guaranteed and c.id != &"test_featured":
			ok = false
	check(ok, "a lost 50/50 guarantees the featured creature next")
	return true


func test_seeded_pulls_repeat() -> bool:
	var b: BannerData = data.banners[&"standard"]
	var pool: Dictionary = data.pool_by_rarity()
	var a := _pull_ids(b, pool, 42)
	check(a == _pull_ids(b, pool, 42), "same seed gives same pulls")
	check(a != _pull_ids(b, pool, 43), "different seed gives different pulls")
	return true


func _pull_ids(b: BannerData, pool: Dictionary, s: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var state := Gacha.PityState.new()
	var ids := []
	for i in 50:
		ids.append(Gacha.pull(b, pool, state, rng).id)
	return ids


func test_pity_state_round_trip() -> bool:
	var s := Gacha.PityState.new()
	s.pulls_since_top = 33
	s.featured_guaranteed = true
	var r := Gacha.PityState.from_dict(s.to_dict())
	check(r.pulls_since_top == 33 and r.featured_guaranteed, "pity state survives save/load")
	return true


func test_boot_scene_loads() -> bool:
	var scene: PackedScene = load("res://scenes/boot/boot.tscn")
	check(scene != null and scene.can_instantiate(), "boot scene loads")
	return true
