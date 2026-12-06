extends Node
## Persistence service (autoload "SaveService").
##
## Sole owner of file I/O. Reads and writes the versioned JSON save game and the
## separate settings file in the Godot user data directory. It validates the
## save schema but makes no gameplay decisions, loads no scenes and never calls
## GameSession back (see docs/p0-system-integration.md, section 4.2).
##
## All public methods return structured result dictionaries:
## { "ok": bool, "error": ErrorCode, "message_key": String, "data": Dictionary }

## Current save schema version. Other versions are rejected, never silently
## migrated. Version 1 was the P0 schema; version 2 adds wallet, inventory and
## upgrades (P1), version 3 story and Scrappy (P2), version 4 the neighbors'
## scrap deliveries, version 5 the first employee (P3a), version 6 the first
## machine (P3b), version 7 the build system (placed objects).
const SAVE_VERSION: int = 7
## Oldest version that can be migrated explicitly (see _migrate()).
const OLDEST_MIGRATABLE_VERSION: int = 2
## File of the first slot (the only one before Phase 6, so older games stay).
const SAVE_FILE_NAME: String = "slot_0.json"
## Save slots (Phase 6, T6; docs/settings-and-saves.md): slot_0 .. slot_2.
const SLOT_COUNT: int = 3
const SETTINGS_FILE_NAME: String = "settings.json"
const DEFAULT_SAVE_DIRECTORY: String = "user://saves"
const DEFAULT_SETTINGS_DIRECTORY: String = "user://"

enum ErrorCode {
	NONE,
	NOT_FOUND,
	READ_FAILED,
	CORRUPT,
	UNSUPPORTED_VERSION,
	INVALID_DATA,
	WRITE_FAILED,
}

const _MESSAGE_KEYS: Dictionary = {
	ErrorCode.NONE: "ui.save.ok",
	ErrorCode.NOT_FOUND: "ui.save.error.not_found",
	ErrorCode.READ_FAILED: "ui.save.error.read_failed",
	ErrorCode.CORRUPT: "ui.save.error.corrupt",
	ErrorCode.UNSUPPORTED_VERSION: "ui.save.error.unsupported_version",
	ErrorCode.INVALID_DATA: "ui.save.error.invalid_data",
	ErrorCode.WRITE_FAILED: "ui.save.error.write_failed",
}

## Directory of the save slot. Only changed by automated tests.
var save_directory: String = DEFAULT_SAVE_DIRECTORY
## Directory of the settings file. Only changed by automated tests.
var settings_directory: String = DEFAULT_SETTINGS_DIRECTORY
## Slot that load_game, save_game and delete_save use; GameSession picks it.
var active_slot: int = 0


## Returns true only if a save file exists, parses and validates for this version.
func has_valid_save() -> bool:
	return load_game()["ok"]


## Reads, parses and validates the save game of the active slot.
func load_game() -> Dictionary:
	return _load_path(get_save_path())


## Makes `slot` the one loading and saving use (clamped to the slots there are).
func set_active_slot(slot: int) -> void:
	active_slot = clampi(slot, 0, SLOT_COUNT - 1)


func get_slot_path(slot: int) -> String:
	return save_directory.path_join("slot_%d.json" % clampi(slot, 0, SLOT_COUNT - 1))


## What the menu shows about a slot: {"slot", "state": "empty" | "ok" |
## "broken", "message_key", "summary"}. The summary is the scene's short
## description (day, money, level, season) plus "saved_at" (Unix time).
func get_slot_info(slot: int) -> Dictionary:
	var path: String = get_slot_path(slot)
	var result: Dictionary = _load_path(path)
	var info: Dictionary = {"slot": clampi(slot, 0, SLOT_COUNT - 1), "state": "ok",
		"message_key": result["message_key"], "summary": {}}
	if result["ok"]:
		var summary: Variant = result["data"].get("summary", {})
		info["summary"] = (summary as Dictionary).duplicate() if typeof(summary) == TYPE_DICTIONARY else {}
		if not _is_number(info["summary"].get("saved_at")):
			info["summary"]["saved_at"] = float(FileAccess.get_modified_time(path))
	elif result["error"] == ErrorCode.NOT_FOUND:
		info["state"] = "empty"
	else:
		info["state"] = "broken"
	return info


func list_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for slot: int in SLOT_COUNT:
		slots.append(get_slot_info(slot))
	return slots


## The slot with the most recently saved valid game, -1 when none can be loaded.
func get_newest_slot() -> int:
	var newest: int = -1
	var newest_time: float = -1.0
	for info: Dictionary in list_slots():
		var saved_at: float = float(info["summary"].get("saved_at", 0.0))
		if info["state"] == "ok" and saved_at > newest_time:
			newest = int(info["slot"])
			newest_time = saved_at
	return newest


