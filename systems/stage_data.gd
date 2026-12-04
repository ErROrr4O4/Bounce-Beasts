## One playable stage: a name and the run tuning (waves, squad, upgrades) it plays with.
class_name StageData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## Shown on the pre-battle screen.
@export_multiline var blurb: String = ""
@export var config: RunConfig
## 0: no boss. 1: a mini boss ends the stage (stage 5 of a world). 2: the world's final boss
## (stage 10). The stage map and pre-battle badge these.
@export_range(0, 2) var boss_rank: int = 0
