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
## Wallet key of the event currency.
@export var currency_id: StringName = &"tokens"
## Event currency for each won run while the event runs.
@export var tokens_per_win: int = 40
## About how much a daily player earns per day (for the free-path check in tests).
@export var daily_tokens: int = 200
## Event shop: one of this banner's tickets (Limited Tickets) for ticket_price tokens, at most
## ticket_cap per player per event.
@export var ticket_price: int = 30
@export var ticket_cap: int = 140
## At the event end, each leftover token becomes this many Coins (shown from day 1).
@export var coins_per_token: int = 5
## UI trim while the event runs (null: the normal wood look).
@export var skin: UiSkin
## Title screen while the event runs (null: the normal title).
@export var title: TitleData


## True on the start and end dates and every day between ("YYYY-MM-DD").
func is_running(today: String) -> bool:
	return today >= start_date and today <= end_date


## The event's first moment and its end (the day after end_date, 00:00 UTC), unix seconds.
func start_unix() -> int:
	return int(Time.get_unix_time_from_datetime_string(start_date))


func end_unix() -> int:
	return int(Time.get_unix_time_from_datetime_string(end_date)) + 86400


## The banner timer: "Ends in 11d 04h", "Ends in 5h 12m" (urgent, under a day), "Ended", or
## "PREVIEW 15 Dec - 4 Jan" when it is shown outside its dates. Returns [text, urgent].
func timer_text(now: int, preview: bool) -> Array:
	if preview:
		return ["PREVIEW  %s - %s" % [short_date(start_date), short_date(end_date)], false]
	var left := end_unix() - now
	if left <= 0:
		return ["Ended", false]
	if left < 86400:
		return ["Ends in %dh %02dm" % [left / 3600, (left % 3600) / 60], true]
	return ["Ends in %dd %02dh" % [left / 86400, (left % 86400) / 3600], false]


## "2027-01-04" -> "4 Jan".
static func short_date(date: String) -> String:
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var p := date.split("-")
	return "%d %s" % [int(p[2]), months[int(p[1]) - 1]] if p.size() == 3 else date


## Days the event runs, start and end included.
func length_days() -> int:
	var a := Time.get_unix_time_from_datetime_string(start_date)
	var b := Time.get_unix_time_from_datetime_string(end_date)
	return int((b - a) / 86400) + 1
