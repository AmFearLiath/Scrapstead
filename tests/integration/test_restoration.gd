extends TestSuite
## Restoring rare finds (Phase 6, T6; docs/restoration.md): the bookkeeping,
## the stand next to the workbench, keeping a piece as decor or selling it,
## and where worn finds turn up.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.paused = false
	tree.root.get_node("SaveService").delete_save()


func _new_game(awake: bool = true) -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	if awake:
		scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.clock.speed = 0.0
	return scene


func _into_basket(scene: Node, ids: PackedStringArray) -> Array:
	var items: Array = scene.get_deliveries().deliver_items(ids)
	for item: ScrapItem in items:
		check(item.interact(scene._context).get("success", false), "picked up " + item.get_item_id())
	return items


func test_bookkeeping() -> void:
	var model := Restorations.new(5)
	check_eq(Restorations.PIECE_ORDER.size(), 3, "three pieces")
	check_eq(model.roll("stash", [], 0.99), "", "a miss")
	check(is_equal_approx(model.get_chance("stash"), 0.05), "the chance grows with each miss")
	check_eq(model.roll("stash", [], 0.0), "restore_tube_radio", "the radio from the yard")
	check_eq(model.roll("wreck", ["tube_radio"], 0.0), "", "one piece at a time")
	check(model.put_on("restore_tube_radio") and not model.put_on("restore_moped"), "one piece on the stand")
	check_eq(model.roll("wreck", [], 0.0), "", "nothing turns up while one is on the stand")
	check(not model.advance() and not model.advance() and model.advance(), "three steps")
	check(model.is_finished(), "finished")
	check_eq(model.take_off("nonsense"), "", "keep or sell only")
	check_eq(model.take_off(Restorations.CHOICE_KEPT), "tube_radio", "kept")
	check_eq(model.roll("stash", [], 0.0), "", "the radio comes only once")
	check_eq(model.roll("wreck", [], 0.0), "restore_moped", "the moped from a wreck")
	check_eq(Restorations.value_of("jukebox", 1.2), 780, "the value follows the price of the day")
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	check_eq(Restorations.kind_of(catalog.get_definition("scrap_wood_offcut")), "wood", "wood by name")
	check_eq(Restorations.kind_of(catalog.get_definition("mat_copper_wire")), "copper", "copper by group")
	check_eq(Restorations.kind_of(catalog.get_definition("bale_steel")), "", "no bales")
	check_eq(Restorations.kind_of(catalog.get_definition("curio_pocket_watch")), "", "no finds")
	model.put_on("restore_moped")
	model.advance()
	model.misses["rail"] = 2
	var loaded := Restorations.new()
	loaded.apply_save_state(model.get_save_state())
	check(loaded.stand_piece == "moped" and loaded.stand_step == 1 and loaded.is_done("tube_radio")
		and int(loaded.misses.get("rail", 0)) == 2, "saved")
	loaded.apply_save_state({"done": {"bogus": "kept", "moped": "eaten"}, "piece": "bogus", "step": 9})
	check(loaded.done.is_empty() and not loaded.has_piece(), "bad save data is dropped")
	# Data: worn finds, decor, texts.
	var placeables: PlaceableCatalog = load("res://data/placeables/placeable_catalog.tres")
	for piece: String in Restorations.PIECE_ORDER:
		var item: ItemDefinition = catalog.get_definition(Restorations.item_of(piece))
		check(item != null and item.model != null and item.category == "restorable", "worn find: " + piece)
		var decor: PlaceableDefinition = placeables.get_definition(Restorations.decor_of(piece))
		check(decor != null and decor.only_earned and decor.scene != null, "earned decor: " + piece)
		check(ResourceLoader.exists("res://assets/ui/thumbs/%s.png" % Restorations.decor_of(piece)), "thumbnail: " + piece)
		for step: Dictionary in Restorations.steps_of(piece):
			check(tr(str(step["key"])) != str(step["key"]), "step named: " + str(step["key"]))
			for kind: String in step["needs"]:
				check(Restorations.KINDS.has(kind), "known material: " + kind)
		for source: String in Restorations.sources_of(piece):
			check(Restorations.CHANCES.has(source), "known source: " + source)


