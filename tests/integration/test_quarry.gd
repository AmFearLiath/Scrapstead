extends TestSuite
## The walkable gravel pit and the weekly tasks (Phase 6, T7; docs/quarry.md,
## docs/weekly-challenges.md).

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.paused = false
	tree.root.get_node("SaveService").delete_save()


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "quarry-test-%d" % _credits, "test")


## A yard with the pickup and the gravel pit on the map, at 9:00.
func _yard_with_pickup() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.clock.speed = 0.0
	_credit(scene, 100)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	unlock_business_level(scene, 2)
	_credit(scene, 1000)
	scene.get_upgrades().purchase("pickup_truck", scene.get_wallet())
	scene.region.reveal("quarry")
	scene.clock.set_time(9.0)
	await wait_physics_frames(2)
	return scene


func test_bookkeeping() -> void:
	var model := Quarry.new()
	model.set_seed(3)
	check_eq(Quarry.check_trip(true, true, false, 9.0), "", "a morning trip is fine")
	check_eq(Quarry.check_trip(false, true, false, 9.0), "ui.quarry.unknown", "only once on the map")
	check_eq(Quarry.check_trip(true, false, false, 9.0), "ui.region.no_pickup", "needs the pickup")
	check_eq(Quarry.check_trip(true, true, true, 9.0), "ui.quarry.pickup_busy", "not while the pickup is out")
	check_eq(Quarry.check_trip(true, true, false, 18.5), "ui.quarry.too_late", "not in the evening")
	var found: PackedStringArray = model.search_heap("heap_0", 3)
	check(found.size() >= Quarry.HEAP_COUNT.x and found.size() <= Quarry.HEAP_COUNT.y, "a heap gives 2-3 pieces")
	check(model.search_heap("heap_0", 4).is_empty(), "searched heaps need time")
	check(not model.search_heap("heap_0", 3 + Quarry.HEAP_REFILL_DAYS).is_empty(), "then there is scrap again")
	check(model.search_heap("nonsense", 3).is_empty(), "unknown heaps give nothing")
	var total: int = 0
	for machine: String in Quarry.MACHINE_ORDER:
		total += Quarry.part_count(machine)
	check_eq(total, 13, "13 machine parts in all (the award)")
	check_eq(model.next_part("excavator"), "Bucket", "the bucket first")
	check_eq(model.take_part("excavator"), PackedStringArray(Quarry.MACHINES["excavator"]["parts"][0][1]),
		"the bucket gives its items")
	check_eq(model.removed_groups("excavator"), PackedStringArray(["Bucket"]), "the bucket is gone")
	for _index: int in 10:
		model.take_part("dumper")
	check(model.is_stripped("dumper") and model.take_part("dumper").is_empty(), "a stripped machine gives nothing")
	check_eq(model.salvaged, 5, "parts counted")
	model.visits = 2
	model.inside = true
	var loaded := Quarry.new()
	loaded.apply_save_state(model.get_save_state())
	check(loaded.get_parts_taken("excavator") == 1 and loaded.is_stripped("dumper") and loaded.visits == 2
		and loaded.inside and not loaded.heap_has_scrap("heap_0", 5), "saved")
	loaded.apply_save_state({"parts_taken": {"bogus": 3, "sieve": 99}, "heap_ready": {"bogus": 9}})
	check(loaded.get_parts_taken("sieve") == Quarry.part_count("sieve") and loaded.heap_ready.is_empty(),
		"bad save data is clamped or dropped")
	# Data: models, texts.
	for machine: String in Quarry.MACHINE_ORDER:
		var scene: PackedScene = load(str(Quarry.MACHINES[machine]["model"])) as PackedScene
		check(scene != null, "model: " + machine)
		if scene != null:
			var model_node: Node = scene.instantiate()
			for part: Array in Quarry.MACHINES[machine]["parts"]:
				check(model_node.get_node_or_null(str(part[0])) != null, "part group %s.%s" % [machine, part[0]])
				check(tr("quarry.part." + str(part[0]).to_lower()) != "quarry.part." + str(part[0]).to_lower(),
					"part named: " + str(part[0]))
			model_node.free()
		check(tr("quarry.%s.name" % machine) != "quarry.%s.name" % machine, "machine named: " + machine)
	for path: String in [QuarrySite.HEAP_MODEL, QuarrySite.HUT_MODEL, QuarrySite.KALLE_MODEL]:
		check(ResourceLoader.exists(path), "model exists: " + path)


