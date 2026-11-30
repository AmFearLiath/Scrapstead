extends TestSuite
## Neighbor orders (F1, docs/quest-mission-event-system.md):
## offering, acceptance, partial delivery, SellStation priority, deadlines,
## repeatability with cooldown, save/load, and loading legacy saves without "orders".

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_tree().paused = false
	tree.root.get_node("SaveService").delete_save()


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	return scene


func _make_item(scene: Node, item_id: String, obj_id: String) -> ScrapItem:
	var item: ScrapItem = scene.deliveries.item_scene.instantiate()
	item.object_id = obj_id
	item.definition = scene.item_catalog.get_definition(item_id)
	scene.world_objects_root.add_child(item)
	scene._objects[obj_id] = item
	return item


func test_order_table_valid_and_translated() -> void:
	var table: OrderTable = load("res://data/orders/yard_orders.tres")
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	check(table != null and table.orders.size() >= 8, "yard_orders.tres has 8-12 orders (%d)" % table.orders.size())
	check(table.validate(catalog).is_empty(), "order table valid: %s" % ", ".join(table.validate(catalog)))
	var clients: Dictionary = {}
	var has_loose: bool = false
	var has_bale: bool = false
	for def: OrderDefinition in table.orders:
		clients[def.client_key] = true
		var direct_value: float = 0.0
		for target: Dictionary in def.targets:
			var item_id: String = str(target["item"])
			var item_def: ItemDefinition = catalog.get_definition(item_id)
			direct_value += _best_value(item_def, catalog) * int(target["count"])
			if item_id.begins_with("bale_"):
				has_bale = true
			else:
				has_loose = true
		# Big orders (docs/freight-truck.md) pay above the truck's wholesale
		# price (+25 %), up to 80 % above the counter.
		# Balance pass 29.11. (docs/balance-report.md): an order beats the best
		# way to sell the same goods, pressed included.
		var min_reward: int = ceili(direct_value * (1.26 if def.freight else 1.10))
		var max_reward: int = floori(direct_value * (1.8 if def.freight else 1.40))
		check(def.reward_credits >= min_reward and def.reward_credits <= max_reward,
			"%s reward %d within its band above best sale %.1f (%d..%d)" % [def.id, def.reward_credits, direct_value, min_reward, max_reward])
		for locale: String in ["de", "en"]:
			TranslationServer.set_locale(locale)
			for key: String in [def.client_key, def.title_key, def.description_key]:
				if not key.is_empty():
					check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")
	check(clients.size() >= 4, "all 4 neighbors represented")
	check(has_loose and has_bale, "mix of loose and bale orders")


