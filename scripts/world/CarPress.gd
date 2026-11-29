class_name CarPress
extends Node3D
## The car press (docs/car-wrecks.md): pulls the bare body from a wreck bay in
## reach, closes its side walls and lid on it and puts a car bale on the tray
## at the front. Workers fetch the bales (or a belt takes them to a bale
## pallet). No hopper: bodies only come from wreck bays.
##
## Machine port interface (docs/machine-links.md): outputs get_output_items(),
## holds_output(item); accepts nothing by belt.

signal status_changed(status: String)
## A body went in (presentation: crane sound, dust).
signal body_pulled(bay: WreckBay)
signal bale_done(item: ScrapItem)
signal item_spawned(item: ScrapItem)
signal item_removed(object_id: String)

const OBJECT_PREFIX := "carpress_"
const STATUS_WORKING := "working"
const STATUS_OFF := "off"
const STATUS_WAITING := "waiting"
const STATUS_TRAY_FULL := "tray_full"
const TRAY_RADIUS := 1.4
## Metres from the press's middle to a wreck bay's middle.
const REACH := 6.0

@export var item_catalog: ItemCatalog
@export var item_scene: PackedScene
@export var wrecks: WreckTable
@export var cycle_seconds: float = 12.0
@export var tray_capacity: int = 2
@export var tray: Node3D
## Animated parts (optional): side walls and lid of the model.
@export var model: Node3D
## Shows the body while it is being pressed.
@export var body_slot: Node3D

## Placed objects of the yard (to find wreck bays); set by the scene.
var placed: PlacedObjects

var _objects: Dictionary = {}
var _installed: bool = false
var _switched_on: bool = true
var _prefix: String = OBJECT_PREFIX
var _counter: int = 0
## Seconds left on the body in the press; < 0 = empty.
var _pressing: float = -1.0
var _status: String = ""
var _live: Array[Dictionary] = []
var _stats: int = 0
var _body_model: Node3D
## Time factor from a workshop in range (docs/yard-buildings.md); 1 = normal.
var speed_factor: float = 1.0


func setup(objects: Dictionary, uid: String = "") -> void:
	_objects = objects
	if not uid.is_empty():
		_prefix = "%s%s_" % [OBJECT_PREFIX, uid]
		for node: Node in find_children("*", "Interactable", true, false):
			if not node is ScrapItem:
				(node as Interactable).object_id += "_" + uid
	_installed = true
	_update_status()


func is_installed() -> bool:
	return _installed and wrecks != null


func get_cycle_seconds() -> float:
	return cycle_seconds * speed_factor


func is_switched_on() -> bool:
	return _switched_on


func toggle() -> bool:
	_switched_on = not _switched_on
	_update_status()
	return _switched_on


func is_pressing() -> bool:
	return _pressing >= 0.0


func get_tray_count() -> int:
	return _items_on_tray().size()


func get_pressed_count() -> int:
	return _stats


func get_cycle_progress() -> float:
	if not is_pressing():
		return 0.0
	return clampf(1.0 - _pressing / get_cycle_seconds(), 0.0, 1.0)


func get_status() -> String:
	if not is_installed():
		return ""
	if not _switched_on:
		return STATUS_OFF
	if is_pressing():
		return STATUS_WORKING
	if get_tray_count() >= tray_capacity:
		return STATUS_TRAY_FULL
	return STATUS_WAITING


## Whether this bay is close enough for the press to pull its body in.
func reaches(bay: Node3D) -> bool:
	var offset: Vector3 = bay.global_position - global_position
	offset.y = 0.0
	return offset.length() <= REACH


func get_bays_in_reach() -> Array[WreckBay]:
	var bays: Array[WreckBay] = []
	if placed == null:
		return bays
	for node: Node3D in placed.get_nodes_of("wreck_bay"):
		if node is WreckBay and reaches(node):
			bays.append(node as WreckBay)
	return bays


# --- Machine ports -----------------------------------------------------------------

func get_port_position(_kind: String = "") -> Vector3:
	return tray.global_position if tray != null else global_position


func accepts_item_type(_item_id: String) -> bool:
	return false


func can_accept(_item_id: String) -> bool:
	return false


func accept_item(_item: ScrapItem, _delay: float = 0.0) -> bool:
	return false


func get_output_items(_channel: String = "") -> Array[ScrapItem]:
	return _items_on_tray()


func get_output_item_ids(_channel: String = "") -> PackedStringArray:
	return PackedStringArray([wrecks.body_bale_item]) if wrecks != null else PackedStringArray()


func holds_output(item: ScrapItem) -> bool:
	return _items_on_tray().has(item)


# --- Build mode (PlacedObjects) ---------------------------------------------------

func get_placed_state() -> Dictionary:
	return get_save_state()


func apply_placed_state(state: Dictionary) -> void:
	apply_save_state(state)


func get_removal_problem() -> String:
	if is_pressing() or get_tray_count() > 0:
		return "build.problem.car_press_not_empty"
	return ""


