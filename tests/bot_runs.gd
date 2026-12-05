## Plays whole runs with the bot and prints balance numbers. Exit code 1 if a run hangs
## or errors. Run fast with fixed steps:
##   godot --headless --path . --fixed-fps 60 --script res://tests/bot_runs.gd -- 20
## Optional squad (creature ids in launch order) to check a creature's balance:
##   ... --script res://tests/bot_runs.gd -- 100 pebblepup,jelly_slime,bolt_beetle
## Optional stage (any later argument "stage=<id>", from data/stages/<id>.tres), default World 1:
##   ... --script res://tests/bot_runs.gd -- 100 stage=w2_s1
## Try a boss HP multiplier without editing the stage (sets RunConfig.boss_hp_scale for the batch):
##   ... --script res://tests/bot_runs.gd -- 100 stage=w1_s5 boss_hp=0.5
## Play with grown beasts (every squad slot; data/economy/progression.tres), to find a stage's
## recommended level: ... -- 100 stage=w2_s3 level=12 stars=2 form=2
extends SceneTree

const RUN_SCENE := "res://scenes/run/run.tscn"
## Run stats that prove each ability fired at least once in a batch.
const ABILITY_STATS := {
	&"burn": ["burns", "spreads"], &"wall_zap": ["zaps"], &"split": ["splits"],
	&"knockback": ["knockbacks"], &"tailwind": [], &"lucky_glow": ["glows"],
	&"quill_burst": ["quills"], &"lamp_flash": ["flashes"], &"phase_pounce": ["pierces"],
	&"bubble_pop": ["bubbles"], &"star_whirl": ["whirls"], &"string_of_lights": ["strings"],
}
const MAX_FRAMES_PER_RUN := 60 * 60 * 15  # 15 simulated minutes

var results: Array[Dictionary] = []
var failed_checks: Array[String] = []
var squad: Array[StringName] = []
var stage: StageData
var level := 1
var stars := 1
var form := 0   # 0: the config's forms


func _initialize() -> void:
	var runs := 10
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		runs = int(args[0])
	var boss_hp := -1.0
	for a in args.slice(1):
		if a.begins_with("boss_hp="):
			boss_hp = float(a.trim_prefix("boss_hp="))
		elif a.begins_with("level="):
			level = int(a.trim_prefix("level="))
		elif a.begins_with("stars="):
			stars = int(a.trim_prefix("stars="))
		elif a.begins_with("form="):
			form = int(a.trim_prefix("form="))
		elif a.begins_with("stage="):
			stage = load("res://data/stages/%s.tres" % a.trim_prefix("stage="))
			print("Stage: %s" % stage.display_name)
		else:
			for id in a.split(","):
				squad.append(StringName(id))
			print("Squad: %s" % [squad])
	# Autoloads are only reachable once the tree runs.
	await process_frame
	root.get_node("GameData").current_stage = stage
	if boss_hp > 0.0:
		var bcfg: RunConfig = stage.config if stage else load("res://data/run/run_config.tres")
		bcfg.boss_hp_scale = boss_hp
		print("boss_hp_scale = %.2f" % boss_hp)
	if level > 1 or stars > 1 or form > 0:
		print("Grown squad: level %d, %d stars, form %s (damage x%.2f)" % [level, stars, form if form > 0 else "config",
				(load("res://data/economy/progression.tres") as ProgressionRules).power(level, stars)])
	var failed := 0
	for i in runs:
		var r: Variant = await _play(1000 + i)
		if r == null:
			failed += 1
			push_error("FAIL run seed %d did not finish" % (1000 + i))
		else:
			results.append(r)
	_report()
	for msg in failed_checks:
		failed += 1
		push_error("FAIL " + msg)
	print("Results: %d runs finished, %d failed" % [results.size(), failed])
	quit(1 if failed > 0 or results.is_empty() else 0)


func _play(seed_value: int) -> Variant:
	var run: Node = load(RUN_SCENE).instantiate()
	run.bot = true
	run.run_seed = seed_value
	run.squad_ids = squad
	var out := {"done": false, "stats": {}}
	run.run_ended.connect(func(_won: bool, s: Dictionary) -> void:
		out.done = true
		out.stats = s)
	root.add_child(run)
	var power := (load("res://data/economy/progression.tres") as ProgressionRules).power(level, stars)
	run.state.power.fill(power)
	if form > 0:
		run.state.forms.fill(form)
	var frames := 0
	while not out.done and frames < MAX_FRAMES_PER_RUN:
		await physics_frame
		frames += 1
	run.queue_free()
	await process_frame
	return out.stats if out.done else null


func _report() -> void:
	if results.is_empty():
		return
	var wins := 0
	var floors := {}
	var sum := {"shots": 0.0, "time_s": 0.0, "best_combo": 0.0, "damage": 0.0, "burns": 0.0,
			"spreads": 0.0, "zaps": 0.0, "splits": 0.0, "leaks": 0.0, "knockbacks": 0.0, "glows": 0.0,
			"quills": 0.0, "flashes": 0.0, "pierces": 0.0, "bubbles": 0.0, "whirls": 0.0, "strings": 0.0,
			"monster_splits": 0.0, "summons": 0.0, "blocked": 0.0}
	for r in results:
		wins += 1 if r.won else 0
		floors[r.wave] = floors.get(r.wave, 0) + 1
		for k in sum:
			sum[k] += float(r.get(k, 0))
	var n := float(results.size())
	print("BALANCE runs=%d win_rate=%.0f%% ended_on_wave=%s" % [n, 100.0 * wins / n, floors])
	print("BALANCE avg shots=%.1f time=%.0fs best_combo=%.1f damage=%.0f" % [sum.shots / n,
			sum.time_s / n, sum.best_combo / n, sum.damage / n])
	print("BALANCE avg burns=%.1f spreads=%.1f zaps=%.1f splits=%.1f leaks=%.1f" % [sum.burns / n,
			sum.spreads / n, sum.zaps / n, sum.splits / n, sum.leaks / n])
	print("BALANCE avg monster_splits=%.1f summons=%.1f blocked=%.1f" % [sum.monster_splits / n, sum.summons / n, sum.blocked / n])
	print("BALANCE avg knockbacks=%.1f glows=%.1f quills=%.1f flashes=%.1f pierces=%.1f bubbles=%.1f whirls=%.1f" % [
			sum.knockbacks / n, sum.glows / n, sum.quills / n, sum.flashes / n, sum.pierces / n,
			sum.bubbles / n, sum.whirls / n])
	# Every ability in the squad must actually fire across the batch, or the bot runs fail.
	var ids: Array[StringName] = squad if not squad.is_empty() else (load("res://data/run/run_config.tres") as RunConfig).squad
	var gd: Node = root.get_node("GameData")
	for id in ids:
		for k: String in ABILITY_STATS.get(gd.creatures[id].on_hit_ability, []):
			if sum[k] <= 0.0:
				failed_checks.append("ability stat %s never happened" % k)
