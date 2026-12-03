extends TestSuite
## Collection skip (docs/collection-bin.md): the player and the workers throw
## loose pieces in, Becker collects every few minutes and pays the counter
## price plus a bonus, minus the workers' wages. No bales.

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
	unlock_business_level(scene, 1)
	return scene


func _place_near(scene: Node, placeable_id: String, near: Vector2i) -> Node3D:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 40):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := near + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == distance and placed.check_placement(definition, anchor, 0)["ok"]:
					_credits += 1
					scene.get_wallet().credit(placed.get_price(definition), "bin-test-%d" % _credits, "test")
					return placed.get_node_for(placed.place(placeable_id, anchor, 0)["uid"])
	return null


func _carry(scene: Node, item_ids: PackedStringArray) -> Array[ScrapItem]:
	var items: Array[ScrapItem] = scene.get_deliveries().deliver_items(item_ids)
	for item: ScrapItem in items:
		scene._context.inventory.add(item.object_id, item.get_item_id())
		item.set_state(ScrapItem.State.CARRIED)
	return items


func test_data_and_texts() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("collection_bin")
	check(definition != null and definition.category == "storage", "in the storage tab")
	check(placed.get_offer_status(definition) in ["buy", "too_expensive"], "for sale at level 1")
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["placeable.collection_bin.name", "placeable.collection_bin.description",
				"ui.action.throw_in", "ui.bin.detail", "ui.bin.rules", "ui.bin.collected", "ui.staff.activity.to_bin",
				"business.unlock.collection_bin"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_player_throws_in_and_becker_pays_more() -> void:
	var scene: Node = await _new_game()
	var bin: CollectionBin = _place_near(scene, "collection_bin", Vector2i(20, -20)) as CollectionBin
	check(bin != null, "skip placed")
	_carry(scene, PackedStringArray(["scrap_rusted_bolt", "scrap_wire_coil", "bale_steel"]))
	var hatch: CollectionBinHatch = bin.get_node("Hatch") as CollectionBinHatch
	var result: Dictionary = hatch.interact(scene._context)
	check(result["success"], "thrown in")
	check_eq(bin.get_count(), 2, "two pieces in the skip")
	check_eq(scene._context.inventory.get_entries().size(), 1, "the bale stays in the basket")
	var value: int = 3 + 7
	check_eq(bin.get_payout(), roundi(value * 1.15), "15 % on the counter price")
	check(bin.get_removal_problem() != "", "cannot be stored while full of scrap")
	var before: int = scene.get_wallet().get_balance()
	var paid: Dictionary = bin.collect()
	check_eq(int(paid["total"]), roundi(value * 1.15), "Becker paid")
	check_eq(scene.get_wallet().get_balance() - before, roundi(value * 1.15), "money booked")
	check_eq(bin.get_count(), 0, "skip empty")


func test_becker_comes_on_his_round_and_when_full() -> void:
	var scene: Node = await _new_game()
	var bin: CollectionBin = _place_near(scene, "collection_bin", Vector2i(20, -20)) as CollectionBin
	var few: Array[ScrapItem] = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_empty_can", "scrap_empty_can"]))
	bin.deposit(few)
	bin._process(bin.round_seconds + 1.0)
	check_eq(bin.get_count(), 2, "not for two cans")
	var ids: PackedStringArray = []
	for index: int in bin.capacity:
		ids.append("scrap_rusted_bolt")
	bin.deposit(scene.get_deliveries().deliver_items(ids))
	check_eq(bin.get_count(), bin.capacity, "full")
	check(bin.get_seconds_until_pickup() <= bin.full_seconds, "Becker hurries when it is full")
	bin._process(bin.full_seconds + 1.0)
	check_eq(bin.get_count(), 0, "collected")


func test_worker_uses_the_closer_skip_and_pays_his_wage_from_it() -> void:
	var scene: Node = await _new_game()
	var juri: YardWorker = scene.get_worker()
	var bin: CollectionBin = _place_near(scene, "collection_bin",
		BuildGrid.world_to_cell(juri.global_position) + Vector2i(0, 4)) as CollectionBin
	check(bin != null, "skip next to Juri")
	_credits += 1
	scene.get_wallet().credit(100, "bin-test-%d" % _credits, "test")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	juri._presence = YardWorker.Presence.AVAILABLE
	juri._search_stashes = false
	check(juri.hire()["success"], "Juri hired")
	juri.global_position = bin.global_position + Vector3(0, 0, 2.0)
	var pieces: Array[ScrapItem] = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_wire_coil",
		"scrap_copper_pipe"]))
	for piece: ScrapItem in pieces:
		piece.set_state(ScrapItem.State.CARRIED)
	juri._carrying.assign(pieces)
	check(juri._find_bin() == bin, "the skip is closer than the counter")
	juri._next_task()
	if juri._task == YardWorker.Task.TO_MACHINE:
		return
	check_eq(juri._task, YardWorker.Task.TO_BIN, "goes to the skip")
	juri._arrived()
	juri._finish_dumping()
	check_eq(bin.get_count(), 2, "thrown in")
	check(juri._carrying.is_empty(), "hands empty")
	var before: int = scene.get_wallet().get_balance()
	var paid: Dictionary = bin.collect()
	check_eq(int(paid["wages"]), 2 * juri.profile.wage_per_item, "wage owed for two pieces")
	check_eq(scene.get_wallet().get_balance() - before, int(paid["total"]) - int(paid["wages"]), "wage taken from it")
	var bale: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["bale_steel"]))[0]
	bale.set_state(ScrapItem.State.CARRIED)
	juri._carrying.assign([bale])
	check(juri._find_bin() == null, "bales go to the counter")
	juri._carrying.clear()


func test_contents_survive_loading() -> void:
	var scene: Node = await _new_game()
	var bin: CollectionBin = _place_near(scene, "collection_bin", Vector2i(20, -20)) as CollectionBin
	bin.deposit(scene.get_deliveries().deliver_items(PackedStringArray(["scrap_wire_coil", "scrap_empty_can"])), 1)
	var saved: bool = scene.save_game()
	check(saved, "save succeeds: %s" % _session._last_save_message_key)
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var restored: CollectionBin = scene.get_placed().get_nodes_of("collection_bin")[0] as CollectionBin
	check_eq(restored.get_count(), 2, "pieces kept")
	check_eq(restored._wages_owed, 2, "wages owed kept (1 Cr per piece)")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
