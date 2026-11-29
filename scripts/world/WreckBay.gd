class_name WreckBay
extends Node3D
## A wreck bay (docs/car-wrecks.md): now and then the tow truck sets a car
## wreck down on it. Holding E at the wreck takes the next part off - the rims
## first, then battery, wiring and radiator. The parts land on the mat at the
## front, where the workers fetch them like any other loose scrap. The bare
## body stays until a car press in reach pulls it in, or the tow truck takes
## it back for a few credits. Then the next wreck comes.

signal wreck_arrived
signal part_removed(item: ScrapItem)
## The bare body left the bay: `by_press` = into a car press, else towed away.
signal body_left(by_press: bool, credits: int)
signal item_spawned(item: ScrapItem)
signal item_removed(object_id: String)

const OBJECT_PREFIX := "wreck_"
## A part counts as lying on the mat this close to it.
const MAT_RADIUS := 1.4

@export var table: WreckTable
@export var item_catalog: ItemCatalog
@export var item_scene: PackedScene
## Holds the wreck model.
@export var wreck_slot: Node3D
## The parts mat; its Marker3D children are the slots.
@export var parts_mat: Node3D

## Placed objects of the yard (to find a car press in reach); set by the scene.
var placed: PlacedObjects

var _objects: Dictionary = {}
var _wallet: Wallet
var _installed: bool = false
var _prefix: String = OBJECT_PREFIX
var _timer: float = 0.0
var _counter: int = 0
var _has_wreck: bool = false
var _model_index: int = 0
var _parts_left: PackedStringArray = []
var _live: Array[Dictionary] = []
var _model: Node3D


func setup(objects: Dictionary, wallet: Wallet, uid: String = "") -> void:
	_objects = objects
	_wallet = wallet
	if not uid.is_empty():
		_prefix = "%s%s_" % [OBJECT_PREFIX, uid]
		for node: Node in find_children("*", "Interactable", true, false):
			if not node is ScrapItem:
				(node as Interactable).object_id += "_" + uid
	if not _installed:
		_timer = table.first_delay_seconds if table != null else 0.0
	_installed = true
	_update_model()


func is_installed() -> bool:
	return _installed and table != null


func has_wreck() -> bool:
	return _has_wreck


func get_parts_left() -> PackedStringArray:
	return _parts_left


## The wreck is stripped: only the body is left.
func has_body() -> bool:
	return _has_wreck and _parts_left.is_empty()


func get_seconds_until_next() -> float:
	return maxf(_timer, 0.0) if not _has_wreck else 0.0


func get_port_position(_kind: String = "") -> Vector3:
	return global_position


# --- Process -----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_installed() or _has_wreck:
		return
	_timer -= delta
	if _timer <= 0.0:
		bring_wreck()


## The tow truck sets a wreck down now (also used by tests and screenshots).
func bring_wreck(model_index: int = -1) -> bool:
	if not is_installed() or _has_wreck:
		return false
	_counter += 1
	_model_index = model_index if model_index >= 0 else posmod(_counter - 1, maxi(table.models.size(), 1))
	_parts_left = table.parts.duplicate()
	_has_wreck = true
	_update_model()
	wreck_arrived.emit()
	return true


## The next part comes off and lands on the mat. Null when there is none or
## the mat is full.
func take_part() -> ScrapItem:
	if not _has_wreck or _parts_left.is_empty() or get_free_mat_slots() <= 0:
		return null
	var item_id: String = _parts_left[0]
	_parts_left.remove_at(0)
	_counter += 1
	var item: ScrapItem = _spawn("%s%d" % [_prefix, _counter], item_id, _free_slot())
	_update_model()
	if item != null:
		item.reveal()
		part_removed.emit(item)
	return item


## A car press pulls the bare body in. Returns whether there was one.
func take_body() -> bool:
	if not has_body():
		return false
	_clear_wreck()
	body_left.emit(true, 0)
	return true


## Without a car press: the tow truck takes the body back and pays a little.
func tow_body() -> int:
	if not has_body():
		return 0
	var credits: int = table.body_tow_credits
	if _wallet != null and credits > 0:
		_wallet.credit(credits, _wallet.next_transaction_id("wreck"), "ui.ledger.wreck_body")
	_clear_wreck()
	body_left.emit(false, credits)
	return credits


## Whether a car press stands close enough to pull the body in.
func has_press_in_reach() -> bool:
	if placed == null:
		return false
	for node: Node3D in placed.get_nodes_of("car_press"):
		if node is CarPress and (node as CarPress).reaches(self):
			return true
	return false


