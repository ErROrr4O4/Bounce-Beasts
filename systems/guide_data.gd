## A guide: a short chain of steps, each pointing at one button (docs/design/onboarding.md 3.3).
## Played by scenes/ui/guide.gd. Finished guides are saved in GameData.onboarding.guides.
class_name GuideData
extends Resource

@export var id: StringName
## The guide starts on the hub once this feature is unlocked (data/onboarding/unlocks.tres).
@export var feature: StringName
## One step per entry: {"target": "Tab_beasts", "text": "..."}. A target is a node name under
## the host, or "Parent/Child" to pick a child of a named node. An empty target shows the text
## alone and waits for a tap.
@export var steps: Array[Dictionary] = []
