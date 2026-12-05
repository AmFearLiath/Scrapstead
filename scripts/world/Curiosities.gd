class_name Curiosities
extends RefCounted
## Walt's curiosity cabinet (docs/curiosities.md): four collections of three
## rare finds. Each find comes from one source (stashes, digging, wrecks, a
## place on the map, the freight wagon, the trader); a source's chance grows
## with every miss. Full collections give a small lasting bonus.
## This is the bookkeeping; the scene spawns the finds and builds the cabinet.

## Collection id -> its three finds (in shelf order, bottom shelf first).
const SETS: Dictionary = {
	"walt": ["curio_pocket_watch", "curio_slide_rule", "curio_engraved_wrench"],
	"toys": ["curio_tin_robot", "curio_spinning_top", "curio_tin_truck"],
	"rail": ["curio_signal_lantern", "curio_ticket_punch", "curio_enamel_sign"],
	"valley": ["curio_cow_bell", "curio_miner_lamp", "curio_soapbox_trophy"],
}
const SET_ORDER: PackedStringArray = ["walt", "toys", "rail", "valley"]
## Find -> where it turns up.
const SOURCES: Dictionary = {
	"curio_pocket_watch": "dig", "curio_slide_rule": "stash", "curio_engraved_wrench": "wreck",
	"curio_tin_robot": "trader", "curio_spinning_top": "stash", "curio_tin_truck": "trip_town",
	"curio_signal_lantern": "rail", "curio_ticket_punch": "rail", "curio_enamel_sign": "trip_railway",
	"curio_cow_bell": "trip_farm", "curio_miner_lamp": "trip_industry", "curio_soapbox_trophy": "trip_town",
}
## Source -> [base chance, plus per miss].
const CHANCES: Dictionary = {
	"stash": [0.08, 0.04], "dig": [0.15, 0.05], "wreck": [0.1, 0.05], "rail": [0.35, 0.15],
	"trip_town": [0.3, 0.15], "trip_farm": [0.3, 0.15], "trip_industry": [0.3, 0.15],
	"trip_railway": [0.3, 0.15], "trader": [1.0, 0.0],
}
## Bonuses of full collections (docs/curiosities.md).
const WALT_WORK_FACTOR := 0.9
const TOYS_CAP_BONUS := 0.1
const RAIL_PRICE_FACTOR := 1.4
const VALLEY_EXTRA_CARGO := 2
## The trader asks this share of the find's value.
const TRADER_FACTOR := 1.2

signal set_completed(set_id: String)

## Finds standing in the cabinet.
var displayed: PackedStringArray = []
## Source -> misses since its last find.
var misses: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


static func is_curiosity(item_id: String) -> bool:
	return SOURCES.has(item_id)


static func get_set_of(item_id: String) -> String:
	for set_id: String in SET_ORDER:
		if (SETS[set_id] as Array).has(item_id):
			return set_id
	return ""


static func get_source(item_id: String) -> String:
	return str(SOURCES.get(item_id, ""))


## Finds of this source not yet in the cabinet and not lying around (`present`).
func get_missing(source: String, present: PackedStringArray = []) -> PackedStringArray:
	var missing: PackedStringArray = []
	for set_id: String in SET_ORDER:
		for item_id: String in SETS[set_id]:
			if str(SOURCES[item_id]) == source and not displayed.has(item_id) and not present.has(item_id):
				missing.append(item_id)
	return missing


func get_chance(source: String) -> float:
	var entry: Array = CHANCES.get(source, [0.0, 0.0])
	return minf(1.0, float(entry[0]) + float(entry[1]) * int(misses.get(source, 0)))


## A try at this source: returns the find's id or "". `roll` < 0 rolls itself.
func roll(source: String, present: PackedStringArray = [], roll_value: float = -1.0) -> String:
	var missing: PackedStringArray = get_missing(source, present)
	if missing.is_empty():
		return ""
	var value: float = roll_value if roll_value >= 0.0 else _rng.randf()
	if value >= get_chance(source):
		misses[source] = int(misses.get(source, 0)) + 1
		return ""
	misses.erase(source)
	return missing[_rng.randi_range(0, missing.size() - 1)]


## Puts a find in the cabinet. Returns false if it is no curiosity or already there.
func display(item_id: String) -> bool:
	if not is_curiosity(item_id) or displayed.has(item_id):
		return false
	displayed.append(item_id)
	var set_id: String = get_set_of(item_id)
	if is_set_done(set_id):
		set_completed.emit(set_id)
	return true


func is_set_done(set_id: String) -> bool:
	if not SETS.has(set_id):
		return false
	for item_id: String in SETS[set_id]:
		if not displayed.has(item_id):
			return false
	return true


func get_done_sets() -> PackedStringArray:
	var done: PackedStringArray = []
	for set_id: String in SET_ORDER:
		if is_set_done(set_id):
			done.append(set_id)
	return done


func is_complete() -> bool:
	return get_done_sets().size() == SET_ORDER.size()


func get_work_factor() -> float:
	return WALT_WORK_FACTOR if is_set_done("walt") else 1.0


func get_cap_bonus() -> float:
	return TOYS_CAP_BONUS if is_set_done("toys") else 0.0


func get_rail_price_factor() -> float:
	return RAIL_PRICE_FACTOR if is_set_done("rail") else RailSiding.PRICE_FACTOR


func get_extra_cargo() -> int:
	return VALLEY_EXTRA_CARGO if is_set_done("valley") else 0


func get_save_state() -> Dictionary:
	return {"displayed": Array(displayed), "misses": misses.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	displayed = PackedStringArray()
	for item_id: Variant in state.get("displayed", []):
		if is_curiosity(str(item_id)) and not displayed.has(str(item_id)):
			displayed.append(str(item_id))
	misses = {}
	var saved: Variant = state.get("misses", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for source: Variant in saved:
			if CHANCES.has(str(source)):
				misses[str(source)] = maxi(0, int(saved[source]))
