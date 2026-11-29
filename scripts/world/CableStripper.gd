class_name CableStripper
extends Node3D
## The cable stripper (docs/cable-stripper.md): cables and wire go in, bright
## copper comes out - worth more than as part of a copper bale. Other copper
## pieces (pipes, electronics) only pass through, so the stripper can sit
## between the sorter's copper chute and a copper press. One piece per cycle.
##
## Machine port interface (docs/machine-links.md): inputs can_accept(item_id),
## accept_item(item, delay); outputs get_output_items(), holds_output(item).

signal status_changed(status: String)
## A piece went into the hopper (presentation: clank).
signal piece_fed(item_id: String)
## A piece came out on the tray; `stripped` when it became bright copper.
signal piece_done(item: ScrapItem, stripped: bool)
signal item_spawned(item: ScrapItem)
signal item_removed(object_id: String)

const OBJECT_PREFIX := "stripper_"
const STATUS_WORKING := "working"
const STATUS_OFF := "off"
const STATUS_WAITING := "waiting"
const STATUS_TRAY_FULL := "tray_full"
const TRAY_RADIUS := 0.8

@export var profile: StripperProfile
@export var item_catalog: ItemCatalog
@export var item_scene: PackedScene
## Output tray; its Marker3D children are the slots.
@export var tray: Node3D
## Where pieces enter (conveyor end).
@export var hopper_point: Node3D

var _objects: Dictionary = {}
var _switched_on: bool = true
var _timer: float = 0.0
var _hopper: Array[String] = []
var _incoming: Array[Dictionary] = []
var _counter: int = 0
var _status: String = ""
var _live: Array[Dictionary] = []
var _installed: bool = false
var _prefix: String = OBJECT_PREFIX
var _stats: Dictionary = {"stripped": 0, "passed": 0}


func setup(objects: Dictionary, uid: String = "") -> void:
	_objects = objects
	if not uid.is_empty():
		_prefix = "%s%s_" % [OBJECT_PREFIX, uid]
		for node: Node in find_children("*", "Interactable", true, false):
			if not node is ScrapItem:
				(node as Interactable).object_id += "_" + uid
	_timer = get_cycle_seconds()
	_installed = true
	_update_status()


func is_installed() -> bool:
	return _installed and profile != null


## Time factor from a workshop in range (docs/yard-buildings.md); 1 = normal.
var speed_factor: float = 1.0


func get_cycle_seconds() -> float:
	return (profile.cycle_seconds if profile != null else 1.0) * speed_factor


func is_switched_on() -> bool:
	return _switched_on


func toggle() -> bool:
	_switched_on = not _switched_on
	_update_status()
	return _switched_on


func get_hopper_count() -> int:
	return _hopper.size() + _incoming.size()


func get_tray_count() -> int:
	return _items_on_tray().size()


func get_stats() -> Dictionary:
	return _stats.duplicate()


func get_cycle_progress() -> float:
	if _status != STATUS_WORKING:
		return 0.0
	return clampf(1.0 - _timer / get_cycle_seconds(), 0.0, 1.0)


func get_status() -> String:
	if not is_installed():
		return ""
	if not _switched_on:
		return STATUS_OFF
	if get_tray_count() >= profile.tray_capacity:
		return STATUS_TRAY_FULL
	if _hopper.is_empty():
		return STATUS_WAITING
	return STATUS_WORKING


# --- Machine ports -----------------------------------------------------------------

func get_port_position(kind: String) -> Vector3:
	if kind == "in" and hopper_point != null:
		return hopper_point.global_position
	return tray.global_position if tray != null else global_position


func accepts_item_type(item_id: String) -> bool:
	return profile != null and profile.accepts(item_id)


## Whether it is a piece it actually strips (workers bring those first).
func strips(item_id: String) -> bool:
	return profile != null and profile.strip_items.has(item_id)


func get_output_item_ids(_channel: String = "") -> PackedStringArray:
	if profile == null:
		return PackedStringArray()
	var ids: PackedStringArray = [profile.output_item]
	ids.append_array(profile.pass_items)
	return ids


