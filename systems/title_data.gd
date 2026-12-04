## The title screen's look (owner concept docs/concept/concept_13_title.jpg): painted backdrop,
## the wooden logo sign and who stands in the clearing, beasts on the left facing the Gloom
## monsters on the right.
class_name TitleData
extends Resource

@export var backdrop: Texture2D
## Fills above the backdrop on phones taller than 640 (sky) and below it (ground).
@export var sky_color: Color = Color("8fd0f5")
@export var ground_color: Color = Color("3f7a2e")
## Blank wooden sign; the words are drawn on it in the UI font.
@export var plaque: Texture2D
@export var plaque_scale: int = 2
## Creature ids, each drawn at the matching beast_spots point (feet, in screen pixels).
@export var beasts: Array[StringName] = []
@export var beast_spots: PackedVector2Array
@export var monsters: Array[MonsterData] = []
@export var monster_spots: PackedVector2Array
## Sprites are drawn at this whole-number scale.
@export var sprite_scale: int = 2
## Seconds between one beast's little hop and the next one's.
@export var hop_every: float = 0.6
