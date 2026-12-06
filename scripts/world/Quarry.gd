class_name Quarry
extends RefCounted
## The walkable gravel pit (docs/quarry.md, Phase 6 T7): the player drives out
## with the pickup, searches the gravel heaps, takes the three old machines
## apart piece by piece and drives home; everything found comes along onto
## the delivery pallet. This is the bookkeeping; QuarrySite builds the place
## and the scene drives the trip.

## Game minutes the drive takes each way.
const DRIVE_MINUTES := 40.0
## Hours of the day the pit can be visited (driving out after 18:00 is not offered).
const LAST_DEPARTURE_HOUR := 18.0
## The pit is left at this hour at the latest (the scene brings the player home).
const CLOSING_HOUR := 20.5
## Days until a searched heap has new scrap.
const HEAP_REFILL_DAYS := 2
const HEAP_SECONDS := 2.0
const PART_SECONDS := 3.0
## Heaps in the pit: id -> [local position, yaw].
const HEAPS: Dictionary = {
	"heap_0": [Vector3(5.5, 0.0, -8.0), 0.3],
	"heap_1": [Vector3(-7.5, 0.0, -11.0), 1.4],
	"heap_2": [Vector3(12.5, 0.0, 3.5), 2.2],
	"heap_3": [Vector3(-11.5, 0.0, 1.5), 0.9],
	"heap_4": [Vector3(1.5, 0.0, 6.5), 2.8],
}
const HEAP_ORDER: PackedStringArray = ["heap_0", "heap_1", "heap_2", "heap_3", "heap_4"]
## What a heap gives: [item id, weight]; 3-4 pieces per search (balance T8:
## a visit for the heaps alone is worth about one late-game play minute each).
const HEAP_LOOT: Array = [["scrap_rusted_bolt", 2], ["bulk_metal_beam", 5], ["mat_shredded_steel", 3],
	["scrap_copper_pipe", 2], ["scrap_wire_coil", 2], ["sealed_crate", 1], ["car_battery", 1]]
const HEAP_COUNT := Vector2i(3, 4)
## The old machines: id -> {model, at, yaw, parts: [[group, [items]]], remains}.
## Parts come off in order; the remains stay in the pit for good.
const MACHINES: Dictionary = {
	"excavator": {"model": "res://assets/models/quarry_excavator.glb", "at": Vector3(9.0, 0.0, -4.0), "yaw": -0.6,
		"size": Vector3(2.8, 2.6, 6.6),
		"parts": [["Bucket", ["mat_shredded_steel", "mat_shredded_steel", "mat_shredded_steel", "bulk_metal_beam"]],
			["Arm", ["bulk_metal_beam", "bulk_metal_beam"]],
			["Boom", ["bulk_metal_beam", "bulk_metal_beam", "scrap_rusted_bolt", "scrap_rusted_bolt"]],
			["Cab", ["scrap_wire_coil", "scrap_wire_coil", "car_battery", "mat_electronic_parts"]],
			["Body", ["bulk_metal_beam", "bulk_metal_beam", "bulk_metal_beam", "mat_shredded_steel",
				"mat_shredded_steel"]]]},
	"sieve": {"model": "res://assets/models/quarry_sieve.glb", "at": Vector3(-5.5, 0.0, -5.5), "yaw": 0.25,
		"size": Vector3(2.6, 3.4, 3.0),
		"parts": [["Hopper", ["mat_shredded_steel", "mat_shredded_steel", "mat_shredded_steel", "bulk_metal_beam"]],
			["Screen", ["bulk_metal_beam", "bulk_metal_beam", "mat_shredded_steel"]],
			["Conveyor", ["bulk_metal_beam", "bulk_metal_beam", "scrap_rusted_bolt", "scrap_rusted_bolt",
				"scrap_rusted_bolt", "scrap_wire_coil"]],
			["Motor", ["scrap_copper_pipe", "scrap_copper_pipe", "scrap_wire_coil", "scrap_wire_coil",
				"mat_electronic_parts", "mat_electronic_parts"]]]},
	"dumper": {"model": "res://assets/models/quarry_dumper.glb", "at": Vector3(-10.5, 0.0, 8.0), "yaw": -2.4,
		"size": Vector3(2.3, 2.0, 4.4),
		"parts": [["Bed", ["bulk_metal_beam", "bulk_metal_beam", "mat_shredded_steel", "mat_shredded_steel"]],
			["Cab", ["scrap_rusted_bolt", "scrap_rusted_bolt", "scrap_wire_coil", "bulk_metal_beam"]],
			["Engine", ["car_battery", "scrap_copper_pipe", "scrap_copper_pipe", "mat_electronic_parts",
				"mat_shredded_steel"]],
			["Wheels", ["scrap_alu_rim", "scrap_alu_rim", "scrap_alu_rim", "scrap_alu_rim"]]]},
}
const MACHINE_ORDER: PackedStringArray = ["excavator", "sieve", "dumper"]

