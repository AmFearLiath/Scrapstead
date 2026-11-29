extends TestSuite
## Business buildings (docs/yard-buildings.md): the workshop speeds up machines
## in reach, the break container the staff in reach, the office adds an order
## slot; effects follow every change of the layout and a restart.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game(level: int = 2) -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	unlock_business_level(scene, level)
	return scene


func _place_near(scene: Node, placeable_id: String, near: Vector2i, accept: Callable = Callable()) -> String:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 40):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := near + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != distance or not placed.check_placement(definition, anchor, 0)["ok"]:
					continue
				_credits += 1
				scene.get_wallet().credit(placed.get_price(definition), "building-test-%d" % _credits, "test")
				var uid: String = placed.place(placeable_id, anchor, 0)["uid"]
				if not accept.is_valid() or accept.call(uid):
					return uid
				placed.remove(uid)
	return ""


func test_data_texts_and_levels() -> void:
	var scene: Node = await _new_game(0)
	var placed: PlacedObjects = scene.get_placed()
	var expected: Dictionary = {"break_container": 1, "workshop": 2, "office_container": 2}
	for placeable_id: String in expected:
		var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
		check(definition != null and definition.category == "buildings", "%s in the buildings tab" % placeable_id)
		check_eq(placed.get_level_for_more(definition), expected[placeable_id], "%s level" % placeable_id)
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["build.category.buildings", "placeable.break_container.name",
				"placeable.break_container.description", "placeable.workshop.name", "placeable.workshop.description",
				"placeable.office_container.name", "placeable.office_container.description", "ui.action.read_sign",
				"ui.building.workshop_speeds", "ui.building.workshop_none", "ui.building.break_effect",
				"ui.building.office_effect", "business.unlock.break_container", "business.unlock.buildings_2"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_workshop_speeds_up_machines_in_reach() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	var press_uid: String = _place_near(scene, "scrap_press", Vector2i(30, -40))
	var press: ScrapPress = placed.get_node_for(press_uid) as ScrapPress
	var base: float = press.get_cycle_seconds()
	var workshop_uid: String = _place_near(scene, "workshop", Vector2i(30, -40), func(uid: String) -> bool:
		return (placed.get_node_for(uid) as YardBuilding).covers(press.global_position))
	if not check(not workshop_uid.is_empty(), "workshop next to the press"):
		return
	await wait_process_frames(2)
	var workshop: YardBuilding = placed.get_node_for(workshop_uid) as YardBuilding
	check(is_equal_approx(press.get_cycle_seconds(), base * workshop.time_factor), "press runs faster")
	check(workshop.get_machines_in_reach().has(press), "the workshop knows it")
	var sign: YardBuildingSign = workshop.get_node("Door") as YardBuildingSign
	check(sign.get_prompt_detail(scene._context).contains(tr(press.profile.name_key)), "the sign names the press")
	# The build preview names what it would speed up at the aimed spot.
	var mode: BuildMode = scene.get_node("BuildMode")
	scene.enter_build_mode()
	mode.select(placed.catalog.get_definition("workshop"))
	mode.aim_at(workshop.global_position)
	await wait_process_frames(2)
	check(scene.build_menu._building_line(placed.catalog.get_definition("workshop")).contains(
		tr(press.profile.name_key)), "preview line names the press")
	scene.exit_build_mode()
	check(placed.remove(workshop_uid)["ok"], "workshop into storage")
	await wait_process_frames(2)
	check(is_equal_approx(press.get_cycle_seconds(), base), "back to normal speed")
	var far: String = YardBuilding.effect_line(YardBuilding.Kind.WORKSHOP, [], 15.0, 0.8)
	check(far.contains("15"), "without machines it says how close it must be")


func test_break_container_speeds_up_the_staff_in_reach() -> void:
	var scene: Node = await _new_game(1)
	var placed: PlacedObjects = scene.get_placed()
	var juri: YardWorker = scene.get_worker()
	check(is_equal_approx(juri._work_factor(), 1.0), "normal speed without a container")
	var uid: String = _place_near(scene, "break_container", Vector2i(20, -20))
	check(not uid.is_empty(), "break container placed")
	var container: YardBuilding = placed.get_node_for(uid) as YardBuilding
	check(is_equal_approx(scene._work_factor_at(container.global_position + Vector3(3, 0, 3)),
		container.time_factor), "faster in reach")
	check(is_equal_approx(scene._work_factor_at(container.global_position + Vector3(40, 0, 0)), 1.0),
		"normal far away")
	var sign: YardBuildingSign = container.get_node("Door") as YardBuildingSign
	check(sign.get_prompt_detail(scene._context).contains("20"), "the sign gives the reach")
	juri.global_position = container.global_position + Vector3(2, 0, 3)
	check(is_equal_approx(juri._work_factor(), container.time_factor), "Juri uses it")


func test_office_adds_an_order_slot() -> void:
	var scene: Node = await _new_game()
	var orders: YardOrders = scene.yard_orders
	var before: int = orders.get_max_active()
	var uid: String = _place_near(scene, "office_container", Vector2i(20, -20))
	check(not uid.is_empty(), "office placed")
	await wait_process_frames(2)
	check_eq(orders.get_max_active(), before + 1, "one more order at a time")
	check(orders.offer_factor < 1.0, "offers come sooner")
	var office: YardBuilding = scene.get_placed().get_node_for(uid) as YardBuilding
	check_eq((office.get_node("Door") as YardBuildingSign).get_prompt_detail(scene._context),
		tr("ui.building.office_effect"), "the sign says what it does")
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(scene.yard_orders.get_max_active(), before + 1, "still after loading")
	scene.get_placed().remove(scene.get_placed().get_entries().filter(func(entry: Dictionary) -> bool:
		return entry["node"] is YardBuilding)[0]["uid"])
	await wait_process_frames(2)
	check_eq(scene.yard_orders.get_max_active(), before, "gone with the office")
