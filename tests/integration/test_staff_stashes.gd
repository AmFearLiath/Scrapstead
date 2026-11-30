extends TestSuite
## Juri searches yard stashes when idle (F5):
## - toggle OFF: he leaves stashes alone and waits
## - toggle ON: he searches nearby stashes (requiring tools if needed) and sells or feeds found items
## - toggle state survives save/continue.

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


func _prepare(scene: Node) -> YardWorker:
	_buy(scene, "yard_entrance")
	scene.get_wallet().credit(20, "test-fee", "test")
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries.deliver_next()
	deliveries.deliver_next()
	for item: ScrapItem in deliveries.get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	deliveries._timer = 100000.0
	var worker: YardWorker = scene.get_worker()
	worker.hire()
	# Juri's role (30.11.): drop-off and yard finds, so the rule starts on.
	check(worker.is_searching_stashes(), "Juri searches stashes by default")
	worker.toggle_search_stashes()
	return worker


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


func test_toggle_off_does_not_search_and_toggle_on_searches_and_sells() -> void:
	var scene: Node = await _new_game()
	var worker: YardWorker = _prepare(scene)
	check(not worker.is_searching_stashes(), "stash searching starts off")
	var searched_ids: Array[String] = []
	worker.searched_stash.connect(func(stash_id: String, _items: Array) -> void: searched_ids.append(stash_id))

	# With toggle OFF, Juri stays waiting on an empty yard.
	await _work_until(func() -> bool: return false, 8.0)
	check(searched_ids.is_empty(), "does not search stashes when toggle is off")

	# Toggle ON via StaffPanel.
	var panel: Control = scene.get_node("HUD/StaffPanel")
	panel.open(worker)
	var toggle: CheckButton = panel.find_child("SearchStashesToggle", true, false) as CheckButton
	check(toggle != null and toggle.visible, "SearchStashesToggle visible in StaffPanel")
	toggle.button_pressed = true
	await wait_physics_frames(2)
	panel.close()
	check(worker.is_searching_stashes(), "toggle switched on via StaffPanel")

	var searched: bool = await _work_until(func() -> bool: return not searched_ids.is_empty(), 80.0)
	check(searched, "Juri searched a stash when idle")
	var sold_before: int = worker.get_stats()["items"]
	var sold_found: bool = await _work_until(func() -> bool:
		return worker.get_stats()["items"] > sold_before, 90.0)
	check(sold_found, "Juri picked up and sold the found stash items")


func test_search_stashes_rule_survives_save_and_continue() -> void:
	var scene: Node = await _new_game()
	var worker: YardWorker = _prepare(scene)
	worker.toggle_search_stashes()
	check(worker.is_searching_stashes(), "rule enabled")
	check(_session.request_save(scene.create_snapshot()), "save succeeds")
	check(_session.continue_game(), "continue_game succeeds")
	var reloaded: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(reloaded.get_worker().is_searching_stashes(), "search_stashes rule restored")
