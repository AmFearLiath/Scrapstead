extends TestSuite
## Scrappy's days (docs/scrappy-work.md, Etappe 3): projects that grow in
## phases from pieces laid down for him, Bolt the scrap dog, small wishes,
## his routine (greeting, newspaper, nap and dreams) and moods without words.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _events: Array = []


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()
	_events = []


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	scene.scrappy.days.days_event.connect(func(event: String, _data: Dictionary) -> void: _events.append(event))
	return scene


func _charger(scene: Node) -> ScrappyCharger:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrappy_charger")
	for x: int in range(10, 50):
		if placed.check_placement(definition, Vector2i(x, -24), 0)["ok"]:
			scene.get_wallet().credit(placed.get_price(definition), "days-test", "test")
			return placed.get_node_for(placed.place("scrappy_charger", Vector2i(x, -24), 0)["uid"]) as ScrappyCharger
	return null


func _lay_down(scene: Node, item_id: String, at: Vector3) -> ScrapItem:
	var item: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray([item_id]))[0]
	item.global_position = at
	return item


func test_a_project_grows_from_pieces_laid_down() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	var days: ScrappyDays = scrappy.days
	scrappy.global_position = scene.player.global_position + Vector3(6, 0, 6)
	check_eq(days.get_project_id(), "birdhouse", "the birdhouse comes first")
	check_eq(int(days.wanted().get("scrap_wood_offcut", 0)), 2, "it needs two wood offcuts")
	var notes: PackedStringArray = days.get_note_lines()
	check(notes.size() == 1 and notes[0].contains(tr("scrappy.project.birdhouse")), "his wish is on the note")
	var near_pallet: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_wood_offcut"]))[0]
	scrappy.global_position = near_pallet.global_position + Vector3(0.8, 0, 0)
	days._take_nearby(scrappy)
	check_eq(near_pallet.get_state(), ScrapItem.State.IN_WORLD, "nothing from Juri's pallet")
	scrappy.global_position = scene.player.global_position + Vector3(6, 0, 6)
	var one: ScrapItem = _lay_down(scene, "scrap_wood_offcut", scrappy.global_position + Vector3(0.8, 0.1, 0))
	var two: ScrapItem = _lay_down(scene, "scrap_wood_offcut", scrappy.global_position + Vector3(-0.6, 0.1, 0.5))
	days._take_nearby(scrappy)
	check_eq(one.get_state(), ScrapItem.State.SOLD, "he took the first")
	check_eq(two.get_state(), ScrapItem.State.SOLD, "and the second")
	check(days.is_phase_ready(), "phase 1 has everything")
	check(_events.has("parts_complete"), "he says so")
	var options: Array = days.extra_activities(scrappy.life, scene._scrappy_tinker_spot(), null)
	check(options.size() == 1 and str(options[0][1]["kind"]) == "tinker", "now he wants to tinker")
	scrappy.start_activity(options[0][1])
	scrappy.global_position = options[0][1]["position"]
	scrappy._activity_velocity(0.1)
	check_eq(scrappy.get_mood(), "working", "tinkering is work")
	scrappy._activity_velocity(11.0)
	check_eq(days.phase, 1, "the first phase stands")
	scene._sync_scrappy_projects()
	var projects: Node3D = scene.get_node("ScrappyProjects")
	check(projects.visible and projects.find_child("Birdhouse1", true, false).visible, "the pole is up")
	check(not projects.find_child("Birdhouse2", true, false).visible, "the house is not")
	# The rest of the birdhouse.
	for item_id: String in ["scrap_rusted_bolt", "scrap_rusted_bolt"]:
		check(days.take(item_id), "takes %s" % item_id)
	days.build_phase()
	check(not days.take("scrap_rusted_bolt"), "no more bolts wanted")
	days.take("scrap_empty_can")
	check_eq(days.build_phase(), "birdhouse", "birdhouse finished")
	check_eq(scrappy.get_mood(), "dancing", "and he dances")
	check_eq(days.get_project_id(), "soapbox", "the soapbox is next")


func test_pieces_in_his_cargo_go_to_the_project() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	scrappy.build.add_part("body_crate")
	scrappy.build.equip("body", "body_crate")
	scrappy.apply_outfit()
	var wood: ScrapItem = _lay_down(scene, "scrap_wood_offcut", scene.player.global_position + Vector3(20, 0, 20))
	scrappy.cargo.store_items([wood])
	scrappy.days._take_nearby(scrappy)
	check(scrappy.cargo.get_stored_ids().is_empty(), "out of his crate")
	check_eq(int(scrappy.days.given.get("scrap_wood_offcut", 0)), 1, "into the birdhouse")


func test_bolt_follows_him_when_finished() -> void:
	var scene: Node = await _game()
	var days: ScrappyDays = scene.scrappy.days
	for index: int in ScrappyDays.PROJECTS.size():
		while days.project == index:
			for item_id: String in days.wanted():
				for count: int in int(days.wanted()[item_id]):
					days.take(item_id)
			days.build_phase()
	check(days.has_bolt(), "Bolt is built")
	check(days.get_project_id().is_empty(), "all projects done")
	scene._update_scrappy_days(0.1)
	var bolt: Node3D = scene.get_node("Bolt")
	check(bolt.visible, "Bolt is there")
	bolt.global_position = scene.scrappy.global_position + Vector3(4, 0, 0)
	var before: float = bolt.global_position.distance_to(scene.scrappy.global_position)
	for step: int in 10:
		scene._update_bolt(0.1)
	check(bolt.global_position.distance_to(scene.scrappy.global_position) < before, "and trots after Scrappy")
	check(not scene.get_node("ScrappyProjects").find_child("Bolt5", true, false).visible, "he left his crate")


