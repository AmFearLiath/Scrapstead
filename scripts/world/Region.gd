class_name Region
extends RefCounted
## The valley around the yard (docs/region.md): six places on Walt's old map
## that the staff drive to with the pickup. Each trip brings a load that
## matches the place; a cleared place needs a day or two to fill up again.
## This is the bookkeeping: known places, the trip under way, save state.

## id -> {name_key, minutes (one way and back, game minutes), refill (days until
## worth a trip again), count [min, max], cargo [[item id, weight], ...],
## told_by (neighbour who tells about it; "" = known from the start; QUARRY_TIP = with business
## level 3)}. Where the places are on the map: ValleyLayout.
## The quarry is not told by a neighbour: it shows up on the map with
## business level 3 (docs/region.md, Talkarte).
const QUARRY_TIP := "business_level_3"
## id -> {name_key, ...} (see above).
const PLACES: Dictionary = {
	"town": {"name_key": "region.town", "minutes": 90.0, "refill": 1, "count": [5, 7], "told_by": "",
		"cargo": [["device_broken_radio", 3], ["device_broken_toaster", 3], ["scrap_empty_can", 4],
			["scrap_wire_coil", 2], ["find_brass_figurine", 1]]},
	"farm": {"name_key": "region.farm", "minutes": 120.0, "refill": 1, "count": [6, 8], "told_by": "",
		"cargo": [["scrap_wood_offcut", 5], ["scrap_rusted_bolt", 4], ["scrap_empty_can", 2],
			["car_battery", 1], ["scrap_alu_rim", 1]]},
	"industry": {"name_key": "region.industry", "minutes": 150.0, "refill": 2, "count": [6, 8],
		"told_by": "krull",
		"cargo": [["scrap_copper_pipe", 4], ["scrap_wire_coil", 4], ["bulk_metal_beam", 1],
			["mat_electronic_parts", 2], ["scrap_alu_rim", 2]]},
	"railway": {"name_key": "region.railway", "minutes": 180.0, "refill": 2, "count": [7, 9],
		"told_by": "pohl",
		"cargo": [["bulk_metal_beam", 2], ["scrap_rusted_bolt", 4], ["scrap_copper_pipe", 3],
			["sealed_crate", 1], ["find_brass_figurine", 1]]},
	"greenbelt": {"name_key": "region.greenbelt", "minutes": 120.0, "refill": 1, "count": [5, 7],
		"told_by": "lotte",
		"cargo": [["scrap_wood_offcut", 4], ["scrap_empty_can", 4], ["scrap_rusted_bolt", 2],
			["car_battery", 1], ["scrap_alu_rim", 1], ["find_brass_figurine", 1]]},
	"quarry": {"name_key": "region.quarry", "minutes": 160.0, "refill": 2, "count": [6, 8],
		"told_by": QUARRY_TIP,
		"cargo": [["bulk_metal_beam", 2], ["scrap_rusted_bolt", 5], ["scrap_copper_pipe", 1],
			["mat_shredded_steel", 2], ["sealed_crate", 1]]},
}

## Extra parts per trip (the cabinet's valley collection, set by the scene).
var extra_count: int = 0
## id -> true
var known: Dictionary = {}
## id -> first day the place is worth a trip again.
var ready_day: Dictionary = {}
## id -> trips there so far.
var visits: Dictionary = {}
## The trip under way: {} or {place, driver, left, total, away, cargo}.
## `away` is false while the driver walks to the pickup.
var trip: Dictionary = {}
var trips_done: int = 0
## place -> true once its community project is done (set by the scene from
## RegionProjects; not saved here): bigger loads with better things.
var improved: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	for id: String in PLACES:
		if str(PLACES[id]["told_by"]).is_empty():
			known[id] = true


static func get_name_key(id: String) -> String:
	return str(PLACES.get(id, {}).get("name_key", "region.unknown"))


func is_known(id: String) -> bool:
	return known.has(id)


## Makes a place known; true if it was new.
func reveal(id: String) -> bool:
	if not PLACES.has(id) or known.has(id):
		return false
	known[id] = true
	return true


## The place a neighbour still has to tell about ("" if none).
static func tip_of(neighbor_id: String) -> String:
	for id: String in PLACES:
		if str(PLACES[id]["told_by"]) == neighbor_id:
			return id
	return ""


func is_ready(id: String, day: int) -> bool:
	return day >= int(ready_day.get(id, 0))


func get_ready_day(id: String) -> int:
	return int(ready_day.get(id, 0))


func get_visits(id: String) -> int:
	return int(visits.get(id, 0))


func has_trip() -> bool:
	return not trip.is_empty()


func is_away() -> bool:
	return has_trip() and bool(trip.get("away", false))


func get_trip_place() -> String:
	return str(trip.get("place", ""))


func get_trip_driver() -> String:
	return str(trip.get("driver", ""))


