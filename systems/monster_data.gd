## A Gloom monster's look: stills and animated poses (idle loop, hit flinch), shared with
## creatures through CreatureArt. Stats stay in WaveData, so one look can appear in many waves.
class_name MonsterData
extends CreatureArt

@export var id: StringName
@export var display_name: String = "Gloomlet"
@export_multiline var description: String = ""
## One-line hint on the defeat screen when this monster ended the run (a play tip, never a shop tip).
@export var tip: String = ""
## Played where the monster stood when it is cleared (null = no effect).
@export var death_fx: FxData