## heap id -> first day it has scrap again (missing = has scrap).
var heap_ready: Dictionary = {}
## machine id -> parts taken off.
var parts_taken: Dictionary = {}
var visits: int = 0
## Pieces taken off the machines in all.
var salvaged: int = 0
## Whether the player is in the pit right now (scene state; saved so a save
## made in the pit loads at the pickup in the yard).
var inside: bool = false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func set_seed(value: int) -> void:
	_rng.seed = value


## "" = the trip is possible; else a localization key why not.
static func check_trip(known: bool, owns_pickup: bool, pickup_busy: bool, hour: float) -> String:
	if not owns_pickup:
		return "ui.region.no_pickup"
	if not known:
		return "ui.quarry.unknown"
	if pickup_busy:
		return "ui.quarry.pickup_busy"
	if hour >= LAST_DEPARTURE_HOUR or hour < 6.0:
		return "ui.quarry.too_late"
	return ""


func heap_has_scrap(heap: String, day: int) -> bool:
	return day >= int(heap_ready.get(heap, 0))


func get_heap_ready_day(heap: String) -> int:
	return int(heap_ready.get(heap, 0))


## Searches a heap: returns the item ids found (empty if it has none yet).
func search_heap(heap: String, day: int) -> PackedStringArray:
	if not HEAPS.has(heap) or not heap_has_scrap(heap, day):
		return PackedStringArray()
	heap_ready[heap] = day + HEAP_REFILL_DAYS
	var found := PackedStringArray()
	for _index: int in _rng.randi_range(HEAP_COUNT.x, HEAP_COUNT.y):
		found.append(_pick(HEAP_LOOT))
	return found


func count_ready_heaps(day: int) -> int:
	var ready: int = 0
	for heap: String in HEAP_ORDER:
		if heap_has_scrap(heap, day):
			ready += 1
	return ready


static func part_count(machine: String) -> int:
	return (MACHINES.get(machine, {}).get("parts", []) as Array).size()


func get_parts_taken(machine: String) -> int:
	return clampi(int(parts_taken.get(machine, 0)), 0, part_count(machine))


func is_stripped(machine: String) -> bool:
	return get_parts_taken(machine) >= part_count(machine)


## The next part's group name ("" once stripped).
func next_part(machine: String) -> String:
	if is_stripped(machine):
		return ""
	return str(MACHINES[machine]["parts"][get_parts_taken(machine)][0])


func next_items(machine: String) -> PackedStringArray:
	if is_stripped(machine):
		return PackedStringArray()
	return PackedStringArray(MACHINES[machine]["parts"][get_parts_taken(machine)][1])


## Takes the next part off: returns its items.
func take_part(machine: String) -> PackedStringArray:
	var items: PackedStringArray = next_items(machine)
	if items.is_empty():
		return items
	parts_taken[machine] = get_parts_taken(machine) + 1
	salvaged += 1
	return items


## Group names already taken off a machine (hidden on the model).
func removed_groups(machine: String) -> PackedStringArray:
	var groups := PackedStringArray()
	var parts: Array = MACHINES.get(machine, {}).get("parts", [])
	for index: int in mini(get_parts_taken(machine), parts.size()):
		groups.append(str(parts[index][0]))
	return groups


func parts_left_total() -> int:
	var left: int = 0
	for machine: String in MACHINE_ORDER:
		left += part_count(machine) - get_parts_taken(machine)
	return left


func _pick(table: Array) -> String:
	var total: int = 0
	for entry: Array in table:
		total += int(entry[1])
	var roll: int = _rng.randi_range(1, maxi(total, 1))
	for entry: Array in table:
		roll -= int(entry[1])
		if roll <= 0:
			return str(entry[0])
	return str(table[0][0])


func get_save_state() -> Dictionary:
	return {"heap_ready": heap_ready.duplicate(), "parts_taken": parts_taken.duplicate(), "visits": visits,
		"salvaged": salvaged, "inside": inside}


func apply_save_state(state: Dictionary) -> void:
	heap_ready = {}
	var heaps: Variant = state.get("heap_ready", {})
	if typeof(heaps) == TYPE_DICTIONARY:
		for heap: Variant in heaps:
			if HEAPS.has(str(heap)):
				heap_ready[str(heap)] = maxi(0, int(heaps[heap]))
	parts_taken = {}
	var parts: Variant = state.get("parts_taken", {})
	if typeof(parts) == TYPE_DICTIONARY:
		for machine: Variant in parts:
			if MACHINES.has(str(machine)):
				parts_taken[str(machine)] = clampi(int(parts[machine]), 0, part_count(str(machine)))
	visits = maxi(0, int(state.get("visits", 0)))
	salvaged = maxi(0, int(state.get("salvaged", 0)))
	inside = bool(state.get("inside", false))