func test_accept_partial_delivery_and_sell_station_priority() -> void:
	var scene: Node = await _new_game()
	var orders: YardOrders = scene.yard_orders
	check(orders != null, "YardOrders node present")
	var offered: Array[OrderDefinition] = orders.get_offered_orders()
	check(offered.size() >= 1, "at least one order offered initially")
	check_eq(offered[0].id, "order_pohl_wood_01", "unlocked wood order offered")
	check(orders.accept_order("order_pohl_wood_01"), "accept offered order")
	check_eq(orders.get_active_orders().size(), 1, "one active order")

	# Carry 2 wood offcuts + 1 empty can -> SellStation gives wood to order (partial) and sells can.
	var inv: CarryInventory = scene.get_inventory()
	var w1: ScrapItem = _make_item(scene, "scrap_wood_offcut", "test_wood_1")
	var w2: ScrapItem = _make_item(scene, "scrap_wood_offcut", "test_wood_2")
	var c1: ScrapItem = _make_item(scene, "scrap_empty_can", "test_can_1")
	check(inv.add(w1.object_id, w1.definition.id), "add wood 1")
	check(inv.add(w2.object_id, w2.definition.id), "add wood 2")
	check(inv.add(c1.object_id, c1.definition.id), "add can 1")

	var counter: SellStation = scene._first_of_type("SellStation") as SellStation
	var start_credits: int = scene.get_wallet().get_balance()
	counter.interact(scene._context)
	var quote: Dictionary = counter.create_quote()
	var can_value: int = scene.item_catalog.get_definition("scrap_empty_can").sell_value
	check_eq(quote["total"], can_value, "only non-order can counted in credits on partial delivery")
	var res: Dictionary = counter.confirm_sale(quote)
	check(res["success"], "partial delivery + sale confirmed")
	check_eq(scene.get_wallet().get_balance(), start_credits + can_value, "can value paid")
	check(inv.is_empty(), "inventory emptied")
	var active: Array[Dictionary] = orders.get_active_orders()
	check_eq(active.size(), 1, "order still active after partial delivery")
	check_eq(int(active[0]["delivered"]["scrap_wood_offcut"]), 2, "2 of 4 wood delivered")

	# Deliver remaining 2 wood offcuts -> completes order and pays 12 Cr reward.
	var w3: ScrapItem = _make_item(scene, "scrap_wood_offcut", "test_wood_3")
	var w4: ScrapItem = _make_item(scene, "scrap_wood_offcut", "test_wood_4")
	inv.add(w3.object_id, w3.definition.id)
	inv.add(w4.object_id, w4.definition.id)
	counter.interact(scene._context)
	var quote2: Dictionary = counter.create_quote()
	check_eq(quote2["total"], _reward("order_pohl_wood_01"), "order reward quoted on completion")
	var res2: Dictionary = counter.confirm_sale(quote2)
	check(res2["success"], "order completion confirmed")
	check_eq(scene.get_wallet().get_balance(), start_credits + can_value + _reward("order_pohl_wood_01"), "reward credited")
	check_eq(orders.get_active_orders().size(), 0, "order removed from active")
	check_eq(orders.get_completion_count("order_pohl_wood_01"), 1, "completion counted")


func test_deadline_expiry_and_repeatability() -> void:
	var scene: Node = await _new_game()
	var orders: YardOrders = scene.yard_orders
	# Build a custom short-lived order in a fresh table to test deadline + repeat cooldown.
	var timed := OrderDefinition.new()
	timed.id = "test_timed_01"
	timed.client_key = "neighbor.pohl"
	timed.title_key = "order.pohl_wood_01.title"
	timed.targets = [{"item": "scrap_rusted_bolt", "count": 2}]
	timed.reward_credits = 15
	timed.time_limit_minutes = 1.0
	timed.repeatable = true
	timed.cooldown_minutes = 0.5
	var custom_table := OrderTable.new()
	custom_table.orders = [timed]
	custom_table.offer_interval_seconds = 10.0
	orders.table = custom_table
	orders.apply_save_state({})
	orders.setup(scene._story, scene._upgrades, scene.placed)

	check(orders.accept_order("test_timed_01"), "timed order accepted")
	var expired_ids: Array[String] = []
	orders.order_expired.connect(func(id: String) -> void: expired_ids.append(id))
	orders.advance(61.0)
	check_eq(expired_ids.size(), 1, "order expired after 60s")
	check_eq(orders.get_active_orders().size(), 0, "no active order after expiry")
	check(orders.get_offered_orders().is_empty(), "on cooldown immediately after expiry")
	orders.advance(35.0)
	check_eq(orders.get_offered_orders().size(), 1, "repeatable order offered again after cooldown")


func test_save_load_and_legacy_save_without_orders() -> void:
	var scene: Node = await _new_game()
	var orders: YardOrders = scene.yard_orders
	orders.accept_order("order_pohl_wood_01")
	var w1: ScrapItem = _make_item(scene, "scrap_wood_offcut", "save_wood_1")
	scene.get_inventory().add(w1.object_id, w1.definition.id)
	orders.deliver_from_inventory(scene.get_inventory(), scene.item_catalog, scene.get_wallet())
	check(_session.request_save(scene.create_snapshot()), "save with orders succeeds")

	# Continue and verify partial order progress restored.
	check(_session.continue_game(), "continue_game succeeds")
	var reloaded: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var active: Array[Dictionary] = reloaded.yard_orders.get_active_orders()
	check_eq(active.size(), 1, "active order restored")
	check_eq(int(active[0]["delivered"]["scrap_wood_offcut"]), 1, "partial progress restored")

	# Legacy save without "orders" key must load cleanly without error.
	var save_svc: Node = tree.root.get_node("SaveService")
	var legacy: Dictionary = save_svc.load_game()["data"]
	legacy.erase("orders")
	check(save_svc.validate_save_data(legacy), "legacy save without orders validates")
	check(save_svc.save_game(legacy)["ok"], "legacy save written")
	check(_session.continue_game(), "continue_game loads legacy save without orders")
	var legacy_scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(legacy_scene.yard_orders.get_active_orders().size(), 0, "legacy save starts with no active orders")
	check(legacy_scene.yard_orders.get_offered_orders().size() >= 1, "legacy save offers unlocked orders")


