## What a brand-new player starts with, and the playtest UNLOCK ALL amounts
## (docs/design/save.md). One file: data/economy/new_player.tres.
class_name NewPlayer
extends Resource

## The story starters, on loan from the first stage; each joins for good when its stage is
## cleared (same order: starters[i] joins at join_stages[i]).
@export var starters: Array[StringName] = [&"ember_fox", &"jelly_slime", &"bolt_beetle"]
@export var join_stages: Array[StringName] = [&"w1_s1", &"w1_s2", &"w1_s3"]
## Starting wallet (currency id -> amount). Missing currencies start at 0.
@export var wallet: Dictionary = {"coins": 0, "tickets": 0, "limited_tickets": 0, "sunseeds": 0}

@export_group("Testing")
## Show UNLOCK ALL / RESET ALL in Settings outside debug builds (the web playtest).
@export var testing_tools := true
## Every limited event's content shows as if it were running today (title, UI trim, banner, Event
## tab), so nothing is hidden while testing (owner, 2026-12-04). Turn off before launch.
@export var events_always_on := true
## Wallet after UNLOCK ALL.
@export var unlock_wallet: Dictionary = {"coins": 99999, "tickets": 999, "gems_free": 9999, "sunseeds": 999, "wild_shards": 999}
