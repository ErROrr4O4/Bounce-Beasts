## Trim for the out-of-run UI. The wood look is the base all year; a limited event brings its
## own skin (Christmas: holly and berries on panel corners, snow on frames) while it runs.
class_name UiSkin
extends Resource

@export var id: StringName = &"wood"
## Corner decoration on panels and the tab bar: none, or holly (assets/ui/icons/holly.png).
@export_enum("none", "holly") var corners: String = "none"
## Snow caps along the top edge of framed panels.
@export var snow := false
## Folder with this skin's own panel art (wood.png, cream.png, ribbon.png, well.png, the same
## shapes as assets/ui/panels/); a file the folder lacks falls back to the base art. Empty: base.
@export_dir var panel_dir := ""
## Ribbon / banner colour for titles and the selected tab.
@export var ribbon := Color("b03a2e")
