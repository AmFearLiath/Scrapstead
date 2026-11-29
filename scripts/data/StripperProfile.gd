class_name StripperProfile
extends Resource
## Data of the cable stripper (docs/cable-stripper.md): which pieces it strips
## to bright copper, which other pieces it only passes on, and its pace.

@export var id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
@export var cycle_seconds: float = 5.0
@export var hopper_capacity: int = 10
@export var tray_capacity: int = 4
## Pieces that come out as `output_item`.
@export var strip_items: PackedStringArray = []
## Pieces that pass through unchanged (so a belt behind it can go on to a press).
@export var pass_items: PackedStringArray = []
@export var output_item: String = ""


func accepts(item_id: String) -> bool:
	return strip_items.has(item_id) or pass_items.has(item_id)


func result_for(item_id: String) -> String:
	if strip_items.has(item_id):
		return output_item
	return item_id if pass_items.has(item_id) else ""
