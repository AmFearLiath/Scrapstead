class_name LoadingDock
extends BalePallet
## Loading dock with the company truck (business level 4, docs/freight-truck.md).
## Bales arrive by belt or from the workers and wait on the ramp. The driver
## loads them onto the truck and drives to the industrial estate; back home
## the trip pays: active big orders first, the rest at the wholesale price.
## The truck never moves without a driver, and the player never steers it.

signal truck_changed
signal truck_departed(count: int)
signal truck_returned(result: Dictionary)

enum Truck { NONE, HOME, LOADING, AWAY }

const TRUCK_NAMES: PackedStringArray = ["none", "home", "loading", "away"]
## Departure thresholds the player can choose on the dock's board (bales).
const DEPARTURE_STEPS: PackedInt32Array = [4, 8, 12]
const DRIVE_SPEED := 4.5
const PARK_SECONDS := 1.6
## Middle of the yard gate and a point on the road outside it.
const GATE := Vector3(8.0, 0.0, -0.8)
const OUTSIDE := Vector3(8.0, 0.0, 10.0)
## Catalog ware of the company truck.
const TRUCK_WARE := "company_truck"

@export var truck_scene: PackedScene
@export_range(1, 24) var truck_capacity: int = 12
## Play seconds from leaving the dock until the truck is parked again.
@export var trip_seconds: float = 150.0
@export var load_seconds: float = 0.7
## The industrial estate pays more than the counter (wholesale).
@export var price_factor: float = 1.25

var placed: PlacedObjects
var orders: YardOrders
var wallet: Wallet
## -> bool: the company truck is owned (catalog ware). Set by the scene.
var truck_owned: Callable
## Wage per bale for the driver, taken from the trip's sale proceeds only.
var driver_wage: int = 2
## The worker driving right now (not saved: the driver claims it again).
var driver: Node3D
## The player's basket (for the ramp's prompt). Set by the scene.
var basket: CarryInventory

var _truck_state: Truck = Truck.NONE
var _load: Array[String] = []
var _trip_left: float = 0.0
var _departure: int = 8
var _send_now: bool = false
var _load_timer: float = 0.0
var _trips: int = 0
var _truck: Node3D
var _route: Array[Vector3] = []
var _route_length: float = 0.0


func _ready() -> void:
	if truck_scene != null:
		_truck = truck_scene.instantiate() as Node3D
		_truck.name = "Truck"
		add_child(_truck)
		_truck.top_level = true
		_truck.visible = false
	refresh_truck()
	_update_board()


## The board at the ramp shows the departure threshold.
func _update_board() -> void:
	var label: Label3D = get_node_or_null("BoardLabel") as Label3D
	if label != null:
		label.text = str(_departure)


# --- State ------------------------------------------------------------------------

## Shows or hides the parked truck depending on whether it is owned.
func refresh_truck() -> void:
	var owned: bool = truck_owned.is_valid() and bool(truck_owned.call())
	if owned and _truck_state == Truck.NONE:
		_truck_state = Truck.HOME
		truck_changed.emit()
	elif not owned and _truck_state != Truck.NONE:
		_truck_state = Truck.NONE
		_load.clear()
		truck_changed.emit()
	_update_truck_visual()


func has_truck() -> bool:
	return _truck_state != Truck.NONE


func is_truck_home() -> bool:
	return _truck_state == Truck.HOME


func is_loading() -> bool:
	return _truck_state == Truck.LOADING


func is_truck_away() -> bool:
	return _truck_state == Truck.AWAY


func get_truck_state() -> String:
	return TRUCK_NAMES[_truck_state]


func get_trip_left() -> float:
	return _trip_left if _truck_state == Truck.AWAY else 0.0


func get_load() -> Array[String]:
	return _load.duplicate()


func get_trip_count() -> int:
	return _trips


func get_bale_count() -> int:
	return get_output_items().size()


func get_departure() -> int:
	return _departure


func cycle_departure() -> int:
	var index: int = DEPARTURE_STEPS.find(_departure)
	_departure = DEPARTURE_STEPS[posmod(index + 1, DEPARTURE_STEPS.size())]
	_update_board()
	truck_changed.emit()
	return _departure


## The player wants the truck to go with what is there now.
func request_departure() -> bool:
	if _truck_state != Truck.HOME or get_bale_count() == 0:
		return false
	_send_now = true
	truck_changed.emit()
	return true


func is_departure_requested() -> bool:
	return _send_now


## Whether the driver should load and go now: enough bales for the chosen
## threshold, a full ramp or truck, a big order that the ramp can finish, or
## the player asked for it.
func wants_departure() -> bool:
	if _truck_state != Truck.HOME:
		return false
	var count: int = get_bale_count()
	if count == 0:
		return false
	if _send_now or count >= _departure or count >= truck_capacity or count >= capacity:
		return true
	return orders != null and orders.freight_completable(_bale_ids(), truck_capacity)


## Where the driver stands to load (between ramp and truck).
func get_driver_spot() -> Vector3:
	var spot: Node3D = get_node_or_null("DriverSpot") as Node3D
	return spot.global_position if spot != null else global_position


