class_name RepairBox
extends Interactable
## Benno's repair box at the gate (docs/neighbors.md, end of his story): put
## broken devices in, Benno fetches them in the evening, repairs them and
## pays you the next morning - twice what the scrap price would be.

signal deposited(count: int)

## Times a device's sell value Benno pays for it repaired.
const REPAIR_FACTOR := 2.0
const CATEGORY := "device"

## Object ID -> ScrapItem of the scene (set by the scene controller).
var objects: Dictionary = {}
## Item ids waiting for Benno (saved by the scene).
var waiting: Array[String] = []


func is_interaction_available() -> bool:
	return visible


func get_action_key() -> String:
	return "ui.action.repair_box"


func get_prompt_detail(_context: InteractionContext) -> String:
	return tr("ui.repair.detail").format({"count": waiting.size()})


func check_requirements(context: InteractionContext) -> Dictionary:
	if context == null or context.inventory == null or _fitting(context).is_empty():
		return {"ok": false, "message_key": "ui.repair.nothing", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"])
	var items: Array = _fitting(context)
	for item: ScrapItem in items:
		context.inventory.remove(item.object_id)
		waiting.append(item.definition.id)
		item.set_state(ScrapItem.State.PROCESSED)
	interaction_state_changed.emit(self)
	deposited.emit(items.size())
	return make_result(true, "ui.repair.deposited", {"count": items.size()})


## What Benno pays for the waiting devices; empties the box.
## Returns {"count", "credits"}.
func collect(catalog: ItemCatalog) -> Dictionary:
	var credits: int = 0
	for item_id: String in waiting:
		var definition: ItemDefinition = catalog.get_definition(item_id) if catalog != null else null
		if definition != null:
			credits += roundi(definition.sell_value * REPAIR_FACTOR)
	var count: int = waiting.size()
	waiting.clear()
	return {"count": count, "credits": credits}


func _fitting(context: InteractionContext) -> Array:
	var result: Array = []
	for entry: Dictionary in context.inventory.get_entries():
		var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
		if item != null and item.definition != null and item.definition.category == CATEGORY:
			result.append(item)
	return result
