extends TestSuite
## Walt's curiosity cabinet (docs/curiosities.md, Phase 5 Etappe 1): rare finds
## from every corner of the game, four collections, bonuses for full ones.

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
	scene.clock.speed = 0.0
	return scene


## Finds straight into the basket.
func _into_basket(scene: Node, ids: PackedStringArray) -> Array:
	var items: Array = scene.get_deliveries().deliver_items(ids)
	for item: ScrapItem in items:
		check(item.interact(scene._context).get("success", false), "picked up " + item.get_item_id())
	return items


func test_curiosity_model() -> void:
	var model := Curiosities.new(3)
	check_eq(Curiosities.SOURCES.size(), 12, "twelve finds")
	for set_id: String in Curiosities.SET_ORDER:
		check_eq((Curiosities.SETS[set_id] as Array).size(), 3, "three per collection: " + set_id)
	check_eq(model.roll("stash", [], 0.99), "", "a miss")
	check(is_equal_approx(model.get_chance("stash"), 0.12), "the chance grows with each miss")
	var found: String = model.roll("stash", [], 0.0)
	check(found in ["curio_slide_rule", "curio_spinning_top"], "a find from the stashes: " + found)
	check(is_equal_approx(model.get_chance("stash"), 0.08), "back to the base chance")
	check_eq(model.roll("stash", ["curio_slide_rule", "curio_spinning_top"], 0.0), "", "none twice")
	check_eq(model.roll("trader", [], 0.5), "curio_tin_robot", "the trader always has the robot")
	check_eq(model.roll("nowhere", [], 0.0), "", "unknown source")
	var done: Array = []
	model.set_completed.connect(func(set_id: String) -> void: done.append(set_id))
	check(model.display("curio_signal_lantern") and model.display("curio_ticket_punch"), "displayed")
	check(not model.display("curio_ticket_punch") and not model.display("find_brass_figurine"), "once, finds only")
	check(is_equal_approx(model.get_rail_price_factor(), RailSiding.PRICE_FACTOR), "no bonus yet")
	check(model.display("curio_enamel_sign"), "the last rail find")
	check_eq(done, ["rail"], "the rail collection is full")
	check(is_equal_approx(model.get_rail_price_factor(), Curiosities.RAIL_PRICE_FACTOR), "rail bonus")
	check_eq(model.roll("rail", [], 0.0), "", "the wagon brings no more finds")
	check(model.get_work_factor() == 1.0 and model.get_extra_cargo() == 0 and model.get_cap_bonus() == 0.0,
		"other bonuses not yet")
	model.misses["dig"] = 3
	var loaded := Curiosities.new()
	loaded.apply_save_state(model.get_save_state())
	check(loaded.is_set_done("rail") and int(loaded.misses.get("dig", 0)) == 3, "saved")
	loaded.apply_save_state({"displayed": ["curio_cow_bell", "bogus", "curio_cow_bell"], "misses": {"bogus": 2}})
	check(loaded.displayed.size() == 1 and loaded.misses.is_empty(), "bad save data is dropped")
	# Data: items, models, texts.
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	for item_id: String in Curiosities.SOURCES:
		var definition: ItemDefinition = catalog.get_definition(item_id)
		check(definition != null and definition.model != null and definition.category == "collectible",
			"in the catalogue: " + item_id)
		check(tr("item.%s.name" % item_id) != "item.%s.name" % item_id, "named: " + item_id)
		check(Curiosities.CHANCES.has(Curiosities.get_source(item_id)), "known source: " + item_id)
		var source_key: String = "cabinet.source." + Curiosities.get_source(item_id)
		check(tr(source_key) != source_key, "translated: " + source_key)
	for set_id: String in Curiosities.SET_ORDER:
		for key: String in ["cabinet.set." + set_id, "cabinet.bonus." + set_id]:
			check(tr(key) != key, "translated: " + key)
	for key: String in ["yard.curiosity_cabinet", "ui.action.cabinet_display", "ui.cabinet.rules", "ui.cabinet.set_done",
			"album.caption.cabinet_set", "album.caption.cabinet_full", "scrappy.cabinet.1", "scrappy.cabinet_set.2"]:
		check(tr(key) != key, "translated: " + key)
	check(PhotoAlbum.MOMENTS.has("cabinet_set") and PhotoAlbum.MOMENTS.has("cabinet_full"), "album moments")


