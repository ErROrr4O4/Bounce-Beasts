## A title screen's look: one painted illustration (beasts and monsters mid-fight, drawn into
## the art, not game sprites) and the drawn BOUNCE BEASTS logo over its sky. The normal title is
## data/title/title.tres (owner concept docs/concept/concept_13_title.jpg); a limited event can
## bring its own (EventData.title).
class_name TitleData
extends Resource

## The full painted scene. Its middle fills a 640-tall screen; taller screens show more.
@export var backdrop: Texture2D
## Fills above the art (sky) and below it (ground) on screens taller than the art.
@export var sky_color: Color = Color("8fd0f5")
@export var ground_color: Color = Color("3f7a2e")
## The drawn logo (never text in the UI font), shown at logo_scale with its top at logo_y.
@export var logo: Texture2D
@export var logo_scale: int = 2
@export var logo_y: float = 30.0
## Gold twinkles around the logo.
@export var twinkles: bool = true
## Falling snow over the scene (winter events).
@export var snow: bool = false
@export var snow_flakes: int = 40