func test_drive_search_and_home() -> void:
	var scene: Node = await _yard_with_pickup()
	var drive: QuarrySpot = scene._quarry_drive
	check(drive != null and drive.is_interaction_available(), "the pickup offers the drive")
	scene.clock.set_time(19.0)
	check(not drive.interact(scene._context).get("success", true), "too late in the evening")
	scene.clock.set_time(9.0)
	var before: float = scene.clock.minute
	check(drive.interact(scene._context).get("success", false), "off to the pit")
	await wait_physics_frames(3)
	check(scene.quarry.inside and scene.quarry_site != null, "in the pit")
	check(QuarrySite.contains(scene.player.global_position), "the player stands in the pit")
	check(is_equal_approx(scene.clock.minute - before, Quarry.DRIVE_MINUTES), "the drive takes 40 minutes")
	check(not scene.pickup.visible, "the pickup is gone from the yard")
	check(not scene.send_trip("farm", "juri").get("success", true), "no trips while the pickup is in the pit")
	check(not drive.is_interaction_available(), "no second drive")
	# A heap.
	var heap: QuarrySpot = scene.quarry_site.heaps["heap_0"]
	check(heap.interact(scene._context).get("success", false), "heap searched")
	check(not heap.interact(scene._context).get("success", true), "once until it refills")
	# A machine part.
	var excavator: QuarrySpot = scene.quarry_site.machines["excavator"]
	scene.player.global_position = excavator.global_position + Vector3(0, 0.1, 4.0)
	await wait_physics_frames(2)
	check(excavator.get_hold_duration() > 0.0, "taking apart is a hold")
	check(excavator.interact(scene._context).get("success", false), "bucket off")
	var model: Node3D = scene.quarry_site._machine_models["excavator"]
	check(not (model.get_node("Bucket") as Node3D).visible, "the bucket is gone from the model")
	var lying: int = 0
	for target: Variant in scene._objects.values():
		var item: ScrapItem = target as ScrapItem
		if item != null and is_instance_valid(item) and item.get_state() == ScrapItem.State.IN_WORLD \
				and QuarrySite.contains(item.global_position):
			lying += 1
	check(lying >= 4, "the finds lie in the pit (%d)" % lying)
	check(scene.get_stats()["quarry_parts"] == 1, "counted in the book")
	# Building is off in the pit.
	scene.enter_build_mode()
	check(not scene.build_mode.is_active(), "no building in the pit")
	# Home again.
	var on_pallet: int = scene.get_deliveries()._live.size()
	check(scene.quarry_site.pickup.interact(scene._context).get("success", false), "home")
	await wait_physics_frames(3)
	check(not scene.quarry.inside and not QuarrySite.contains(scene.player.global_position), "back in the yard")
	check(scene.pickup.visible, "the pickup is parked again")
	check_eq(scene.get_deliveries()._live.size() - on_pallet, lying, "everything came home on the pallet")
	for target: Variant in scene._objects.values():
		var item: ScrapItem = target as ScrapItem
		if item != null and is_instance_valid(item) and item.get_state() == ScrapItem.State.IN_WORLD:
			check(not QuarrySite.contains(item.global_position), "nothing left in the pit: " + item.object_id)


