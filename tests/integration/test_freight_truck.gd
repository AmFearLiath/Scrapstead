extends TestSuite
## Business level 4 (docs/freight-truck.md): the loading dock collects bales,
## Mira loads the company truck and drives to the industrial estate, big
## orders are delivered only by truck, and everything survives a restart.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game(level: int = 4) -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	unlock_business_level(scene, level)
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "freight-test-%d" % _credits, "test")


func _place_near(scene: Node, placeable_id: String, near: Vector2i) -> String:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 50):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := near + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != distance or not placed.check_placement(definition, anchor, 0)["ok"]:
					continue
				_credit(scene, placed.get_price(definition))
				return placed.place(placeable_id, anchor, 0)["uid"]
	return ""


func _dock(scene: Node) -> LoadingDock:
	var uid: String = _place_near(scene, "loading_dock", Vector2i(30, -30))
	check(not uid.is_empty(), "loading dock placed")
	return scene.get_placed().get_node_for(uid) as LoadingDock


func _buy_truck(scene: Node) -> void:
	_credit(scene, 1800)
	check_eq(scene.get_upgrades().purchase("company_truck", scene.get_wallet()), UpgradeProgress.PurchaseResult.OK,
		"truck bought")


func _bale(scene: Node, item_id: String) -> ScrapItem:
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	var item: ScrapItem = load("res://scenes/interaction/ScrapItem.tscn").instantiate()
	item.object_id = "test_bale_%d" % randi()
	item.definition = catalog.get_definition(item_id)
	scene.add_child(item)
	return item


func test_data_and_texts() -> void:
	var levels: BusinessLevels = load("res://data/business/business_levels.tres")
	check_eq(levels.levels.size(), 5, "levels 0 to 4")
	check_eq(int(levels.levels[4]["fee"]), 3000, "level 4 fee")
	var mira: EmployeeProfile = load("res://data/employees/mira.tres")
	check(mira.validate().is_empty(), "Mira valid")
	check_eq([mira.focus, mira.requires_placed, mira.requires_owned], ["freight", "loading_dock", "company_truck"],
		"Mira drives, comes with dock and truck")
	var dock_def: PlaceableDefinition = load("res://data/placeables/loading_dock.tres")
	check(dock_def.validate().is_empty(), "dock valid: %s" % ", ".join(dock_def.validate()))
	check_eq(dock_def.level_limits[4], 1, "one dock from level 4")
	check_eq(dock_def.level_limits[3], 0, "none before")
	var table: OrderTable = load("res://data/orders/yard_orders.tres")
	check(table.validate(load("res://data/items/item_catalog.tres")).is_empty(), "orders valid")
	var freight: int = 0
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	for order: OrderDefinition in table.orders:
		if not order.freight:
			continue
		freight += 1
		var counter_value: int = 0
		for item_id: String in order.get_target_counts():
			counter_value += catalog.get_definition(item_id).sell_value * int(order.get_target_counts()[item_id])
		check(order.reward_credits > roundi(counter_value * 1.25), "%s pays more than a plain truck sale" % order.id)
		# Rail orders (docs/region.md, Etappe 3) go with the freight wagon instead.
		check(order.unlock_conditions.has("owns:company_truck") or RailSiding.is_rail_order(order),
			"%s needs the truck or the siding" % order.id)
	check_eq(freight, 8, "six big truck orders and two rail orders")
	var keys: PackedStringArray = ["business.level.4.name", "business.unlock.truck", "placeable.loading_dock.name",
		"upgrade.company_truck.name", "staff.mira.role", "staff.mira.loads.1", "staff.mira.back.2", "ui.dock.rules",
		"ui.dock.returned", "ui.orders.section.freight", "industry.hartwig", "order.freight_holm_wood.title",
		"scrappy.business_level_4.2", "ui.staff.activity.driving", "ui.action.dock_send"]
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_big_orders_have_own_slots_and_skip_the_counter() -> void:
	var scene: Node = await _new_game()
	var orders: YardOrders = scene.yard_orders
	orders.apply_save_state({})
	check(orders.get_offered_orders().filter(func(o: OrderDefinition) -> bool: return o.freight).is_empty(),
		"no big orders without a truck")
	_buy_truck(scene)
	orders.refresh_offers()
	var offered: Array = orders.get_offered_orders().filter(func(o: OrderDefinition) -> bool: return o.freight)
	check_eq(offered.size(), YardOrders.FREIGHT_SLOTS, "two big orders offered beside the neighbours'")
	check(orders.accept_order("order_freight_hartwig_steel") or orders.accept_order(offered[0].id), "accepted")
	var order_id: String = ""
	for entry: Dictionary in orders.get_active_orders():
		if (entry["definition"] as OrderDefinition).freight:
			order_id = (entry["definition"] as OrderDefinition).id
	var definition: OrderDefinition = orders.table.get_definition(order_id)
	var item_id: String = definition.get_target_counts().keys()[0]
	check(not orders.needs_item(item_id), "the counter logic ignores big orders")
	check(orders.freight_need(item_id) > 0, "the big order needs it")
	# The counter never serves a big order.
	var bale: ScrapItem = _bale(scene, item_id)
	var result: Dictionary = orders.deliver_items([bale] as Array[ScrapItem], null)
	check((result["consumed_items"] as Array).is_empty(), "counter delivery skips big orders")
	bale.queue_free()
	# The truck delivers partly, then completes.
	var need: Dictionary = definition.get_target_counts()
	var first: Array = [item_id]
	var partial: Dictionary = orders.deliver_freight(first, null)
	check_eq((partial["consumed"] as Array).size(), 1, "partial delivery counts")
	var rest: Array = []
	for id: String in need:
		for index: int in int(need[id]):
			rest.append(id)
	rest.erase(item_id)
	rest.append("bale_wood")
	check(orders.freight_completable(rest), "the rest finishes it")
	var before: int = scene.get_wallet().get_balance()
	var done: Dictionary = orders.deliver_freight(rest, scene.get_wallet())
	check(done["completed"].has(order_id), "big order completed")
	check_eq(scene.get_wallet().get_balance() - before, definition.reward_credits, "reward paid")
	check(int(done["remaining"].size()) >= 1, "what no order needs is left over")


