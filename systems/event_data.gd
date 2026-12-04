## A limited event: its creature, featured summon and event currency. Every limited event uses
## the same recipe (docs/design/limited_events.md); the event screen and shop read this file.
class_name EventData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## The limited creature (its CreatureData.event_id must be this event's id).
@export var creature: StringName = &""
## The featured summon: the only way to get the creature.
@export var banner: BannerData
## Start and end dates (YYYY-MM-DD, inclusive), shown on the event screen.
@export var start_date: String = ""
@export var end_date: String = ""
## Event currency, earned only by playing; never sold for money or Gems.
@export var currency_name: String = "Tokens"
## About how much a daily player earns per day (for the free-path check in tests).
@export var daily_tokens: int = 200
## Event shop: a summon ticket for this banner, and how many one player may buy.
@export var ticket_price: int = 60
@export var ticket_cap: int = 70
## At the event end, each leftover token becomes this many Coins (shown from day 1).
@export var coins_per_token: int = 5
## UI trim while the event runs (null: the normal wood look).
@export var skin: UiSkin
## Title screen while the event runs (null: the normal title).
@export var title: TitleData


## True on the start and end dates and every day between ("YYYY-MM-DD").
func is_running(today: String) -> bool:
	return today >= start_date and today <= end_date


## Days the event runs, start and end included.
func length_days() -> int:
	var a := Time.get_unix_time_from_datetime_string(start_date)
	var b := Time.get_unix_time_from_datetime_string(end_date)
	return int((b - a) / 86400) + 1