func test_order_board_panel_opens_accepts_and_fulfills() -> void:
	var scene: Node = await _new_game()
	var board: Interactable = scene.get_world_object("p0_inspect_board_01")
	check(board != null, "notice board present")
	var player: Node3D = scene.get_node("Player")
	player.place(board.get_interaction_point() + Vector3(-0.4, 0.1, 0.4), PI * 0.75)
	await wait_physics_frames(2)

	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		check(tr(board.get_action_key()) != board.get_action_key(), "board action translated (%s)" % locale)
	TranslationServer.set_locale("de")

	send_action("interact")
	await wait_physics_frames(2)
	var panel: Control = scene.get_node("HUD/OrderBoardPanel")
	check(panel.visible, "order board panel opens on interact")
	var accept_btn: Button = panel.find_child("Accept_order_pohl_wood_01", true, false) as Button
	check(accept_btn != null and not accept_btn.disabled, "accept button present and enabled")
	accept_btn.pressed.emit()
	await wait_physics_frames(2)
	check_eq(scene.yard_orders.get_active_orders().size(), 1, "order accepted via panel")

	send_action("pause_menu")
	await wait_physics_frames(2)
	check(not panel.visible, "order board panel closes on Esc")

	var start_credits: int = scene.get_wallet().get_balance()
	for i: int in 4:
		var w: ScrapItem = _make_item(scene, "scrap_wood_offcut", "panel_wood_%d" % i)
		scene.get_inventory().add(w.object_id, w.definition.id)
	var counter: SellStation = scene._first_of_type("SellStation") as SellStation
	counter.interact(scene._context)
	var res: Dictionary = counter.confirm_sale(counter.create_quote())
	check(res["success"], "order fulfilled at sell counter")
	check_eq(scene.get_wallet().get_balance(), start_credits + _reward("order_pohl_wood_01"), "reward credited after panel accept")
	check_eq(scene.yard_orders.get_completion_count("order_pohl_wood_01"), 1, "completion recorded")


func test_juri_fulfills_active_orders_before_selling_or_processing() -> void:
	var scene: Node = await _new_game()
	var orders: YardOrders = scene.yard_orders
	check(orders.accept_order("order_pohl_wood_01"), "accepted wood order")

	# Place a scrap press so Juri would normally feed wood into it instead of selling.
	var placed: PlacedObjects = scene.placed
	var press_def: PlaceableDefinition = placed.catalog.get_definition("scrap_press")
	unlock_business_level(scene, 1)
	scene.get_wallet().credit(300, "test-setup", "test")
	for dx: int in range(-6, 8):
		var cell := Vector2i(60 + dx, -45)
		if placed.check_placement(press_def, cell, 0)["ok"]:
			placed.place("scrap_press", cell, 0)
			break

	# Prepare Juri and spawn 4 wood offcuts at the drop-off spot.
	var up_def: UpgradeDefinition = scene.get_upgrades().get_catalog().get_definition("yard_entrance")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries.deliver_next()
	deliveries.deliver_next()
	for item: ScrapItem in deliveries.get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	deliveries._timer = 100000.0
	var worker: YardWorker = scene.get_worker()
	worker.hire()

	var drop_pos: Vector3 = deliveries.global_position
	for i: int in 4:
		var w: ScrapItem = _make_item(scene, "scrap_wood_offcut", "juri_order_wood_%d" % i)
		w.drop_at(drop_pos + Vector3((i - 1.5) * 0.35, 0.13, 0.0), 0.0)
	var credits_before: int = scene.get_wallet().get_balance()

	Engine.time_scale = 4.0
	var waited: float = 0.0
	while waited < 90.0 and orders.get_completion_count("order_pohl_wood_01") == 0:
		await tree.physics_frame
		waited += 4.0 / Engine.physics_ticks_per_second
	Engine.time_scale = 1.0

	check_eq(orders.get_completion_count("order_pohl_wood_01"), 1, "Juri completed active wood order")
	check_eq(scene.get_wallet().get_balance(), credits_before + _reward("order_pohl_wood_01"), "order reward credited instead of regular sale/press")


