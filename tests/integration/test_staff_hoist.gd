extends TestSuite
## Juri uses the hoist (F4): without a hoist he reports it is missing; with
## hoist and handcart he fetches the hoist, frees the stuck beam, returns the
## hoist, fetches the cart and sells the beam. Tool state survives save/load.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()
	Engine.time_scale = 1.0


func after_each() -> void:
	Engine.time_scale = 1.0
	tree.root.get_node("SaveService").delete_save()


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	return scene


func _buy(scene: Node, ware_id: String) -> void:
	var definition: UpgradeDefinition = scene.get_upgrades().get_catalog().get_definition(ware_id)
	scene.get_wallet().credit(definition.price, "test-" + ware_id, "test")
	check(scene.get_upgrades().purchase(ware_id, scene.get_wallet()) == UpgradeProgress.PurchaseResult.OK,
		"%s bought" % ware_id)


func _prepare(scene: Node, with_hoist: bool, with_cart: bool) -> YardWorker:
	_buy(scene, "yard_entrance")
	if with_hoist:
		_buy(scene, "tool_hoist")
	if with_cart:
		_buy(scene, "upgrade_carry_basket")
		_buy(scene, "upgrade_handcart")
	scene.get_wallet().credit(20, "test-fee", "test")
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries.deliver_next()
	deliveries.deliver_next()
	for item: ScrapItem in deliveries.get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	deliveries._timer = 100000.0
	var worker: YardWorker = scene.get_worker()
	worker._search_stashes = false  # exact counts: no stash trips (on by default since 30.11.)
	worker.hire()
	return worker


func _work_until(condition: Callable, game_seconds: float = 160.0) -> bool:
	Engine.time_scale = 4.0
	var waited: float = 0.0
	while waited < game_seconds:
		if condition.call():
			Engine.time_scale = 1.0
			return true
		await tree.physics_frame
		waited += 4.0 / Engine.physics_ticks_per_second
	Engine.time_scale = 1.0
	return condition.call()


func test_without_hoist_juri_reports_missing_tool_and_panel_shows_it() -> void:
	var scene: Node = await _new_game()
	var worker: YardWorker = _prepare(scene, false, false)
	var beam: SalvageableScrap = scene.get_world_object("bulk_metal_beam_01") as SalvageableScrap
	check(beam != null and not beam.is_salvaged(), "beam starts stuck")
	await wait_physics_frames(4)
	check_eq(worker.get_missing_tool(), "hoist", "Juri reports missing hoist")
	check(not beam.is_salvaged(), "beam stays stuck without hoist")
	var panel: Control = scene.get_node("HUD/StaffPanel")
	panel.open(worker)
	var status_label: Label = panel.find_child("Status", true, false) as Label
	check(status_label != null and status_label.text.contains(tr("tool.hoist.name")),
		"staff panel shows missing hoist")
	panel.close()


func test_juri_fetches_hoist_frees_beam_and_sells_with_cart() -> void:
	var scene: Node = await _new_game()
	var worker: YardWorker = _prepare(scene, true, true)
	var beam: SalvageableScrap = scene.get_world_object("bulk_metal_beam_01") as SalvageableScrap
	var freed: bool = await _work_until(func() -> bool: return beam.is_salvaged(), 120.0)
	check(freed, "Juri freed the beam with the hoist")
	var sold: bool = await _work_until(func() -> bool:
		return beam.get_state() == ScrapItem.State.SOLD and worker.get_tool() == "", 180.0)
	check(sold, "Juri fetched the cart, sold the beam and parked the cart")


func test_hoist_survives_save_and_continue() -> void:
	var scene: Node = await _new_game()
	var worker: YardWorker = _prepare(scene, true, true)
	var took_hoist: bool = await _work_until(func() -> bool:
		return worker.get_tool() == YardWorker.TOOL_HOIST, 80.0)
	check(took_hoist, "Juri picked up the hoist")
	check(_session.request_save(scene.create_snapshot()), "save while holding hoist succeeds")
	check(_session.continue_game(), "continue_game succeeds")
	var reloaded: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(reloaded.get_worker().get_tool(), YardWorker.TOOL_HOIST, "hoist tool restored after load")
