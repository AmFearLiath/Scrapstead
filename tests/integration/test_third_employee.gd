extends TestSuite
## Ole, the third worker (docs/third-employee.md): he arrives once Hanna is
## hired and a wreck bay stands. Every worker has a main job (Juri: drop-off
## and yard finds, Hanna: machines, Ole: car wrecks); switches in the staff
## window add more.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()
	Engine.time_scale = 1.0


func after_each() -> void:
	Engine.time_scale = 1.0
	tree.root.get_node("SaveService").delete_save()


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "ole-test-%d" % _credits, "test")


func _place_near(scene: Node, placeable_id: String, near: Vector2i) -> Node3D:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 40):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := near + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == distance and placed.check_placement(definition, anchor, 0)["ok"]:
					_credit(scene, placed.get_price(definition))
					return placed.get_node_for(placed.place(placeable_id, anchor, 0)["uid"])
	return null


## Juri and Hanna hired, level 3, pallet cleared. Returns Ole.
func _staffed_yard(scene: Node) -> YardWorker:
	unlock_business_level(scene, 3)
	_credit(scene, 500)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries.deliver_next()
	for item: ScrapItem in deliveries.get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	deliveries._timer = 100000.0
	var juri: YardWorker = scene.get_worker()
	juri._presence = YardWorker.Presence.AVAILABLE
	juri._search_stashes = false
	check(juri.hire()["success"], "Juri hired")
	_place_near(scene, "scrap_press", Vector2i(30, -40))
	scene._check_staff_arrivals()
	check(scene.worker2.hire()["success"], "Hanna hired")
	return scene.worker3


func test_profile_roles_and_texts() -> void:
	var juri: EmployeeProfile = load("res://data/employees/juri.tres")
	var hanna: EmployeeProfile = load("res://data/employees/hanna.tres")
	var ole: EmployeeProfile = load("res://data/employees/ole.tres")
	check_eq([juri.focus, hanna.focus, ole.focus], ["pallet", "machines", "wrecks"], "one main job each")
	check(juri.default_search_stashes and not juri.default_strip_wrecks, "Juri: drop-off and yard finds")
	check(not hanna.default_search_stashes and not hanna.default_strip_wrecks, "Hanna: machines")
	check(ole.default_strip_wrecks and not ole.default_search_stashes, "Ole: wrecks")
	check(ole.tool_time_factor < 1.0, "good with tools")
	var keys: PackedStringArray = [ole.name_key, ole.role_key, ole.description_key, "staff.juri.strips.1",
		"staff.hanna.strips.1"]
	for event: String in YardWorker.LINE_COUNTS:
		for index: int in YardWorker.LINE_COUNTS[event]:
			keys.append("%s.%s.%d" % [ole.line_prefix, event, index + 1])
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_ole_arrives_with_the_first_wreck_bay_and_strips_first() -> void:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var ole: YardWorker = _staffed_yard(scene)
	check(ole != null, "Ole in the scene")
	check_eq(ole.get_presence(), YardWorker.Presence.ABSENT, "not before a wreck bay stands")
	var bay: WreckBay = _place_near(scene, "wreck_bay", Vector2i(26, -44)) as WreckBay
	check(bay != null, "wreck bay placed")
	await wait_process_frames(2)
	scene._check_staff_arrivals()
	check_eq(ole.get_presence(), YardWorker.Presence.AVAILABLE, "he comes with the wrecks")
	check(ole.hire()["success"], "Ole hired")
	check(ole.is_stripping_wrecks() and not ole.is_searching_stashes(), "his switches")
	check(not scene.get_worker().is_stripping_wrecks(), "Juri leaves the wrecks to him")
	# Loose scrap waits on the pallet, but a wreck comes first for Ole.
	scene.get_deliveries().deliver_next()
	bay.bring_wreck()
	ole._carrying.clear()
	ole._next_task()
	check_eq(ole._task, YardWorker.Task.TO_WRECK, "Ole goes to the wreck first")
	ole._arrived()
	ole._finish_stripping()
	var part: ScrapItem = bay.get_mat_items()[0]
	check_eq(ole._priority_for(false, part), 2, "parts on the mat before anything else")
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.worker3.is_hired(), "Ole still hired after loading")
	check(scene.worker3.is_stripping_wrecks(), "switch kept")