func test_restore_and_keep_the_radio() -> void:
	var scene: Node = await _new_game()
	var stand: RestorationStand = scene.restoration_stand
	check(stand != null and stand.is_inside_tree(), "the stand is in the yard")
	check(scene.placed.is_adopted(scene.STAND_UID), "a movable fixture")
	check(not stand.check_requirements(scene._context)["ok"], "nothing to put on yet")
	_into_basket(scene, ["restore_tube_radio"])
	check(stand.get_prompt_detail(scene._context).contains(stand.piece_name("tube_radio")), "the prompt names the radio")
	check(stand.interact(scene._context).get("success", false), "on the stand")
	check_eq(scene._inventory.get_entries().size(), 0, "out of the basket")
	check_eq(stand.get_mounted_model(), "restore_tube_radio", "the worn radio stands there")
	check(stand.get_hold_duration() > 0.0, "steps are held")
	var refused: Dictionary = stand.check_requirements(scene._context)
	check(not refused["ok"] and refused["message_key"] == "ui.restore.missing", "wood is missing")
	_into_basket(scene, ["scrap_wood_offcut", "scrap_rusted_bolt"])
	check(stand.interact(scene._context).get("success", false), "step 1")
	check_eq(scene._inventory.get_entries().size(), 1, "the wood is used, the bolt stays")
	_into_basket(scene, ["device_broken_radio", "mat_copper_wire"])
	check(stand.interact(scene._context).get("success", false), "step 2")
	check(stand.interact(scene._context).get("success", false), "step 3 needs only time")
	check(scene.restorations.is_finished(), "finished")
	check_eq(stand.get_mounted_model(), "clean_tube_radio", "it shines on the stand")
	var notes: PackedStringArray = scene.get_restoration_notes()
	check(not notes.is_empty() and notes[0].contains(stand.piece_name("tube_radio")), "a note to finish it")
	var result: Dictionary = stand.interact(scene._context)
	check_eq(result.get("panel", ""), "restore", "asks keep or sell")
	scene._on_interaction_finished(stand.object_id, result)
	var panel: RestorationPanel = scene.restoration_panel
	check(panel.visible, "the choice is open")
	panel.choose(Restorations.CHOICE_KEPT)
	check(not panel.visible and not scene.restorations.has_piece(), "taken off")
	check_eq(scene.restorations.done.get("tube_radio", ""), Restorations.CHOICE_KEPT, "kept")
	var decor: PlaceableDefinition = scene.placed.catalog.get_definition("decor_tube_radio")
	check_eq(scene.placed.get_available(decor), 1, "in storage")
	check_eq(scene.placed.get_offer_status(decor), "available", "can be placed")
	check_eq(stand.get_mounted_model(), "", "the stand is empty again")


func test_sell_the_moped_and_pay_for_paint() -> void:
	var scene: Node = await _new_game()
	var stand: RestorationStand = scene.restoration_stand
	scene.restorations.stand_piece = "moped"
	scene.restorations.stand_step = 2
	stand.refresh()
	var wallet: Wallet = scene._wallet
	wallet.debit(wallet.get_balance(), wallet.next_transaction_id("test"), "ui.ledger.dev")
	var refused: Dictionary = stand.check_requirements(scene._context)
	check(not refused["ok"] and refused["message_key"] == "ui.restore.no_money", "paint costs money")
	wallet.credit(100, wallet.next_transaction_id("test"), "ui.ledger.dev")
	check(stand.interact(scene._context).get("success", false), "painted")
	check_eq(wallet.get_balance(), 75, "25 Cr for paint")
	check_eq(stand.get_mounted_model(), "decor_moped", "the clean moped")
	var value: int = stand.get_value("moped")
	check_eq(value, Restorations.value_of("moped", scene.market.get_factor("collectibles")), "today's price")
	scene._on_interaction_finished(stand.object_id, stand.interact(scene._context))
	scene.restoration_panel.choose(Restorations.CHOICE_SOLD)
	check_eq(wallet.get_balance(), 75 + value, "paid by the collector")
	check_eq(scene.restorations.done.get("moped", ""), Restorations.CHOICE_SOLD, "sold")
	var decor: PlaceableDefinition = scene.placed.catalog.get_definition("decor_moped")
	check_eq(scene.placed.get_offer_status(decor), "locked", "a sold moped is not in the build menu")
	check(stand.get_inspection(scene._context)["body"].contains(tr("ui.restore.state_sold").format(
		{"piece": stand.piece_name("moped")})), "R remembers the sale")


func test_finds_turn_up_and_save() -> void:
	var scene: Node = await _new_game(false)
	scene.restorations.misses["stash"] = 100
	check_eq(scene._roll_restoration("stash"), "", "nothing before Scrappy is back")
	var body: String = scene.restoration_stand.get_inspection(scene._context)["body"]
	check(body.contains(tr("restore.need.scrappy")), "R says why")
	check(body.contains(tr("cabinet.where.rail")), "R says where the jukebox turns up")
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var item: ScrapItem = scene._maybe_spawn_restoration("stash", scene.player.global_position + Vector3(1, 0.1, 0))
	check(item != null and item.get_item_id() == "restore_tube_radio", "the radio turns up in the yard")
	check_eq(scene._restorations_present(), PackedStringArray(["tube_radio"]), "it lies in the yard")
	scene.restorations.misses["wreck"] = 100
	check_eq(scene._roll_restoration("wreck"), "", "one piece at a time")
	check(item.interact(scene._context).get("success", false), "picked up")
	check(scene.restoration_stand.interact(scene._context).get("success", false), "on the stand")
	check(scene.save_game(), "saved")
	_session.continue_game()
	var loaded: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(loaded.restorations.stand_piece, "tube_radio", "still on the stand")
	check_eq(loaded.restoration_stand.get_mounted_model(), "restore_tube_radio", "and visible")
