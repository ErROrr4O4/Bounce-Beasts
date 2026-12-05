## Which features open after which stage (docs/design/onboarding.md 3.4). Locked buttons read
## the same rule for their text. A feature with no rule is always open.
class_name UnlockRules
extends Resource

## feature id -> stage id that opens it.
@export var after_stage: Dictionary = {}
## feature id -> its name in "Clear 1-5 to unlock Summon".
@export var names: Dictionary = {}
## Guides that start on the hub once their feature is unlocked, in this order.
@export var guides: Array[GuideData] = []
