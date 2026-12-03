## One collectible creature. Every number lives in data/creatures/*.tres, never in code.
class_name CreatureData
extends Resource

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

@export var id: StringName = &""
@export var display_name: String = ""
@export var rarity: Rarity = Rarity.COMMON
@export var element: StringName = &"neutral"
## Physics feel when launched.
@export_range(0.0, 1.5) var bounciness: float = 0.8
@export_range(0.1, 10.0) var mass: float = 1.0
@export var base_damage: int = 1
## Id of the on-hit ability the run code looks up (e.g. &"ignite_peg", &"split").
@export var on_hit_ability: StringName = &""
@export_multiline var description: String = ""
## Sprite sheet; empty until the Phase 2 art pass.
@export var sprite: Texture2D
## Placeholder colour used for greybox shapes until art exists.
@export var placeholder_color: Color = Color.WHITE

var _icon: Texture2D


## The sprite cropped to its drawn pixels (null when the creature has no art yet).
func icon() -> Texture2D:
	if sprite == null:
		return null
	if _icon == null:
		var at := AtlasTexture.new()
		at.atlas = sprite
		at.region = Rect2(sprite.get_image().get_used_rect())
		_icon = at
	return _icon
