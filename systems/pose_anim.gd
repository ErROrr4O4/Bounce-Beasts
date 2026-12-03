## One animated pose of a creature: a horizontal strip of equal frames (PixelLab animate_image).
## Pose names used by the game: idle (squad slot), ready (launcher + flight), hit (strikes a
## monster), cheer (wave cleared), ability (reserved for ability triggers).
class_name PoseAnim
extends Resource

@export var name: StringName = &"idle"
@export var sheet: Texture2D
@export var frames: int = 8
@export var fps: float = 8.0
@export var loop: bool = true