func test_cabinet_display_and_bonuses() -> void:
	var scene: Node = await _new_game()
	var cabinet: CuriosityCabinet = scene.cabinet
	check(cabinet != null and cabinet.is_inside_tree(), "the cabinet stands at the shed")
	check(cabinet.check_requirements(scene._context)["ok"] == false, "nothing to display yet")
	# Scrappy does not get finds the cabinet still misses.
	var items: Array = _into_basket(scene, ["curio_pocket_watch", "curio_slide_rule", "curio_pocket_watch"])
	var talk: ScrappyInteraction = scene.scrappy.get_node("Talk") as ScrappyInteraction
	check(talk._gift(scene._context) == null, "no gift prompt for a missing find")
	check(scene.get_cabinet_notes().size() == 1, "a note to bring it to the cabinet")
	var result: Dictionary = cabinet.interact(scene._context)
	check(result.get("success", false), "displayed")
	check(scene.curiosities.displayed.size() == 2, "two finds in the cabinet")
	check(scene.get_inventory().contains((items[2] as ScrapItem).object_id), "the double stays in the basket")
	check_eq(cabinet.get_node("Pieces").get_child_count(), 2, "both stand on the shelf")
	check(talk._gift(scene._context) == items[2], "the double may be a present")
	check(scene.get_cabinet_notes().is_empty(), "no note for a double")
	# The last Walt find completes the shelf: staff work faster.
	var point: Vector3 = Vector3(30, 0, 30)
	var before: float = scene._work_factor_at(point)
	_into_basket(scene, ["curio_engraved_wrench"])
	cabinet.interact(scene._context)
	check(scene.curiosities.is_set_done("walt"), "Walt's tools complete")
	check(is_equal_approx(scene._work_factor_at(point), before * Curiosities.WALT_WORK_FACTOR), "staff work faster")
	# Valley and toys: bigger trips, more caps.
	_into_basket(scene, ["curio_cow_bell", "curio_miner_lamp", "curio_soapbox_trophy"])
	cabinet.interact(scene._context)
	check_eq(scene.region.extra_count, Curiosities.VALLEY_EXTRA_CARGO, "trips bring more")
	_into_basket(scene, ["curio_tin_robot", "curio_spinning_top"])
	cabinet.interact(scene._context)
	_into_basket(scene, ["curio_tin_truck"])
	cabinet.interact(scene._context)
	check(is_equal_approx(scene.scrappy.life.cap_bonus, Curiosities.TOYS_CAP_BONUS), "more bottle caps")
	check_eq(cabinet.get_node("Pieces").get_child_count(), 9, "nine finds on the shelves")
	check(cabinet.get_inspection(scene._context)["body"].contains(tr("item.curio_tin_robot.name")), "R lists the finds")


func test_sources_and_save() -> void:
	var scene: Node = await _new_game()
	var curiosities: Curiosities = scene.curiosities
	# A stash with a sure chance.
	curiosities.misses["stash"] = 30
	var before: int = scene._objects.size()
	var stash_id: String = str(scene.yard_stashes._bodies.keys()[0])
	scene._on_stash_searched(stash_id, [])
	var present: PackedStringArray = scene._curiosities_present()
	check(present.size() == 1 and Curiosities.get_source(present[0]) == "stash", "a find from the stash")
	check_eq(scene._objects.size() - before, 1, "it lies in the yard")
	# Scrappy digging with a sure chance.
	curiosities.misses["dig"] = 30
	var dug: ScrapItem = scene._on_scrappy_dug_up(scene.player.global_position + Vector3(2, 0, 0))
	check(dug != null and dug.get_item_id() == "curio_pocket_watch", "Scrappy digs up Walt's watch")
	# The trader brings the robot.
	scene.week.force("trader")
	scene.week.add_curiosity_offer(scene._roll_curiosity("trader"))
	scene.week.price_offers(scene.item_catalog)
	var robot: Dictionary = {}
	for offer: Dictionary in scene.week.offers:
		if offer["item_id"] == "curio_tin_robot":
			robot = offer
	check(not robot.is_empty(), "the robot is on offer")
	var definition: ItemDefinition = scene.item_catalog.get_definition("curio_tin_robot")
	check_eq(int(robot.get("price", 0)), roundi(definition.sell_value * Curiosities.TRADER_FACTOR), "its price")
	# Save and continue: the cabinet and the chances stay.
	curiosities.display("curio_cow_bell")
	curiosities.display("curio_miner_lamp")
	curiosities.display("curio_soapbox_trophy")
	curiosities.misses["wreck"] = 2
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.curiosities.is_set_done("valley"), "the cabinet is kept")
	check_eq(int(scene.curiosities.misses.get("wreck", 0)), 2, "the misses are kept")
	check_eq(scene.region.extra_count, Curiosities.VALLEY_EXTRA_CARGO, "the bonus is back")
	check_eq(scene.cabinet.get_node("Pieces").get_child_count(), 3, "the finds stand on the shelf")
	var offered: bool = false
	for offer: Dictionary in scene.week.offers:
		offered = offered or offer["item_id"] == "curio_tin_robot"
	check(offered, "the trader's robot is kept")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
