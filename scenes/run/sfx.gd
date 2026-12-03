## Plays the run's sound effects from a small pool of players, with a little random pitch so
## repeats do not sound robotic. Sounds: assets/audio/sfx/<name>.wav (tools/make_sfx.py).
class_name Sfx
extends Node

const NAMES := [&"launch", &"wall", &"hit", &"kill", &"boss_kill", &"leak", &"fire", &"zap", &"chime"]

var feel: FeelConfig
var muted := false
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func setup(cfg: FeelConfig) -> void:
	feel = cfg
	for n: StringName in NAMES:
		_streams[n] = load("res://assets/audio/sfx/%s.wav" % n)
	for i in feel.sfx_voices:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


## pitch_up: extra pitch on top of the jitter (the combo raises hit pitch).
func play(sound: StringName, pitch_up := 0.0) -> void:
	if muted or not _streams.has(sound) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.volume_db = feel.sfx_volume_db
	p.pitch_scale = 1.0 + pitch_up + _rng.randf_range(-feel.sfx_pitch_jitter, feel.sfx_pitch_jitter)
	p.play()
