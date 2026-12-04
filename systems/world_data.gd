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
## Stage-select map backdrop: a tall painted map (taller than the screen; it scrolls) with
## the road painted in. Stage discs sit over it at map_stops.
@export var map_art: Texture2D
## Where each stage disc sits on map_art, in the art's own pixels, stage 1 first (on the
## painted road). Empty: discs wind up the map in a wave and a dotted path joins them.
@export var map_stops: PackedVector2Array = PackedVector2Array()
## Home screen backdrop while this world is current (sky, pines, clearing; concept_02).
@export var hub_art: Texture2D
