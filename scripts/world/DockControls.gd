class_name DockControls
extends Interactable
## Interaction points of the loading dock (docs/freight-truck.md): the ramp
## takes every bale from the basket or sends the truck off with what is there;
## the board sets how many bales make the driver leave.

enum Role { RAMP, BOARD }

@export var dock: LoadingDock
@export var role: Role = Role.RAMP


func is_interaction_available() -> bool:
	return dock != null and dock.is_inside_tree() and not object_id.is_empty()


func get_action_key() -> String:
	if role == Role.BOARD:
		return "ui.action.dock_departure"
	if _basket_bales(dock.basket) > 0:
		return "ui.action.dock_unload"
	return "ui.action.dock_send"


func get_prompt_detail(context: InteractionContext) -> String:
	if role == Role.BOARD:
		return tr("ui.dock.departure_detail").format({"count": dock.get_departure()})
	var line: String = tr("ui.dock.detail").format({"bales": dock.get_bale_count(), "capacity": dock.capacity,
		"truck": _truck_line()})
	if _fitting_count(context) == 0 and dock.is_truck_home() and dock.get_bale_count() > 0:
		line += "\n" + tr("ui.dock.send_hint")
	return line


func get_inspection(_context: InteractionContext) -> Dictionary:
	return {"title": tr("placeable.loading_dock.name"), "body": tr("ui.dock.rules").format({
		"capacity": dock.truck_capacity, "minutes": NumberFormat.decimal(dock.trip_seconds / 60.0, 1),
		"percent": roundi((dock.price_factor - 1.0) * 100.0), "wage": dock.driver_wage,
		"trips": dock.get_trip_count()})}


func check_requirements(context: InteractionContext) -> Dictionary:
	if role == Role.BOARD:
		return {"ok": true, "message_key": "", "message_args": {}}
	if _fitting_count(context) > 0:
		if dock.get_bale_count() >= dock.capacity:
			return {"ok": false, "message_key": "ui.dock.full", "message_args": {}}
		return {"ok": true, "message_key": "", "message_args": {}}
	if not dock.has_truck():
		return {"ok": false, "message_key": "ui.dock.no_truck", "message_args": {}}
	if not dock.is_truck_home():
		return {"ok": false, "message_key": "ui.dock.truck_busy", "message_args": {}}
	if dock.get_bale_count() == 0:
		return {"ok": false, "message_key": "ui.dock.nothing", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"], requirements["message_args"])
	if role == Role.BOARD:
		var count: int = dock.cycle_departure()
		interaction_state_changed.emit(self)
		return make_result(true, "ui.dock.departure_set", {"count": count})
	if _fitting_count(context) > 0:
		var fed: int = dock.feed_from_inventory(context.inventory)
		interaction_state_changed.emit(self)
		return make_result(fed > 0, "ui.dock.unloaded", {"count": fed, "bales": dock.get_bale_count()})
	dock.request_departure()
	interaction_state_changed.emit(self)
	return make_result(true, "ui.dock.sent", {"count": dock.get_bale_count()})


func _truck_line() -> String:
	if not dock.has_truck():
		return tr("ui.dock.truck.none")
	if dock.is_truck_away():
		return tr("ui.dock.truck.away").format({"seconds": ceili(dock.get_trip_left())})
	if dock.is_loading():
		return tr("ui.dock.truck.loading").format({"count": dock.get_load().size()})
	return tr("ui.dock.truck.home")


func _fitting_count(context: InteractionContext) -> int:
	return _basket_bales(context.inventory if context != null else null)


func _basket_bales(inventory: CarryInventory) -> int:
	if inventory == null:
		return 0
	var count: int = 0
	for entry: Dictionary in inventory.get_entries():
		if dock.accepts_item_type(str(entry["item_id"])):
			count += 1
	return count