# --- Process -----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_installed():
		return
	if _switched_on and is_pressing():
		_pressing = maxf(_pressing - delta, 0.0)
		if _pressing <= 0.0:
			finish_bale()
	elif _switched_on and get_tray_count() < tray_capacity:
		pull_body()
	_update_status()
	_animate()


## Pulls the body from the first stripped wreck in reach. Returns the bay.
func pull_body() -> WreckBay:
	if not is_installed() or is_pressing() or get_tray_count() >= tray_capacity:
		return null
	for bay: WreckBay in get_bays_in_reach():
		if bay.has_body() and bay.take_body():
			_pressing = get_cycle_seconds()
			_show_body(true)
			body_pulled.emit(bay)
			_update_status()
			return bay
	return null


## Finishes the body in the press now: the car bale comes out on the tray.
func finish_bale() -> ScrapItem:
	if not is_pressing():
		return null
	_pressing = -1.0
	_show_body(false)
	_counter += 1
	_stats += 1
	var item: ScrapItem = _spawn("%s%d" % [_prefix, _counter], wrecks.body_bale_item, _free_slot())
	if item != null:
		item.reveal()
		bale_done.emit(item)
	_update_status()
	return item


func get_save_state() -> Dictionary:
	var items: Array = []
	for entry: Dictionary in _live:
		items.append({"id": entry["id"], "item": entry["item"], "slot": entry["slot"]})
	return {"on": _switched_on, "pressing": snappedf(_pressing, 0.01), "counter": _counter, "stats": _stats,
		"items": items}


func apply_save_state(state: Dictionary) -> void:
	_switched_on = bool(state.get("on", true))
	_pressing = minf(float(state.get("pressing", -1.0)), get_cycle_seconds())
	_counter = maxi(int(state.get("counter", 0)), 0)
	_stats = maxi(int(state.get("stats", 0)), 0)
	for saved: Variant in state.get("items", []):
		if typeof(saved) != TYPE_DICTIONARY:
			continue
		var object_id: String = str(saved.get("id", ""))
		if not object_id.begins_with(OBJECT_PREFIX):
			continue
		_spawn(object_id, str(saved.get("item", "")), int(saved.get("slot", 0)))
	_show_body(is_pressing())
	_update_status()


# --- Presentation -----------------------------------------------------------------

func _show_body(shown: bool) -> void:
	if body_slot == null:
		return
	if not shown:
		if _body_model != null:
			_body_model.queue_free()
			_body_model = null
		return
	if _body_model == null and wrecks != null and not wrecks.models.is_empty():
		_body_model = wrecks.models[posmod(_counter, wrecks.models.size())].instantiate()
		body_slot.add_child(_body_model)
		for wheel: String in ["WheelFL", "WheelFR", "WheelsBack"]:
			var node: Node3D = _body_model.get_node_or_null(wheel) as Node3D
			if node != null:
				node.visible = false


## Walls close in during the first half while the lid stands open; in the
## second half the lid swings shut and presses down. The body goes along.
func _animate() -> void:
	var progress: float = get_cycle_progress()
	var squeeze: float = clampf(progress * 2.0, 0.0, 1.0)
	var crush: float = clampf(progress * 2.0 - 1.0, 0.0, 1.0)
	if model != null:
		var wall_l: Node3D = model.get_node_or_null("WallL") as Node3D
		var wall_r: Node3D = model.get_node_or_null("WallR") as Node3D
		var lid: Node3D = model.get_node_or_null("Lid") as Node3D
		if wall_l != null:
			wall_l.position.x = squeeze * 0.55
		if wall_r != null:
			wall_r.position.x = -squeeze * 0.55
		if lid != null:
			# Hinged at the back beam: open while the walls close in, then down.
			var angle: float = deg_to_rad(-72.0) * (1.0 - crush) if is_pressing() else deg_to_rad(-72.0)
			var hinge := Vector3(0.0, 2.05, -2.65)
			lid.transform = Transform3D(Basis(Vector3.RIGHT, angle), hinge) * Transform3D(Basis(), -hinge) 				* Transform3D(Basis(), Vector3(0.0, -crush * 1.25, 0.0))
	if _body_model != null:
		_body_model.scale = Vector3(lerpf(1.0, 0.45, squeeze), lerpf(1.0, 0.35, crush), 1.0)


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
			if offset.length() < 0.2:
				free = false
				break
		if free:
			return slot
	return occupied.size()


func _spawn(object_id: String, item_id: String, slot: int) -> ScrapItem:
	var definition: ItemDefinition = item_catalog.get_definition(item_id) if item_catalog != null else null
	if definition == null or item_scene == null:
		push_warning("CarPress: cannot create unknown item '%s'." % item_id)
		return null
	var item: ScrapItem = item_scene.instantiate()
	item.definition = definition
	item.object_id = object_id
	item.name = object_id
	add_child(item)
	var markers: Array[Marker3D] = _slots()
	item.global_position = markers[posmod(slot, markers.size())].global_position if not markers.is_empty() \
		else global_position
	item.rotation.y = fposmod(float(absi(object_id.hash()) % 1000) * 0.3, 0.5) - 0.25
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