# --- Loading and the trip -------------------------------------------------------

## The driver arrived: the bales go onto the truck one by one.
func start_loading(by: Node3D) -> bool:
	if not wants_departure():
		return false
	driver = by
	_truck_state = Truck.LOADING
	_load_timer = load_seconds
	truck_changed.emit()
	return true


func _process(delta: float) -> void:
	super._process(delta)
	match _truck_state:
		Truck.LOADING:
			_load_timer -= delta
			if _load_timer <= 0.0:
				_load_timer = load_seconds
				if _load.size() >= truck_capacity or not _load_next():
					depart()
		Truck.AWAY:
			advance_trip(delta)
		_:
			_update_truck_visual()


## Moves the next bale from the ramp onto the truck: bales a big order needs first.
func _load_next() -> bool:
	var items: Array[ScrapItem] = get_output_items()
	if items.is_empty():
		return false
	var pick: ScrapItem = items[0]
	if orders != null:
		for item: ScrapItem in items:
			if orders.freight_need(item.get_item_id()) > _load.count(item.get_item_id()):
				pick = item
				break
	_load.append(pick.get_item_id())
	pick.set_state(ScrapItem.State.PROCESSED)
	pick.queue_free()
	_update_bed()
	truck_changed.emit()
	return true


## Leaves with what is on the truck (also when the ramp ran empty while loading).
func depart() -> void:
	if _load.is_empty():
		_truck_state = Truck.HOME
		_send_now = false
		truck_changed.emit()
		return
	_truck_state = Truck.AWAY
	_trip_left = trip_seconds
	_send_now = false
	_trips += 1
	_build_route()
	truck_departed.emit(_load.size())
	truck_changed.emit()


## Play time passes on the road (also used by tests to skip the trip).
func advance_trip(seconds: float) -> void:
	if _truck_state != Truck.AWAY:
		return
	_trip_left -= seconds
	if _trip_left <= 0.0:
		_arrive_home()
		return
	_update_truck_visual()


func _arrive_home() -> void:
	var result: Dictionary = {"bales": _load.size(), "orders": [], "order_credits": 0, "sold": 0, "sale": 0,
		"wage": 0}
	var rest: Array = _load.duplicate()
	if orders != null:
		var delivered: Dictionary = orders.deliver_freight(_load, wallet)
		rest = delivered["remaining"]
		result["orders"] = delivered["completed"]
		result["progressed"] = delivered["progressed"]
		result["order_credits"] = delivered["credits"]
		result["delivered"] = (delivered["consumed"] as Array).size()
	var sale: int = 0
	for item_id: Variant in rest:
		var definition: ItemDefinition = item_catalog.get_definition(str(item_id)) if item_catalog != null else null
		if definition != null:
			sale += roundi(MarketPrices.price_of(definition) * price_factor)
	var wage: int = mini(driver_wage * _load.size(), sale + int(result["order_credits"]))
	if wallet != null:
		if sale > 0:
			wallet.credit(sale, wallet.next_transaction_id("freight"), "ui.ledger.freight_sale")
		if wage > 0:
			wallet.debit(wage, wallet.next_transaction_id("staff_wage"), "ui.ledger.staff_wage")
	result["sold"] = rest.size()
	result["sale"] = sale
	result["wage"] = wage
	result["net"] = sale + int(result["order_credits"]) - wage
	_load.clear()
	_trip_left = 0.0
	var owned: bool = not truck_owned.is_valid() or bool(truck_owned.call())
	_truck_state = Truck.HOME if owned else Truck.NONE
	_update_bed()
	_update_truck_visual()
	truck_returned.emit(result)
	truck_changed.emit()


func _bale_ids() -> Array:
	var ids: Array = []
	for item: ScrapItem in get_output_items():
		ids.append(item.get_item_id())
	return ids


# --- Truck visual -----------------------------------------------------------------

func _park_transform() -> Transform3D:
	var park: Node3D = get_node_or_null("TruckPark") as Node3D
	return park.global_transform if park != null else global_transform


## Park spot -> out of the bay -> along the yard's free cells to the gate -> road.
func _build_route() -> void:
	_route.clear()
	var park: Vector3 = _park_transform().origin
	var exit_node: Node3D = get_node_or_null("TruckExit") as Node3D
	var exit_point: Vector3 = exit_node.global_position if exit_node != null else park
	_route.append(park)
	_route.append(exit_point)
	if placed != null and placed.navigation != null and placed.navigation.is_ready():
		var path: Array[Vector3] = placed.navigation.find_path(exit_point, GATE)
		for point: Vector3 in path:
			_route.append(Vector3(point.x, 0.0, point.z))
	_route.append(GATE)
	_route.append(OUTSIDE)
	_route_length = 0.0
	for index: int in range(1, _route.size()):
		_route_length += _route[index - 1].distance_to(_route[index])


func _point_on_route(distance: float) -> Array:
	var left: float = clampf(distance, 0.0, _route_length)
	for index: int in range(1, _route.size()):
		var a: Vector3 = _route[index - 1]
		var b: Vector3 = _route[index]
		var length: float = a.distance_to(b)
		if left <= length or index == _route.size() - 1:
			var direction: Vector3 = (b - a).normalized() if length > 0.001 else Vector3.BACK
			return [a.lerp(b, clampf(left / maxf(length, 0.001), 0.0, 1.0)), direction]
		left -= length
	return [_route[-1] if not _route.is_empty() else global_position, Vector3.BACK]


