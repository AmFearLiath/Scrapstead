extends TestSuite
## Output bale pallet (F6, docs/processing-chain.md):
## press -> conveyor belt -> BalePallet -> Juri picks up and sells the bale,
## and bales on the pallet survive save/continue.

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
	unlock_business_level(scene, 2)
	return scene


func _buy(scene: Node, ware_id: String) -> void:
	var definition: UpgradeDefinition = scene.get_upgrades().get_catalog().get_definition(ware_id)
	scene.get_wallet().credit(definition.price, "test-" + ware_id, "test")
	check(scene.get_upgrades().purchase(ware_id, scene.get_wallet()) == UpgradeProgress.PurchaseResult.OK,
		"%s bought" % ware_id)


func _place_free(placed: PlacedObjects, def_id: String, start_cell: Vector2i) -> String:
	var definition: PlaceableDefinition = placed.catalog.get_definition(def_id)
	for dx: int in range(-10, 12):
		for dz: int in range(-10, 12):
			var cell := start_cell + Vector2i(dx, dz)
			if placed.check_placement(definition, cell, 0)["ok"]:
				var res: Dictionary = placed.place(def_id, cell, 0)
				if res["ok"]:
					return str(res["uid"])
	check(false, "placed %s near %s" % [def_id, str(start_cell)])
	return ""


func _work_until(condition: Callable, game_seconds: float = 120.0) -> bool:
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


func test_bale_pallet_catalog_and_translation() -> void:
	var catalog: PlaceableCatalog = load("res://data/placeables/placeable_catalog.tres")
	var def: PlaceableDefinition = catalog.get_definition("bale_pallet")
	check(def != null, "bale_pallet in placeable_catalog")
	check(def.ports.size() == 1 and def.ports[0]["kind"] == "in", "has conveyor input port")
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		check(tr(def.name_key) != def.name_key, "name translated (%s)" % locale)
		check(tr(def.description_key) != def.description_key, "description translated (%s)" % locale)
	TranslationServer.set_locale("de")


func test_press_belt_pallet_juri_sells_and_save_load() -> void:
	var scene: Node = await _new_game()
	_buy(scene, "yard_entrance")
	scene.get_wallet().credit(300, "test-build", "test")
	var placed: PlacedObjects = scene.placed
	var press_uid: String = _place_free(placed, "scrap_press", Vector2i(60, -45))
	var pallet_uid: String = _place_free(placed, "bale_pallet", Vector2i(60, -35))
	check(not press_uid.is_empty() and not pallet_uid.is_empty(), "press and bale pallet placed")
	check(placed.links.link(press_uid, pallet_uid)["ok"], "conveyor linked press -> bale_pallet")

	var press: ScrapPress = placed.get_node_for(press_uid) as ScrapPress
	var pallet: BalePallet = placed.get_node_for(pallet_uid) as BalePallet
	for i: int in 6:
		press._hopper.append("scrap_rusted_bolt")

	var on_pallet: bool = await _work_until(func() -> bool:
		return not pallet.get_output_items().is_empty(), 40.0)
	check(on_pallet, "pressed bale arrived on bale_pallet via conveyor")

	# Verify save/load keeps the bale on the pallet.
	check(_session.request_save(scene.create_snapshot()), "save with bale on pallet succeeds")
	check(_session.continue_game(), "continue_game succeeds")
	var reloaded: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var reloaded_pallet: BalePallet = reloaded.placed.get_node_for(pallet_uid) as BalePallet
	check(reloaded_pallet != null and not reloaded_pallet.get_output_items().is_empty(),
		"bale on pallet restored after load")

	# Hire Juri and verify he picks up the bale from the pallet and sells it.
	var deliveries: ScrapDeliveries = reloaded.get_deliveries()
	deliveries.deliver_next()
	deliveries.deliver_next()
	for item: ScrapItem in deliveries.get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	deliveries._timer = 100000.0
	var worker: YardWorker = reloaded.get_worker()
	worker.hire()
	var sold_before: int = worker.get_stats()["items"]
	var sold: bool = await _work_until(func() -> bool:
		return reloaded_pallet.get_output_items().is_empty() and worker.get_stats()["items"] > sold_before, 90.0)
	check(sold, "Juri picked up the bale from the pallet and sold it")
