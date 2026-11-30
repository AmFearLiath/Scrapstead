extends TestSuite
## Scrappy's own life (docs/scrappy-life.md, scrappy-companion.md 14, 15, 20,
## 22, 28): activities when the player stands still, the bottle-cap tower,
## favourite spots, the battery and the charger, the initiative setting.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _game_with_scrappy() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	return scene


## Runs his activity by hand: puts him on the spot and lets the time pass.
func _finish(scrappy: Node, seconds: float) -> void:
	scrappy.global_position = scrappy.get_activity().get("position", scrappy.global_position)
	scrappy._activity_velocity(0.016)
	var waited: float = 0.0
	while scrappy._state == scrappy.State.ACTIVITY and waited < seconds:
		scrappy._activity_velocity(0.5)
		waited += 0.5


func test_lines_and_texts() -> void:
	var lines: ScrappyLines = load("res://data/story/scrappy_lines.tres")
	var keys: PackedStringArray = ["scrappy.build.initiative", "scrappy.initiative.set", "placeable.scrappy_charger.name",
		"placeable.scrappy_charger.description", "scrappy.battery_low_toast", "scrappy.battery_low_no_station"]
	for level: int in 4:
		keys.append("scrappy.initiative.%d" % level)
	for event: String in ["visit_juri", "visit_hanna", "visit_ole", "cap_found", "tower_grew", "tower_fell",
			"favourite", "battery_low", "charging", "charged"]:
		check(not lines.get_rule(event).is_empty(), "rule for %s" % event)
		for index: int in int(lines.get_rule(event).get("count", 0)):
			keys.append("scrappy.%s.%d" % [event, index + 1])
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_initiative_and_visits() -> void:
	var scene: Node = await _game_with_scrappy()
	var scrappy: Node = scene.scrappy
	var life: ScrappyLife = scrappy.life
	life.set_initiative(ScrappyLife.INITIATIVE_OFF)
	check(life.choose_activity(scrappy.global_position).is_empty(), "off: no activities")
	check(is_inf(life.get_idle_seconds()), "and he never wanders off")
	life.set_initiative(ScrappyLife.INITIATIVE_HIGH)
	check(life.get_idle_seconds() < 10.0, "a lot: soon")
	var juri: YardWorker = scene.get_worker()
	juri._presence = YardWorker.Presence.AVAILABLE
	scene.get_wallet().credit(100, "life-test", "test")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	juri.hire()
	var visit: Dictionary = life.make_activity("visit", scrappy.global_position)
	check_eq(visit.get("id"), "juri", "he visits Juri")
	scrappy.start_activity(visit)
	check_eq(scrappy._state, scrappy.State.ACTIVITY, "on his way")
	scrappy.global_position = visit["position"]
	scrappy._activity_velocity(0.016)
	check_eq(scrappy.get_mood(), "curious", "watches with interest")
	_finish(scrappy, 20.0)
	check_eq(scrappy._state, scrappy.State.FOLLOW, "back with the player")
	# The player walks off: he drops what he does.
	scrappy.start_activity(life.make_activity("visit", scrappy.global_position))
	scene.player.global_position += Vector3(5, 0, 0)
	scrappy._activity_velocity(0.016)
	check(scrappy._state != scrappy.State.ACTIVITY, "follows when the player leaves")


func test_bottle_cap_tower() -> void:
	var scene: Node = await _game_with_scrappy()
	var scrappy: Node = scene.scrappy
	var life: ScrappyLife = scrappy.life
	check(not life.maybe_find_cap(0.99), "not every look finds a cap")
	check(life.maybe_find_cap(0.0), "sometimes a cap turns up")
	check_eq(life.caps, 1, "one cap")
	var project: Dictionary = life.make_activity("project", scrappy.global_position)
	check(not project.is_empty(), "the project spot by the workbench")
	scrappy.start_activity(project)
	scrappy.global_position = project["position"]
	scrappy._activity_velocity(0.016)
	check_eq(scrappy.get_mood(), "working", "busy at the tower")
	_finish(scrappy, 20.0)
	check_eq(life.tower, 1, "the cap is on the tower")
	scene._update_scrappy_tower()
	check(scene._tower_node != null and scene._tower_node.get_child_count() == 1, "the tower is in the yard")
	life.caps = 20
	life.tower = ScrappyLife.TOWER_MIN_FALL
	check_eq(life.work_on_tower(), "fell", "a tall tower falls over")
	check_eq(life.tower, 0, "fresh start")
	check_eq(life.caps, 20, "no cap is lost")