func test_dock_truck_and_mira() -> void:
	var scene: Node = await _new_game()
	var dock: LoadingDock = _dock(scene)
	check(not dock.has_truck(), "no truck yet")
	check(scene.worker4.get_presence() == YardWorker.Presence.ABSENT, "no driver without a truck")
	_buy_truck(scene)
	check(dock.has_truck() and dock.is_truck_home(), "truck parked at the dock")
	check((dock.get_node("Truck") as Node3D).visible, "truck visible")
	check_eq(scene.worker4.get_presence(), YardWorker.Presence.AVAILABLE, "Mira shows up")
	# Bales from the basket onto the ramp.
	var inventory: CarryInventory = scene.get_inventory()
	for index: int in 2:
		var bale: ScrapItem = _bale(scene, "bale_steel")
		scene._objects[bale.object_id] = bale
		bale.set_state(ScrapItem.State.CARRIED)
		inventory.add(bale.object_id, "bale_steel")
	var ramp: DockControls = dock.get_node("Ramp") as DockControls
	check_eq(ramp.get_action_key(), "ui.action.dock_unload", "E unloads bales")
	check(ramp.interact(scene._context)["success"], "unloaded")
	check_eq(dock.get_bale_count(), 2, "two bales wait")
	check(not dock.wants_departure(), "below the threshold of %d" % dock.get_departure())
	# Without a driver nothing leaves, even when asked.
	check(ramp.interact(scene._context)["success"], "send off requested")
	check(dock.wants_departure(), "the dock wants to go")
	await wait_physics_frames(30)
	check(dock.is_truck_home(), "but no driver: the truck stays")
	# Mira hired: she walks over, loads, drives.
	var mira: YardWorker = scene.worker4
	_credit(scene, 500)
	check(mira.hire()["success"], "Mira hired")
	for frame: int in 900:
		if dock.is_truck_away():
			break
		await wait_physics_frames(1)
	check(dock.is_truck_away(), "the truck left")
	check_eq(dock.get_load().size(), 2, "with two bales")
	await wait_physics_frames(2)
	check(mira.is_driving() and not mira.visible, "Mira sits in the cab")
	await wait_physics_frames(60)
	check((dock.get_node("Truck") as Node3D).global_position.distance_to(dock.get_node("TruckPark").global_position) > 1.0,
		"the truck drives off")
	var before: int = scene.get_wallet().get_balance()
	dock.advance_trip(dock.trip_seconds)
	check(dock.is_truck_home(), "back home")
	var expected: int = 2 * roundi(22 * dock.price_factor) - 2 * dock.driver_wage
	check_eq(scene.get_wallet().get_balance() - before, expected, "wholesale price minus Mira's wage")
	await wait_physics_frames(3)
	check(not mira.is_driving() and mira.visible, "Mira climbs out")
	check_eq(dock.get_trip_count(), 1, "one trip")


func test_workers_bring_bales_and_save_on_the_road() -> void:
	var scene: Node = await _new_game()
	var dock: LoadingDock = _dock(scene)
	_buy_truck(scene)
	var mira: YardWorker = scene.worker4
	_credit(scene, 500)
	check(mira.hire()["success"], "Mira hired")
	check(scene._chain_machines().has(dock), "bales go to the dock now")
	# A bale on Mira's hands goes to the ramp, not the counter.
	var bale: ScrapItem = _bale(scene, "bale_copper")
	bale.set_state(ScrapItem.State.CARRIED)
	mira._carrying.append(bale)
	mira._next_task()
	check_eq(mira._task, YardWorker.Task.TO_MACHINE, "to the ramp")
	check(mira._machine_target == dock, "the dock is the target")
	for frame: int in 900:
		if dock.get_bale_count() > 0:
			break
		await wait_physics_frames(1)
	check_eq(dock.get_bale_count(), 1, "bale on the ramp")
	# Leave now, save on the road.
	dock.cycle_departure()
	dock.request_departure()
	for frame: int in 900:
		if dock.is_truck_away():
			break
		await wait_physics_frames(1)
	check(dock.is_truck_away(), "on the road")
	dock.advance_trip(20.0)
	var departure: int = dock.get_departure()
	var left: float = dock.get_trip_left()
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(5)
	var restored: LoadingDock = scene.get_placed().get_nodes_of("loading_dock")[0] as LoadingDock
	check(restored.is_truck_away(), "still on the road after loading")
	check(absf(restored.get_trip_left() - left) < 1.0, "same time left")
	check_eq(restored.get_load(), ["bale_copper"] as Array[String], "same load")
	check_eq(restored.get_departure(), departure, "threshold kept")
	check(scene.worker4.is_hired() and scene.worker4.is_driving(), "Mira back in the cab")
	restored.advance_trip(restored.trip_seconds)
	await wait_physics_frames(3)
	check(restored.is_truck_home() and not scene.worker4.is_driving(), "home again")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
