## A baked pixel effect: a sprite sheet exported by pixelfx (`node tools/render.mjs <id> --sheet`)
## with the timing and pivot from its JSON (`meta.pixelfx`). Played by FxSprite.
class_name FxData
extends Resource

@export var sheet: Texture2D
@export var frame_size := Vector2i(112, 92)
@export var columns: int = 6
@export var frames: int = 1
@export var fps: float = 30.0
## The effect's origin inside a frame (for death poofs: the monster's feet).
@export var pivot := Vector2i.ZERO
## Loops repeat (status effects such as burning); one-shots end after length().
@export var loop := false


func length() -> float:
	return frames / fps


## The frame shown t seconds in (wrapping for loops, holding the last for one-shots).
func frame_at(t: float) -> int:
	var i := int(maxf(t, 0.0) * fps)
	return i % frames if loop else mini(i, frames - 1)


func region(frame: int) -> Rect2:
	frame = clampi(frame, 0, frames - 1)
	return Rect2(Vector2(frame % columns, frame / columns) * Vector2(frame_size), frame_size)
