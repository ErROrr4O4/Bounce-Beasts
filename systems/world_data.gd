## A world on the Battle tab: its look and its stages in order.
class_name WorldData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var number: int = 1
@export var biome: BiomeData
## Playable stages, in order.
@export var stages: Array[StageData] = []
## Stage slots shown on the map, playable or not yet built (shown locked as "coming soon").
@export var planned_stages: int = 5
## Stage-select map backdrop (parchment, concept_08); the path and nodes are drawn over it.
@export var map_art: Texture2D
## Home screen backdrop while this world is current (sky, pines, clearing; concept_02).
@export var hub_art: Texture2D