## Removes the save of a slot for good (the menu asks the player first).
func delete_slot(slot: int) -> void:
	var path: String = get_slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _load_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _result(ErrorCode.NOT_FOUND)
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty() and FileAccess.get_open_error() != OK:
		return _result(ErrorCode.READ_FAILED)
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return _result(ErrorCode.CORRUPT)
	var data: Dictionary = _migrate(json.data)
	var version_error: ErrorCode = _check_version(data)
	if version_error != ErrorCode.NONE:
		return _result(version_error)
	if not validate_save_data(data):
		return _result(ErrorCode.INVALID_DATA)
	return _result(ErrorCode.NONE, _normalize(data))


## Validates and writes the given save data. Writes to a temporary file first
## and replaces the previous save only after a complete write.
func save_game(data: Dictionary) -> Dictionary:
	if int(data.get("save_version", -1)) != SAVE_VERSION or not validate_save_data(data):
		return _result(ErrorCode.INVALID_DATA)
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(save_directory)
	if dir_error != OK and not DirAccess.dir_exists_absolute(save_directory):
		return _result(ErrorCode.WRITE_FAILED)
	var final_path: String = get_save_path()
	var temp_path: String = final_path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return _result(ErrorCode.WRITE_FAILED)
	var stored: bool = file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not stored:
		DirAccess.remove_absolute(temp_path)
		return _result(ErrorCode.WRITE_FAILED)
	if FileAccess.file_exists(final_path) and DirAccess.remove_absolute(final_path) != OK:
		DirAccess.remove_absolute(temp_path)
		return _result(ErrorCode.WRITE_FAILED)
	if DirAccess.rename_absolute(temp_path, final_path) != OK:
		return _result(ErrorCode.WRITE_FAILED)
	return _result(ErrorCode.NONE)


## Schema check for required fields and basic types. Gameplay consistency
## (e.g. whether an object ID exists in a scene) is not judged here.
func validate_save_data(data: Dictionary) -> bool:
	if typeof(data.get("scene_id")) != TYPE_STRING or String(data["scene_id"]).is_empty():
		return false
	if typeof(data.get("player")) != TYPE_DICTIONARY:
		return false
	var player: Dictionary = data["player"]
	if player.has("position") and not _is_vector3_array(player["position"]):
		return false
	if player.has("facing") and not _is_number(player["facing"]):
		return false
	if typeof(data.get("world_objects")) != TYPE_DICTIONARY:
		return false
	if data.has("summary") and typeof(data["summary"]) != TYPE_DICTIONARY:
		return false
	for object_id: Variant in data["world_objects"]:
		if typeof(object_id) != TYPE_STRING or typeof(data["world_objects"][object_id]) != TYPE_DICTIONARY:
			return false
	if typeof(data.get("wallet")) != TYPE_DICTIONARY:
		return false
	var wallet: Dictionary = data["wallet"]
	if wallet.has("balance") and (not _is_number(wallet["balance"]) or float(wallet["balance"]) < 0.0):
		return false
	if wallet.has("sequence") and (not _is_number(wallet["sequence"]) or float(wallet["sequence"]) < 0.0):
		return false
	if wallet.has("ledger") and typeof(wallet["ledger"]) != TYPE_ARRAY:
		return false
	if not _is_string_array(data.get("inventory")) or not _is_string_array(data.get("upgrades")):
		return false
	if typeof(data.get("story")) != TYPE_DICTIONARY or typeof(data.get("scrappy")) != TYPE_DICTIONARY:
		return false
	var story: Dictionary = data["story"]
	for key: String in ["flags", "key_items", "spoken_once"]:
		if not _is_string_array(story.get(key, [])):
			return false
	var scrappy: Dictionary = data["scrappy"]
	if scrappy.has("position") and not _is_vector3_array(scrappy["position"]):
		return false
	if typeof(data.get("deliveries")) != TYPE_DICTIONARY:
		return false
	var deliveries: Dictionary = data["deliveries"]
	for key: String in ["timer", "next_entry", "counter"]:
		if deliveries.has(key) and not _is_number(deliveries[key]):
			return false
	if deliveries.has("items"):
		if typeof(deliveries["items"]) != TYPE_ARRAY:
			return false
		for entry: Variant in deliveries["items"]:
			if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("id")) != TYPE_STRING \
					or typeof(entry.get("item")) != TYPE_STRING:
				return false
	if data.has("orders") and not _is_valid_orders(data["orders"]):
		return false
	if data.has("employee2") and not _is_valid_employee(data["employee2"]):
		return false
	if data.has("business") and not _is_valid_business(data["business"]):
		return false
	return _is_valid_employee(data.get("employee")) and _is_valid_placed(data.get("placed"))


