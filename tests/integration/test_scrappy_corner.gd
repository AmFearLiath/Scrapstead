extends TestSuite
## Scrappy's corner (docs/scrappy-work.md, Etappe 2): he earns bottle caps,
## builds his corner by the charger himself stage by stage, and puts presents
## on its shelf; everything is saved.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _game_with_charger() -> Array:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrappy_charger")
	var charger: ScrappyCharger
	for x: int in range(10, 50):
		if charger == null and placed.check_placement(definition, Vector2i(x, -24), 0)["ok"]:
			scene.get_wallet().credit(placed.get_price(definition), "corner-test", "test")
			charger = placed.get_node_for(placed.place("scrappy_charger", Vector2i(x, -24), 0)["uid"]) as ScrappyCharger
	check(charger != null, "charger placed")
	return [scene, charger]


func _visible_stages(charger: ScrappyCharger) -> int:
	var count: int = 0
	for index: int in range(1, 8):
		var group: Node3D = charger.get_node("Corner").get_node_or_null("Stage%d" % index) as Node3D
		if group != null and group.visible:
			count += 1
	return count


func test_he_builds_his_corner_with_caps() -> void:
	var pair: Array = await _game_with_charger()
	var scene: Node = pair[0]
	var charger: ScrappyCharger = pair[1]
	var life: ScrappyLife = scene.scrappy.life
	check_eq(_visible_stages(charger), 0, "a bare pad at first")
	check(not life.can_build_corner(), "no caps, no building")
	life.add_caps(5)
	check(life.can_build_corner(), "five caps buy a roof")
	var activity: Dictionary = life.make_activity("corner", scene.scrappy.global_position)
	check_eq(str(activity.get("kind", "")), "corner", "he goes to his corner to build")
	scene.scrappy.start_activity(activity)
	scene.scrappy.global_position = activity["position"]
	scene.scrappy._activity_velocity(0.1)
	scene.scrappy._activity_velocity(9.0)
	check_eq(life.corner_stage, 1, "roof built")
	check_eq(life.caps, 0, "paid with his caps")
	check_eq(_visible_stages(charger), 1, "the roof shows")
	var before: float = life.energy
	life.energy = 10.0
	life.start_charging()
	life.tick_energy(1.0, 0.0, false)
	check(life.energy - 10.0 > ScrappyLife.CHARGE_STATION * 1.2, "charges faster under his roof")
	life.energy = before
	life.stop_charging()


func test_work_and_presents_pay_caps_and_fill_the_shelf() -> void:
	var pair: Array = await _game_with_charger()
	var scene: Node = pair[0]
	var charger: ScrappyCharger = pair[1]
	var life: ScrappyLife = scene.scrappy.life
	var jobs: ScrappyJobs = scene.scrappy.jobs
	for index: int in 8:
		jobs.finish(scene.scrappy, {"kind": "job_help"})
	check_eq(life.caps, 2, "a cap for every fourth job")
	life.add_caps(20)
	life.build_corner_stage()
	life.build_corner_stage()
	check_eq(life.corner_stage, 2, "roof and shelf")
	var figurine: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["find_brass_figurine"]))[0]
	scene._context.inventory.add(figurine.object_id, figurine.get_item_id())
	figurine.set_state(ScrapItem.State.CARRIED)
	var talk: ScrappyInteraction = scene.scrappy.get_node("Talk") as ScrappyInteraction
	talk.get_prompt_detail(scene._context)
	check_eq(talk.get_action_key(), "ui.action.scrappy_gift", "he would love the figurine")
	var caps_before: int = life.caps
	check(talk.interact(scene._context)["success"], "given")
	check(life.gifts.has("find_brass_figurine"), "it is his now")
	check_eq(life.caps, caps_before + 2, "and he is pleased")
	check(scene._context.inventory.is_empty(), "out of the basket")
	check(charger.get_node("Corner/Gifts").get_child_count() == 1, "on the shelf")
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(scene.scrappy.life.corner_stage, 2, "corner kept")
	check(scene.scrappy.life.gifts.has("find_brass_figurine"), "gift kept")
	var restored: ScrappyCharger = scene.get_placed().get_nodes_of("scrappy_charger")[0] as ScrappyCharger
	scene._sync_scrappy_charger()
	check_eq(_visible_stages(restored), 2, "both stages show after loading")
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["ui.action.scrappy_gift", "scrappy.gift_thanks", "scrappy.corner_built",
				"scrappy.corner.sofa", "scrappy.corner_status", "scrappy.corner_roof.1", "scrappy.journal.corner"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")