func get_mat_items() -> Array[ScrapItem]:
	var result: Array[ScrapItem] = []
	if parts_mat == null:
		return result
	for entry: Dictionary in _live:
		var item: ScrapItem = entry["node"]
		if not is_instance_valid(item) or item.get_state() != ScrapItem.State.IN_WORLD:
			continue
		var offset: Vector3 = item.global_position - parts_mat.global_position
		offset.y = 0.0
		if offset.length() <= MAT_RADIUS:
			result.append(item)
	return result


func get_free_mat_slots() -> int:
	return maxi(_slots().size() - get_mat_items().size(), 0)


## Workers may fetch parts lying on the mat (YardWorker._is_workable).
func offers_pickup(item: ScrapItem) -> bool:
	return get_mat_items().has(item)


func _clear_wreck() -> void:
	_has_wreck = false
	_parts_left = PackedStringArray()
	_timer = table.interval_seconds
	_update_model()


# --- Build mode (PlacedObjects) ---------------------------------------------------

func get_placed_state() -> Dictionary:
	return get_save_state()


func apply_placed_state(state: Dictionary) -> void:
	apply_save_state(state)


func get_removal_problem() -> String:
	if _has_wreck or not get_mat_items().is_empty():
		return "build.problem.wreck_bay_not_empty"
	return ""


func get_save_state() -> Dictionary:
	var items: Array = []
	for entry: Dictionary in _live:
		items.append({"id": entry["id"], "item": entry["item"], "slot": entry["slot"]})
	return {"timer": snappedf(_timer, 0.01), "counter": _counter, "wreck": _has_wreck, "model": _model_index,
		"parts": Array(_parts_left), "items": items}


func apply_save_state(state: Dictionary) -> void:
	_timer = maxf(float(state.get("timer", _timer)), 0.0)
	_counter = maxi(int(state.get("counter", 0)), 0)
	_has_wreck = bool(state.get("wreck", false))
	_model_index = maxi(int(state.get("model", 0)), 0)
	_parts_left = PackedStringArray()
	for item_id: Variant in state.get("parts", []):
		if item_catalog != null and item_catalog.get_definition(str(item_id)) != null:
			_parts_left.append(str(item_id))
	for saved: Variant in state.get("items", []):
		if typeof(saved) != TYPE_DICTIONARY:
			continue
		var object_id: String = str(saved.get("id", ""))
		if not object_id.begins_with(OBJECT_PREFIX):
			continue
		_spawn(object_id, str(saved.get("item", "")), int(saved.get("slot", 0)))
	_update_model()


# --- Presentation -----------------------------------------------------------------

## Shows the wreck with as many wheels as rims are left; the body sinks onto
## the bare axles.
func _update_model() -> void:
	if wreck_slot == null:
		return
	if not _has_wreck or table == null or table.models.is_empty():
		if _model != null:
			_model.queue_free()
			_model = null
		return
	var wanted: PackedScene = table.models[posmod(_model_index, table.models.size())]
	if _model == null or _model.scene_file_path != wanted.resource_path:
		if _model != null:
			_model.queue_free()
		_model = wanted.instantiate()
		wreck_slot.add_child(_model)
	var rims_total: int = table.parts.count("scrap_alu_rim")
	var rims_off: int = rims_total - _parts_left.count("scrap_alu_rim")
	_set_visible("WheelFL", rims_off < 1)
	_set_visible("WheelFR", rims_off < 2)
	_set_visible("WheelsBack", rims_off < 3)
	var body: Node3D = _model.get_node_or_null("Body") as Node3D
	if body != null:
		body.position.y = -0.14 if rims_off >= 3 else (-0.06 if rims_off >= 1 else 0.0)


func _set_visible(node_name: String, shown: bool) -> void:
	var node: Node3D = _model.get_node_or_null(node_name) as Node3D
	if node != null:
		node.visible = shown


# --- Parts on the mat -------------------------------------------------------------

func _slots() -> Array[Marker3D]:
	var markers: Array[Marker3D] = []
	if parts_mat != null:
		for child: Node in parts_mat.get_children():
			if child is Marker3D:
				markers.append(child)
	return markers


func _free_slot() -> int:
	var markers: Array[Marker3D] = _slots()
	var occupied: Array[ScrapItem] = get_mat_items()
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


func _spawn(object_id: String, item_id: String, slot: int) -> ScrapItem:
	var definition: ItemDefinition = item_catalog.get_definition(item_id) if item_catalog != null else null
	if definition == null or item_scene == null:
		push_warning("WreckBay: cannot create unknown item '%s'." % item_id)
		return null
	var item: ScrapItem = item_scene.instantiate()
	item.definition = definition
	item.object_id = object_id
	item.name = object_id
	add_child(item)
	var markers: Array[Marker3D] = _slots()
	item.global_position = markers[posmod(slot, markers.size())].global_position if not markers.is_empty() \
		else global_position
	item.rotation.y = fposmod(float(absi(object_id.hash()) % 1000) * 0.4, 0.8) - 0.4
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
