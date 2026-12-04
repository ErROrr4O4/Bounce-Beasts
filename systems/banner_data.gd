## A gacha banner: odds, pity and featured creatures. Read by both the roll and the odds screen.
class_name BannerData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## Painted banner scene shown behind the title on the Summon tab (316x186); none: a plain colour.
@export var art: Texture2D
## Base odds per rarity, indexed by CreatureData.Rarity. Must sum to 1.0.
@export var base_rates: PackedFloat32Array = PackedFloat32Array([0.58, 0.30, 0.10, 0.02])
## From this pull number on, the top-rarity chance rises by soft_pity_step each pull.
@export var soft_pity_start: int = 50
@export var soft_pity_step: float = 0.06
## Pull number that always gives the top rarity.
@export var hard_pity: int = 70
## Chance that a top-rarity result is a featured creature; a miss guarantees the next one.
@export_range(0.0, 1.0) var featured_chance: float = 0.5
@export var featured: Array[StringName] = []
## Shards given when a pulled creature is already owned, indexed by rarity.
@export var duplicate_shards: PackedInt32Array = PackedInt32Array([5, 10, 25, 60])
