## The beginner login gift: one gift a day (UTC dates), in order, until the list ends
## (docs/design/onboarding.md 2.3). Missing a day never loses a gift.
class_name LoginRules
extends Resource

## One Dictionary per day: currency id -> amount, or "shards:<creature id>" -> shards.
@export var days: Array[Dictionary] = []
