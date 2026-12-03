## One playable stage: a name and the run tuning (waves, squad, upgrades) it plays with.
class_name StageData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## Shown on the pre-battle screen.
@export_multiline var blurb: String = ""
@export var config: RunConfig
