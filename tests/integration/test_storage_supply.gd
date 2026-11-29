extends TestSuite
## Storages as machine buffers (docs/storage-supply.md): machines within the
## supply radius take pieces from a storage; workers store what no machine
## takes right now and fetch pieces for orders; build preview and prompt say
## which machines a storage supplies.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	unlock_business_level(scene, 2)
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "supply-test-%d" % _credits, "test")


func _place_near(scene: Node, placeable_id: String, near: Vector2i, accept: Callable = Callable()) -> String:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 30):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := near + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != distance or not placed.check_placement(definition, anchor, 0)["ok"]:
					continue
				_credit(scene, placed.get_price(definition))
				var uid: String = placed.place(placeable_id, anchor, 0)["uid"]
				if not accept.is_valid() or accept.call(uid):
					return uid
				placed.remove(uid)
	return ""


func _storage(scene: Node, uid: String) -> PlacedStorage:
	return scene.get_placed().get_node_for(uid).get_node("Storage") as PlacedStorage


## A press and a storage within its supply radius.
func _press_with_storage(scene: Node) -> Array:
	var placed: PlacedObjects = scene.get_placed()
	var press_uid: String = _place_near(scene, "scrap_press", Vector2i(30, -40))
	var press: ScrapPress = placed.get_node_for(press_uid) as ScrapPress
	var storage_uid: String = _place_near(scene, "storage_crates", Vector2i(30, -46), func(uid: String) -> bool:
		return _storage(scene, uid).get_supplied_machines().has(press))
	check(not storage_uid.is_empty(), "storage placed next to the press")
	return [press, _storage(scene, storage_uid)]


func _pieces(scene: Node, item_id: String, count: int) -> Array[ScrapItem]:
	var ids: PackedStringArray = []
	for index: int in count:
		ids.append(item_id)
	return scene.get_deliveries().deliver_items(ids)


func test_supply_range_and_lines() -> void:
	var scene: Node = await _new_game()
	var pair: Array = _press_with_storage(scene)
	var press: ScrapPress = pair[0]
	var near: PlacedStorage = pair[1]
	check(near.get_prompt_detail(scene._context).contains(tr(press.profile.name_key)), "prompt names the press")
	var far_uid: String = _place_near(scene, "storage_barrels", Vector2i(10, -10), func(uid: String) -> bool:
		return _storage(scene, uid).get_supplied_machines().is_empty())
	check(not far_uid.is_empty(), "a storage far away")
	var far: PlacedStorage = _storage(scene, far_uid)
	check(far.get_prompt_detail(scene._context).contains("3,5") or far.get_prompt_detail(scene._context).contains("3.5"),
		"far storage says how close it must be")
	var definition: PlaceableDefinition = scene.get_placed().catalog.get_definition("storage_pallets")
	check_eq(definition.work_radius, PlacedStorage.SUPPLY_RADIUS, "build preview shows the supply ring")


func test_machine_takes_from_the_storage() -> void:
	var scene: Node = await _new_game()
	var pair: Array = _press_with_storage(scene)
	var press: ScrapPress = pair[0]
	var storage: PlacedStorage = pair[1]
	storage.store_items(_pieces(scene, "scrap_rusted_bolt", 3))
	check_eq(storage.get_stored_ids().size(), 3, "stored")
	var supplied: Array = []
	storage.supplied.connect(func(item: ScrapItem, machine: Node3D) -> void: supplied.append(machine))
	storage._process(PlacedStorage.SUPPLY_SECONDS + 0.01)
	check_eq(press.get_hopper_count(), 1, "one piece went into the press")
	check_eq(storage.get_stored_ids().size(), 2, "and left the storage")
	check_eq(supplied, [press], "announced")
	storage.keep_item = func(item_id: String) -> bool: return item_id == "scrap_rusted_bolt"
	check(storage.supply_once() == null, "pieces kept for an order stay")


func test_stripper_only_gets_cables() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	var stripper_uid: String = _place_near(scene, "cable_stripper", Vector2i(30, -40))
	var stripper: CableStripper = placed.get_node_for(stripper_uid) as CableStripper
	var storage_uid: String = _place_near(scene, "storage_crates", Vector2i(30, -46), func(uid: String) -> bool:
		return _storage(scene, uid).get_supplied_machines().has(stripper))
	var storage: PlacedStorage = _storage(scene, storage_uid)
	storage.store_items(_pieces(scene, "scrap_copper_pipe", 1))
	check(storage.supply_once() == null, "no pipes into the stripper")
	storage.store_items(_pieces(scene, "scrap_wire_coil", 1))
	check(storage.supply_once() != null, "cables go in")
	check_eq(stripper.get_hopper_count(), 1, "stripper has the cable")


func test_worker_stores_what_the_full_press_cannot_take() -> void:
	var scene: Node = await _new_game()
	var pair: Array = _press_with_storage(scene)
	var press: ScrapPress = pair[0]
	var storage: PlacedStorage = pair[1]
	for item: ScrapItem in _pieces(scene, "scrap_wood_offcut", 5):
		press.accept_item(item)
	for item: ScrapItem in _pieces(scene, "scrap_empty_can", 1):
		press.accept_item(item)
	var guard: int = 0
	while press.get_hopper_count() < press.profile.hopper_capacity and guard < 40:
		guard += 1
		var piece: ScrapItem = _pieces(scene, "scrap_rusted_bolt" if guard % 2 == 0 else "scrap_wood_offcut", 1)[0]
		if not press.accept_item(piece):
			piece.set_state(ScrapItem.State.SOLD)
			break
	press.toggle()
	var juri: YardWorker = scene.get_worker()
	_credit(scene, 100)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	_credit(scene, 40)
	juri._presence = YardWorker.Presence.AVAILABLE
	check(juri.hire()["success"], "Juri hired")
	var bolt: ScrapItem = _pieces(scene, "scrap_rusted_bolt", 1)[0]
	bolt.set_state(ScrapItem.State.CARRIED)
	juri._carrying.assign([bolt])
	juri._next_task()
	check_eq(juri._task, YardWorker.Task.TO_STORAGE, "goes to the storage, not to the counter")
	check(juri._storage_target == storage, "the one next to the press")
	juri._finish_storage()
	check(storage.get_stored_ids().has(bolt.object_id), "bolt stored")
	check(juri._carrying.is_empty(), "hands empty")


func test_worker_fetches_order_pieces_from_storage() -> void:
	var scene: Node = await _new_game()
	var pair: Array = _press_with_storage(scene)
	var storage: PlacedStorage = pair[1]
	var orders: YardOrders = scene.yard_orders
	check(orders.accept_order("order_pohl_wood_01"), "wood order accepted")
	storage.store_items(_pieces(scene, "scrap_wood_offcut", 2))
	var juri: YardWorker = scene.get_worker()
	_credit(scene, 100)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	_credit(scene, 40)
	juri._presence = YardWorker.Presence.AVAILABLE
	juri.hire()
	juri._carrying.clear()
	juri._next_task()
	check_eq(juri._task, YardWorker.Task.TO_STORAGE, "goes to fetch")
	check(juri._storage_take, "to take out")
	juri._finish_storage()
	check_eq(juri._carrying.size(), 2, "took the wood for the order")
	check(storage.get_stored_ids().is_empty(), "storage empty")
