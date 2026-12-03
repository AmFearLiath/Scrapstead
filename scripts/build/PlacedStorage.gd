class_name PlacedStorage
extends Interactable
## A placed storage object - pallets, crate stack, barrels (docs/building-system.md):
## press E to put everything you carry away, or, with empty hands, to take as
## much as fits into the basket. Stored items stay real world objects in
## state "stored"; the storage only keeps their IDs.
##
## Machine buffer (docs/storage-supply.md): machines whose infeed is within
## SUPPLY_RADIUS take fitting pieces from it on their own, and the workers put
## pieces there that no machine can take right now.

## A piece went from the storage into a machine (presentation).
signal supplied(item: ScrapItem, machine: Node3D)

## Metres from the storage's middle to a machine's infeed.
const SUPPLY_RADIUS: float = 3.5
## One piece per storage every this many seconds.
const SUPPLY_SECONDS: float = 1.5

## Pieces it holds.
@export var capacity: int = 8

## Object ID -> ScrapItem of the scene and the player's interaction context
## (both set by the scene controller).
var objects: Dictionary = {}
var context: InteractionContext
## Placed objects of the yard (to find the machines in range); set by the scene.
var placed: PlacedObjects
## Callable(item_id) -> bool: pieces kept back (needed for an order).
var keep_item: Callable
var _stored: PackedStringArray = []
var _supply_timer: float = SUPPLY_SECONDS


func _ready() -> void:
	if object_id.is_empty():
		object_id = get_parent().name + "_storage"
	super()


## Usable from every side, not only from the front (feedback 29.11.):
## the interaction point is the middle of the storage.
func get_interaction_point() -> Vector3:
	return global_position


func get_stored_ids() -> PackedStringArray:
	return _stored


func get_free_space() -> int:
	return maxi(capacity - _stored.size(), 0)


## Machines that take pieces from this storage.
func get_supplied_machines() -> Array[Node3D]:
	return machines_near(placed, global_position)


## Processing machines (press, sorter, cable stripper) whose infeed lies within
## SUPPLY_RADIUS of `at` - also used by the build preview.
static func machines_near(placed_objects: PlacedObjects, at: Vector3) -> Array[Node3D]:
	var machines: Array[Node3D] = []
	if placed_objects == null:
		return machines
	for entry: Dictionary in placed_objects.get_entries():
		var node: Node3D = entry["node"]
		if not is_supplied_kind(node):
			continue
		var offset: Vector3 = node.get_port_position("in") - at
		offset.y = 0.0
		if offset.length() <= SUPPLY_RADIUS:
			machines.append(node)
	return machines


static func is_supplied_kind(node: Node) -> bool:
	return node is ScrapPress or node is SortingMachine or node is CableStripper or node is ShredderMachine


## Whether this machine should get this piece from a storage (same rules as
## the workers: no sorted piece back into a sorter, only cables to a stripper).
static func machine_wants(machine: Node3D, item: ScrapItem) -> bool:
	if machine == null or item == null or not machine.accepts_item_type(item.get_item_id()):
		return false
	if machine is SortingMachine and item.object_id.begins_with(SortingMachine.OBJECT_PREFIX):
		return false
	if machine is CableStripper and not (machine as CableStripper).strips(item.get_item_id()):
		return false
	return true


## A worker puts pieces in; returns the ones that fit.
func store_items(items: Array) -> Array[ScrapItem]:
	var stored: Array[ScrapItem] = []
	for value: Variant in items:
		var item: ScrapItem = value as ScrapItem
		if item == null or _stored.size() >= capacity:
			continue
		item.set_state(ScrapItem.State.STORED)
		_stored.append(item.object_id)
		stored.append(item)
	if not stored.is_empty():
		interaction_state_changed.emit(self)
	return stored


## A worker takes the pieces an order needs (up to `limit`).
func take_items(wanted: Callable, limit: int) -> Array[ScrapItem]:
	var taken: Array[ScrapItem] = []
	for object_id_value: String in _stored.duplicate():
		if taken.size() >= limit:
			break
		var item: ScrapItem = objects.get(object_id_value) as ScrapItem
		if item == null or not wanted.call(item.get_item_id()):
			continue
		item.set_state(ScrapItem.State.CARRIED)
		_stored.erase(object_id_value)
		taken.append(item)
	if not taken.is_empty():
		interaction_state_changed.emit(self)
	return taken


## Ids of the kinds of pieces inside (for the workers).
func holds_item(wanted: Callable) -> bool:
	for object_id_value: String in _stored:
		var item: ScrapItem = objects.get(object_id_value) as ScrapItem
		if item != null and wanted.call(item.get_item_id()):
			return true
	return false


func _process(delta: float) -> void:
	if _stored.is_empty() or placed == null:
		return
	_supply_timer -= delta
	if _supply_timer > 0.0:
		return
	_supply_timer = SUPPLY_SECONDS
	supply_once()


