## How the favourite beast on the home screen reacts to taps (scenes/meta/pet_beast.gd).
class_name PetConfig
extends Resource

## Share of the sprite's height, from the top, that counts as the head (a pat); below is a boop.
@export_range(0.1, 0.9) var head_share: float = 0.45
## More pats than this inside annoy_window seconds and the beast gets annoyed.
@export var annoy_pats: int = 6
@export var annoy_window: float = 3.0
## Seconds it stays annoyed; each pat while annoyed adds sulk_extra (up to sulk_max).
@export var sulk_time: float = 3.0
@export var sulk_extra: float = 0.6
@export var sulk_max: float = 6.0
## Hearts per pat, how high they float (px) and for how long (s).
@export var hearts_per_pat: int = 2
@export var heart_rise: float = 56.0
@export var heart_time: float = 0.9
## Each pat in a row raises the chime's pitch by this much (capped at pitch_max).
@export var pitch_step: float = 0.05
@export var pitch_max: float = 0.4
## Idle life: a little hop every hop_min..hop_max seconds, hop_height px.
@export var hop_min: float = 4.0
@export var hop_max: float = 8.0
@export var hop_height: float = 10.0
## The emote bubble stays bubble_time seconds after the last tap, then fades over bubble_fade.
@export var bubble_time: float = 2.2
@export var bubble_fade: float = 0.5
## Annoyed shake: pixels and seconds.
@export var shake_px: float = 4.0
@export var shake_time: float = 0.3
