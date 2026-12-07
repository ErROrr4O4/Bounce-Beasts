## A world's UI look (docs/design/world_look.md §1): the colours every menu, button, panel, bar
## and HUD text takes while that world is played. One .tres per world in data/themes/; the
## world's BiomeData.theme points at it. UiKit.tint() maps its role constants to these fields.
class_name WorldTheme
extends Resource

@export var id: StringName = &""
@export_group("Panels")
## Menu boards (the old wood panel), their border, a soft outer glow and the outer edge.
@export var panel_fill: Color = Color("1d1416")
@export var panel_rim: Color = Color("ff7a2a")
@export var panel_glow: Color = Color(1.0, 0.42, 0.1, 0.35)
## Outer edge, text outline and dimming (the old OUTLINE).
@export var panel_edge: Color = Color("0a0506")
## Dark insets and bar tracks (the old WOOD_DARK).
@export var well_fill: Color = Color("120c0d")
## Inner cards (the old cream) and the text on them (the old INK).
@export var card_fill: Color = Color("2b1c1c")
@export var card_text: Color = Color("f6d9b8")
## Title plates (the old red ribbon).
@export var ribbon_fill: Color = Color("8e2412")
## Light rims (the old EDGE and WOOD_LIGHT).
@export var rim_light: Color = Color("ffb07a")
@export_group("Text")
@export var text: Color = Color("fbe9d6")
## Titles, highlights and shouts (the old GOLD as a text colour).
@export var accent: Color = Color("ffb238")
@export_group("Buttons")
## Button fills by role: neutral (the old WOOD), the one main action (the old gold plate),
## confirm (the old green), danger (the old red; also the Heart bar).
@export var neutral: Color = Color("3b2624")
@export var main: Color = Color("f09a1c")
@export var good: Color = Color("c9601f")
@export var bad: Color = Color("9e1f2a")