## Hands one piece to a machine in range that takes it now. Returns it or null.
func supply_once() -> ScrapItem:
	var machines: Array[Node3D] = get_supplied_machines()
	if machines.is_empty():
		return null
	for object_id_value: String in _stored:
		var item: ScrapItem = objects.get(object_id_value) as ScrapItem
		if item == null or (keep_item.is_valid() and bool(keep_item.call(item.get_item_id()))):
			continue
		for machine: Node3D in machines:
			if machine_wants(machine, item) and machine.can_accept(item.get_item_id()):
				_stored.erase(object_id_value)
				machine.accept_item(item, 0.6)
				supplied.emit(item, machine)
				interaction_state_changed.emit(self)
				return item
	return null


func get_action_key() -> String:
	return "ui.action.store" if _carrying_anything() else "ui.action.take_out"


func get_prompt_detail(_context: InteractionContext) -> String:
	var counts: Dictionary = {}
	for object_id_value: String in _stored:
		var item: ScrapItem = objects.get(object_id_value) as ScrapItem
		if item != null:
			counts[item.get_display_name()] = int(counts.get(item.get_display_name(), 0)) + 1
	var parts: PackedStringArray = []
	for item_name: String in counts:
		parts.append("%s ×%d" % [item_name, counts[item_name]])
	var detail: String = tr("ui.storage.detail").format({"used": _stored.size(), "capacity": capacity,
		"contents": ", ".join(parts) if not parts.is_empty() else tr("ui.storage.empty")})
	return detail + "
" + supply_line(get_supplied_machines())


## "Supplies: scrap press" or "No machine in range" (prompt and build preview).
static func supply_line(machines: Array[Node3D]) -> String:
	if machines.is_empty():
		return TranslationServer.translate("ui.storage.supplies_none").format(
			{"m": NumberFormat.decimal(SUPPLY_RADIUS, 1)})
	var names: PackedStringArray = []
	for machine: Node3D in machines:
		var key: String = _machine_name_key(machine)
		if not names.has(TranslationServer.translate(key)):
			names.append(TranslationServer.translate(key))
	return TranslationServer.translate("ui.storage.supplies").format({"machines": ", ".join(names)})


static func _machine_name_key(machine: Node3D) -> String:
	if machine is ScrapPress:
		return (machine as ScrapPress).profile.name_key
	if machine is CableStripper:
		return (machine as CableStripper).profile.name_key
	if machine is SortingMachine:
		return (machine as SortingMachine).profile.name_key
	if machine is ShredderMachine:
		return (machine as ShredderMachine).profile.name_key
	return ""



func check_requirements(context: InteractionContext) -> Dictionary:
	if context == null or context.inventory == null:
		return {"ok": false, "message_key": "ui.interaction.unavailable", "message_args": {}}
	if not context.inventory.is_empty():
		if _stored.size() >= capacity:
			return {"ok": false, "message_key": "ui.storage.full", "message_args": {}}
		return {"ok": true, "message_key": "", "message_args": {}}
	if _stored.is_empty():
		return {"ok": false, "message_key": "ui.storage.nothing_inside", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"])
	if not context.inventory.is_empty():
		var count: int = 0
		for entry: Dictionary in context.inventory.get_entries():
			if _stored.size() >= capacity:
				break
			var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
			if item == null:
				continue
			context.inventory.remove(item.object_id)
			item.set_state(ScrapItem.State.STORED)
			_stored.append(item.object_id)
			count += 1
		interaction_state_changed.emit(self)
		return make_result(true, "ui.storage.stored", {"count": count, "used": _stored.size(), "capacity": capacity})
	var taken: int = 0
	for object_id_value: String in _stored.duplicate():
		var item: ScrapItem = objects.get(object_id_value) as ScrapItem
		if item == null:
			_stored.erase(object_id_value)
			continue
		if not context.inventory.add(item.object_id, item.get_item_id()):
			break
		item.set_state(ScrapItem.State.CARRIED)
		_stored.erase(object_id_value)
		taken += 1
	interaction_state_changed.emit(self)
	if taken == 0:
		return make_result(false, "ui.inventory.full_short")
	return make_result(true, "ui.storage.taken", {"count": taken})


## Build mode: storage must be empty before it goes back into the shed.
func get_removal_problem() -> String:
	return "build.problem.storage_not_empty" if not _stored.is_empty() else ""


func get_placed_state() -> Dictionary:
	return {"stored": Array(_stored)}


## Restores the list; the items themselves are in state "stored" already
## (world_objects). Unknown or non-stored IDs are dropped.
func apply_placed_state(state: Dictionary) -> void:
	_stored = PackedStringArray()
	for value: Variant in state.get("stored", []):
		_stored.append(str(value))


## Called by the scene once all object states are restored.
func verify_contents() -> PackedStringArray:
	var notes: PackedStringArray = []
	for object_id_value: String in _stored.duplicate():
		var item: ScrapItem = objects.get(object_id_value) as ScrapItem
		if item == null or item.get_state() != ScrapItem.State.STORED:
			notes.append("stored item '%s' missing, dropped from %s" % [object_id_value, object_id])
			_stored.erase(object_id_value)
	return notes


func _carrying_anything() -> bool:
	return context != null and context.inventory != null and not context.inventory.is_empty()


func get_display_name() -> String:
	return tr(name_key)
