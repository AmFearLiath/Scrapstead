class_name WreckTable
extends Resource
## Car wrecks (docs/car-wrecks.md): how often the tow truck brings one, which
## parts come off in which order, and what the bare body is worth.

## Seconds after placing the bay until the first wreck.
@export var first_delay_seconds: float = 20.0
## Seconds between wrecks once the bay is empty again.
@export var interval_seconds: float = 240.0
## Holding the interact key this long takes one part off.
@export var part_seconds: float = 2.0
## Parts in the order they come off (the wheels first: they are the rims).
@export var parts: PackedStringArray = []
## Credits the tow truck pays for a bare body it takes back (without a car press).
@export var body_tow_credits: int = 12
## Bale the car press makes from a body.
@export var body_bale_item: String = "bale_car"
## Who brings the wrecks (localization key).
@export var tow_name_key: String = ""
## Wreck models (scenes with the groups Body, WheelFL, WheelFR, WheelsBack).
@export var models: Array[PackedScene] = []


func validate(catalog: ItemCatalog) -> PackedStringArray:
	var problems: PackedStringArray = []
	if parts.is_empty():
		problems.append("wrecks: no parts")
	if models.is_empty():
		problems.append("wrecks: no models")
	for item_id: String in parts:
		if catalog != null and catalog.get_definition(item_id) == null:
			problems.append("wrecks: unknown part %s" % item_id)
	if catalog != null and catalog.get_definition(body_bale_item) == null:
		problems.append("wrecks: unknown bale %s" % body_bale_item)
	if interval_seconds <= 0.0 or part_seconds <= 0.0:
		problems.append("wrecks: bad timing")
	return problems
