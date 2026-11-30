extends TestSuite
## Hanna, the second worker (docs/second-employee.md): she arrives once Juri is
## hired and a press stands, and from then on the two share the work - never
## the same piece, the same stash or the same tool at once; Juri prefers the
## pallet, Hanna the machines; both survive a restart.

const YARD: String = "res://scenes/world/OldYardTest.tscn"
const CRATE_ENTRY: int = 10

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


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "hanna-test-%d" % _credits, "test")


func _buy(scene: Node, ware_id: String) -> void:
	var definition: UpgradeDefinition = scene.get_upgrades().get_catalog().get_definition(ware_id)
	_credit(scene, definition.price)
	scene.get_upgrades().purchase(ware_id, scene.get_wallet())


## Entrance bought, pallet cleared, Juri hired.
func _with_juri(scene: Node) -> YardWorker:
	_buy(scene, "yard_entrance")
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries.deliver_next()
	deliveries.deliver_next()
	for item: ScrapItem in deliveries.get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	deliveries._timer = 100000.0
	var juri: YardWorker = scene.get_worker()
	_credit(scene, 40)
	juri._search_stashes = false  # exact counts: no stash trips (on by default since 30.11.)
	check(juri.hire()["success"], "Juri hired")
	scene._check_staff_arrivals()
	return juri


func _place_press(scene: Node) -> String:
	unlock_business_level(scene, 1)
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrap_press")
	for anchor: Vector2i in [Vector2i(30, -40), Vector2i(40, -40), Vector2i(30, -50), Vector2i(50, -30)]:
		if placed.check_placement(definition, anchor, 0)["ok"]:
			_credit(scene, placed.get_price(definition))
			return placed.place("scrap_press", anchor, 0)["uid"]
	check(false, "press placed")
	return ""


func _work_until(condition: Callable, game_seconds: float = 120.0, each_frame: Callable = Callable()) -> bool:
	Engine.time_scale = 4.0
	var waited: float = 0.0
	while waited < game_seconds:
		if condition.call():
			Engine.time_scale = 1.0
			return true
		await tree.physics_frame
		if each_frame.is_valid():
			each_frame.call()
		waited += 4.0 / Engine.physics_ticks_per_second
	Engine.time_scale = 1.0
	return condition.call()


func test_profile_and_texts() -> void:
	var hanna: EmployeeProfile = load("res://data/employees/hanna.tres")
	var juri: EmployeeProfile = load("res://data/employees/juri.tres")
	check_eq(hanna.focus, "machines", "Hanna prefers the machines")
	check_eq(juri.focus, "pallet", "Juri prefers the pallet")
	check_eq(hanna.requires_hired, "juri", "she comes after Juri")
	check_eq(hanna.requires_placed, "scrap_press", "and once a press stands")
	var keys: PackedStringArray = [hanna.name_key, hanna.role_key, hanna.description_key]
	for event: String in YardWorker.LINE_COUNTS:
		for index: int in range(1, int(YardWorker.LINE_COUNTS[event]) + 1):
			keys.append("%s.%s.%d" % [hanna.line_prefix, event, index])
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_hanna_arrives_after_juri_and_a_press() -> void:
	var scene: Node = await _new_game()
	var hanna: YardWorker = scene.get_node("Staff/Hanna")
	check_eq(hanna.get_presence(), YardWorker.Presence.ABSENT, "not there at the start")
	_with_juri(scene)
	check_eq(hanna.get_presence(), YardWorker.Presence.ABSENT, "Juri alone is not enough")
	_place_press(scene)
	await wait_process_frames(2)
	check_eq(hanna.get_presence(), YardWorker.Presence.AVAILABLE, "she shows up once a press stands")
	check(scene.get_staff().size() == 4, "four workers in the scene (Ole and Mira wait for their turn)")
	check_eq(scene.worker3.get_presence(), YardWorker.Presence.ABSENT, "Ole not yet")
	_credit(scene, hanna.profile.hire_fee)
	check(hanna.hire()["success"], "Hanna hired")
	check(hanna.is_hired() and scene.get_worker().is_hired(), "both work now")


func test_they_never_take_the_same_piece_and_both_work() -> void:
	var scene: Node = await _new_game()
	var juri: YardWorker = _with_juri(scene)
	_place_press(scene)
	await wait_process_frames(2)
	var hanna: YardWorker = scene.get_node("Staff/Hanna")
	_credit(scene, hanna.profile.hire_fee)
	hanna.hire()
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries._next_entry = 0
	for index: int in 3:
		deliveries.deliver_next()
	var clash: Array = []
	var picked: Dictionary = {"juri": 0, "hanna": 0}
	juri.picked_up.connect(func(_item: ScrapItem) -> void: picked["juri"] += 1)
	hanna.picked_up.connect(func(_item: ScrapItem) -> void: picked["hanna"] += 1)
	var watch: Callable = func() -> void:
		if juri._target != null and is_instance_valid(juri._target) and juri._target == hanna._target:
			clash.append(juri._target.object_id)
	check(await _work_until(func() -> bool: return deliveries.get_waiting_count() == 0, 150.0, watch),
		"the pallet is cleared")
	check_eq(clash, [], "never both on the same piece")
	check(picked["juri"] > 0 and picked["hanna"] > 0, "both did some of it (Juri %d, Hanna %d)" %
		[picked["juri"], picked["hanna"]])


func test_one_crowbar_is_never_in_two_hands() -> void:
	var scene: Node = await _new_game()
	var juri: YardWorker = _with_juri(scene)
	_buy(scene, "tool_crowbar")
	_place_press(scene)
	await wait_process_frames(2)
	var hanna: YardWorker = scene.get_node("Staff/Hanna")
	_credit(scene, hanna.profile.hire_fee)
	hanna.hire()
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries._next_entry = CRATE_ENTRY
	deliveries.deliver_next()
	deliveries._next_entry = CRATE_ENTRY
	deliveries.deliver_next()
	var both: Array = []
	var display: Node3D = juri.crowbar_display
	var display_wrong: Array = []
	var watch: Callable = func() -> void:
		if juri.get_tool() == YardWorker.TOOL_CROWBAR and hanna.get_tool() == YardWorker.TOOL_CROWBAR:
			both.append(true)
		var held: bool = juri.get_tool() == YardWorker.TOOL_CROWBAR or hanna.get_tool() == YardWorker.TOOL_CROWBAR
		if held and display.visible:
			display_wrong.append(true)
	var opened: Array = []
	juri.pried_open.connect(func(_crate: ScrapItem) -> void: opened.append("juri"))
	hanna.pried_open.connect(func(_crate: ScrapItem) -> void: opened.append("hanna"))
	check(await _work_until(func() -> bool: return opened.size() >= 2, 200.0, watch), "both crates opened")
	check_eq(both, [], "the crowbar is never held by both")
	check_eq(display_wrong, [], "the rack shows the crowbar only while nobody has it")


func test_both_workers_survive_loading() -> void:
	var scene: Node = await _new_game()
	_with_juri(scene)
	_place_press(scene)
	await wait_process_frames(2)
	var hanna: YardWorker = scene.get_node("Staff/Hanna")
	_credit(scene, hanna.profile.hire_fee)
	hanna.hire()
	hanna.toggle_pause()
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	hanna = scene.get_node("Staff/Hanna")
	check(scene.get_worker().is_hired(), "Juri still hired")
	check(hanna.is_hired(), "Hanna still hired")
	check(hanna.is_paused(), "Hanna still on her break")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