## Optional business block (docs/business-levels.md): {level, earned, bales, orders, hinted}, all numbers.
func _is_valid_business(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	for key: String in ["level", "hinted", "earned", "bales", "orders", "intake", "searches", "dismantled"]:
		if value.has(key) and not _is_number(value[key]):
			return false
	return true


## Optional neighbor orders block: {"offered": [String], "active": [{id, delivered, remaining_seconds}], "completed": {id: int}, "cooldowns": {id: float}, "offer_timer": float}.
func _is_valid_orders(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var orders: Dictionary = value
	if orders.has("offered") and not _is_string_array(orders["offered"]):
		return false
	if orders.has("offer_timer") and not _is_number(orders["offer_timer"]):
		return false
	if orders.has("active"):
		if typeof(orders["active"]) != TYPE_ARRAY:
			return false
		for entry: Variant in orders["active"]:
			if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("id")) != TYPE_STRING:
				return false
			if entry.has("remaining_seconds") and not _is_number(entry["remaining_seconds"]):
				return false
			if entry.has("delivered") and typeof(entry["delivered"]) != TYPE_DICTIONARY:
				return false
	for dict_key: String in ["completed", "cooldowns"]:
		if orders.has(dict_key):
			if typeof(orders[dict_key]) != TYPE_DICTIONARY:
				return false
			for val: Variant in orders[dict_key].values():
				if not _is_number(val):
					return false
	return true


## Placed objects: {"counter", "objects": [{uid, def, cell: [x, y], rot, state}], "stored": {id: count}}.
func _is_valid_placed(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var placed: Dictionary = value
	if placed.has("counter") and not _is_number(placed["counter"]):
		return false
	if placed.has("objects"):
		if typeof(placed["objects"]) != TYPE_ARRAY:
			return false
		for entry: Variant in placed["objects"]:
			if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("uid")) != TYPE_STRING \
					or typeof(entry.get("def")) != TYPE_STRING or not _is_number(entry.get("rot", 0)):
				return false
			var cell: Variant = entry.get("cell")
			if typeof(cell) != TYPE_ARRAY or cell.size() != 2 or not _is_number(cell[0]) or not _is_number(cell[1]):
				return false
			if entry.has("state") and typeof(entry["state"]) != TYPE_DICTIONARY:
				return false
			if entry.has("state") and not _is_valid_machines({"m": entry["state"]}):
				return false
	if placed.has("stored"):
		if typeof(placed["stored"]) != TYPE_DICTIONARY:
			return false
		for count: Variant in placed["stored"].values():
			if not _is_number(count):
				return false
	# Conveyor links between machines: [{"id", "from", "to"}] (docs/machine-links.md).
	if placed.has("links"):
		if typeof(placed["links"]) != TYPE_ARRAY:
			return false
		for entry: Variant in placed["links"]:
			if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("from")) != TYPE_STRING 					or typeof(entry.get("to")) != TYPE_STRING or not _is_number(entry.get("id", 0)):
				return false
	return true


## Machines by ID: {"on": bool, "timer", "heap_taken", "counter": numbers, "items": [{id, item, slot}]}.
func _is_valid_machines(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	for machine_id: Variant in value:
		var machine: Variant = value[machine_id]
		if typeof(machine_id) != TYPE_STRING or typeof(machine) != TYPE_DICTIONARY:
			return false
		for key: String in ["timer", "heap_taken", "heap_stock", "refill_timer", "counter"]:
			if machine.has(key) and not _is_number(machine[key]):
				return false
		if machine.has("on") and typeof(machine["on"]) != TYPE_BOOL:
			return false
		if machine.has("hopper"):
			if typeof(machine["hopper"]) != TYPE_ARRAY:
				return false
			for item_id: Variant in machine["hopper"]:
				if typeof(item_id) != TYPE_STRING:
					return false
		if machine.has("items"):
			if typeof(machine["items"]) != TYPE_ARRAY:
				return false
			for entry: Variant in machine["items"]:
				if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("id")) != TYPE_STRING \
						or typeof(entry.get("item")) != TYPE_STRING:
					return false
	return true


