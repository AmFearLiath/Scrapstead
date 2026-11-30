extends TestSuite
## Car wrecks (docs/car-wrecks.md): wreck bays get wrecks from the tow truck,
## parts come off by hold action onto the mat, the bare body goes into a car
## press in reach or is towed away; rims make aluminium bales; all of it
## survives a restart.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game(level: int = 3) -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	unlock_business_level(scene, level)
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "wreck-test-%d" % _credits, "test")


func _place_near(scene: Node, placeable_id: String, near: Vector2i, accept: Callable = Callable()) -> String:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 40):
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


func _bay(scene: Node) -> WreckBay:
	var uid: String = _place_near(scene, "wreck_bay", Vector2i(26, -44))
	check(not uid.is_empty(), "wreck bay placed")
	return scene.get_placed().get_node_for(uid) as WreckBay


## A bay and, one cell to its right, a car press (searches a free spot for both).
func _bay_with_press(scene: Node) -> Array:
	var placed: PlacedObjects = scene.get_placed()
	var bay_def: PlaceableDefinition = placed.catalog.get_definition("wreck_bay")
	var press_def: PlaceableDefinition = placed.catalog.get_definition("car_press")
	for y: int in range(-70, 10):
		for x: int in range(-10, 60):
			var anchor := Vector2i(x, y)
			if not placed.check_placement(bay_def, anchor, 0)["ok"]:
				continue
			_credit(scene, placed.get_price(bay_def))
			var bay_uid: String = placed.place("wreck_bay", anchor, 0)["uid"]
			if placed.check_placement(press_def, anchor + Vector2i(7, 0), 0)["ok"]:
				_credit(scene, placed.get_price(press_def))
				var press_uid: String = placed.place("car_press", anchor + Vector2i(7, 0), 0)["uid"]
				return [placed.get_node_for(bay_uid), placed.get_node_for(press_uid)]
			placed.remove(bay_uid)
	return []


func _strip(bay: WreckBay) -> Array[ScrapItem]:
	var parts: Array[ScrapItem] = []
	while not bay.get_parts_left().is_empty():
		var part: ScrapItem = bay.take_part()
		if part == null:
			break
		parts.append(part)
		part.set_state(ScrapItem.State.CARRIED)
	return parts


