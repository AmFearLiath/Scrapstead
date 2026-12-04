extends TestSuite
## Community projects (docs/region.md, Etappe 2): three stages per place,
## each a contribution plus goods and/or trips; finished, the place brings
## more, a supplier delivers weekly and the neighbours talk about it.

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
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	_credit(scene, 100)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.clock.speed = 0.0
	unlock_business_level(scene, 2)
	_credit(scene, 1000)
	scene.get_upgrades().purchase("pickup_truck", scene.get_wallet())
	_credit(scene, 2000)
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "project-test-%d" % _credits, "test")


## Delivers what the order wants (items on the pallet, then to the order).
func _fulfil(scene: Node, order_id: String) -> void:
	var definition: OrderDefinition = scene.yard_orders.table.get_definition(order_id)
	var ids: PackedStringArray = []
	var targets: Dictionary = definition.get_target_counts()
	for item_id: String in targets:
		for count: int in int(targets[item_id]):
			ids.append(item_id)
	var items: Array[ScrapItem] = []
	items.assign(scene.get_deliveries().deliver_items(ids))
	scene.yard_orders.deliver_items(items, scene.get_wallet())


## A trip to `place` that is already over (no driver walking needed).
func _trip(scene: Node, place: String) -> void:
	scene.region.ready_day.erase(place)
	scene.region.plan_trip(place, "juri", scene.clock.day)
	scene.region.depart()
	scene._trip_back()


func test_project_data() -> void:
	var table: OrderTable = load("res://data/orders/yard_orders.tres")
	for place: String in RegionProjects.PROJECTS:
		check(Region.PLACES.has(place), "a place on the map: " + place)
		check_eq(RegionProjects.stage_count(place), 3, "three stages at " + place)
		for number: int in range(1, 4):
			var entry: Dictionary = RegionProjects.PROJECTS[place]["stages"][number - 1]
			check(int(entry["credits"]) > 0, "a contribution")
			check(not str(entry["order"]).is_empty() or int(entry["trips"]) > 0, "something to do")
			var order_id: String = str(entry["order"])
			if not order_id.is_empty():
				var definition: OrderDefinition = table.get_definition(order_id)
				check(definition != null and not definition.repeatable and definition.time_limit_minutes == 0.0,
					"order " + order_id)
				check_eq(RegionProjects.place_of_order(order_id), place, "order belongs to " + place)
			for key: String in ["project.%s.%d" % [place, number], "project.%s.%d.done" % [place, number]]:
				check(tr(key) != key, "translated: " + key)
		for key: String in ["project.%s.title" % place, "region.%s.description_done" % place,
				"album.caption.project_" + place]:
			check(tr(key) != key, "translated: " + key)
		check(PhotoAlbum.MOMENTS.has("project_" + place), "a photo at the end")
		var supplier: Dictionary = RegionProjects.PROJECTS[place]["supplier"]
		if not supplier.is_empty():
			check(tr(str(supplier["note"])) != str(supplier["note"]), "supplier note")
			check(tr("region.%s.supplier" % place) != "region.%s.supplier" % place, "supplier name")
	var model := RegionProjects.new()
	check(model.start("farm"), "started")
	check(not model.start("farm"), "once")
	check_eq(model.check_start("industry", false), "ui.region.unknown_place", "unknown places first need a tip")
	var loaded := RegionProjects.new()
	model.on_trip("farm")
	loaded.apply_save_state(model.get_save_state())
	check(loaded.is_active("farm") and loaded.get_trips("farm") == 1, "saved")


func test_town_project() -> void:
	var scene: Node = await _new_game()
	var balance: int = scene.get_wallet().get_balance()
	check(scene.start_project("town")["success"], "stage 1 started")
	check_eq(balance - scene.get_wallet().get_balance(), 100, "contribution paid")
	check(scene.yard_orders.is_active("project_town_1"), "the order is on the board")
	check(not scene.start_project("town")["success"], "one stage at a time")
	check(scene.get_project_notes().size() == 1, "on the notes")
	scene.open_region_map()
	scene.region_panel.select_place("town")
	check(scene.region_panel.get_project_text().contains(tr("project.town.1")), scene.region_panel.get_project_text())
	check(not scene.region_panel.is_project_enabled(), "running: no button")
	scene.region_panel.close()
	_fulfil(scene, "project_town_1")
	check_eq(scene.projects.get_stage("town"), 1, "stage 1 done with the goods")
	check(scene.get_project_notes().is_empty(), "nothing running")
	# Stage 2 wants goods and one trip.
	check(scene.start_project("town")["success"], "stage 2 started")
	_fulfil(scene, "project_town_2")
	check_eq(scene.projects.get_stage("town"), 1, "still needs a trip")
	_trip(scene, "town")
	check_eq(scene.projects.get_stage("town"), 2, "the trip finishes stage 2")
	scene.get_wallet().debit(scene.get_wallet().get_balance(), "drain", "test")
	check_eq(scene.start_project("town")["message_key"], "ui.project.cannot_afford", "the contribution needs money")
	_credit(scene, 500)
	check(scene.start_project("town")["success"], "stage 3")
	var count: int = scene.region.roll_cargo("town").size()
	check(count <= 7, "normal loads before")
	_fulfil(scene, "project_town_3")
	check(scene.projects.is_done("town"), "project done")
	check(scene._story.has_flag("region_project_town"), "flag set")
	check(scene.region.improved.has("town"), "better loads")
	var bigger: int = 0
	for _round: int in 10:
		bigger = maxi(bigger, scene.region.roll_cargo("town").size())
	check(bigger >= 8, "bigger loads now: %d" % bigger)
	check(scene.neighbors.news.has("project"), "the neighbours will talk about it")
	scene.open_region_map()
	scene.region_panel.select_place("town")
	check(scene.region_panel.get_text().contains(tr("region.town.description_done")), "the map knows")
	scene.region_panel.close()
	# Kowalski delivers on Mondays.
	var before: int = scene.get_deliveries().get_live_items().size()
	scene.clock.set_time(6.5, 8)
	check_eq(scene.clock.get_weekday(), "mon", "day 8 is a Monday")
	scene._project_suppliers()
	check_eq(scene.get_deliveries().get_live_items().size() - before, 4, "Kowalski's crate")
	scene.clock.set_time(6.5, 9)
	before = scene.get_deliveries().get_live_items().size()
	scene._project_suppliers()
	check_eq(scene.get_deliveries().get_live_items().size(), before, "only on Mondays")


func test_trips_stage_and_save() -> void:
	var scene: Node = await _new_game()
	scene.region.reveal("industry")
	check(scene.start_project("industry")["success"], "clearing the hall")
	_trip(scene, "industry")
	check_eq(scene.projects.get_trips("industry"), 1, "one trip counted")
	check(scene.start_project("farm")["success"], "two projects at once are fine")
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.projects.is_active("industry") and scene.projects.get_trips("industry") == 1, "saved")
	check(scene.yard_orders.is_active("project_farm_1"), "the farm order is still on the board")
	scene.yard_orders.apply_save_state({})
	scene._restore_project_orders()
	check(scene.yard_orders.is_active("project_farm_1"), "lost order restored")
	_trip(scene, "industry")
	check_eq(scene.projects.get_stage("industry"), 1, "two trips clear the hall")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
