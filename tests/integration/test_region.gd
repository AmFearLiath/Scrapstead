extends TestSuite
## The region and salvage trips (docs/region.md, Etappe 1): Walt's map at the
## gate, the pickup from level 2, the staff drive to a place and come back
## with a load that matches it; neighbours tell about places further out.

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
	_credit(scene, 100)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.clock.speed = 0.0
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "region-test-%d" % _credits, "test")


## Level 2, the pickup bought and Juri hired with free hands.
func _with_pickup(scene: Node) -> YardWorker:
	unlock_business_level(scene, 2)
	_credit(scene, 1000)
	check_eq(scene.get_upgrades().purchase("pickup_truck", scene.get_wallet()), UpgradeProgress.PurchaseResult.OK, "pickup bought")
	var juri: YardWorker = scene.get_worker()
	juri._presence = YardWorker.Presence.AVAILABLE
	check(juri.hire()["success"], "Juri hired")
	juri._search_stashes = false
	for item: ScrapItem in scene.get_deliveries().get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	juri._carrying.clear()
	juri._next_task()
	return juri


func test_region_model() -> void:
	var region := Region.new(5)
	check(region.is_known("town") and region.is_known("farm"), "town and farm from the start")
	check(not region.is_known("industry") and not region.is_known("railway"), "the rest needs a tip")
	check_eq(region.check_trip("industry", 3), "ui.region.unknown_place", "unknown places are out of reach")
	check_eq(Region.tip_of("krull"), "industry", "Benno knows the factory hall")
	check_eq(Region.tip_of("pohl"), "railway", "Mrs Pohl knows the freight yard")
	check(region.reveal("industry") and not region.reveal("industry"), "revealed once")
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	for id: String in Region.PLACES:
		for entry: Array in Region.PLACES[id]["cargo"]:
			check(catalog.get_definition(str(entry[0])) != null, "%s brings a real item: %s" % [id, entry[0]])
		var cargo: Array = region.roll_cargo(id)
		var count: Array = Region.PLACES[id]["count"]
		check(cargo.size() >= int(count[0]) and cargo.size() <= int(count[1]), "load size at " + id)
	check(region.plan_trip("farm", "juri", 3), "trip planned")
	check_eq(region.check_trip("town", 3), "ui.region.busy", "one pickup, one trip")
	check(not region.advance(500.0), "nothing passes before leaving")
	region.depart()
	check(region.is_away(), "on the road")
	var saved: Dictionary = region.get_save_state()
	var loaded := Region.new()
	loaded.apply_save_state(saved)
	check_eq(loaded.trip["cargo"], region.trip["cargo"], "load saved")
	check(loaded.is_away() and loaded.is_known("industry"), "trip and known places saved")
	check(not region.advance(60.0), "an hour is not enough")
	check(region.advance(100.0), "back after two hours")
	var done: Dictionary = region.finish(3)
	check_eq(done["place"], "farm", "back from the farm")
	check(not region.has_trip(), "trip over")
	check(not region.is_ready("farm", 3) and region.is_ready("farm", 4), "the farm fills up again by tomorrow")
	check_eq(region.check_trip("farm", 3), "ui.region.cleared", "cleared today")
	check_eq(region.get_visits("farm"), 1, "visit counted")


