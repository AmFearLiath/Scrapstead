extends TestSuite
## Outposts on the yard (docs/outposts.md): buying on Walt's map, the evening
## income in the books, the stock on a trip, deliveries from level 3, saving.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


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
	scene.clock.speed = 0.0
	return scene


func _live_ids(scene: Node, before: int) -> PackedStringArray:
	var ids: PackedStringArray = []
	for item: ScrapItem in scene.get_deliveries().get_live_items().slice(before):
		ids.append(item.get_item_id())
	return ids


func test_buy_earn_collect_and_save() -> void:
	var scene: Node = await _new_game()
	var wallet: Wallet = scene.get_wallet()
	check_eq(scene.advance_outpost("collection")["message_key"], "ui.outpost.needs_level", "needs business level 2")
	unlock_business_level(scene, 2)
	wallet.credit(5000 - wallet.get_balance(), "outpost-test", "test")
	check_eq(scene.advance_outpost("workshop")["message_key"], "ui.outpost.needs_level", "the workshop needs level 3")
	unlock_business_level(scene, 3)
	check_eq(scene.advance_outpost("workshop")["message_key"], "ui.region.unknown_place", "the hall is not known yet")
	scene.open_region_map()
	await wait_process_frames(2)
	var panel: RegionMapPanel = scene.region_panel
	panel.select_place("town")
	check(panel.get_outpost_text().contains(tr("outpost.collection.description")), "the map tells about the outpost")
	check(panel.is_outpost_enabled(), "can be bought on the map")
	panel.select_place("industry")
	check(not panel.is_outpost_enabled(), "Hartwig's workshop is not open to an unknown place")
	# Every place, bought or not, fits into the 900 px high window.
	var known_before: Dictionary = scene.region.known.duplicate()
	for place: String in Region.PLACES:
		scene.region.reveal(place)
	for place: String in Region.PLACES:
		panel.select_place(place)
		var high: float = (panel.get_node("Sheet") as Control).get_combined_minimum_size().y
		check(high <= 870.0, "the map sheet fits at %s: %d" % [place, high])
	scene.region.known = known_before
	panel.select_place("town")
	panel.get_node("Sheet").find_child("OutpostButton", true, false).pressed.emit()
	check_eq(scene.outposts.get_level("collection"), 1, "bought with the map button")
	check_eq(wallet.get_balance(), 5000 - 800, "paid for it")
	check(panel.get_outpost_text().contains(tr("ui.outpost.upgrade").format({"level": 2, "credits": 600})),
		"next the upgrade: " + panel.get_outpost_text())
	check(panel.get_shown_overlays().has("outpost_town_1"), "drawn on the map")
	panel.close()
	wallet.debit(wallet.get_balance() - 100, "outpost-test2", "test")
	check_eq(scene.advance_outpost("collection")["message_key"], "ui.outpost.too_expensive", "not enough money")
	# A day goes by: morning gathers, evening earns.
	scene._outposts_morning()
	check_eq(scene.outposts.get_stock("collection").size(), 3, "parts gathered in the morning")
	var balance: int = wallet.get_balance()
	scene._outposts_evening()
	check_eq(wallet.get_balance(), balance + 40, "evening income")
	check(scene.day_ledger.sources.has("ui.ledger.outpost"), "in the day report: %s" % [scene.day_ledger.sources])
	var stock: Array = scene.outposts.get_stock("collection").duplicate()
	# A trip to town takes the stock along.
	scene.save_game()
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.clock.speed = 0.0
	scene.get_deliveries()._timer = 100000.0
	check_eq(scene.outposts.get_level("collection"), 1, "still owned after loading")
	check_eq(scene.outposts.get_stock("collection"), stock, "stock kept")
	scene.region.trip = {"place": "town", "driver": "juri", "cargo": PackedStringArray(), "minutes": 0.0,
		"boarded": true}
	var before: int = scene.get_deliveries().get_live_items().size()
	scene._trip_back()
	var arrived: PackedStringArray = _live_ids(scene, before)
	for item_id: Variant in stock:
		check(arrived.has(str(item_id)), "stock arrived on the pallet: %s in %s" % [item_id, arrived])
	check(scene.outposts.get_stock("collection").is_empty(), "the stock is empty again")
	# Level 3 brings it over on even days.
	scene.outposts.advance("collection")
	scene.outposts.advance("collection")
	scene.outposts.morning()
	scene.clock.day = 4
	before = scene.get_deliveries().get_live_items().size()
	scene._outposts_morning()
	check(_live_ids(scene, before).size() >= 6, "Ida delivered the stock: %s" % [_live_ids(scene, before)])
	check(scene.get_stats_pages()[2]["rows"].any(func(row: Array) -> bool:
		return str(row[0]) == tr("stats.outposts") and str(row[1]) == "1 / 3"), "statistics count the outposts")
