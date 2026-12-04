## Trim for the out-of-run UI. The wood look is the base all year; a limited event brings its
## own skin (Christmas: holly and berries on panel corners, snow on frames) while it runs.
class_name UiSkin
extends Resource

@export var id: StringName = &"wood"
## Corner decoration on panels and the tab bar: none, or holly (leaves and berries).
@export_enum("none", "holly") var corners: String = "none"
## Snow caps along the top edge of framed panels.
@export var snow := false
## Ribbon / banner colour for titles and the selected tab.
@export var ribbon := Color("b03a2e")
## Leaf and berry colours for the holly trim.
@export var leaf := Color("3f7a32")
@export var leaf_dark := Color("24502a")
@export var berry := Color("d23a32")
