class_name OrderTable
extends Resource
## Catalog of neighbor orders available in a scene (F1).

@export_range(1, 10) var max_offered: int = 3
@export_range(1, 10) var max_active: int = 3
## Play seconds between checks to fill free offer slots.
@export_range(0.0, 600.0) var offer_interval_seconds: float = 45.0
@export var orders: Array[OrderDefinition] = []


func get_definition(order_id: String) -> OrderDefinition:
	for definition: OrderDefinition in orders:
		if definition != null and definition.id == order_id:
			return definition
	return null


func validate(catalog: ItemCatalog) -> PackedStringArray:
	var problems: PackedStringArray = []
	if max_offered < 1 or max_active < 1:
		problems.append("max_offered and max_active must be >= 1")
	if offer_interval_seconds < 0.0:
		problems.append("offer_interval_seconds must be >= 0")
	var seen: Dictionary = {}
	for definition: OrderDefinition in orders:
		if definition == null:
			problems.append("null order definition in table")
			continue
		if seen.has(definition.id):
			problems.append("duplicate order id '%s'" % definition.id)
		seen[definition.id] = true
		problems.append_array(definition.validate(catalog))
	return problems