func test_data_texts_and_level() -> void:
	var table: WreckTable = load("res://data/wrecks/wreck_table.tres")
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	check(table.validate(catalog).is_empty(), "wreck table valid: %s" % ", ".join(table.validate(catalog)))
	var aluminium: MaterialGroup = load("res://data/materials/aluminium.tres")
	var rim: ItemDefinition = catalog.get_definition("scrap_alu_rim")
	check(catalog.get_definition("bale_aluminium").sell_value > rim.sell_value * aluminium.pieces_per_bale,
		"the aluminium bale beats four loose rims")
	var scene: Node = await _new_game(2)
	var placed: PlacedObjects = scene.get_placed()
	for placeable_id: String in ["wreck_bay", "car_press"]:
		var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
		check_eq(placed.get_offer_status(definition), "locked", "%s locked before level 3" % placeable_id)
		check_eq(placed.get_level_for_more(definition), 3, "%s from level 3" % placeable_id)
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["placeable.wreck_bay.name", "placeable.wreck_bay.description", "machine.car_press.name",
				"machine.car_press.description", "placeable.car_press.description", "item.scrap_alu_rim.name",
				"item.car_battery.name", "item.bale_aluminium.name", "item.bale_car.name", "material.aluminium",
				"ui.wreck.rules", "ui.car_press.rules", "business.unlock.wrecks", "seller.kowalski",
				"ui.action.take_part", "ui.action.tow_body"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_wreck_arrives_and_parts_come_off() -> void:
	var scene: Node = await _new_game()
	var bay: WreckBay = _bay(scene)
	check(not bay.has_wreck(), "empty at first")
	bay._process(bay.table.first_delay_seconds + 0.1)
	check(bay.has_wreck(), "the tow truck brought one")
	check_eq(bay.get_parts_left(), bay.table.parts, "all parts on it")
	var wheel: Node3D = bay._model.get_node_or_null("WheelFL") as Node3D
	check(wheel != null and wheel.visible, "with wheels")
	var controls: WreckControls = bay.get_node("Wreck") as WreckControls
	check(controls.is_interaction_available(), "the wreck can be worked on")
	check(controls.get_hold_duration() > 0.0, "a hold action")
	var result: Dictionary = controls.interact(scene._context)
	check(result["success"], "first part off")
	check_eq(bay.get_mat_items()[0].get_item_id(), "scrap_alu_rim", "a rim on the mat")
	check(not wheel.visible, "its wheel is gone")
	check(scene.get_world_object(bay.get_mat_items()[0].object_id) != null, "part registered in the yard")
	for index: int in bay.table.parts.size() - 1:
		bay.take_part()
	check(bay.has_body(), "stripped down to the body")
	check_eq(bay.get_mat_items().size(), bay.table.parts.size(), "every part on the mat")
	check(bay.take_part() == null, "nothing more to take")
	check(bay.get_removal_problem() != "", "cannot be stored with a wreck on it")


func test_full_mat_blocks() -> void:
	var scene: Node = await _new_game()
	var bay: WreckBay = _bay(scene)
	bay.bring_wreck(0)
	check_eq(bay.get_free_mat_slots(), bay.table.parts.size(), "one wreck fits on the mat")
	while bay.take_part() != null:
		pass
	bay.tow_body()
	bay.bring_wreck(1)
	var controls: WreckControls = bay.get_node("Wreck") as WreckControls
	check_eq(controls.check_requirements(scene._context)["message_key"], "ui.wreck.mat_full",
		"the last wreck's parts still lie there")
	bay.get_mat_items()[0].set_state(ScrapItem.State.CARRIED)
	check(controls.check_requirements(scene._context)["ok"], "room again")


func test_body_towed_without_press() -> void:
	var scene: Node = await _new_game()
	var bay: WreckBay = _bay(scene)
	bay.bring_wreck()
	_strip(bay)
	var controls: WreckControls = bay.get_node("Wreck") as WreckControls
	check_eq(controls.get_action_key(), "ui.action.tow_body", "offers the tow truck")
	var before: int = scene.get_wallet().get_balance()
	var result: Dictionary = controls.interact(scene._context)
	check(result["success"], "towed")
	check_eq(scene.get_wallet().get_balance(), before + bay.table.body_tow_credits, "paid for the body")
	check(not bay.has_wreck(), "bay empty")
	check_eq(bay.get_seconds_until_next(), bay.table.interval_seconds, "next wreck later")


func test_car_press_pulls_the_body_in_reach() -> void:
	var scene: Node = await _new_game()
	var pair: Array = _bay_with_press(scene)
	if not check(pair.size() == 2, "wreck bay and car press side by side"):
		return
	var bay: WreckBay = pair[0]
	var press: CarPress = pair[1]
	check(press.reaches(bay), "in reach")
	check(bay.has_press_in_reach(), "the bay sees the press")
	check(press.pull_body() == null, "nothing to pull yet")
	bay.bring_wreck()
	_strip(bay)
	var controls: WreckControls = bay.get_node("Wreck") as WreckControls
	check(not controls.check_requirements(scene._context)["ok"], "no towing with a press in reach")
	press._process(0.016)
	check(press.is_pressing(), "the press pulled the body")
	check(not bay.has_wreck(), "bay empty again")
	check_eq(press.get_status(), CarPress.STATUS_WORKING, "pressing")
	press._process(press.cycle_seconds + 0.1)
	check_eq(press.get_tray_count(), 1, "car bale on the tray")
	var bale: ScrapItem = press.get_output_items()[0]
	check_eq(bale.get_item_id(), "bale_car", "a car bale")
	check(scene._chain_outputs().has(bale), "workers fetch it")
	check(press.get_removal_problem() != "", "cannot be stored while full")


func test_workers_take_parts_and_rims_go_to_the_press() -> void:
	var scene: Node = await _new_game()
	var bay: WreckBay = _bay(scene)
	bay.bring_wreck()
	var rim: ScrapItem = bay.take_part()
	var juri: YardWorker = scene.get_worker()
	check(juri._is_workable(rim), "Juri may fetch parts from the mat")
	var press_uid: String = _place_near(scene, "scrap_press", Vector2i(40, -52))
	var press: ScrapPress = scene.get_placed().get_node_for(press_uid) as ScrapPress
	check(press.can_accept("scrap_alu_rim"), "the scrap press takes rims")
	juri._carrying.assign([rim])
	check(juri._feed_target() == press, "Juri brings a rim to the press")
	juri._carrying.clear()
	for index: int in 3:
		bay.take_part()
	for item: ScrapItem in bay.get_mat_items():
		if item.get_item_id() == "scrap_alu_rim":
			press.accept_item(item)
	press._process(press.profile.cycle_seconds + 0.1)
	var bales: Array = press.get_output_items().map(func(item: ScrapItem) -> String: return item.get_item_id())
	check(bales.has("bale_aluminium"), "four rims made an aluminium bale: %s" % str(bales))


func test_survives_loading() -> void:
	var scene: Node = await _new_game()
	var bay: WreckBay = _bay(scene)
	bay.bring_wreck(1)
	bay.take_part()
	bay.take_part()
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var restored: WreckBay = scene.get_placed().get_nodes_of("wreck_bay")[0] as WreckBay
	check(restored.has_wreck(), "wreck still there")
	check_eq(restored.get_parts_left().size(), restored.table.parts.size() - 2, "parts left kept")
	check_eq(restored.get_mat_items().size(), 2, "parts on the mat kept")
	check_eq(restored._model_index, 1, "same car")
	check(not (restored._model.get_node("WheelFR") as Node3D).visible, "wheels stay off")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))


