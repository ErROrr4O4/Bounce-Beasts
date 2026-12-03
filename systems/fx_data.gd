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


func length() -> float:
	return frames / fps


func region(frame: int) -> Rect2:
	frame = clampi(frame, 0, frames - 1)
	return Rect2(Vector2(frame % columns, frame / columns) * Vector2(frame_size), frame_size)
