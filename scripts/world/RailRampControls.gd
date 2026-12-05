class_name RailRampControls
extends Interactable
## The sign post at the rail ramp (docs/region.md, Etappe 3): puts every bale
## from the basket on the ramp and tells when the wagon comes or leaves.

var ramp: RailRamp
## -> String: one line about the wagon right now (set by the scene).
var status_provider: Callable
## -> float: price factor for free bales (set by the scene).
var price_factor_provider: Callable


func is_interaction_available() -> bool:
	return ramp != null and ramp.is_inside_tree() and visible


func get_action_key() -> String:
	return "ui.action.rail_unload"


func get_prompt_detail(_context: InteractionContext) -> String:
	var line: String = tr("ui.rail.detail").format({"bales": ramp.get_bale_count(), "capacity": ramp.capacity})
	if status_provider.is_valid():
		line += "\n" + str(status_provider.call())
	return line


func get_inspection(_context: InteractionContext) -> Dictionary:
	return {"title": tr("yard.rail_ramp"), "body": tr("ui.rail.rules").format({
		"capacity": ramp.capacity, "percent": roundi((_price_factor() - 1.0) * 100.0)})}


func _price_factor() -> float:
	return float(price_factor_provider.call()) if price_factor_provider.is_valid() else RailSiding.PRICE_FACTOR


func check_requirements(context: InteractionContext) -> Dictionary:
	if _basket_bales(context.inventory if context != null else null) == 0:
		return {"ok": false, "message_key": "ui.rail.no_bales", "message_args": {}}
	if ramp.get_bale_count() >= ramp.capacity:
		return {"ok": false, "message_key": "ui.rail.full", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"], requirements["message_args"])
	var fed: int = ramp.feed_from_inventory(context.inventory)
	interaction_state_changed.emit(self)
	return make_result(fed > 0, "ui.rail.unloaded", {"count": fed, "bales": ramp.get_bale_count()})


func _basket_bales(inventory: CarryInventory) -> int:
	if inventory == null:
		return 0
	var count: int = 0
	for entry: Dictionary in inventory.get_entries():
		if ramp.accepts_item_type(str(entry["item_id"])):
			count += 1
	return count