## Juri and Hanna strip wrecks when nothing else waits (feedback 29.11.:
## two bays by hand are a chore); a switch in the staff window turns it off.
func test_workers_strip_wrecks() -> void:
	var scene: Node = await _new_game()
	var bay: WreckBay = _bay(scene)
	var juri: YardWorker = scene.get_worker()
	_credit(scene, 200)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	juri._presence = YardWorker.Presence.AVAILABLE
	check(juri.hire()["success"], "Juri hired")
	check(juri.can_strip_wrecks() and not juri.is_stripping_wrecks(), "off for Juri by default (Ole's job)")
	juri._search_stashes = false
	juri.toggle_strip_wrecks()
	for item: ScrapItem in scene.get_deliveries().get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	juri._carrying.clear()
	juri._next_task()
	check(juri._task != YardWorker.Task.TO_WRECK, "no wreck, no trip")
	bay.bring_wreck()
	juri._next_task()
	check_eq(juri._task, YardWorker.Task.TO_WRECK, "goes to the wreck")
	check(juri._bay_target == bay, "this one")
	juri._arrived()
	check_eq(juri._task, YardWorker.Task.STRIPPING, "works on it")
	check(is_equal_approx(juri._timer, bay.table.part_seconds * juri.profile.tool_time_factor * juri._work_factor()),
		"as long as the player would hold E")
	juri._finish_stripping()
	check_eq(bay.get_parts_left().size(), bay.table.parts.size() - 1, "a part came off")
	check_eq(bay.get_mat_items().size(), 1, "it lies on the mat")
	check_eq(juri.get_stats()["stripped"], 1, "counted")
	check_eq(juri.toggle_strip_wrecks()["message_key"], "ui.staff.strip_wrecks_off", "switched off")
	check(juri._find_wreck() == null, "then he leaves the wrecks alone")
	juri.toggle_strip_wrecks()
	# In the running game: the whole wreck comes apart without the player.
	Engine.time_scale = 6.0
	var waited: float = 0.0
	while not bay.get_parts_left().is_empty() and waited < 400.0:
		await tree.physics_frame
		waited += 6.0 / Engine.physics_ticks_per_second
	Engine.time_scale = 1.0
	check(bay.get_parts_left().is_empty(), "stripped by Juri (%d parts left after %.0f s)" % [
		bay.get_parts_left().size(), waited])
	juri.toggle_strip_wrecks()
	var saved: Dictionary = juri.get_save_state()
	check(not bool(saved["strip_wrecks"]), "the switch is saved")