func test_pickup_and_salvage_trip() -> void:
	var scene: Node = await _new_game()
	# Walt's rare finds (docs/curiosities.md) would add a piece to a trip by chance.
	for item_id: String in Curiosities.SOURCES:
		if str(Curiosities.SOURCES[item_id]).begins_with("trip_"):
			scene.curiosities.display(item_id)
	check(scene.pickup == null and scene.region_board == null, "no pickup before buying it")
	scene._story.set_flag("business_level_1")
	_credit(scene, 1000)
	check(scene.get_upgrades().purchase("pickup_truck", scene.get_wallet()) != UpgradeProgress.PurchaseResult.OK, "not before level 2")
	var juri: YardWorker = _with_pickup(scene)
	check(scene.pickup != null and scene.pickup.visible, "the pickup parks at the gate")
	check(scene.region_board != null and scene.region_board.is_interaction_available(), "Walt's map beside it")
	check(scene.get_region_notes().size() == 1, "the notes point at the map")
	# The map.
	var result: Dictionary = scene.region_board.interact(scene._context)
	scene._on_interaction_finished("region_board", result)
	var panel: RegionMapPanel = scene.region_panel
	check(panel.visible, "map open")
	check(panel.get_text().contains(tr("region.town")), "the town first: " + panel.get_text())
	check_eq(panel.get_driver(), "juri", "Juri drives")
	check(panel.is_send_enabled(), "ready to go")
	panel.select_place("industry")
	check(not panel.is_send_enabled(), "an empty pin can't be driven to")
	panel.select_place("farm")
	var before: int = scene.get_deliveries().get_live_items().size()
	panel._on_send()
	check(not panel.visible, "map closes when someone is sent")
	check(scene.region.has_trip() and not scene.region.is_away(), "Juri walks to the pickup first")
	check(juri.is_on_trip() and not juri.can_go_on_trip(), "he is on his way")
	check(not juri.dismiss()["success"], "no dismissing on the way")
	check_eq(scene.send_trip("town", "juri")["message_key"], "ui.region.busy", "one trip at a time")
	var frames: int = 0
	while not scene.region.is_away() and frames < 900:
		await wait_physics_frames(1)
		frames += 1
	check(scene.region.is_away(), "he reached the pickup (%d frames)" % frames)
	check(not juri.visible, "and drove off")
	check(juri.is_away_on_trip(), "out in the region")
	check(scene.get_pickup_status().contains(tr("region.farm.to")), "the board says where: " + scene.get_pickup_status())
	# Most of the trip passes; the pickup is out of sight.
	scene.clock.speed = 1.0
	for _step: int in 40:
		scene._update_region(0.25)
	scene.region.trip["left"] = 30.0
	scene._update_region(0.01)
	check(not scene.pickup.visible, "the pickup is far away")
	scene.region.trip["left"] = 0.5
	scene._update_region(1.0)
	check(not scene.region.has_trip(), "back home")
	check(juri.visible and not juri.is_on_trip(), "Juri gets out and works on")
	check(scene.pickup.visible and scene.pickup.global_position.distance_to(scene.PICKUP_AT) < 0.01, "parked again")
	var brought: int = scene.get_deliveries().get_live_items().size() - before
	# A full cabinet collection can add cargo (docs/curiosities.md).
	var extra: int = scene.region.extra_count
	check(brought >= 6 + extra and brought <= 8 + extra, "a farm load on the pallet: %d (+%d)" % [brought, extra])
	var farm_items: Array = []
	for entry: Array in Region.PLACES["farm"]["cargo"]:
		farm_items.append(str(entry[0]))
	for item: ScrapItem in scene.get_deliveries().get_live_items().slice(before):
		check(farm_items.has(item.get_item_id()), "farm stuff: " + item.get_item_id())
	check(not scene.region.is_ready("farm", scene.clock.day), "the farm is cleared for today")
	check(scene.get_region_notes().is_empty(), "the note is done")


func test_trip_saved_and_tips() -> void:
	var scene: Node = await _new_game()
	var juri: YardWorker = _with_pickup(scene)
	check(scene.send_trip("town", "juri")["success"], "sent into town")
	juri = scene.get_worker()
	juri.start_trip()
	juri.trip_boarded.emit()
	check(scene.region.is_away(), "on the road")
	var cargo: Array = scene.region.trip["cargo"].duplicate()
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	juri = scene.get_worker()
	check(scene.region.is_away() and scene.region.get_trip_driver() == "juri", "still on the road after loading")
	check_eq(scene.region.trip["cargo"], cargo, "the same load")
	check(juri.is_away_on_trip() and not juri.visible, "Juri still away")
	check(scene.pickup != null and not scene.pickup.visible, "pickup still gone")
	scene.clock.speed = 0.0
	scene._trip_back()
	check(juri.visible and not scene.region.has_trip(), "back after loading too")
	# Neighbours tell about the places further out.
	scene.neighbors.visits = []
	scene.clock.set_time(11.0, 4)
	scene.neighbors.force_visit("krull", scene.clock.minute)
	scene._update_neighbors()
	scene._visitor_bubble.hide()
	scene.visitor.skip_to_goal()
	check(not scene.region.is_known("industry"), "strangers keep it to themselves")
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	scene.neighbors.add_points("krull", Neighbors.LEVEL_POINTS[1])
	scene.neighbors.stories.ready_day["krull"] = 999
	scene.neighbors.force_visit("krull", scene.clock.minute)
	scene._update_neighbors()
	scene._visitor_bubble.hide()
	scene.visitor.skip_to_goal()
	check(scene.region.is_known("industry"), "Benno marks the factory hall")
	check_eq(scene._visitor_bubble._label.text, tr("neighbor.krull.region_tip"), "and says so")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
	for id: String in Region.PLACES:
		for key: String in [Region.get_name_key(id), "region.%s.to" % id, "region.%s.from" % id,
				"region.%s.description" % id]:
			check(tr(key) != key, "translated: " + key)
	for key: String in ["upgrade.pickup_truck.name", "ui.region.title", "ui.region.back", "ui.region.sent",
			"ui.region.trip_away", "ui.region.cleared_until", "ui.staff.on_trip", "ui.staff.activity.to_vehicle",
			"neighbor.pohl.region_tip", "ui.action.region_map"]:
		check(tr(key) != key, "translated: " + key)
	check(ResourceLoader.exists(scene.PICKUP_MODEL) and ResourceLoader.exists(scene.REGION_BOARD_MODEL), "models")
