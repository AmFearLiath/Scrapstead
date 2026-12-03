class_name CollectionBinHatch
extends Interactable
## The edge of the collection bin (docs/collection-bin.md): E throws every
## piece from the basket in that may go in (no bales).

@export var bin: CollectionBin
## Object ID -> ScrapItem of the scene (set by the scene controller).
var objects: Dictionary = {}


func is_interaction_available() -> bool:
	return bin != null and not object_id.is_empty()


## Usable from every side.
func get_interaction_point() -> Vector3:
	return global_position


func get_action_key() -> String:
	return "ui.action.throw_in"


func get_prompt_detail(_context: InteractionContext) -> String:
	return tr("ui.bin.detail").format({"count": bin.get_count(), "capacity": bin.capacity,
		"payout": bin.get_payout(), "minutes": maxi(int(ceil(bin.get_seconds_until_pickup() / 60.0)), 1)})


func get_inspection(_context: InteractionContext) -> Dictionary:
	return {"title": tr("placeable.collection_bin.name"), "body": tr("placeable.collection_bin.description")
		+ "\n\n" + tr("ui.bin.rules").format({"percent": roundi(bin.bulk_bonus * 100.0), "pieces": bin.min_pieces,
			"minutes": NumberFormat.decimal(bin.round_seconds / 60.0, 0)})}


func check_requirements(context: InteractionContext) -> Dictionary:
	if context == null or context.inventory == null or _fitting(context).is_empty():
		return {"ok": false, "message_key": "ui.bin.nothing", "message_args": {}}
	if bin.get_free_space() <= 0:
		return {"ok": false, "message_key": "ui.bin.full", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"])
	var items: Array = _fitting(context)
	items = items.slice(0, bin.get_free_space())
	for item: ScrapItem in items:
		context.inventory.remove(item.object_id)
	var count: int = bin.deposit(items)
	interaction_state_changed.emit(self)
	return make_result(true, "ui.bin.thrown", {"count": count, "payout": bin.get_payout()})


func _fitting(context: InteractionContext) -> Array:
	var result: Array = []
	for entry: Dictionary in context.inventory.get_entries():
		var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
		if item != null and bin.accepts(item):
			result.append(item)
	return result