## Game minutes until the pickup is back (0 while still at the yard).
func get_minutes_left() -> float:
	return float(trip.get("left", 0.0)) if is_away() else 0.0


## Why a trip to `id` can not start now ("" = it can).
func check_trip(id: String, day: int) -> String:
	if not PLACES.has(id):
		return "ui.region.unknown_place"
	if has_trip():
		return "ui.region.busy"
	if not is_known(id):
		return "ui.region.unknown_place"
	if not is_ready(id, day):
		return "ui.region.cleared"
	return ""


## Plans a trip; the load is rolled now so a save keeps it.
func plan_trip(id: String, driver: String, day: int) -> bool:
	if not check_trip(id, day).is_empty():
		return false
	var minutes: float = float(PLACES[id]["minutes"])
	trip = {"place": id, "driver": driver, "left": minutes, "total": minutes, "away": false,
		"cargo": roll_cargo(id), "day": day}
	return true


## The driver reached the pickup: off it goes.
func depart() -> void:
	if has_trip():
		trip["away"] = true
		trip["left"] = float(trip["total"])


## The driver could not go after all (dismissed, the pickup gone).
func cancel() -> void:
	trip = {}


## Game minutes pass on the road; true when the pickup is back.
func advance(minutes: float) -> bool:
	if not is_away():
		return false
	trip["left"] = maxf(float(trip["left"]) - minutes, 0.0)
	return float(trip["left"]) <= 0.0


## Ends the trip: {place, driver, cargo}; the place needs time to fill up.
func finish(day: int) -> Dictionary:
	if not has_trip():
		return {}
	var done: Dictionary = trip
	trip = {}
	var id: String = str(done["place"])
	visits[id] = get_visits(id) + 1
	trips_done += 1
	ready_day[id] = maxi(int(done.get("day", day)), day) + int(PLACES.get(id, {}).get("refill", 1))
	return {"place": id, "driver": str(done["driver"]), "cargo": PackedStringArray(done["cargo"])}


## A load that matches the place.
func roll_cargo(id: String) -> Array:
	var place: Dictionary = PLACES.get(id, {})
	if place.is_empty():
		return []
	var range_count: Array = place["count"]
	var count: int = _rng.randi_range(int(range_count[0]), int(range_count[1])) + extra_count
	var table: Array = (place["cargo"] as Array).duplicate()
	if improved.has(id):
		var project: Dictionary = RegionProjects.PROJECTS.get(id, {})
		count += int(project.get("extra_count", 0))
		table.append_array(project.get("extra_cargo", []))
	var total: int = 0
	for entry: Array in table:
		total += int(entry[1])
	var cargo: Array = []
	for _index: int in count:
		var pick: int = _rng.randi_range(1, total)
		for entry: Array in table:
			pick -= int(entry[1])
			if pick <= 0:
				cargo.append(str(entry[0]))
				break
	return cargo


func get_save_state() -> Dictionary:
	return {"known": known.keys(), "ready_day": ready_day.duplicate(), "visits": visits.duplicate(),
		"trip": trip.duplicate(true), "trips_done": trips_done}


func apply_save_state(state: Dictionary) -> void:
	var saved_known: Variant = state.get("known", [])
	if typeof(saved_known) == TYPE_ARRAY:
		for id: Variant in saved_known:
			if PLACES.has(str(id)):
				known[str(id)] = true
	ready_day = {}
	visits = {}
	for key: String in ["ready_day", "visits"]:
		var saved: Variant = state.get(key, {})
		if typeof(saved) != TYPE_DICTIONARY:
			continue
		for id: Variant in saved:
			if PLACES.has(str(id)):
				(ready_day if key == "ready_day" else visits)[str(id)] = maxi(0, int(saved[id]))
	trips_done = maxi(0, int(state.get("trips_done", 0)))
	trip = {}
	var saved_trip: Variant = state.get("trip", {})
	if typeof(saved_trip) == TYPE_DICTIONARY and PLACES.has(str(saved_trip.get("place", ""))) \
			and not str(saved_trip.get("driver", "")).is_empty():
		var cargo: Array = []
		var saved_cargo: Variant = saved_trip.get("cargo", [])
		if typeof(saved_cargo) == TYPE_ARRAY or typeof(saved_cargo) == TYPE_PACKED_STRING_ARRAY:
			for item_id: Variant in saved_cargo:
				cargo.append(str(item_id))
		var total: float = maxf(float(saved_trip.get("total", 60.0)), 1.0)
		trip = {"place": str(saved_trip["place"]), "driver": str(saved_trip["driver"]),
			"left": clampf(float(saved_trip.get("left", total)), 0.0, total), "total": total,
			"away": bool(saved_trip.get("away", false)), "cargo": cargo, "day": maxi(1, int(saved_trip.get("day", 1)))}
