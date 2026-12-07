## Plays whole attempts with the bot and prints balance numbers. Exit code 1 if a run hangs
## or errors. Run fast with fixed steps:
##   godot --headless --path . --fixed-fps 60 --script res://tests/bot_runs.gd -- 20
## Try a boss HP multiplier without editing the config (RunConfig.boss_hp_scale for the batch):
##   ... --script res://tests/bot_runs.gd -- 100 boss_hp=0.5
## Play the beast in a later form: ... -- 100 form=2
## Play with tree node levels (as chapter_sim.py prints them): ... -- 20 nodes=b_horns:3,h_hp:2
extends SceneTree

const RUN_SCENE := "res://scenes/run/run.tscn"
const CONFIG_PATH := "res://data/run/run_config.tres"
## Run stats that prove the beast's ability fired at least once in a batch.
## (Fire spread is off until the tree turns it on, docs/design/world_look.md §3.)
const ABILITY_STATS := {&"burn": ["burns"]}
const MAX_FRAMES_PER_RUN := 60 * 60 * 15  # 15 simulated minutes

var results: Array[Dictionary] = []
var failed_checks: Array[String] = []
var nodes: Dictionary = {}


func _initialize() -> void:
	var runs := 10
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		runs = int(args[0])
	var cfg: RunConfig = load(CONFIG_PATH)
	for a in args.slice(1):
		if a.begins_with("boss_hp="):
			cfg.boss_hp_scale = float(a.trim_prefix("boss_hp="))
			print("boss_hp_scale = %.2f" % cfg.boss_hp_scale)
		elif a.begins_with("nodes="):
			for pair in a.trim_prefix("nodes=").split(",", false):
				var kv := pair.split(":")
				nodes[kv[0]] = int(kv[1])
			print("nodes ", nodes)
		elif a.begins_with("form="):
			cfg.beast_form = int(a.trim_prefix("form="))
			print("form %d" % cfg.beast_form)
	# Autoloads are only reachable once the tree runs.
	await process_frame
	var failed := 0
	for i in runs:
		var r: Variant = await _play(1000 + i)
		if r == null:
			failed += 1
			push_error("FAIL run seed %d did not finish" % (1000 + i))
		else:
			results.append(r)
	_report(cfg)
	for msg in failed_checks:
		failed += 1
		push_error("FAIL " + msg)
	print("Results: %d runs finished, %d failed" % [results.size(), failed])
	quit(1 if failed > 0 or results.is_empty() else 0)


func _play(seed_value: int) -> Variant:
	var run: Node = load(RUN_SCENE).instantiate()
	run.bot = true
	run.run_seed = seed_value
	run.bot_nodes = nodes
	var out := {"done": false, "stats": {}}
	run.run_ended.connect(func(_won: bool, s: Dictionary) -> void:
		out.done = true
		out.stats = s)
	root.add_child(run)
	var frames := 0
	while not out.done and frames < MAX_FRAMES_PER_RUN:
		await physics_frame
		frames += 1
	run.queue_free()
	await process_frame
	return out.stats if out.done else null


func _report(cfg: RunConfig) -> void:
	if results.is_empty():
		return
	var wins := 0
	var floors := {}
	var sum := {"shots": 0.0, "time_s": 0.0, "best_combo": 0.0, "damage": 0.0, "burns": 0.0,
			"spreads": 0.0, "leaks": 0.0, "skills": 0.0, "monster_splits": 0.0, "summons": 0.0, "blocked": 0.0}
	for r in results:
		wins += 1 if r.won else 0
		floors[r.wave] = floors.get(r.wave, 0) + 1
		for k in sum:
			sum[k] += float(r.get(k, 0))
	var n := float(results.size())
	print("BALANCE runs=%d win_rate=%.0f%% ended_on_wave=%s" % [n, 100.0 * wins / n, floors])
	print("BALANCE avg shots=%.1f time=%.0fs best_combo=%.1f damage=%.0f skills=%.1f" % [sum.shots / n,
			sum.time_s / n, sum.best_combo / n, sum.damage / n, sum.skills / n])
	print("BALANCE avg burns=%.1f spreads=%.1f leaks=%.1f monster_splits=%.1f summons=%.1f blocked=%.1f" % [
			sum.burns / n, sum.spreads / n, sum.leaks / n, sum.monster_splits / n, sum.summons / n, sum.blocked / n])
	# The beast's ability must actually fire across the batch, or the bot runs fail.
	var beast: CreatureData = root.get_node("GameData").creatures[cfg.beast]
	for k: String in ABILITY_STATS.get(beast.on_hit_ability, []):
		if sum[k] <= 0.0:
			failed_checks.append("ability stat %s never happened" % k)
