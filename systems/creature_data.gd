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
## Ready-to-launch pose: shown at the launcher and spun in flight. Falls back to sprite.
@export var ready_sprite: Texture2D
## Animated poses (see PoseAnim). A missing pose falls back to the still sprites.
@export var anims: Array[PoseAnim] = []
## Forms 2 and 3 of this line (form 1 is this resource). See docs/design/theme_and_evolution.md.
@export var evolutions: Array[CreatureForm] = []
## Placeholder colour used for greybox shapes until art exists.
@export var placeholder_color: Color = Color.WHITE

var _icon: Texture2D


## Name of form 1, 2 or 3 (clamped to the forms that exist).
func form_name(form: int) -> String:
	if form <= 1 or evolutions.is_empty():
		return display_name
	return evolutions[mini(form - 2, evolutions.size() - 1)].display_name

var _ready_icon: Texture2D


## The sprite cropped to its drawn pixels (null when the creature has no art yet).
func icon() -> Texture2D:
	if _icon == null:
		_icon = _crop(sprite)
	return _icon


## The ready pose cropped to its drawn pixels, or the plain icon when there is none.
func ready_icon() -> Texture2D:
	if ready_sprite == null:
		return icon()
	if _ready_icon == null:
		_ready_icon = _crop(ready_sprite)
	return _ready_icon


var _anim_frames := {}


func has_anim(pose: StringName) -> bool:
	return _find_anim(pose) != null


## Seconds one pass of a pose takes (0 when the creature has no such pose).
func anim_length(pose: StringName) -> float:
	var a := _find_anim(pose)
	return a.frames / a.fps if a else 0.0


## The frame of a pose at time t, cropped to the pose's drawn area so it does not jitter.
## Falls back to the ready or idle still.
func anim_frame(pose: StringName, t: float) -> Texture2D:
	var a := _find_anim(pose)
	if a == null:
		return ready_icon() if pose == &"ready" else icon()
	if not _anim_frames.has(pose):
		_anim_frames[pose] = _cut(a)
	var list: Array = _anim_frames[pose]
	var i := int(maxf(t, 0.0) * a.fps)
	i = i % list.size() if a.loop else mini(i, list.size() - 1)
	return list[i]


func _find_anim(pose: StringName) -> PoseAnim:
	for a in anims:
		if a and a.name == pose and a.sheet:
			return a
	return null


static func _cut(a: PoseAnim) -> Array:
	var img := a.sheet.get_image()
	var w := img.get_width() / a.frames
	var h := img.get_height()
	var used := Rect2i()
	for i in a.frames:
		var r := img.get_region(Rect2i(i * w, 0, w, h)).get_used_rect()
		if r.size == Vector2i.ZERO:
			continue
		used = r if used.size == Vector2i.ZERO else used.merge(r)
	var out := []
	for i in a.frames:
		var at := AtlasTexture.new()
		at.atlas = a.sheet
		at.region = Rect2(used.position + Vector2i(i * w, 0), used.size)
		out.append(at)
	return out


static func _crop(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(tex.get_image().get_used_rect())
	return at
