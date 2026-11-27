class_name BalePallet
extends Node3D
## Placeable output pallet for pressed bales (F6, docs/processing-chain.md):
## accepts bales delivered by conveyor belts from presses, spawns them on top
## of the pallet as real ScrapItems, and lets Juri pick them up for sale.

signal item_spawned(item: ScrapItem)
signal item_removed(object_id: String)
signal bale_received(item_id: String)

const OBJECT_PREFIX := "bale_pallet_"

@export var item_catalog: ItemCatalog
@export var item_scene: PackedScene
@export_range(1, 12) var capacity: int = 6

var _objects: Dictionary = {}
var _uid: String = ""
var _counter: int = 0
var _incoming: Array[Dictionary] = []
var _live: Array[Dictionary] = []


func setup(objects: Dictionary, uid: String = "") -> void:
	_objects = objects
	_uid = uid


func accepts_item_type(item_id: String) -> bool:
	return item_id.begins_with("bale_")


func can_accept(item_id: String) -> bool:
	return accepts_item_type(item_id) and (_live.size() + _incoming.size()) < capacity


func accept_item(item: ScrapItem, delay: float = 0.0) -> bool:
	if item == null or not can_accept(item.get_item_id()):
		return false
	var item_id: String = item.get_item_id()
	item.set_state(ScrapItem.State.PROCESSED)
	if delay > 0.0:
		_incoming.append({"item": item_id, "left": delay})
		return true
	_spawn_bale(item_id)
	return true


func get_output_items(_channel: String = "") -> Array[ScrapItem]:
	var items: Array[ScrapItem] = []
	for entry: Dictionary in _live:
		var item: ScrapItem = entry["node"]
		if is_instance_valid(item) and item.get_state() == ScrapItem.State.IN_WORLD:
			items.append(item)
	return items


func holds_output(item: ScrapItem) -> bool:
	return get_output_items().has(item)


func get_port_position(kind: String, _channel: String = "") -> Vector3:
	if kind == "in":
		var port: Node3D = get_node_or_null("InputPort") as Node3D
		if port != null:
			return port.global_position
	return global_position


func _process(delta: float) -> void:
	if _incoming.is_empty():
		return
	var remaining: Array[Dictionary] = []
	for entry: Dictionary in _incoming:
		var left: float = float(entry["left"]) - delta
		if left <= 0.0:
			_spawn_bale(str(entry["item"]))
		else:
			entry["left"] = left
			remaining.append(entry)
	_incoming = remaining


func get_placed_state() -> Dictionary:
	var items: Array = []
	for entry: Dictionary in _live:
		items.append({"id": entry["id"], "item": entry["item"], "slot": entry["slot"]})
	return {"counter": _counter, "items": items}


func apply_placed_state(state: Dictionary) -> void:
	_counter = int(state.get("counter", 0))
	_incoming.clear()
	_clear_live()
	var saved_items: Variant = state.get("items", [])
	if typeof(saved_items) != TYPE_ARRAY:
		return
	for raw: Variant in saved_items:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var obj_id: String = str(raw.get("id", ""))
		var item_id: String = str(raw.get("item", ""))
		var slot: int = int(raw.get("slot", 0))
		if obj_id.is_empty() or item_id.is_empty():
			continue
		_spawn_bale(item_id, obj_id, slot, true)


func _spawn_bale(item_id: String, forced_id: String = "", forced_slot: int = -1, from_save: bool = false) -> ScrapItem:
	if item_catalog == null or item_scene == null:
		return null
	var definition: ItemDefinition = item_catalog.get_definition(item_id)
	if definition == null:
		return null
	var obj_id: String = forced_id
	if obj_id.is_empty():
		_counter += 1
		var prefix: String = OBJECT_PREFIX + (_uid + "_" if not _uid.is_empty() else "")
		obj_id = "%s%d" % [prefix, _counter]
	var slot: int = forced_slot if forced_slot >= 0 else _free_slot()
	var item: ScrapItem = item_scene.instantiate() as ScrapItem
	item.object_id = obj_id
	item.definition = definition
	add_child(item)
	item.position = _slot_position(slot)
	item.reveal()
	var entry: Dictionary = {"id": obj_id, "item": item_id, "slot": slot, "node": item}
	_live.append(entry)
	item.interaction_state_changed.connect(func(_target: Interactable) -> void:
		var st: ScrapItem.State = item.get_state()
		if st == ScrapItem.State.SOLD or st == ScrapItem.State.PROCESSED:
			_live.erase(entry)
			item_removed.emit(obj_id)
	)
	item_spawned.emit(item)
	if not from_save:
		bale_received.emit(item_id)
	return item


func _free_slot() -> int:
	var used: Dictionary = {}
	for entry: Dictionary in _live:
		used[int(entry["slot"])] = true
	for i: int in capacity:
		if not used.has(i):
			return i
	return _live.size() % capacity


func _slot_position(slot: int) -> Vector3:
	var slots_node: Node = get_node_or_null("Slots")
	if slots_node != null and slots_node.get_child_count() > 0:
		var marker: Node3D = slots_node.get_child(posmod(slot, slots_node.get_child_count())) as Node3D
		if marker != null:
			return marker.position
	return Vector3((slot % 3 - 1) * 0.4, 0.25, (slot / 3 - 0.5) * 0.4)


func _clear_live() -> void:
	for entry: Dictionary in _live:
		var item: ScrapItem = entry["node"]
		if is_instance_valid(item):
			item_removed.emit(str(entry["id"]))
			item.queue_free()
	_live.clear()
