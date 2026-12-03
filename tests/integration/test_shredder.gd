extends TestSuite
## Shredder (docs/shredder.md): beams, devices and car bales become shredder
## scrap and a bit of copper; tied to level 3; works with workers, belts,
## workshop, storages and the save game.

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


func _shredder(scene: Node) -> ShredderMachine:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("shredder")
	for distance: int in range(0, 40):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := Vector2i(30 + dx, -40 + dy)
				if maxi(absi(dx), absi(dy)) == distance and placed.check_placement(definition, anchor, 0)["ok"]:
					_credits += 1
					scene.get_wallet().credit(placed.get_price(definition), "shred-test-%d" % _credits, "test")
					return placed.get_node_for(placed.place("shredder", anchor, 0)["uid"]) as ShredderMachine
	check(false, "shredder placed")
	return null


func _piece(scene: Node, item_id: String) -> ScrapItem:
	return scene.get_deliveries().deliver_items(PackedStringArray([item_id]))[0]


func test_data_texts_and_value() -> void:
	var profile: ShredderProfile = load("res://data/machines/shredder.tres")
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	check(profile.validate(catalog).is_empty(), "profile valid: %s" % ", ".join(profile.validate(catalog)))
	for recipe: Dictionary in profile.recipes:
		var input: ItemDefinition = catalog.get_definition(str(recipe["input"]))
		var out_value: int = 0
		for item_id: String in recipe["outputs"]:
			out_value += catalog.get_definition(item_id).sell_value
		check(out_value > input.sell_value, "%s: shredding pays (%d > %d)" % [input.id, out_value, input.sell_value])
	var scene: Node = await _new_game(2)
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("shredder")
	check_eq(placed.get_offer_status(definition), "locked", "not before level 3")
	check_eq(placed.get_level_for_more(definition), 3, "from level 3")
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["machine.shredder.name", "machine.shredder.description", "placeable.shredder.description",
				"item.mat_shredded_steel.name", "ui.shredder.rules", "ui.shredder.detail", "business.unlock.shredder",
				"order.anon_shredded_01.title"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_shreds_into_scrap_and_waits_for_room() -> void:
	var scene: Node = await _new_game()
	var shredder: ShredderMachine = _shredder(scene)
	check(not shredder.can_accept("scrap_rusted_bolt"), "no small scrap")
	check(shredder.accept_item(_piece(scene, "bulk_metal_beam")), "a beam goes in")
	var made: Array[ScrapItem] = shredder.shred_once()
	check_eq(made.size(), 5, "five pieces")
	check_eq(made[0].get_item_id(), "mat_shredded_steel", "shredder scrap")
	check(scene.get_world_object(made[0].object_id) == made[0], "pieces registered in the yard")
	check(scene._chain_outputs().has(made[0]), "workers fetch them")
	check(shredder.accept_item(_piece(scene, "bale_car")), "a car bale goes in")
	check(shredder.shred_once().size() == 0, "12 + 1 more do not fit next to the beam's five")
	check_eq(shredder.get_status(), ShredderMachine.STATUS_TRAY_FULL, "it waits for room")
	for item: ScrapItem in shredder.get_output_items():
		item.set_state(ScrapItem.State.SOLD)
	var car: Array[ScrapItem] = shredder.shred_once()
	check_eq(car.size(), 13, "twelve chips and a copper wire")
	check(shredder.get_removal_problem() != "", "cannot be stored while full")


func test_machine_rules_workshop_and_storage() -> void:
	var scene: Node = await _new_game()
	var shredder: ShredderMachine = _shredder(scene)
	check(PlacedStorage.is_supplied_kind(shredder), "storages supply it")
	check(YardBuilding.is_workshop_machine(shredder), "the workshop speeds it up")
	var juri: YardWorker = scene.get_worker()
	juri._carrying.assign([_piece(scene, "device_broken_toaster")])
	juri._dismantle_devices = false
	check(juri._feed_target() == shredder, "Juri brings a toaster to the shredder")
	juri._carrying.clear()


func test_survives_loading() -> void:
	var scene: Node = await _new_game()
	var shredder: ShredderMachine = _shredder(scene)
	shredder.accept_item(_piece(scene, "device_broken_radio"))
	shredder.accept_item(_piece(scene, "device_broken_toaster"))
	shredder.shred_once()
	check(scene.save_game(), "save succeeds: %s" % _session._last_save_message_key)
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var restored: ShredderMachine = scene.get_placed().get_nodes_of("shredder")[0] as ShredderMachine
	check_eq(restored.get_hopper_count(), 1, "toaster still waiting")
	check_eq(restored.get_tray_count(), 3, "radio pieces on the tray")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