func _is_valid_employee(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var employee: Dictionary = value
	if employee.has("presence") and typeof(employee["presence"]) != TYPE_STRING:
		return false
	if employee.has("position") and not _is_vector3_array(employee["position"]):
		return false
	if employee.has("carrying") and not _is_string_array(employee["carrying"]):
		return false
	for key: String in ["seen", "yaw"]:
		if employee.has(key) and not _is_number(employee[key]):
			return false
	if employee.has("stats"):
		if typeof(employee["stats"]) != TYPE_DICTIONARY:
			return false
		for stat: Variant in employee["stats"].values():
			if not _is_number(stat):
				return false
	return true


## Absolute path of the active save slot.
func get_save_path() -> String:
	return get_slot_path(active_slot)


## Removes the save of the active slot. Used by automated tests only.
func delete_save() -> void:
	if FileAccess.file_exists(get_save_path()):
		DirAccess.remove_absolute(get_save_path())


## Loads the player settings. Missing or broken files yield an empty dictionary.
func load_settings() -> Dictionary:
	var path: String = settings_directory.path_join(SETTINGS_FILE_NAME)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveService: settings file is unreadable and will be ignored.")
		return {}
	return parsed


## Persists the player settings.
func save_settings(settings: Dictionary) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(settings_directory)
	var file := FileAccess.open(settings_directory.path_join(SETTINGS_FILE_NAME), FileAccess.WRITE)
	if file == null:
		return _result(ErrorCode.WRITE_FAILED)
	file.store_string(JSON.stringify(settings, "\t"))
	file.close()
	return _result(ErrorCode.NONE)


## Localization key describing an error code.
func get_message_key(code: ErrorCode) -> String:
	return _MESSAGE_KEYS.get(code, "ui.save.error.invalid_data")


func _check_version(data: Dictionary) -> ErrorCode:
	if not _is_number(data.get("save_version")):
		return ErrorCode.INVALID_DATA
	if int(data["save_version"]) != SAVE_VERSION:
		return ErrorCode.UNSUPPORTED_VERSION
	return ErrorCode.NONE


## JSON numbers arrive as floats; whole-number fields are converted back.
func _normalize(data: Dictionary) -> Dictionary:
	var normalized: Dictionary = data.duplicate(true)
	normalized["save_version"] = int(normalized["save_version"])
	var wallet: Dictionary = normalized["wallet"]
	for key: String in ["balance", "sequence"]:
		if wallet.has(key):
			wallet[key] = int(wallet[key])
	return normalized


func _result(code: ErrorCode, data: Dictionary = {}) -> Dictionary:
	return {
		"ok": code == ErrorCode.NONE,
		"error": code,
		"message_key": get_message_key(code),
		"data": data,
	}


func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT


func _is_vector3_array(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY or value.size() != 3:
		return false
	for component: Variant in value:
		if not _is_number(component):
			return false
	return true


func _is_string_array(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY:
		return false
	for entry: Variant in value:
		if typeof(entry) != TYPE_STRING:
			return false
	return true


## Explicit, documented migrations. Each step upgrades exactly one version;
## unknown or too old versions are left untouched and rejected later.
func _migrate(data: Dictionary) -> Dictionary:
	if not _is_number(data.get("save_version")):
		return data
	var migrated: Dictionary = data.duplicate(true)
	if int(migrated["save_version"]) == 2:
		# v2 -> v3 (P2): story progress and Scrappy did not exist yet.
		migrated["story"] = {"flags": [], "key_items": [], "spoken_once": []}
		migrated["scrappy"] = {"state": "dormant", "follow": true}
		migrated["save_version"] = 3
	if int(migrated["save_version"]) == 3:
		# v3 -> v4: no deliveries had arrived yet.
		migrated["deliveries"] = {}
		migrated["save_version"] = 4
	if int(migrated["save_version"]) == 4:
		# v4 -> v5 (P3a): nobody had been hired yet.
		migrated["employee"] = {}
		migrated["save_version"] = 5
	if int(migrated["save_version"]) == 5:
		# v5 -> v6 (P3b): no machine had been bought yet.
		migrated["machines"] = {}
		migrated["save_version"] = 6
	if int(migrated["save_version"]) == 6:
		# v6 -> v7 (build system): a bought magnetic collector becomes a placed
		# object on its former pad; everything else was not placeable yet.
		var objects: Array = []
		if _is_string_array(migrated.get("upgrades")) and migrated["upgrades"].has("machine_magnet_collector"):
			var machines: Variant = migrated.get("machines", {})
			var state: Variant = machines.get("magnet_collector", {}) if typeof(machines) == TYPE_DICTIONARY else {}
			objects.append({"uid": "placed_1", "def": "magnet_collector", "cell": [69, -27], "rot": 0,
				"state": state if typeof(state) == TYPE_DICTIONARY else {}})
		migrated["placed"] = {"counter": objects.size(), "objects": objects, "stored": {}}
		migrated.erase("machines")
		migrated["save_version"] = 7
	return migrated