func _update_truck_visual() -> void:
	if _truck == null:
		return
	if _truck_state != Truck.AWAY:
		_truck.visible = _truck_state != Truck.NONE
		_truck.global_transform = _park_transform()
		_set_truck_solid(_truck.visible)
		return
	_set_truck_solid(false)
	if _route.is_empty():
		_build_route()
	var drive: float = _route_length / DRIVE_SPEED
	var elapsed: float = trip_seconds - _trip_left
	if elapsed < drive:
		var out: Array = _point_on_route(elapsed * DRIVE_SPEED)
		_place_truck(out[0], out[1])
		_truck.visible = true
	elif _trip_left > drive + PARK_SECONDS:
		_truck.visible = false
	elif _trip_left > PARK_SECONDS:
		# On the way back: the same route the other way round, nose first.
		var back: Array = _point_on_route(_route_length - (drive + PARK_SECONDS - _trip_left) * DRIVE_SPEED)
		_place_truck(back[0], -(back[1] as Vector3))
		_truck.visible = true
	else:
		var weight: float = 1.0 - _trip_left / PARK_SECONDS
		var start: Vector3 = _route[1] if _route.size() > 1 else _park_transform().origin
		var park: Transform3D = _park_transform()
		_truck.global_position = start.lerp(park.origin, weight)
		_truck.global_basis = _truck.global_basis.slerp(park.basis, clampf(weight * 1.5, 0.0, 1.0))
		_truck.visible = true


func _place_truck(point: Vector3, direction: Vector3) -> void:
	_truck.global_position = point
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() > 0.01:
		_truck.global_basis = Basis.looking_at(-flat.normalized(), Vector3.UP).orthonormalized()


func _set_truck_solid(solid: bool) -> void:
	var body: CollisionObject3D = get_node_or_null("TruckBody") as CollisionObject3D
	if body != null:
		body.collision_layer = 1 if solid else 0


## The bales on the truck bed, one model per loaded bale.
func _update_bed() -> void:
	if _truck == null:
		return
	var bed: Node3D = _truck.get_node_or_null("Bed") as Node3D
	if bed == null:
		bed = Node3D.new()
		bed.name = "Bed"
		bed.position = Vector3(0.0, 1.02, -0.85)
		_truck.add_child(bed)
	for child: Node in bed.get_children():
		bed.remove_child(child)
		child.queue_free()
	for index: int in _load.size():
		var definition: ItemDefinition = item_catalog.get_definition(_load[index]) if item_catalog != null else null
		if definition == null or definition.model == null:
			continue
		var model: Node3D = definition.model.instantiate() as Node3D
		bed.add_child(model)
		var layer: int = index / 12
		var cell: int = index % 12
		model.position = Vector3((cell % 3 - 1) * 0.62, layer * 0.6, (cell / 3 - 1.5) * 0.95)


# --- Interaction and save -----------------------------------------------------

## The player puts every bale from the basket on the ramp.
func feed_from_inventory(inventory: CarryInventory) -> int:
	var fed: int = 0
	for entry: Dictionary in inventory.get_entries():
		var item: ScrapItem = _objects.get(entry["object_id"]) as ScrapItem
		if item == null or not can_accept(item.get_item_id()):
			continue
		if not inventory.remove(item.object_id):
			continue
		accept_item(item)
		fed += 1
	return fed


func get_placed_state() -> Dictionary:
	var state: Dictionary = super.get_placed_state()
	state["truck"] = TRUCK_NAMES[_truck_state]
	state["load"] = _load.duplicate()
	state["trip_left"] = snappedf(_trip_left, 0.01)
	state["departure"] = _departure
	state["send"] = _send_now
	state["trips"] = _trips
	return state


func apply_placed_state(state: Dictionary) -> void:
	super.apply_placed_state(state)
	var departure: int = int(state.get("departure", 8))
	_departure = departure if DEPARTURE_STEPS.has(departure) else 8
	_send_now = bool(state.get("send", false))
	_trips = maxi(int(state.get("trips", 0)), 0)
	_load.clear()
	var raw_load: Variant = state.get("load", [])
	if typeof(raw_load) == TYPE_ARRAY:
		for item_id: Variant in raw_load:
			if item_catalog == null or item_catalog.get_definition(str(item_id)) != null:
				_load.append(str(item_id))
	var saved_state: int = TRUCK_NAMES.find(str(state.get("truck", "none")))
	_truck_state = Truck.NONE if saved_state == -1 else saved_state as Truck
	_trip_left = maxf(float(state.get("trip_left", 0.0)), 0.0)
	if _truck_state == Truck.AWAY and _trip_left <= 0.0:
		_trip_left = 0.01
	# The route is built on the next frame: the yard's paths are not ready yet.
	_route.clear()
	refresh_truck()
	_update_bed()
	_update_truck_visual()
	_update_board()
