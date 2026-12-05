## A comic scene: pages of panels, read by tapping (scenes/meta/story_view.gd,
## docs/design/onboarding.md 3.2). Plays once; Settings > Story replays it.
class_name StoryData
extends Resource

@export var id: StringName = &""
@export var title: String = ""
@export var panels: Array[StoryPanel] = []


## Panels grouped into comic pages (a panel with new_page starts the next page).
func pages() -> Array[Array]:
	var out: Array[Array] = []
	for p in panels:
		if out.is_empty() or p.new_page:
			out.append([])
		out[-1].append(p)
	return out
