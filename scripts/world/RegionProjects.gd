class_name RegionProjects
extends RefCounted
## Community projects in the region (docs/region.md, Etappe 2): every place on
## Walt's map has one project in three stages. A stage costs a contribution in
## credits and asks for goods (an order without a deadline) and/or trips to
## the place. Finished, the place changes: better loads, a new supplier, and
## the freight yard opens the way to a rail siding.

const FLAG_PREFIX := "region_project_"
## place -> {stages: [{credits, order ("" = none), trips}], extra_count,
## extra_cargo [[item, weight]], supplier {weekday, items, note} or {}}
const PROJECTS: Dictionary = {
	"town": {"stages": [
			{"credits": 100, "order": "project_town_1", "trips": 0},
			{"credits": 150, "order": "project_town_2", "trips": 1},
			{"credits": 200, "order": "project_town_3", "trips": 0}],
		"extra_count": 2, "extra_cargo": [["mat_electronic_parts", 3], ["device_broken_radio", 2]],
		"supplier": {"weekday": "mon", "items": ["device_broken_radio", "device_broken_toaster", "scrap_wire_coil",
			"mat_electronic_parts"], "note": "delivery.note.supplier_town"}},
	"farm": {"stages": [
			{"credits": 100, "order": "project_farm_1", "trips": 0},
			{"credits": 150, "order": "project_farm_2", "trips": 0},
			{"credits": 200, "order": "project_farm_3", "trips": 1}],
		"extra_count": 2, "extra_cargo": [["car_battery", 2], ["scrap_wood_offcut", 3]],
		"supplier": {"weekday": "thu", "items": ["scrap_wood_offcut", "scrap_wood_offcut", "scrap_wood_offcut",
			"scrap_wood_offcut", "scrap_rusted_bolt", "scrap_rusted_bolt", "car_battery"],
			"note": "delivery.note.supplier_farm"}},
	"industry": {"stages": [
			{"credits": 150, "order": "", "trips": 2},
			{"credits": 250, "order": "project_industry_2", "trips": 0},
			{"credits": 300, "order": "project_industry_3", "trips": 0}],
		"extra_count": 2, "extra_cargo": [["scrap_copper_pipe", 3], ["mat_copper_wire", 2]],
		"supplier": {"weekday": "tue", "items": ["scrap_copper_pipe", "scrap_copper_pipe", "scrap_wire_coil",
			"scrap_wire_coil", "scrap_alu_rim", "mat_electronic_parts"], "note": "delivery.note.supplier_industry"}},
	"railway": {"stages": [
			{"credits": 200, "order": "", "trips": 2},
			{"credits": 300, "order": "project_railway_2", "trips": 0},
			{"credits": 400, "order": "project_railway_3", "trips": 0}],
		"extra_count": 2, "extra_cargo": [["sealed_crate", 1], ["bulk_metal_beam", 1]],
		"supplier": {}},
}

## place -> stages finished.
var stage: Dictionary = {}
## place -> true while a stage is under way (contribution paid).
var active: Dictionary = {}
## place -> trips there during the running stage.
var trips: Dictionary = {}


static func get_flag(place: String) -> String:
	return FLAG_PREFIX + place


static func stage_count(place: String) -> int:
	return (PROJECTS.get(place, {}).get("stages", []) as Array).size()


## The place of a project order ("" if it is none).
static func place_of_order(order_id: String) -> String:
	for place: String in PROJECTS:
		for entry: Dictionary in PROJECTS[place]["stages"]:
			if str(entry["order"]) == order_id and not order_id.is_empty():
				return place
	return ""


func get_stage(place: String) -> int:
	return int(stage.get(place, 0))


func is_done(place: String) -> bool:
	return PROJECTS.has(place) and get_stage(place) >= stage_count(place)


func is_active(place: String) -> bool:
	return active.has(place)


## The stage to do next (or under way): {credits, order, trips}; {} when done.
func current(place: String) -> Dictionary:
	if is_done(place) or not PROJECTS.has(place):
		return {}
	return PROJECTS[place]["stages"][get_stage(place)]


func get_trips(place: String) -> int:
	return int(trips.get(place, 0))


## Why the next stage can not start ("" = it can).
func check_start(place: String, known: bool) -> String:
	if not PROJECTS.has(place) or not known:
		return "ui.region.unknown_place"
	if is_done(place):
		return "ui.project.done"
	if is_active(place):
		return "ui.project.running"
	return ""


## Starts the next stage (the contribution is paid by the scene).
func start(place: String, known: bool = true) -> bool:
	if not check_start(place, known).is_empty():
		return false
	active[place] = true
	trips[place] = 0
	return true


## A trip to the place ended; counts for its running stage.
func on_trip(place: String) -> void:
	if is_active(place):
		trips[place] = get_trips(place) + 1


## Whether the running stage is complete; `order_done` tells for an order id.
func stage_complete(place: String, order_done: Callable) -> bool:
	if not is_active(place):
		return false
	var entry: Dictionary = current(place)
	if get_trips(place) < int(entry["trips"]):
		return false
	var order_id: String = str(entry["order"])
	return order_id.is_empty() or bool(order_done.call(order_id))


## Closes the running stage; true when the whole project is finished.
func finish_stage(place: String) -> bool:
	if not is_active(place):
		return false
	active.erase(place)
	trips.erase(place)
	stage[place] = get_stage(place) + 1
	return is_done(place)


## Orders of running stages (to put back on the board after loading).
func open_orders() -> PackedStringArray:
	var ids: PackedStringArray = []
	for place: String in active:
		var order_id: String = str(current(place).get("order", ""))
		if not order_id.is_empty():
			ids.append(order_id)
	return ids


func get_save_state() -> Dictionary:
	return {"stage": stage.duplicate(), "active": active.keys(), "trips": trips.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	stage = {}
	active = {}
	trips = {}
	var saved_stage: Variant = state.get("stage", {})
	if typeof(saved_stage) == TYPE_DICTIONARY:
		for place: Variant in saved_stage:
			if PROJECTS.has(str(place)):
				stage[str(place)] = clampi(int(saved_stage[place]), 0, stage_count(str(place)))
	var saved_active: Variant = state.get("active", [])
	if typeof(saved_active) == TYPE_ARRAY:
		for place: Variant in saved_active:
			if PROJECTS.has(str(place)) and not is_done(str(place)):
				active[str(place)] = true
	var saved_trips: Variant = state.get("trips", {})
	if typeof(saved_trips) == TYPE_DICTIONARY:
		for place: Variant in saved_trips:
			if active.has(str(place)):
				trips[str(place)] = maxi(0, int(saved_trips[place]))
