## A world's look. Each world (fire, earth, ...) is one .tres in data/biomes/.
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
## The corruption haze at the top where monsters come from (thickens in the boss wave).
@export var haze: Color = Color(1, 1, 0.9, 0.3)
## Painted arena floor, tiled 1:1 from the arena's top-left. Empty: the
## greybox floor from the colours above.
@export var background: Texture2D
## Deep layer of the moving battle (docs/design/world_look.md §2): dim cracks and glowing seams.
@export var deep: Color = Color(1, 0.4, 0.1, 0.18)
## The world's UI look (menus, buttons, HUD); null keeps the wood look.
@export var theme: WorldTheme
