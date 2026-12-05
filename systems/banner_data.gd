## A gacha banner: odds, pity and featured creatures. Read by both the roll and the odds screen.
class_name BannerData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## Painted banner scene on the Summon tab (320x180 shown, inside the frame); none: a plain colour.
@export var art: Texture2D
## The banner's name as painted art (a sign); none: the name is typed in the title font.
@export var name_art: Texture2D
## Limited banners: the looping showcase of the beast's ability and forms (null: a still banner).
@export var showcase: ShowcaseData
## Painted plates for the 1x and multi summon buttons; none: the red and gold UI plates.
@export var button_art: Array[Texture2D] = []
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
@export var duplicate_shards: PackedInt32Array = PackedInt32Array([5, 10, 20, 40])
## Pity is shared by every banner of the same group ("standard", "limited"): the pull count and
## the featured guarantee carry over from one banner to the next (economy draft).
@export var pity_group: StringName = &"standard"
## The ticket kind this banner takes (standard: Pull Tickets, limited: Limited Tickets).
@export var ticket: TicketData = preload("res://data/economy/tickets/pull_ticket.tres")
## Tickets one summon costs; a multi-summon costs this times its count.
@export var ticket_cost: int = 1
@export var multi_count: int = 10
