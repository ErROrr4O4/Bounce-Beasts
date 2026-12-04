## A world's look. Each world (meadow, dungeon, ...) is one .tres in data/biomes/.
## Greybox uses these colours; in Phase 2 the tileset and music for the world go here too.
class_name BiomeData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var floor: Color = Color("5a9a3c")
@export var floor_alt: Color = Color("64a843")
## Small decoration strokes (grass tufts, cracks).
@export var detail: Color = Color("3f7a2c")
## Tile grid lines; set alpha 0 for no grid.
@export var grid: Color = Color(0, 0, 0, 0)
@export var tile_size: float = 32.0
## Colour around the arena.
@export var edge: Color = Color("2f5a2a")
## Soft haze at the top where monsters enter.
@export var haze: Color = Color(1, 1, 0.9, 0.3)
## Painted arena floor, drawn 1:1 at the arena's top-left (cropped to the arena). Empty: the
## greybox floor from the colours above.
@export var background: Texture2D
## Barricade drawn along the defence line (tiles across the arena); empty: a dashed line.
@export var danger_art: Texture2D