## Best sale value of one piece: direct, or as its share of a bale.
func _best_value(item_def: ItemDefinition, catalog: ItemCatalog) -> float:
	var best: float = float(item_def.sell_value)
	for path: String in ["res://data/materials/steel.tres", "res://data/materials/copper.tres",
			"res://data/materials/wood.tres"]:
		var group: MaterialGroup = load(path)
		if group.items.has(item_def.id):
			best = maxf(best, float(catalog.get_definition(group.bale_item).sell_value) / group.pieces_per_bale)
	return best


func _reward(order_id: String) -> int:
	return (load("res://data/orders/yard_orders.tres") as OrderTable).get_definition(order_id).reward_credits


## The player picks at the counter what to hand in or sell (feedback 29.11.):
## unticked lines stay in the basket.
func test_counter_sells_only_what_is_ticked() -> void:
	var scene: Node = await _new_game()
	var orders: YardOrders = scene.yard_orders
	check(orders.accept_order("order_pohl_wood_01"), "wood order accepted")
	var inv: CarryInventory = scene.get_inventory()
	for object_id: String in ["sel_wood_1", "sel_wood_2"]:
		var wood: ScrapItem = _make_item(scene, "scrap_wood_offcut", object_id)
		inv.add(wood.object_id, wood.definition.id)
	var can: ScrapItem = _make_item(scene, "scrap_empty_can", "sel_can_1")
	inv.add(can.object_id, can.definition.id)
	var coil: ScrapItem = _make_item(scene, "scrap_wire_coil", "sel_coil_1")
	inv.add(coil.object_id, coil.definition.id)
	var counter: SellStation = scene._first_of_type("SellStation") as SellStation
	counter.interact(scene._context)
	var keys: Array = counter.create_quote()["lines"].map(func(line: Dictionary) -> String: return line["key"])
	check(keys.has("order:order_pohl_wood_01") and keys.has("item:scrap_empty_can")
		and keys.has("item:scrap_wire_coil"), "a line per order and per kind: %s" % str(keys))
	# Keep the coil for the stripper, keep the wood for later: only the can is sold.
	var quote: Dictionary = counter.create_quote({"item:scrap_wire_coil": true, "order:order_pohl_wood_01": true,
		"item:scrap_wood_offcut": true})
	var can_value: int = scene.item_catalog.get_definition("scrap_empty_can").sell_value
	check_eq(quote["total"], can_value, "only the can is paid")
	var before: int = scene.get_wallet().get_balance()
	check(counter.confirm_sale(quote)["success"], "sold")
	check_eq(scene.get_wallet().get_balance(), before + can_value, "can paid")
	check_eq(inv.get_entries().size(), 3, "wood and coil still in the basket")
	check_eq(int(orders.get_active_orders()[0]["delivered"].get("scrap_wood_offcut", 0)), 0, "nothing handed in")
	# Untick only the coil: the wood goes to the order.
	var second: Dictionary = counter.create_quote({"item:scrap_wire_coil": true})
	check(counter.confirm_sale(second)["success"], "handed in")
	check_eq(int(orders.get_active_orders()[0]["delivered"]["scrap_wood_offcut"]), 2, "wood handed in")
	check_eq(inv.get_entries().size(), 1, "the coil stays")
	var panel: Control = scene.sell_panel
	counter.interact(scene._context)
	panel.open(counter)
	panel.set_line_selected("item:scrap_wire_coil", false)
	check(panel.get_quote()["object_ids"].is_empty(), "nothing ticked")
	check(panel.get_node("%ConfirmButton").disabled, "then the button is off")
	panel._close({})
