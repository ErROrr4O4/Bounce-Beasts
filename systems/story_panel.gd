## One comic panel: painted art, a caption box (narration) and/or a speech bubble.
class_name StoryPanel
extends Resource

## Starts a new page (the first panel always does).
@export var new_page: bool = false
@export var art: Texture2D
## Where the panel sits on its page, as fractions of the page (x, y, w, h).
@export var frame: Rect2 = Rect2(0, 0, 1, 1)
## Narration in a yellow box at the top of the panel ("" = none).
@export_multiline var caption: String = ""
## Who speaks (a creature id, or "" for none) and what they say.
@export var speaker: StringName = &""
@export_multiline var speech: String = ""
## Where the bubble's tail points, as a fraction of the panel (the speaker's mouth).
@export var tail: Vector2 = Vector2(0.5, 0.6)