func can_accept(item_id: String) -> bool:
	return is_installed() and accepts_item_type(item_id) and get_hopper_count() < profile.hopper_capacity


func accept_item(item: ScrapItem, delay: float = 0.0) -> bool:
	if item == null or not can_accept(item.get_item_id()):
		return false
	item.set_state(ScrapItem.State.PROCESSED)
	if delay > 0.0:
		_incoming.append({"item": item.get_item_id(), "left": delay})
		return true
	_hopper.append(item.get_item_id())
	piece_fed.emit(item.get_item_id())
	_update_status()
	return true


func get_output_items(_channel: String = "") -> Array[ScrapItem]:
	return _items_on_tray()


## Only the bright copper on the tray (workers sell it; pass-through pieces
## can go on by belt).
func get_stripped_items() -> Array[ScrapItem]:
	var items: Array[ScrapItem] = []
	for item: ScrapItem in _items_on_tray():
		if item.get_item_id() == profile.output_item:
			items.append(item)
	return items


## What a belt may take on: only the pass-through pieces. The bright copper
## waits on the tray for the workers, so it never counts as a backed-up belt.
func get_link_items(_channel: String = "") -> Array[ScrapItem]:
	var items: Array[ScrapItem] = []
	for item: ScrapItem in _items_on_tray():
		if item.get_item_id() != profile.output_item:
			items.append(item)
	return items


func holds_output(item: ScrapItem) -> bool:
	return _items_on_tray().has(item)


func feed_from_inventory(inventory: CarryInventory) -> int:
	var fed: int = 0
	for entry: Dictionary in inventory.get_entries():
		var item: ScrapItem = _objects.get(entry["object_id"]) as ScrapItem
		if item == null or not can_accept(item.get_item_id()):
			continue
		if not inventory.remove(item.object_id):
			continue
		_hopper.append(item.get_item_id())
		item.set_state(ScrapItem.State.PROCESSED)
		piece_fed.emit(item.get_item_id())
		fed += 1
	_update_status()
	return fed


# --- Build mode (PlacedObjects) ---------------------------------------------------

func get_placed_state() -> Dictionary:
	return get_save_state()


func apply_placed_state(state: Dictionary) -> void:
	apply_save_state(state)


func on_relocated(_old_transform: Transform3D, _new_transform: Transform3D) -> void:
	_update_status()


func get_removal_problem() -> String:
	if get_tray_count() > 0 or get_hopper_count() > 0:
		return "build.problem.stripper_not_empty"
	return ""


# --- Process -----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_installed():
		return
	_advance_incoming(delta)
	_update_status()
	if _status != STATUS_WORKING:
		_timer = get_cycle_seconds()
		return
	_timer -= delta
	if _timer <= 0.0:
		strip_once()
		_timer = get_cycle_seconds()


## Finishes one cycle now: the oldest piece comes out on the tray.
func strip_once() -> ScrapItem:
	if not is_installed() or _hopper.is_empty() or get_tray_count() >= profile.tray_capacity:
		return null
	var input_id: String = _hopper.pop_front()
	var output_id: String = profile.result_for(input_id)
	if output_id.is_empty():
		_update_status()
		return null
	_counter += 1
	var item: ScrapItem = _spawn("%s%d" % [_prefix, _counter], output_id, _free_slot())
	var stripped: bool = output_id != input_id
	_stats["stripped" if stripped else "passed"] += 1
	if item != null:
		item.reveal()
		piece_done.emit(item, stripped)
	_update_status()
	return item


func get_save_state() -> Dictionary:
	var items: Array = []
	for entry: Dictionary in _live:
		items.append({"id": entry["id"], "item": entry["item"], "slot": entry["slot"]})
	var hopper: Array = Array(_hopper)
	for entry: Dictionary in _incoming:
		hopper.append(str(entry["item"]))
	return {"on": _switched_on, "timer": snappedf(_timer, 0.01), "hopper": hopper, "counter": _counter,
		"items": items}