func test_kalle_closing_and_save() -> void:
	var scene: Node = await _yard_with_pickup()
	scene.outposts.levels["pit"] = 1
	scene.outposts.stock["pit"] = ["bulk_metal_beam", "sealed_crate"]
	check(scene.drive_to_quarry().get("success", false), "off to the pit")
	await wait_physics_frames(2)
	check(scene.quarry_site.kalle.visible, "Kalle is there with the outpost")
	check(scene.quarry_site.kalle.interact(scene._context).get("success", false), "talked to Kalle")
	check(scene.outposts.get_stock("pit").is_empty(), "Kalle handed his stock over")
	# Saved in the pit: loading starts in the yard and brings the finds home.
	check(scene.save_game(), "saved in the pit")
	_session.continue_game()
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(not scene.quarry.inside and not QuarrySite.contains(scene.player.global_position), "loaded in the yard")
	var beams: int = 0
	for entry: Dictionary in scene.get_deliveries()._live:
		if str(entry["item"]) in ["bulk_metal_beam", "sealed_crate"]:
			beams += 1
	check(beams >= 2, "Kalle's parts came home with the load")
	check_eq(scene.quarry.visits, 1, "the visit is remembered")
	# The pit closes in the evening.
	scene.clock.speed = 0.0
	scene.clock.set_time(9.0)
	check(scene.drive_to_quarry().get("success", false), "off again")
	scene.clock.set_time(Quarry.CLOSING_HOUR + 0.1)
	await wait_process_frames(3)
	check(not scene.quarry.inside, "brought home at closing time")


func test_weekly_tasks() -> void:
	var model := WeeklyChallenges.new()
	model.set_seed(11)
	check_eq(model.morning(3, false, {}, {}), "", "nothing before the main goal")
	var offered: PackedStringArray = WeeklyChallenges.offered({})
	check(not offered.has("trips") and not offered.has("rail_bales") and not offered.has("quarry"),
		"tasks need what they count")
	check(WeeklyChallenges.offered({"pickup": true, "rail": true, "quarry": true}).size()
		== WeeklyChallenges.TASK_ORDER.size(), "everything with a full yard")
	var stats: Dictionary = {"bales": 500, "earned": 90000, "orders": 60, "intake": 40, "dismantled": 100,
		"searches": 80}
	check_eq(model.morning(4, true, {}, stats), "started", "a task after the main goal")
	check(model.is_running() and model.get_end_day() == 10, "a week long")
	var stat: String = str(WeeklyChallenges.TASKS[model.task]["stat"])
	check_eq(model.target, WeeklyChallenges.target_for(model.task, 0), "the first target")
	check_eq(model.get_progress(stats), 0, "counted from the start of the week")
	var more: Dictionary = stats.duplicate()
	more[stat] = int(stats[stat]) + model.target - 1
	check(not model.check(more), "not yet")
	more[stat] = int(stats[stat]) + model.target
	check(model.check(more) and model.done and model.done_count == 1, "done")
	check(not model.check(more), "only once")
	check_eq(model.morning(8, true, {}, more), "", "the week runs to its end")
	var first: String = model.task
	check_eq(model.morning(11, true, {}, more), "started", "the next week")
	check(model.task != first, "a different task")
	check_eq(model.target, WeeklyChallenges.target_for(model.task, 1), "a little bigger")
	check_eq(model.morning(18, true, {}, more), "missed+started", "a missed week costs nothing")
	check_eq(model.missed_count, 1, "missed counted")
	var loaded := WeeklyChallenges.new()
	loaded.apply_save_state(model.get_save_state())
	check(loaded.task == model.task and loaded.baseline == model.baseline and loaded.done_count == 1, "saved")
	loaded.apply_save_state({"task": "bogus"})
	check(not loaded.is_running(), "bad save data is dropped")
	for task_id: String in WeeklyChallenges.TASK_ORDER:
		check(tr("weekly.task." + task_id) != "weekly.task." + task_id, "task named: " + task_id)


func test_weekly_in_the_yard() -> void:
	var scene: Node = await _yard_with_pickup()
	scene.main_goal.done = true
	scene._weekly_morning()
	check(scene.weekly.is_running(), "a weekly task starts after the main goal")
	check(scene.get_weekly_notes().size() == 1, "on the notes")
	var balance: int = scene.get_wallet().get_balance()
	scene.weekly.baseline -= scene.weekly.target
	scene._check_weekly()
	check(scene.weekly.done, "done")
	check_eq(scene.get_wallet().get_balance() - balance, scene.weekly.reward, "the district pays")
	check_eq(scene.get_stats()["weekly_done"], 1, "in the book")
	check(scene.get_weekly_notes()[0].begins_with("✓"), "the note says so")
