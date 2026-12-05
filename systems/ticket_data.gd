## A kind of summon ticket (docs/design/limited_events.md "Tickets"). Each banner names the kind
## it takes; the wallet holds one count per kind under `id`. Tickets never expire.
class_name TicketData
extends Resource

## Wallet key ("tickets", "limited_tickets").
@export var id: StringName = &"tickets"
@export var display_name: String = "Pull Tickets"
## Icon file in assets/ui/icons/ (without .png), shown next to every count and on summon buttons.
@export var icon_name: String = "ticket"
## Where players get it, one line (the Summon tab says it when the chip is tapped or a pull is short).
@export var sources: String = ""


func icon() -> Texture2D:
	return UiKit.icon(icon_name)
