## Records showcase clips: the bot plays a run with every effect on while Godot's Movie Maker
## writes each frame. Needs a display (xvfb-run in the cloud):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --write-movie clip.avi --fixed-fps 30 \
##       --quit-after 450 res://tools/clip/clip.tscn -- seed=3 wave=0
## 450 frames at 30 fps = 15 s. Convert with ffmpeg (see tools/clip/README.md).
extends Node


func _ready() -> void:
	var opts := {"seed": "3", "wave": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	var run: Node = load("res://scenes/run/run.tscn").instantiate()
	run.bot = true
	run.showcase = true
	run.run_seed = int(opts.seed)
	run.start_wave = int(opts.wave)
	add_child(run)
