## One playable stage: a name and the run tuning (waves, squad, upgrades) it plays with.
class_name StageData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## Shown on the pre-battle screen.
@export_multiline var blurb: String = ""
@export var config: RunConfig
## 0: no boss. 1: a mini boss ends the stage (stage 5 of a world). 2: the world's final boss
## (stage 10). The stage map and pre-battle badge these.
@export_range(0, 2) var boss_rank: int = 0
## Team level (mean of the team's levels) at which the bot wins about half its runs; shown on
## the stage map and pre-battle (docs/design/onboarding.md 2.1).
@export var rec_level: int = 1

@export_group("Story")
## How many beasts this stage fields (the story keeps early stages small: Emberkit alone in the
## tutorial, Emberkit and Dewdrop until 1-4).
@export_range(1, 3) var team_size: int = 3
## A story beast that fights in the last slot without being owned yet (Dewdrop at 1-1,
## Sparkbug at 1-5). It fights at the level of the player's best beast.
@export var guest: StringName = &""
## The beast that joins for good on this stage's first clear.
@export var joins: StringName = &""
## Comic scene shown before the stage's first attempt (once).
@export var story_before: StoryData
## The guided first battle: monsters that reach the line bounce back, so it cannot be lost.
@export var tutorial: bool = false