func test_battery_and_charger() -> void:
	var scene: Node = await _game_with_scrappy()
	var scrappy: Node = scene.scrappy
	var life: ScrappyLife = scrappy.life
	var build: ScrappyBuild = scrappy.build
	build.add_part("antenna_dish")
	build.equip("antenna", "antenna_dish")
	scrappy.apply_outfit()
	var radio: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["device_broken_radio"]))[0]
	radio.global_position = scrappy.global_position + Vector3(0, 0, 3)
	check(not scrappy.look_for_finds().is_empty(), "finder works when charged")
	var events: Array = []
	life.life_event.connect(func(event: String, _data: Dictionary) -> void: events.append(event))
	life.energy = ScrappyLife.LOW_ENERGY + 0.01
	life.tick_energy(5.0, 1, false)
	check(life.is_low(), "battery low")
	check(events.has("battery_low"), "he says so")
	scrappy._update_modules(10.0)
	check(scrappy.get_finds().is_empty(), "modules pause while low")
	check(life.charging_activity().is_empty(), "no charger, no trip")
	life.tick_energy(60.0, 1, true)
	check(life.energy > ScrappyLife.LOW_ENERGY - 1.0, "trickles back while the player rests")
	# With a charger he drives there by himself.
	life.energy = 5.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrappy_charger")
	check(placed.get_offer_status(definition) in ["buy", "too_expensive"], "charger for sale once he is repaired")
	scene.get_wallet().credit(100, "charger", "test")
	var uid: String = ""
	for dx: int in range(0, 20):
		if uid.is_empty() and placed.check_placement(definition, Vector2i(20 + dx, -20), 0)["ok"]:
			uid = placed.place("scrappy_charger", Vector2i(20 + dx, -20), 0)["uid"]
	check(not uid.is_empty(), "charger placed")
	scrappy._update_life(0.016)
	check_eq(str(scrappy.get_activity().get("kind", "")), "charge", "he goes charging")
	scrappy.global_position = scrappy.get_activity()["position"]
	scrappy._activity_velocity(0.016)
	check(life.is_charging(), "charging on the pad")
	check_eq(scrappy.get_mood(), "sleepy", "eyes half closed")
	scene._sync_scrappy_charger()
	check((placed.get_node_for(uid) as ScrappyCharger).lamp.visible, "the lamp is on")
	life.tick_energy(30.0, 1, false)
	scrappy._activity_velocity(0.016)
	check_eq(life.energy, ScrappyLife.FULL_ENERGY, "full")
	check(scrappy._state != scrappy.State.ACTIVITY, "and back")


func test_favourites_initiative_panel_and_save() -> void:
	var scene: Node = await _game_with_scrappy()
	var scrappy: Node = scene.scrappy
	var life: ScrappyLife = scrappy.life
	check(life.get_favourite().is_empty(), "no favourite at first")
	var workbench: String = life.spot_near(scene._scrappy_spots()[0]["position"])
	check_eq(workbench, "workbench", "the workbench is a spot")
	life.spend_time("workbench", 120.0)
	check_eq(life.get_favourite().get("id"), "workbench", "his favourite")
	life.caps = 3
	life.tower = 2
	var bench: RepairBench = scene._first_of_type("RepairBench") as RepairBench
	bench.bind_context(scene._context)
	scene._on_interaction_finished(bench.object_id, bench.interact(scene._context))
	var picker: OptionButton = scene.scrappy_panel.get_initiative_picker()
	check_eq(picker.selected, ScrappyLife.INITIATIVE_NORMAL, "normal by default")
	picker.select(ScrappyLife.INITIATIVE_LOW)
	picker.item_selected.emit(ScrappyLife.INITIATIVE_LOW)
	check_eq(life.initiative, ScrappyLife.INITIATIVE_LOW, "set in the panel")
	scene.scrappy_panel.close()
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var restored: ScrappyLife = scene.scrappy.life
	check_eq(restored.initiative, ScrappyLife.INITIATIVE_LOW, "initiative kept")
	check_eq([restored.caps, restored.tower], [3, 2], "tower kept")
	check_eq(restored.get_favourite().get("id"), "workbench", "favourite kept")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