func apply_save_state(state: Dictionary) -> void:
	_switched_on = bool(state.get("on", true))
	_timer = float(state.get("timer", get_cycle_seconds()))
	_counter = int(state.get("counter", 0))
	_hopper.clear()
	for item_id: Variant in state.get("hopper", []):
		if profile != null and profile.accepts(str(item_id)) and _hopper.size() < profile.hopper_capacity:
			_hopper.append(str(item_id))
	for saved: Variant in state.get("items", []):
		if typeof(saved) != TYPE_DICTIONARY:
			continue
		var object_id: String = str(saved.get("id", ""))
		if not object_id.begins_with(OBJECT_PREFIX):
			continue
		_spawn(object_id, str(saved.get("item", "")), int(saved.get("slot", 0)))
	_update_status()


# --- Helpers -----------------------------------------------------------------------

func _advance_incoming(delta: float) -> void:
	for index: int in range(_incoming.size() - 1, -1, -1):
		_incoming[index]["left"] = float(_incoming[index]["left"]) - delta
	while not _incoming.is_empty() and float(_incoming[0]["left"]) <= 0.0:
		var item_id: String = str(_incoming.pop_front()["item"])
		_hopper.append(item_id)
		piece_fed.emit(item_id)


func _items_on_tray() -> Array[ScrapItem]:
	var result: Array[ScrapItem] = []
	if tray == null:
		return result
	for entry: Dictionary in _live:
		var item: ScrapItem = entry["node"]
		if not is_instance_valid(item) or item.get_state() != ScrapItem.State.IN_WORLD:
			continue
		var offset: Vector3 = item.global_position - tray.global_position
		offset.y = 0.0
		if offset.length() <= TRAY_RADIUS:
			result.append(item)
	return result


func _slots() -> Array[Marker3D]:
	var markers: Array[Marker3D] = []
	if tray != null:
		for child: Node in tray.get_children():
			if child is Marker3D:
				markers.append(child)
	return markers


func _free_slot() -> int:
	var markers: Array[Marker3D] = _slots()
	var occupied: Array[ScrapItem] = _items_on_tray()
	for slot: int in markers.size():
		var free: bool = true
		for item: ScrapItem in occupied:
			var offset: Vector3 = item.global_position - markers[slot].global_position
			offset.y = 0.0
			if offset.length() < 0.15:
				free = false
				break
		if free:
			return slot
	return occupied.size()


func _slot_position(slot: int) -> Vector3:
	var markers: Array[Marker3D] = _slots()
	if markers.is_empty():
		return tray.global_position if tray != null else global_position
	return markers[posmod(slot, markers.size())].global_position


func _spawn(object_id: String, item_id: String, slot: int) -> ScrapItem:
	var definition: ItemDefinition = item_catalog.get_definition(item_id) if item_catalog != null else null
	if definition == null or item_scene == null:
		push_warning("CableStripper: cannot create unknown item '%s'." % item_id)
		return null
	var item: ScrapItem = item_scene.instantiate()
	item.definition = definition
	item.object_id = object_id
	item.name = object_id
	add_child(item)
	item.global_position = _slot_position(slot)
	item.rotation.y = fposmod(float(absi(object_id.hash()) % 1000) * 0.3, 0.6) - 0.3
	_live.append({"id": object_id, "item": item_id, "slot": slot, "node": item})
	item.interaction_state_changed.connect(_on_item_state_changed)
	item_spawned.emit(item)
	return item


func _on_item_state_changed(target: Interactable) -> void:
	var item: ScrapItem = target as ScrapItem
	if item == null:
		return
	var state: ScrapItem.State = item.get_state()
	if state != ScrapItem.State.SOLD and state != ScrapItem.State.PROCESSED:
		return
	for index: int in _live.size():
		if _live[index]["node"] == item:
			_live.remove_at(index)
			break
	item_removed.emit(item.object_id)
	item.queue_free()


func _update_status() -> void:
	var status: String = get_status()
	if status != _status:
		_status = status
		status_changed.emit(status)