func test_small_wishes_pay_bottle_caps() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	var days: ScrappyDays = scrappy.days
	scrappy.set_mode("follow")
	days.start_wish("walk", scrappy)
	check(days.get_note_lines().size() == 2, "the wish is on the note")
	var caps: int = scrappy.life.caps
	days.tick(ScrappyDays.WALK_SECONDS + 1.0, scrappy)
	check(days.wish.is_empty(), "walk done")
	check_eq(scrappy.life.caps, caps + ScrappyDays.WISH_REWARD, "bottle caps")
	check_eq(scrappy.get_mood(), "happy", "a happy Scrappy")
	var charger: ScrappyCharger = _charger(scene)
	days.start_wish("corner_visit", scrappy)
	days.tick(0.1, scrappy)
	check(not days.wish.is_empty(), "not yet at his corner")
	scene.player.global_position = charger.global_position + Vector3(1, 0, 0)
	days.tick(0.1, scrappy)
	check(days.wish.is_empty(), "visited his corner")
	scrappy.build.add_part("paint_mint")
	days.start_wish("paint", scrappy)
	scrappy.build.equip("paint", "paint_mint")
	days.tick(0.1, scrappy)
	check(days.wish.is_empty(), "new paint")
	days.start_wish("walk", scrappy)
	scrappy.set_mode("work")
	days.tick(ScrappyDays.WISH_EXPIRES + 1.0, scrappy)
	check(days.wish.is_empty() and _events.has("wish_expired"), "ignored wishes simply expire")


func test_routine_newspaper_nap_and_dreams() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	var life: ScrappyLife = scrappy.life
	var days: ScrappyDays = scrappy.days
	var charger: ScrappyCharger = _charger(scene)
	check(days.extra_activities(life, {}, charger).is_empty(), "a bare pad: no newspaper, no hammock")
	life.corner_stage = 5
	life.energy = 50.0
	var kinds: Array = days.extra_activities(life, {}, charger).map(func(option: Array) -> String:
		return str(option[1]["kind"]))
	check(kinds.has("newspaper") and kinds.has("nap"), "stool and hammock invite him")
	var nap: Dictionary = days.extra_activities(life, {}, charger).filter(func(option: Array) -> bool:
		return str(option[1]["kind"]) == "nap")[0][1]
	scrappy.start_activity(nap)
	scrappy.global_position = nap["position"]
	scrappy._activity_velocity(0.1)
	check_eq(scrappy.get_mood(), "napping", "he naps")
	days._rng.seed = 1
	scrappy._activity_velocity(20.0)
	check(life.energy >= 69.0, "a nap recharges him a little")
	var paper: Dictionary = days.extra_activities(life, {}, charger).filter(func(option: Array) -> bool:
		return str(option[1]["kind"]) == "newspaper")[0][1]
	scrappy.start_activity(paper)
	scrappy.global_position = paper["position"]
	scrappy._activity_velocity(0.1)
	check_eq(scrappy.get_mood(), "reading", "reading the paper")
	check(_events.has("newspaper"), "with a remark")
	await wait_process_frames(2)
	var props: Node = scrappy.get_node("VisualRoot/Model").find_child("Newspaper", true, false)
	check(props != null and props.visible, "upside down, in his hands")


func test_moods_sulk_and_dance() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	var days: ScrappyDays = scrappy.days
	days.tick(ScrappyDays.IGNORED_SECONDS + 1.0, scrappy)
	check(days.is_sulking(), "ignored for long: a short sulk")
	check_eq(scrappy.get_mood(), "sulky", "the animator shows it")
	var talk: ScrappyInteraction = scrappy.get_node("Talk") as ScrappyInteraction
	talk.interact(scene._context)
	check(not days.is_sulking(), "talking to him ends it")
	check_eq(scrappy.get_mood(), "happy", "all forgiven")
	days.tick(ScrappyDays.HAPPY_SECONDS + 0.1, scrappy)
	days.note_sale(10)
	check(scrappy.get_mood() != "dancing", "the first sale is no record")
	days.note_sale(25)
	check_eq(scrappy.get_mood(), "dancing", "a record sale makes him dance")
	await wait_process_frames(3)
	var lamp: Node = scrappy.get_node("VisualRoot/Model").find_child("MoodLamp", true, false)
	check(lamp != null, "his head lamp shows the mood")


func test_saved_and_greets_on_continue() -> void:
	var scene: Node = await _game()
	var days: ScrappyDays = scene.scrappy.days
	days.take("scrap_wood_offcut")
	days.start_wish("walk", scene.scrappy)
	days.note_sale(40)
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	days = scene.scrappy.days
	check_eq(int(days.given.get("scrap_wood_offcut", 0)), 1, "project progress kept")
	check_eq(str(days.wish.get("kind", "")), "walk", "wish kept")
	check_eq(days.record_sale, 40, "record kept")
	check(days.greet_pending, "he will say good morning")
	var greeted: Array = []
	days.days_event.connect(func(event: String, _data: Dictionary) -> void: greeted.append(event))
	days.tick(3.0, scene.scrappy)
	check(greeted.has("greeting"), "good morning!")
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["scrappy.project.bolt", "scrappy.wish.parts", "scrappy.wish.walk", "scrappy.project_done",
				"scrappy.wish_done", "scrappy.greeting.1", "scrappy.dream.1", "scrappy.sulk.1", "scrappy.journal.dream",
				"scrappy.project_status"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")
