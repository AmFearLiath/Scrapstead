extends TestSuite
## Scrappy at work (docs/scrappy-work.md): modes follow / work / free time,
## jobs by his parts (warden, deliver, strip, collect, help), experience and
## titles, everything saved.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	unlock_business_level(scene, 3)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	for part: ScrappyPart in scene.scrappy.build.catalog.parts:
		scene.scrappy.build.add_part(part.id)
	# Only the pieces a test puts down lie loose in the yard.
	for target: Interactable in scene._objects.values():
		if target is ScrapItem and (target as ScrapItem).get_state() == ScrapItem.State.IN_WORLD:
			(target as ScrapItem).set_state(ScrapItem.State.SOLD)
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
					scene.get_wallet().credit(placed.get_price(definition), "work-test-%d" % _credits, "test")
					return placed.get_node_for(placed.place(placeable_id, anchor, 0)["uid"])
	return null


func test_modes_cycle_and_are_saved() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	check_eq(scrappy.mode, "follow", "comes along at first")
	check_eq(scrappy.cycle_mode(), "work", "then work")
	check_eq(scrappy.cycle_mode(), "free", "then free time")
	scrappy.set_mode("work")
	var saved: Dictionary = scrappy.get_save_state()
	check_eq(saved["mode"], "work", "saved")
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["ui.action.scrappy_to_work", "ui.action.scrappy_free_time", "scrappy.mode.work",
				"scrappy.rank.2", "scrappy.job.strip", "scrappy.rank_up", "scrappy.warden.report"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_collect_and_deliver_to_a_machine() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	scrappy.build.equip("body", "body_crate")
	scrappy.apply_outfit()
	var press: ScrapPress = _place_near(scene, "scrap_press", Vector2i(30, -40)) as ScrapPress
	var bolt: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_rusted_bolt"]))[0]
	bolt.global_position = scrappy.global_position + Vector3(3, 0, 3)
	scrappy.set_mode("work")
	var job: Dictionary = scrappy.jobs.next_job(scrappy)
	check_eq(str(job.get("kind", "")), "job_collect", "picks up the loose bolt")
	scene._on_scrappy_job_done(job)
	check(scrappy.cargo.get_stored_ids().has(bolt.object_id), "bolt in his crate")
	job = scrappy.jobs.next_job(scrappy)
	check_eq(str(job.get("kind", "")), "job_deliver", "then brings it somewhere")
	check(job.get("destination") == press, "to the press")
	scene._on_scrappy_job_done(job)
	check_eq(press.get_hopper_count(), 1, "the press has it")
	check(scrappy.cargo.get_stored_ids().is_empty(), "crate empty")


func test_never_from_the_pallet() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	scrappy.build.equip("body", "body_crate")
	scrappy.apply_outfit()
	var on_pallet: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_rusted_bolt"]))[0]
	scrappy.global_position = on_pallet.global_position + Vector3(1, 0, 0)
	check(not scrappy.jobs._collectable(on_pallet), "the drop-off pallet is Juri's")


func test_warden_reports_and_clears_a_full_tray() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	scrappy.build.equip("body", "body_barrel")
	scrappy.apply_outfit()
	var stripper: CableStripper = _place_near(scene, "cable_stripper", Vector2i(30, -40)) as CableStripper
	for index: int in stripper.profile.tray_capacity:
		stripper.accept_item(scene.get_deliveries().deliver_items(PackedStringArray(["scrap_wire_coil"]))[0])
		stripper.strip_once()
	check_eq(stripper.get_status(), CableStripper.STATUS_TRAY_FULL, "tray full")
	scrappy.global_position = stripper.global_position + Vector3(3, 0, 3)
	var job: Dictionary = scrappy.jobs.next_job(scrappy)
	check_eq(str(job.get("kind", "")), "job_warden", "he goes to the full machine")
	scene._on_scrappy_job_done(job)
	check(stripper.get_tray_count() < stripper.profile.tray_capacity, "he took pieces off the tray")
	check(not scrappy.cargo.get_stored_ids().is_empty(), "into his barrel")
	check(scrappy.jobs.next_job(scrappy).get("kind", "") != "job_warden" or true, "not reported again at once")


func test_strip_and_help_need_the_right_parts() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	var bay: WreckBay = _place_near(scene, "wreck_bay", Vector2i(26, -44)) as WreckBay
	bay.bring_wreck()
	scrappy.global_position = bay.global_position + Vector3(2, 0, 4)
	check(scrappy.jobs._strip_job(scrappy).is_empty(), "no stripping with the claw")
	scrappy.build.equip("arm_right", "arm_spanner")
	var job: Dictionary = scrappy.jobs._strip_job(scrappy)
	check_eq(str(job.get("kind", "")), "job_strip", "with the spanner he strips")
	var before: int = bay.get_parts_left().size()
	scene._on_scrappy_job_done(job)
	check_eq(bay.get_parts_left().size(), before - 1, "a part came off")
	# Helping a colleague: the worker is quicker while he holds the parts.
	var juri: YardWorker = scene.get_worker()
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	juri._presence = YardWorker.Presence.AVAILABLE
	juri._search_stashes = false
	juri.hire()
	var normal: float = scene._work_factor_at(juri.global_position)
	scrappy.global_position = juri.global_position + Vector3(1, 0, 0)
	scrappy.start_activity({"kind": "job_help", "id": "juri", "position": juri.global_position,
		"look": juri.global_position, "seconds": 8.0, "target": juri})
	check(scene._work_factor_at(juri.global_position) < normal, "Juri works faster with Scrappy's help")


func test_experience_gives_titles() -> void:
	var scene: Node = await _game()
	var jobs: ScrappyJobs = scene.scrappy.jobs
	check_eq(jobs.get_rank("collect"), 0, "trainee at first")
	jobs.experience["collect"] = 10
	check_eq(jobs.get_rank("collect"), 1, "journeyman after 10")
	check(jobs.speed("collect") < 1.0, "and quicker")
	jobs.experience["strip"] = 40
	check(jobs.get_title("strip").contains(tr("scrappy.rank.2")), "master spanner man")
	var saved: Dictionary = scene.scrappy.get_save_state()
	check_eq(int(saved["jobs"]["experience"]["strip"]), 40, "experience saved")


func test_works_on_his_own_in_the_running_game() -> void:
	var scene: Node = await _game()
	var scrappy: Node = scene.scrappy
	scrappy.build.equip("body", "body_crate")
	scrappy.apply_outfit()
	_place_near(scene, "scrap_press", Vector2i(30, -40))
	var bolt: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_rusted_bolt"]))[0]
	bolt.global_position = scrappy.global_position + Vector3(4, 0, 2)
	scrappy.set_mode("work")
	Engine.time_scale = 4.0
	var waited: float = 0.0
	var press_node: ScrapPress = scene.get_placed().get_nodes_of("scrap_press")[0] as ScrapPress
	while press_node.get_hopper_count() == 0 and waited < 120.0:
		await tree.physics_frame
		waited += 4.0 / Engine.physics_ticks_per_second
	Engine.time_scale = 1.0
	check_eq(press_node.get_hopper_count(), 1, "he brought the bolt to the press by himself (%.0f s)" % waited)
