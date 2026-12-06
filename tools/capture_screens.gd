extends SceneTree
## Development tool: runs the real game windowed, drives a short scripted
## sequence and stores screenshots for visual review.
##   godot --path . -s res://tools/capture_screens.gd -- --out=<dir>
## Uses an isolated save directory; never touches the player's save game.

var _out: String = "res://tests/_output/screens"
## --only=wrecks: start a new game and take only that group of shots.
var _only: String = ""
## --view=night: with --only=look/persp, take only the views whose name contains it.
var _view: String = ""


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_out = argument.trim_prefix("--out=")
		if argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=")
		if argument.begins_with("--view="):
			_view = argument.trim_prefix("--view=")
	_run.call_deferred()


func _run() -> void:
	var save_service: Node = root.get_node("SaveService")
	save_service.save_directory = "user://capture_run/saves"
	save_service.settings_directory = "user://capture_run"
	save_service.delete_save()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	change_scene_to_file("res://scenes/menu/MainMenu.tscn")
	await _frames(150)
	await _shot("01_main_menu")
	await _frames(240)
	await _shot("02_main_menu_later")
	if _only == "comfort":
		await _comfort_shots()
	if _only == "restore":
		await _restore_shots()
		quit()
		return
	if _only == "quarry":
		await _quarry_shots()
		quit()
		return
	root.get_node("GameSession").start_new_game()
	await _frames(90)
	var scene: Node = current_scene
	if _only in ["wrecks", "materials", "buildings", "staff3", "scrappy", "scrappylife", "memory", "freight", "binshred", "scrappydays", "legacy", "day", "week", "album", "neighbors", "stories", "region", "rail", "cabinet", "book", "finale", "fixtures", "people", "look", "persp"]:
		scene.get_node("HUD/LetterPanel").close()
		await _frames(10)
		if _only == "wrecks":
			await _wreck_shots(scene, scene.get_node("Player"))
		elif _only == "buildings":
			await _building_shots(scene, scene.get_node("Player"))
		elif _only == "staff3":
			await _staff3_shots(scene, scene.get_node("Player"))
		elif _only == "scrappy":
			await _scrappy_module_shots(scene, scene.get_node("Player"))
		elif _only == "scrappylife":
			await _scrappy_life_shots(scene, scene.get_node("Player"))
		elif _only == "memory":
			await _scrappy_memory_shots(scene, scene.get_node("Player"))
		elif _only == "freight":
			await _freight_shots(scene, scene.get_node("Player"))
		elif _only == "scrappydays":
			await _scrappy_days_shots(scene, scene.get_node("Player"))
		elif _only == "legacy":
			await _legacy_shots(scene, scene.get_node("Player"))
		elif _only == "day":
			await _day_shots(scene, scene.get_node("Player"))
		elif _only == "week":
			await _week_shots(scene, scene.get_node("Player"))
		elif _only == "album":
			await _album_shots(scene, scene.get_node("Player"))
		elif _only == "neighbors":
			await _neighbor_shots(scene, scene.get_node("Player"))
		elif _only == "stories":
			await _story_shots(scene, scene.get_node("Player"))
		elif _only == "region":
			await _region_shots(scene, scene.get_node("Player"))
		elif _only == "rail":
			await _rail_shots(scene, scene.get_node("Player"))
		elif _only == "cabinet":
			await _cabinet_shots(scene, scene.get_node("Player"))
		elif _only == "book":
			await _book_shots(scene, scene.get_node("Player"))
		elif _only == "finale":
			await _finale_shots(scene, scene.get_node("Player"))
		elif _only == "fixtures":
			await _fixture_shots(scene, scene.get_node("Player"))
		elif _only == "people":
			await _people_shots(scene, scene.get_node("Player"))
		elif _only == "look":
			await _look_shots(scene, scene.get_node("Player"))
		elif _only == "persp":
			await _perspective_shots(scene, scene.get_node("Player"))
		elif _only == "binshred":
			await _bin_shredder_shots(scene, scene.get_node("Player"))
		else:
			await _material_shots(scene, scene.get_node("Player"))
		quit()
		return
	await _shot("03a_walts_letter")
	scene.get_node("HUD/LetterPanel").close()
	await _frames(30)
	await _shot("03_yard_start")
	var player: Node3D = scene.get_node("Player")
	var pickup: Node3D = scene.get_world_object("scrap_rusted_bolt_02")
	player.place(pickup.global_position + Vector3(-0.3, 0.1, 1.0), PI - 0.3)
	await _frames(30)
	await _shot("04_pickup_prompt")
	scene.get_node("GameplayCamera")._target_zoom = 19.0
	player.place(Vector3(24, 0.1, -18), 2.4)
	await _frames(120)
	await _shot("05_overview_zoomed_out")
	# Art style 2 scenery outside the fence (docs/art-style-2.md).
	player.place(Vector3(40, 0.1, -33), 2.4)
	await _frames(120)
	await _shot("05b_north_east_corner")
	player.place(Vector3(4, 0.1, -32), 2.4)
	await _frames(120)
	await _shot("05c_north_west_corner")
	# Block 4: searchable yard fixtures (docs/yard-stashes.md).
	var heap: YardStash = scene.yard_stashes.get_body("scrap_heap_large")
	player.place(heap.global_position + Vector3(0, 0.1, 3.2), PI)
	await _frames(40)
	await _shot("06a_stash_prompt")
	var found: Dictionary = heap.interact(scene._context)
	scene.feedback_toast.show_message(tr(found["message_key"]).format(found["message_args"]))
	await _frames(40)
	await _shot("06b_stash_found")
	player.place(Vector3(24, 0.1, -18), 2.4)
	await _frames(60)
	await _extra_shots(scene, player)
	TranslationServer.set_locale("de")
	await _p2_shots(scene, player)
	quit()


## P2: head in the heap, red toolbox, repair moment, Scrappy talking, entrance.
func _p2_shots(scene: Node, player: Node3D) -> void:
	var interactor: Node = scene.get_node("Player/PlayerInteractor")
	scene.get_node("HUD/InspectPanel").close()
	var site: Interactable = scene.get_world_object("story_scrappy_head")
	player.place(site.get_interaction_point() + Vector3(-0.4, 0.1, 0.5), PI * 0.5)
	await _frames(60)
	await _shot("20_scrappy_head_in_heap")
	interactor._execute(site)
	await _frames(20)
	await _shot("21_head_found")
	scene.get_node("HUD/InspectPanel").close()
	var box: Interactable = scene.get_world_object("story_red_toolbox")
	player.place(box.get_interaction_point() + Vector3(0.1, 0.1, 0.5), PI)
	await _frames(60)
	await _shot("22_red_toolbox")
	interactor._execute(box)
	await _frames(20)
	await _shot("23_core_found")
	scene.get_node("HUD/InspectPanel").close()
	var bench: Interactable = scene.get_world_object("station_workbench")
	player.place(bench.get_interaction_point() + Vector3(0.6, 0.1, 0.7), PI)
	await _frames(40)
	await _shot("24_repair_prompt")
	interactor._execute(bench)
	await _frames(25)
	await _shot("25_repair_sparks")
	await _frames(70)
	await _shot("26_scrappy_wakes")
	await _frames(200)
	await _shot("27_scrappy_talks")
	player.place(Vector3(16.5, 0.1, -9.0), PI * 0.75)
	await _frames(240)
	await _shot("28_scrappy_follows")
	scene.get_wallet().credit(30, "capture-entrance", "ui.ledger.sale")
	var desk: OrderDesk = scene.get_world_object("station_order_desk")
	desk.interact(scene._context)
	desk.buy("yard_entrance")
	scene.get_node("HUD/CatalogPanel").close()
	player.place(Vector3(9.5, 0.1, -3.0), PI * 0.8)
	await _frames(240)
	await _shot("29_entrance_improved")
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries._process(deliveries.get_seconds_until_next() + 0.1)
	await _frames(30)
	await _shot("30_delivery_arrived")
	player.place(Vector3(6.2, 0.1, -3.1), 0.3)
	await _frames(120)
	await _shot("31_delivery_pickup")
	await _staff_shots(scene, player)


## P3a: Juri waits at the gate, the staff panel, Juri at work.
func _staff_shots(scene: Node, player: Node3D) -> void:
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	for item: ScrapItem in deliveries.get_live_items():
		if item.get_state() == ScrapItem.State.IN_WORLD:
			item.set_state(ScrapItem.State.SOLD)
	deliveries.deliver_next()
	var worker: YardWorker = scene.get_worker()
	player.place(Vector3(8.4, 0.1, -2.6), -2.2)
	await _frames(150)
	await _shot("32_staff_at_gate")
	var talk: YardWorkerTalk = worker.get_node("Talk")
	scene._on_interaction_finished(talk.object_id, talk.interact(scene._context))
	await _frames(20)
	await _shot("33_staff_panel")
	scene.get_node("HUD/StaffPanel").get_node("%PrimaryButton").pressed.emit()
	await _frames(20)
	await _shot("34_staff_hired_panel")
	scene.get_node("HUD/StaffPanel").close()
	player.place(Vector3(9.6, 0.1, -6.2), 0.6)
	await _frames(300)
	await _shot("35_staff_working")
	await _frames(240)
	await _shot("36_staff_at_counter")
	await _machine_shots(scene, player)


## P3b: reserved pad, catalog, the magnetic collector at work, full crate.
func _machine_shots(scene: Node, player: Node3D) -> void:
	var magnet: MagnetCollector = scene.get_magnet()
	scene.get_node("GameplayCamera")._target_zoom = 10.0
	player.place(Vector3(34.0, 0.1, -9.0), 2.6)
	await _frames(150)
	await _shot("37_machine_pad_reserved")
	var desk: OrderDesk = scene.get_world_object("station_order_desk") as OrderDesk
	scene.get_wallet().credit(120, "capture-machine", "capture")
	scene._on_interaction_finished(desk.object_id, desk.interact(scene._context))
	await _frames(10)
	var panel: Control = scene.get_node("HUD/CatalogPanel")
	var scroll: ScrollContainer = panel.get_node("PanelContainer/Content/Scroll")
	scroll.scroll_vertical = 10000
	await _frames(10)
	await _shot("38_catalog_machine")
	panel.close()
	scene.get_placed().place("magnet_collector", Vector2i(69, -27), 0)
	magnet = scene.get_magnet()
	await _frames(90)
	await _shot("39_machine_installed")
	magnet._timer = magnet.get_cycle_seconds() * 0.58
	await _frames(25)
	await _shot("40_machine_lowering")
	magnet._timer = magnet.get_cycle_seconds() * 0.25
	await _frames(25)
	await _shot("41_machine_carrying")
	for index: int in magnet.profile.bin_capacity:
		magnet.collect_once()
	await _frames(60)
	await _shot("42_machine_crate_full")
	await _staff_tool_shots(scene, player)


## Juri with the handcart and at the dismantling table.
func _staff_tool_shots(scene: Node, player: Node3D) -> void:
	var worker: YardWorker = scene.get_worker()
	var upgrades: UpgradeProgress = scene.get_upgrades()
	for ware_id: String in ["upgrade_carry_basket", "upgrade_handcart"]:
		if not upgrades.is_owned(ware_id):
			scene.get_wallet().credit(upgrades.get_catalog().get_definition(ware_id).price, "capture", "capture")
			upgrades.purchase(ware_id, scene.get_wallet())
	(scene.get_world_object("station_order_desk") as OrderDesk).refresh_deliveries(upgrades)
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	for item: ScrapItem in deliveries.get_live_items():
		if item.get_state() == ScrapItem.State.IN_WORLD:
			item.set_state(ScrapItem.State.SOLD)
	deliveries._next_entry = 8
	var beam: ScrapItem = deliveries.deliver_next()[0]
	scene.get_node("GameplayCamera")._target_zoom = 11.0
	await _wait_for(func() -> bool: return worker.has_cart(), 40.0)
	await _wait_for(func() -> bool: return false, 0.6)
	player.place(worker.global_position + Vector3(0.9, 0.1, 1.1), 3.8)
	await _wait_for(func() -> bool: return false, 0.8)
	player.place(worker.global_position + Vector3(0.9, 0.1, 1.1), 3.8)
	await _wait_for(func() -> bool: return false, 0.3)
	await _shot("43_staff_handcart")
	deliveries._next_entry = 4
	await _wait_for(func() -> bool: return worker.get_carried_items().is_empty() and not worker.has_cart(), 60.0)
	deliveries.deliver_next()
	await _wait_for(func() -> bool: return worker._task == YardWorker.Task.DISMANTLING, 60.0)
	player.place(worker.global_position + Vector3(0.9, 0.1, 1.1), 3.8)
	await _frames(20)
	await _shot("44_staff_dismantling")
	if not upgrades.is_owned("tool_crowbar"):
		scene.get_wallet().credit(upgrades.get_catalog().get_definition("tool_crowbar").price, "capture", "capture")
		upgrades.purchase("tool_crowbar", scene.get_wallet())
	(scene.get_world_object("station_order_desk") as OrderDesk).refresh_deliveries(upgrades)
	await _wait_for(func() -> bool: return worker.get_carried_items().is_empty() and worker.get_tool().is_empty(), 60.0)
	deliveries._next_entry = 10
	deliveries.deliver_next()
	await _wait_for(func() -> bool: return worker._task == YardWorker.Task.PRYING, 60.0)
	player.place(worker.global_position + Vector3(0.9, 0.1, 1.1), 3.8)
	await _wait_for(func() -> bool: return false, 0.5)
	await _shot("45_staff_crowbar")
	await _wait_for(func() -> bool: return worker.get_tool().is_empty(), 60.0)
	deliveries._next_entry = 8
	deliveries.deliver_next()
	await _wait_for(func() -> bool: return worker.has_cart(), 60.0)
	await _wait_for(func() -> bool: return false, 1.2)
	player.place(worker.global_position + Vector3(0.9, 0.1, 1.1), 3.8)
	await _wait_for(func() -> bool: return false, 0.5)
	await _shot("46_staff_handcart_grip")
	scene._open_pause_menu()
	await _frames(10)
	await _shot("47_pause_menu")
	scene._close_pause_menu()
	await _frames(5)
	# Walt's list opens from the HUD button below the credits (since F7).
	scene.get_node("HUD/EconomyHud").get_node("%TasksButton").pressed.emit()
	await _frames(30)
	await _shot("48_walts_list")
	scene.get_node("HUD/TaskListPanel").close()
	await _frames(5)
	scene._open_pause_menu()
	await _frames(5)
	scene.get_node("HUD/PauseMenu").get_node("%SettingsButton").pressed.emit()
	await _frames(10)
	await _shot("49_settings_in_game")
	scene.get_node("HUD/SettingsPanel").close()
	scene._close_pause_menu()
	await _build_shots(scene, player)


## Build system: menu, previews, a reason, the machine, a small garden.
func _build_shots(scene: Node, player: Node3D) -> void:
	var mode: BuildMode = scene.get_node("BuildMode")
	var placed: PlacedObjects = scene.get_placed()
	var menu: Control = scene.get_node("HUD/BuildMenu")
	scene.get_wallet().credit(300, "capture-build", "capture")
	player.place(Vector3(21.0, 0.1, -19.0), 2.4)
	scene.get_node("GameplayCamera")._target_zoom = 12.0
	await _wait_for(func() -> bool: return false, 0.8)
	scene.enter_build_mode()
	menu.set_category("decor")
	menu._on_card_pressed(placed.catalog.get_definition("decor_bench"))
	mode.aim_at(Vector3(21.0, 0, -19.0))
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("50_build_catalog")
	menu.close_catalog()
	mode.select(placed.catalog.get_definition("decor_bench"))
	mode.aim_at(Vector3(20.0, 0, -21.0))
	await _frames(10)
	await _shot("51_build_preview_ok")
	mode.confirm()
	mode.select(placed.catalog.get_definition("decor_planter"))
	mode.aim_at(Vector3(17.6, 0, -14.6))
	await _frames(10)
	await _shot("52_build_preview_blocked")
	for spot: Array in [["decor_planter", Vector3(23.0, 0, -21.0), 0], ["decor_gnome", Vector3(18.2, 0, -21.2), 0],
			["decor_flamingo", Vector3(24.6, 0, -19.6), 1], ["decor_floodlight", Vector3(17.0, 0, -22.6), 0],
			["paths_gravel", Vector3(20.0, 0, -19.5), 0], ["paths_gravel", Vector3(21.0, 0, -19.5), 0],
			["paths_gravel", Vector3(22.0, 0, -19.5), 0], ["paths_fence_low", Vector3(21.0, 0, -23.0), 0]]:
		mode.select(placed.catalog.get_definition(spot[0]))
		mode._rotation = spot[2]
		mode.aim_at(spot[1])
		mode.confirm()
	mode._rotation = 0
	mode.set_tool(BuildMode.TOOL_LOOK)
	mode.aim_at(Vector3(20.0, 0, -21.0))
	await _frames(10)
	await _shot("53_build_garden")
	scene.exit_build_mode()
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("54_build_garden_play")
	player.place(Vector3(33.0, 0.1, -9.5), 2.4)
	await _wait_for(func() -> bool: return false, 0.6)
	scene.enter_build_mode()
	mode.set_tool(BuildMode.TOOL_MOVE)
	mode.aim_at(scene.get_magnet().global_position)
	mode.confirm()
	mode.aim_at(Vector3(30.0, 0, -15.0))
	await _frames(10)
	await _shot("55_build_move_magnet")
	mode.cancel()
	scene.exit_build_mode()
	player.place(Vector3(28.0, 0.1, -27.0), 2.4)
	await _wait_for(func() -> bool: return false, 0.6)
	scene.enter_build_mode()
	mode.set_tool(BuildMode.TOOL_MOVE)
	mode.aim_at(placed.get_node_for("yard_car_wreck").global_position)
	mode.confirm()
	mode.aim_at(Vector3(32.0, 0, -20.5))
	mode.rotate_preview()
	await _frames(10)
	await _shot("56_build_move_car_wreck")
	mode.confirm()
	await _frames(10)
	scene.exit_build_mode()
	await _wait_for(func() -> bool: return false, 0.6)
	await _shot("57_car_wreck_moved")
	await _press_shots(scene, player, placed, mode)
	await _chain_shots(scene, player, placed)
	await _hanna_shots(scene, player)
	await _business_shots(scene, player)
	await _intake_shots(scene, player)
	await _stripper_shots(scene, player)
	await _storage_supply_shots(scene, player)
	await _wreck_shots(scene, player)
	await _material_shots(scene, player)
	await _building_shots(scene, player)
	await _staff3_shots(scene, player)
	await _scrappy_module_shots(scene, player)
	await _scrappy_life_shots(scene, player)
	await _scrappy_memory_shots(scene, player)
	await _expansion_shots(scene, player)


## The scrap press and a conveyor from the magnet (docs/scrap-press.md, machine-links.md).
func _press_shots(scene: Node, player: Node3D, placed: PlacedObjects, mode: BuildMode) -> void:
	# Press and sorter are tied to business levels 1 and 2 (docs/business-levels.md).
	for level: int in [1, 2]:
		scene._story.set_flag("business_level_%d" % level)
	var magnet_uid: String = ""
	for entry: Dictionary in placed.get_entries():
		if entry["node"] is MagnetCollector:
			magnet_uid = entry["uid"]
	if magnet_uid.is_empty():
		return
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrap_press")
	scene.get_wallet().credit(500, "capture-press", "test")
	var press_uid: String = ""
	for anchor: Vector2i in [Vector2i(62, -27), Vector2i(62, -22), Vector2i(76, -27), Vector2i(69, -36), Vector2i(62, -18)]:
		if placed.check_placement(definition, anchor, 1)["ok"]:
			press_uid = placed.place("scrap_press", anchor, 1).get("uid", "")
			if not press_uid.is_empty():
				break
	if press_uid.is_empty():
		print("capture: no place for the press")
		return
	var press: ScrapPress = placed.get_node_for(press_uid) as ScrapPress
	player.place(press.global_position + Vector3(2.5, 0.1, 2.5), 2.4)
	await _wait_for(func() -> bool: return false, 0.4)
	scene.enter_build_mode()
	mode.set_tool(BuildMode.TOOL_CONNECT)
	mode.aim_at(placed.get_node_for(magnet_uid).global_position)
	mode.confirm()
	mode.aim_at(press.global_position)
	await _frames(10)
	await _shot("58_build_connect_preview")
	mode.confirm()
	scene.exit_build_mode()
	var magnet: MagnetCollector = placed.get_node_for(magnet_uid) as MagnetCollector
	for index: int in magnet.profile.bin_capacity:
		magnet.collect_once()
	var link_id: int = placed.links.find_link(magnet_uid, press_uid)
	for index: int in 6:
		placed.links.send_once(link_id)
	press.press_once()
	for index: int in 3:
		magnet.collect_once()
	placed.links.send_once(link_id)
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("59_press_conveyor")
	var controls: Interactable = press.get_node("Machine/Controls")
	player.place(controls.get_interaction_point() + Vector3(0.3, 0.1, 0.0), -PI * 0.5)
	await _wait_for(func() -> bool: return false, 0.5)
	await _shot("60_press_controls")


## The full processing chain: sorting machine with three presses (docs/processing-chain.md).
func _chain_shots(scene: Node, player: Node3D, placed: PlacedObjects) -> void:
	scene.get_wallet().credit(2000, "capture-chain", "test")
	var sorter_uid: String = _place_free(placed, "sorter", Vector2i(36, -56), Callable())
	if sorter_uid.is_empty():
		print("capture: no place for the sorter")
		return
	var sorter: SortingMachine = placed.get_node_for(sorter_uid) as SortingMachine
	var directions: Dictionary = {"steel": Vector3.LEFT, "copper": Vector3.BACK, "wood": Vector3.RIGHT}
	for channel: String in ["steel", "copper", "wood"]:
		var uid: String = _place_free(placed, "scrap_press", Vector2i(36, -56), func(candidate: String) -> bool:
			var offset: Vector3 = placed.get_node_for(candidate).global_position - sorter.global_position
			return offset.dot(directions[channel]) > 2.4 and absf(offset.dot(directions[channel].cross(Vector3.UP))) < 2.0 				and placed.links.check_link(sorter_uid, candidate, -1, channel)["ok"])
		if not uid.is_empty():
			placed.links.link(sorter_uid, uid, -1, channel)
	for object_id: String in ["scrap_wire_coil_01", "scrap_wire_coil_02", "scrap_empty_can_01", "scrap_empty_can_02"]:
		var item: ScrapItem = scene.get_world_object(object_id) as ScrapItem
		if item != null and item.get_state() == ScrapItem.State.IN_WORLD:
			sorter.accept_item(item)
	for index: int in 3:
		sorter.sort_once()
	for link: Dictionary in placed.links.get_links():
		if link["from"] == sorter_uid:
			placed.links.send_once(link["id"])
	player.place(sorter.global_position + Vector3(3.0, 0.1, 3.5), 2.4)
	scene.get_node("GameplayCamera")._target_zoom = 17.0
	await _wait_for(func() -> bool: return false, 1.2)
	await _shot("61_processing_chain")
	var hopper: Interactable = sorter.get_node("Machine/Hopper")
	player.place(hopper.get_interaction_point() + Vector3(0, 0.1, 0.2), PI)
	scene.get_node("GameplayCamera")._target_zoom = 12.0
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("62_sorter_prompt")


func _place_free(placed: PlacedObjects, placeable_id: String, near: Vector2i, accept: Callable) -> String:
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 24):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				if maxi(absi(dx), absi(dy)) != distance:
					continue
				var anchor: Vector2i = near + Vector2i(dx, dy)
				if not placed.check_placement(definition, anchor, 0)["ok"]:
					continue
				var result: Dictionary = placed.place(placeable_id, anchor, 0)
				if not result["ok"]:
					continue
				if not accept.is_valid() or accept.call(result["uid"]):
					return result["uid"]
				placed.remove(result["uid"])
	return ""


## Hanna arrives once Juri works and a press stands; then both share the work
## (docs/second-employee.md).
func _hanna_shots(scene: Node, player: Node3D) -> void:
	var hanna: YardWorker = scene.get_node_or_null("Staff/Hanna") as YardWorker
	if hanna == null:
		return
	scene._check_staff_arrivals()
	await _wait_for(func() -> bool: return hanna.get_presence() != YardWorker.Presence.ABSENT, 2.0)
	player.place(hanna.global_position + Vector3(1.6, 0.1, 1.8), 3.6)
	scene.get_node("GameplayCamera")._target_zoom = 9.0
	await _wait_for(func() -> bool: return false, 1.5)
	await _shot("62b_hanna_at_gate")
	scene.get_wallet().credit(hanna.profile.hire_fee, "capture-hanna", "test")
	hanna.hire()
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries._next_entry = 0
	for index: int in 3:
		deliveries.deliver_next()
	player.place(Vector3(8.0, 0.1, -3.5), -2.4)
	scene.get_node("GameplayCamera")._target_zoom = 14.0
	await _wait_for(func() -> bool: return false, 4.0)
	await _shot("62c_two_workers")


## The business sheet and the gate sign at every level (docs/business-levels.md).
func _business_shots(scene: Node, player: Node3D) -> void:
	var business: YardBusiness = scene.get_node_or_null("Business") as YardBusiness
	if business == null:
		return
	scene.get_node("HUD/EconomyHud").get_node("%BusinessButton").pressed.emit()
	await _frames(30)
	await _shot("62d_business_sheet")
	business.panel.close()
	await _frames(5)
	var sign: YardSign = business.sign
	player.place(Vector3(10.6, 0.1, -1.2), PI * 0.85)
	scene.get_node("GameplayCamera")._target_zoom = 6.0
	for level: int in range(business.levels.levels.size()):
		business.progress._level = level
		business._update_sign()
		await _wait_for(func() -> bool: return false, 1.0)
		await _shot("62e_sign_level_%d" % level)
	business.progress._level = 0
	business._update_sign()


## The scrap intake with an offer on the scale and its sheet (docs/scrap-intake.md).
func _intake_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	scene._story.set_flag("business_level_1")
	scene.get_wallet().credit(500, "capture-intake", "test")
	var uid: String = _place_free(placed, "scrap_intake", Vector2i(24, -24), Callable())
	if uid.is_empty():
		print("capture: no place for the intake")
		return
	var intake: ScrapIntake = placed.get_node_for(uid) as ScrapIntake
	intake.make_offer("pohl")
	var scale: IntakeScale = intake.get_node("Scale")
	player.place(scale.get_interaction_point() + Vector3(0.6, 0.1, 0.6), PI * 0.85)
	scene.get_node("GameplayCamera")._target_zoom = 8.0
	await _wait_for(func() -> bool: return false, 1.4)
	await _shot("62f_intake_offer")
	scene._on_interaction_finished(scale.object_id, scale.interact(scene._context))
	await _frames(30)
	await _shot("62g_intake_sheet")
	scene.get_node("HUD/IntakePanel").close()
	await _frames(5)


## The cable stripper with bright copper on its tray (docs/cable-stripper.md).
func _stripper_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	scene.get_wallet().credit(500, "capture-stripper", "test")
	var uid: String = _place_free(placed, "cable_stripper", Vector2i(20, -30), Callable())
	if uid.is_empty():
		print("capture: no place for the stripper")
		return
	var stripper: CableStripper = placed.get_node_for(uid) as CableStripper
	for item_id: String in ["scrap_wire_coil", "mat_copper_wire", "scrap_wire_coil"]:
		stripper.accept_item(scene.get_deliveries().deliver_items(PackedStringArray([item_id]))[0])
	stripper.strip_once()
	stripper.strip_once()
	var controls: Interactable = stripper.get_node("Machine/Controls")
	player.place(controls.get_interaction_point() + Vector3(0.3, 0.1, 0.6), PI * 0.7)
	scene.get_node("GameplayCamera")._target_zoom = 8.0
	await _wait_for(func() -> bool: return false, 1.4)
	await _shot("62h_cable_stripper")


## Placing a storage next to a machine: supply ring and "Supplies" line (docs/storage-supply.md).
func _storage_supply_shots(scene: Node, player: Node3D) -> void:
	var stripper_nodes: Array[Node3D] = scene.get_placed().get_nodes_of("cable_stripper")
	if stripper_nodes.is_empty():
		return
	var machine: Node3D = stripper_nodes[0]
	var mode: BuildMode = scene.get_node("BuildMode")
	player.place(machine.global_position + Vector3(2.5, 0.1, 2.5), 2.4)
	scene.get_node("GameplayCamera")._target_zoom = 10.0
	await _wait_for(func() -> bool: return false, 0.8)
	scene.enter_build_mode()
	mode.select(scene.get_placed().catalog.get_definition("storage_crates"))
	var definition: PlaceableDefinition = scene.get_placed().catalog.get_definition("storage_crates")
	for offset: Vector3 in [Vector3(2.4, 0, 0.4), Vector3(2.4, 0, -0.8), Vector3(0.4, 0, 2.6), Vector3(-0.6, 0, 2.6),
			Vector3(2.6, 0, 1.4), Vector3(-2.4, 0, 1.2), Vector3(1.6, 0, 2.6)]:
		mode.aim_at(machine.global_position + offset)
		await _frames(3)
		if mode.get_last_check().get("ok", false) and not PlacedStorage.machines_near(scene.get_placed(),
				mode.get_preview_center()).is_empty():
			break
	print("capture: storage preview ok=", mode.get_last_check().get("ok", false), " ", definition.id)
	await _frames(20)
	await _shot("62i_storage_supply_preview")
	scene.exit_build_mode()
	await _frames(10)


## Wreck bay and car press (docs/car-wrecks.md): a fresh wreck, one half
## stripped with parts on the mat, the body in the press, the build preview.
func _wreck_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	for level: int in [1, 2, 3]:
		scene._story.set_flag("business_level_%d" % level)
	scene.get_wallet().credit(3000, "capture-wrecks", "test")
	var bay_def: PlaceableDefinition = placed.catalog.get_definition("wreck_bay")
	var press_def: PlaceableDefinition = placed.catalog.get_definition("car_press")
	var bay: WreckBay
	var press: CarPress
	var second: WreckBay
	for y: int in range(-60, 0):
		for x: int in range(0, 60):
			var anchor := Vector2i(x, y)
			if not placed.check_placement(bay_def, anchor, 0)["ok"] 					or not placed.check_placement(press_def, anchor + Vector2i(7, 0), 0)["ok"]:
				continue
			bay = placed.get_node_for(placed.place("wreck_bay", anchor, 0)["uid"]) as WreckBay
			press = placed.get_node_for(placed.place("car_press", anchor + Vector2i(7, 0), 0)["uid"]) as CarPress
			if placed.check_placement(bay_def, anchor + Vector2i(16, 0), 0)["ok"]:
				second = placed.get_node_for(placed.place("wreck_bay", anchor + Vector2i(16, 0), 0)["uid"]) as WreckBay
			break
		if bay != null:
			break
	if bay == null:
		print("capture: no place for the wreck bay")
		return
	bay.bring_wreck(0)
	player.place(bay.global_position + Vector3(2.6, 0.1, 3.4), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 12.0
	await _wait_for(func() -> bool: return false, 1.6)
	await _shot("62j_wreck_arrived")
	for index: int in 5:
		bay.take_part()
	player.place(bay.global_position + Vector3(1.4, 0.1, 0.2), -PI * 0.5)
	scene.get_node("GameplayCamera")._target_zoom = 8.0
	await _wait_for(func() -> bool: return false, 1.4)
	await _shot("62k_wreck_stripping")
	if second != null:
		second.bring_wreck(2)
		for index: int in second.table.parts.size():
			second.take_part()
	while bay.take_part() != null:
		pass
	press._process(0.016)
	press._pressing = press.cycle_seconds * 0.4
	player.place(press.global_position + Vector3(3.2, 0.1, 3.0), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 13.0
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("62l_car_press_pressing")
	press._pressing = 0.0
	await _frames(5)
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("62m_car_bale")
	var mode: BuildMode = scene.get_node("BuildMode")
	scene.enter_build_mode()
	scene.build_menu.open_catalog()
	scene.build_menu.set_category("machines")
	await _frames(20)
	await _shot("62n_catalog_machines")
	scene.build_menu.close_catalog()
	scene.exit_build_mode()
	await _frames(5)
	# Juri strips the next wreck by himself (switch in the staff window).
	var juri: YardWorker = scene.get_worker()
	if not scene.get_upgrades().is_owned("yard_entrance"):
		scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	juri._presence = YardWorker.Presence.AVAILABLE
	juri.hire()
	for live: ScrapItem in scene.get_deliveries().get_live_items():
		live.set_state(ScrapItem.State.SOLD)
	for part: ScrapItem in bay.get_mat_items():
		part.set_state(ScrapItem.State.SOLD)
	bay.bring_wreck(1)
	player.place(bay.parts_mat.global_position + Vector3(2.5, 0.1, 3.0), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 9.0
	Engine.time_scale = 3.0
	await _wait_for(func() -> bool: return juri._task == YardWorker.Task.STRIPPING and juri._bay_target == bay, 30.0)
	Engine.time_scale = 1.0
	await _wait_for(func() -> bool: return false, 0.3)
	print("capture: juri task ", juri._task)
	await _shot("62v_juri_strips_wreck")
	await _frames(10)


## Press with its material dial and sign, the wood bundler, and the counter
## with tick boxes (docs/processing-chain.md, feedback 29.11.).
func _material_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	for level: int in [1, 2]:
		scene._story.set_flag("business_level_%d" % level)
	scene.get_wallet().credit(1000, "capture-materials", "test")
	var press_uid: String = _place_free(placed, "scrap_press", Vector2i(14, -26), Callable())
	var bundler_uid: String = _place_free(placed, "wood_bundler", Vector2i(14, -26), Callable())
	if press_uid.is_empty() or bundler_uid.is_empty():
		print("capture: no place for press and bundler")
		return
	var press: ScrapPress = placed.get_node_for(press_uid) as ScrapPress
	press.cycle_material()
	press.cycle_material()
	press.cycle_material()
	var dial: Interactable = press.get_node("Machine/Selector")
	player.place(dial.get_interaction_point() + Vector3(0.2, 0.1, 0.3), PI * 0.5)
	scene.get_node("GameplayCamera")._target_zoom = 9.0
	await _wait_for(func() -> bool: return false, 1.4)
	await _shot("62p_press_dial_aluminium")
	var bundler: ScrapPress = placed.get_node_for(bundler_uid) as ScrapPress
	for item: ScrapItem in scene.get_deliveries().deliver_items(PackedStringArray(["scrap_wood_offcut",
			"scrap_wood_offcut", "scrap_wood_offcut", "scrap_wood_offcut", "scrap_wood_offcut", "scrap_wood_offcut"])):
		bundler.accept_item(item)
	bundler._process(bundler.get_cycle_seconds() + 0.1)
	var controls: Interactable = bundler.get_node("Machine/Controls")
	player.place(controls.get_interaction_point() + Vector3(0.4, 0.1, 0.8), PI * 0.75)
	await _wait_for(func() -> bool: return false, 1.4)
	await _shot("62q_wood_bundler")
	# The counter with an order and loose pieces in the basket.
	var orders: YardOrders = scene.yard_orders
	orders.accept_order("order_pohl_wood_01")
	for item_id: String in ["scrap_wood_offcut", "scrap_wood_offcut", "scrap_wire_coil", "scrap_empty_can",
			"scrap_rusted_bolt"]:
		var item: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray([item_id]))[0]
		scene._context.inventory.add(item.object_id, item_id)
		item.set_state(ScrapItem.State.CARRIED)
	var counter: SellStation = scene._first_of_type("SellStation") as SellStation
	player.place(counter.get_interaction_point() + Vector3(0, 0.1, 0.6), PI)
	await _frames(20)
	scene._on_interaction_finished(counter.object_id, counter.interact(scene._context))
	await _frames(10)
	scene.sell_panel.set_line_selected("item:scrap_wire_coil", false)
	await _frames(20)
	await _shot("62r_counter_selection")
	scene.sell_panel._close({})
	await _frames(5)


## Business buildings (docs/yard-buildings.md): the catalog tab, the workshop
## preview next to a press with its line, and the buildings in the yard.
func _building_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	for level: int in [1, 2]:
		scene._story.set_flag("business_level_%d" % level)
	scene.get_wallet().credit(2000, "capture-buildings", "test")
	var mode: BuildMode = scene.get_node("BuildMode")
	scene.enter_build_mode()
	scene.build_menu.open_catalog()
	scene.build_menu.set_category("buildings")
	await _frames(20)
	await _shot("62s_catalog_buildings")
	scene.build_menu.close_catalog()
	var presses: Array[Node3D] = placed.get_nodes_of("scrap_press")
	var press_uid: String = str(presses[0].name) if not presses.is_empty() 		else _place_free(placed, "scrap_press", Vector2i(14, -26), Callable())
	var press: Node3D = placed.get_node_for(press_uid)
	var workshop_def: PlaceableDefinition = placed.catalog.get_definition("workshop")
	mode.select(workshop_def)
	for offset: Vector3 in [Vector3(4.5, 0, 0), Vector3(-4.5, 0, 0), Vector3(0, 0, 5.0), Vector3(0, 0, -5.0),
			Vector3(4.5, 0, 3.0), Vector3(-4.5, 0, 3.0)]:
		mode.aim_at(press.global_position + offset)
		await _frames(3)
		if mode.get_last_check().get("ok", false):
			break
	player.place(press.global_position + Vector3(2.0, 0.1, 5.0), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 13.0
	await _frames(30)
	await _shot("62t_workshop_preview")
	scene.exit_build_mode()
	await _frames(5)
	_place_free(placed, "workshop", BuildGrid.world_to_cell(press.global_position) + Vector2i(9, 0),
		func(uid: String) -> bool: return (placed.get_node_for(uid) as YardBuilding).covers(press.global_position))
	var break_uid: String = _place_free(placed, "break_container", Vector2i(10, -14), Callable())
	_place_free(placed, "office_container", Vector2i(4, -20), Callable())
	if not break_uid.is_empty():
		var container: Node3D = placed.get_node_for(break_uid)
		player.place(container.global_position + Vector3(1.5, 0.1, 3.0), PI * 0.85)
		scene.get_node("GameplayCamera")._target_zoom = 13.0
		await _wait_for(func() -> bool: return false, 1.4)
		await _shot("62u_buildings_in_yard")


## Ole arrives with the wrecks; all three at work with transport trolleys
## (docs/third-employee.md, docs/transport-trolley.md).
func _staff3_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	for level: int in [1, 2, 3]:
		scene._story.set_flag("business_level_%d" % level)
	scene.get_wallet().credit(3000, "capture-staff3", "test")
	var upgrades: UpgradeProgress = scene.get_upgrades()
	for ware: String in ["yard_entrance", "staff_trolley"]:
		if not upgrades.is_owned(ware):
			upgrades.purchase(ware, scene.get_wallet())
	if placed.get_nodes_of("scrap_press").is_empty():
		_place_free(placed, "scrap_press", Vector2i(14, -26), Callable())
	var bays: Array[Node3D] = placed.get_nodes_of("wreck_bay")
	var bay: WreckBay = bays[0] as WreckBay if not bays.is_empty() else 		placed.get_node_for(_place_free(placed, "wreck_bay", Vector2i(20, -30), Callable())) as WreckBay
	for member: YardWorker in scene.get_staff():
		if member.get_presence() == YardWorker.Presence.ABSENT:
			member._presence = YardWorker.Presence.AVAILABLE
		if not member.is_hired():
			member.hire()
	if bay != null:
		for part: ScrapItem in bay.get_mat_items():
			part.set_state(ScrapItem.State.SOLD)
		if not bay.has_wreck():
			bay.bring_wreck(2)
	scene.get_deliveries().deliver_next()
	scene.get_deliveries().deliver_next()
	Engine.time_scale = 2.0
	await _wait_for(func() -> bool: return false, 5.0)
	Engine.time_scale = 1.0
	player.place(Vector3(12, 0.1, -8), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 17.0
	await _wait_for(func() -> bool: return false, 1.5)
	await _shot("62w_three_workers")


## Business level 4 (docs/freight-truck.md): the loading dock with the truck
## and bales, the truck on its way to the gate, the big orders on the board
## and the gate sign of level 4.
func _freight_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	for level: int in [1, 2, 3, 4]:
		scene._story.set_flag("business_level_%d" % level)
	scene.get_wallet().credit(6000, "capture-freight", "test")
	var upgrades: UpgradeProgress = scene.get_upgrades()
	for ware: String in ["yard_entrance", "company_truck"]:
		if not upgrades.is_owned(ware):
			upgrades.purchase(ware, scene.get_wallet())
	var uid: String = _place_free(placed, "loading_dock", Vector2i(30, -24), Callable())
	if uid.is_empty():
		print("capture: no place for the dock")
		return
	var dock: LoadingDock = placed.get_node_for(uid) as LoadingDock
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	var item_scene: PackedScene = load("res://scenes/interaction/ScrapItem.tscn")
	for item_id: String in ["bale_steel", "bale_copper", "bale_steel", "bale_wood", "bale_aluminium", "bale_steel"]:
		var bale: ScrapItem = item_scene.instantiate()
		bale.object_id = "capture_bale_%d" % randi()
		bale.definition = catalog.get_definition(item_id)
		scene.add_child(bale)
		dock.accept_item(bale)
	var mira: YardWorker = scene.worker4
	if mira.get_presence() == YardWorker.Presence.ABSENT:
		mira.arrive()
	mira.hire()
	player.place(dock.get_driver_spot() + Vector3(-2.5, 0.1, 2.5), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 11.0
	await _wait_for(func() -> bool: return false, 1.5)
	await _shot("63a_loading_dock")
	dock.request_departure()
	await _wait_for(func() -> bool: return dock.is_truck_away(), 30.0)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("63b_truck_leaves")
	scene.yard_orders.refresh_offers()
	scene.order_board_panel.open(scene.yard_orders, catalog)
	await _frames(30)
	await _shot("63c_big_orders")
	scene.order_board_panel.close()
	await _frames(5)
	var business: YardBusiness = scene.get_node_or_null("Business") as YardBusiness
	if business != null:
		business.progress._level = 4
		business._update_sign()
		player.place(Vector3(10.6, 0.1, -1.2), PI * 0.85)
		scene.get_node("GameplayCamera")._target_zoom = 6.0
		await _wait_for(func() -> bool: return false, 1.2)
		await _shot("63d_sign_level_4")


## Scrappy's modules (docs/scrappy-modules.md): the rebuild panel and three
## outfits side by side in turn.
func _scrappy_module_shots(scene: Node, player: Node3D) -> void:
	var scrappy: Node = scene.scrappy
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var build: ScrappyBuild = scrappy.build
	for part: ScrappyPart in build.catalog.parts:
		build.add_part(part.id)
	var bench: RepairBench = scene._first_of_type("RepairBench") as RepairBench
	player.place(bench.get_interaction_point() + Vector3(0.0, 0.1, 0.4), PI)
	scrappy.activate(player.global_position + Vector3(1.2, 0, 1.2), PI)
	scene.get_node("GameplayCamera")._target_zoom = 3.5
	await _wait_for(func() -> bool: return false, 1.0)
	var outfits: Array = [
		{"drive": "drive_wheels", "body": "body_crate", "arm_left": "arm_flashlight", "arm_right": "arm_magnet",
			"antenna": "antenna_dish", "accessory": "acc_pennant"},
		{"drive": "drive_legs", "body": "body_fridge", "arm_left": "arm_claw", "arm_right": "arm_flashlight",
			"antenna": "antenna_wire", "accessory": "acc_hardhat"},
		{"drive": "drive_tracks", "body": "body_bucket", "arm_left": "arm_magnet", "arm_right": "arm_claw",
			"antenna": "antenna_dish", "accessory": "acc_bowtie"},
		# S4 (docs/scrappy-modules.md): new parts and paint.
		{"drive": "drive_hover", "body": "body_toolbox", "arm_left": "arm_spanner", "arm_right": "arm_shovel",
			"antenna": "antenna_radar", "accessory": "acc_tophat", "paint": "paint_chrome"},
		{"drive": "drive_unicycle", "body": "body_mailbox", "arm_left": "arm_umbrella", "arm_right": "arm_broom",
			"antenna": "antenna_hanger", "accessory": "acc_sunglasses", "paint": "paint_rust"},
		{"drive": "drive_cart", "body": "body_barrel", "arm_left": "arm_magnet", "arm_right": "arm_spanner",
			"antenna": "antenna_dish", "accessory": "acc_scarf", "paint": "paint_mint"},
		{"drive": "drive_legs", "body": "body_crate", "arm_left": "arm_claw", "arm_right": "arm_umbrella",
			"antenna": "antenna_wire", "accessory": "acc_partyhat", "paint": "paint_plum"},
		{"drive": "drive_wheels", "body": "body_bucket", "arm_left": "arm_flashlight", "arm_right": "arm_broom",
			"antenna": "antenna_radar", "accessory": "acc_cape", "paint": "paint_mustard"},
		{"drive": "drive_tracks", "body": "body_fridge", "arm_left": "arm_shovel", "arm_right": "arm_claw",
			"antenna": "antenna_hanger", "accessory": "acc_flower", "paint": "paint_teal"}]
	for index: int in outfits.size():
		build.equip("arm_left", "")
		build.equip("arm_right", "")
		for slot: String in outfits[index]:
			build.equip(slot, str(outfits[index][slot]))
		scrappy.apply_outfit()
		scrappy.global_position = player.global_position + Vector3(1.2, 0, 1.2)
		await _wait_for(func() -> bool: return false, 0.8)
		await _shot("62x_scrappy_outfit_%d" % index)
	scene._on_interaction_finished(bench.object_id, bench.interact(scene._context))
	await _frames(20)
	await _shot("62y_scrappy_panel")
	scene.scrappy_panel.close()
	await _frames(5)


## Scrappy's own life (docs/scrappy-life.md): at his tower, on the charger,
## watching Juri.
func _scrappy_life_shots(scene: Node, player: Node3D) -> void:
	var scrappy: Node = scene.scrappy
	var life: ScrappyLife = scrappy.life
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	if not scrappy.is_active():
		scrappy.activate(player.global_position + Vector3(1, 0, 1))
	life.caps = 11
	life.tower = 7
	scene._update_scrappy_tower()
	var project: Dictionary = life.make_activity("project", scrappy.global_position)
	player.place((project["position"] as Vector3) + Vector3(1.6, 0.1, 1.8), PI * 0.8)
	scrappy.global_position = project["position"]
	scrappy.start_activity(project)
	scene.get_node("GameplayCamera")._target_zoom = 4.5
	await _wait_for(func() -> bool: return false, 1.6)
	await _shot("62z_scrappy_tower")
	scrappy.end_activity(false)
	var placed: PlacedObjects = scene.get_placed()
	scene.get_wallet().credit(200, "capture-charger", "test")
	if placed.get_nodes_of("scrappy_charger").is_empty():
		_place_free(placed, "scrappy_charger", Vector2i(16, -18), Callable())
	var chargers: Array[Node3D] = placed.get_nodes_of("scrappy_charger")
	if not chargers.is_empty():
		life.energy = 5.0
		scrappy.start_activity(life.charging_activity())
		scrappy.global_position = chargers[0].global_position
		player.place(chargers[0].global_position + Vector3(1.6, 0.1, 1.8), PI * 0.8)
		await _wait_for(func() -> bool: return false, 1.4)
		await _shot("62za_scrappy_charging")
		life.energy = 100.0
		scrappy.end_activity(false)
		# His corner, fully built, with presents on the shelf (Etappe 2).
		life.corner_stage = ScrappyLife.CORNER_COSTS.size()
		life.gifts = PackedStringArray(["find_brass_figurine", "find_brass_figurine", "find_brass_figurine"])
		scene._sync_scrappy_charger()
		scrappy.global_position = chargers[0].global_position + chargers[0].global_basis.z * 1.4
		player.place(chargers[0].global_position + Vector3(2.4, 0.1, 3.0), PI * 0.8)
		await _wait_for(func() -> bool: return false, 1.2)
		await _shot("62zc_scrappy_corner")
	var juri: YardWorker = scene.get_worker()
	if not juri.is_hired():
		if not scene.get_upgrades().is_owned("yard_entrance"):
			scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
		juri._presence = YardWorker.Presence.AVAILABLE
		juri.hire()
	var visit: Dictionary = life.make_activity("visit", scrappy.global_position)
	if not visit.is_empty():
		scrappy.global_position = visit["position"]
		scrappy.start_activity(visit)
		player.place(juri.global_position + Vector3(2.2, 0.1, 2.4), PI * 0.8)
		await _wait_for(func() -> bool: return false, 1.6)
		await _shot("62zb_scrappy_visits_juri")
		scrappy.end_activity(false)


## Scrappy's days (docs/scrappy-work.md, Etappe 3): his projects half built,
## reading the paper in his corner, Bolt and all projects done, a dance.
func _scrappy_days_shots(scene: Node, player: Node3D) -> void:
	var scrappy: Node = scene.scrappy
	var days: ScrappyDays = scrappy.days
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	if not scrappy.is_active():
		scrappy.activate(player.global_position + Vector3(1, 0, 1))
	scene.get_node("GameplayCamera")._target_zoom = 5.5
	# Birdhouse done, soapbox half built, Scrappy tinkering.
	for step: int in 5:
		for item_id: String in days.wanted():
			for count: int in int(days.wanted()[item_id]):
				days.take(item_id)
		days.build_phase()
	for item_id: String in days.wanted():
		for count: int in int(days.wanted()[item_id]):
			days.take(item_id)
	scene._sync_scrappy_projects()
	days._dance = 0.0
	var spot: Dictionary = scene._scrappy_tinker_spot()
	scrappy.set_mode("free")
	scrappy.global_position = spot["position"]
	scrappy.start_activity({"kind": "tinker", "id": "project", "position": spot["position"], "look": spot["look"],
		"seconds": 60.0})
	player.place((spot["position"] as Vector3) + Vector3(1.8, 0.1, 2.2), PI * 0.8)
	await _wait_for(func() -> bool: return false, 1.5)
	await _shot("62zd_scrappy_tinkering")
	scrappy.end_activity(false)
	# Reading the paper in his corner.
	var placed: PlacedObjects = scene.get_placed()
	scene.get_wallet().credit(200, "capture-charger", "test")
	if placed.get_nodes_of("scrappy_charger").is_empty():
		_place_free(placed, "scrappy_charger", Vector2i(16, -18), Callable())
	var chargers: Array[Node3D] = placed.get_nodes_of("scrappy_charger")
	if not chargers.is_empty():
		scrappy.life.corner_stage = 7
		scene._sync_scrappy_charger()
		var options: Array = days.extra_activities(scrappy.life, {}, chargers[0])
		for option: Array in options:
			if str(option[1]["kind"]) == "newspaper":
				var paper: Dictionary = option[1]
				paper["seconds"] = 60.0
				scrappy.global_position = paper["position"]
				scrappy.start_activity(paper)
		player.place(chargers[0].global_position + Vector3(2.0, 0.1, 2.4), PI * 0.8)
		await _wait_for(func() -> bool: return false, 1.5)
		await _shot("62ze_scrappy_newspaper")
		scrappy.end_activity(false)
	# Everything built: Bolt trots along; a record sale makes Scrappy dance.
	while not days.get_project_id().is_empty():
		for item_id: String in days.wanted():
			for count: int in int(days.wanted()[item_id]):
				days.take(item_id)
		days.build_phase()
	scene._sync_scrappy_projects()
	var site: Transform3D = scene._scrappy_projects_transform()
	scrappy.global_position = site.origin + site.basis.z * 1.6
	player.place(site.origin + site.basis.z * 3.4 + Vector3(0.5, 0.1, 0.5), PI * 0.8)
	scrappy.set_mode("free")
	days.note_sale(1)
	days.note_sale(999)
	await _wait_for(func() -> bool: return false, 1.2)
	await _shot("62zf_scrappy_projects_bolt_dance")
	if OS.get_cmdline_user_args().has("--overview"):
		scene.get_node("GameplayCamera")._target_zoom = 16.0
		player.place(Vector3(11.0, 0.1, -12.0), PI * 0.8)
		await _wait_for(func() -> bool: return false, 2.0)
		await _shot("62zg_overview_bench")


## Walt's legacy (docs/walts-legacy.md): the ruin under its tarpaulin, half
## repaired, Walt's folder and the running Everything-O-Matic 3000.
func _legacy_shots(scene: Node, player: Node3D) -> void:
	var scrappy: Node = scene.scrappy
	var legacy: WaltLegacy = scene._legacy
	var site: WaltMachineSite = scene.walt_site
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var camera: Node = scene.get_node("GameplayCamera")
	camera._target_zoom = 9.0
	player.place(site.global_position + Vector3(-3.0, 0.1, 2.2), PI * 0.85)
	if not scrappy.is_active():
		scrappy.activate(site.global_position + Vector3(-1.5, 0, 4.0))
	scrappy.global_position = site.global_position + Vector3(-4.0, 0, 3.0)
	await _wait_for(func() -> bool: return false, 3.0)
	await _shot("64a_walt_ruin_tarp")
	site.interact(scene._context)
	await _frames(30)
	await _shot("64b_walts_folder_warning")
	scene.letter_panel.close()
	for step: int in 2:
		for item_id: String in legacy.missing_items():
			for count: int in int(legacy.missing_items().get(item_id, 0)):
				legacy.deliver(item_id)
		while legacy.docs.size() < legacy.docs_needed():
			legacy.add_doc()
			scene.letter_panel.close()
		legacy.finish_stage()
	site.sync_visuals()
	scene.letter_panel.close()
	await _frames(40)
	await _shot("64c_walt_machine_half_repaired")
	scene._open_walt_folder(1)
	await _frames(30)
	await _shot("64d_walts_folder_log")
	scene.letter_panel.close()
	while not legacy.is_running():
		for item_id: String in legacy.missing_items():
			for count: int in int(legacy.missing_items().get(item_id, 0)):
				legacy.deliver(item_id)
		while legacy.docs.size() < legacy.docs_needed():
			legacy.add_doc()
			scene.letter_panel.close()
		legacy.finish_stage()
	await _frames(20)
	await _shot("64e_walts_last_page")
	scene.letter_panel.close()
	var machines: Array[Node3D] = scene.get_placed().get_nodes_of("everything_o_matic")
	if not machines.is_empty():
		var machine: EverythingOMatic = machines[0] as EverythingOMatic
		for index: int in 4:
			machine.accept_item(scene.get_deliveries().deliver_items(PackedStringArray(["scrap_rusted_bolt"]))[0])
		if not machine.is_switched_on():
			machine.toggle()
		player.place(machines[0].global_position + Vector3(-3.0, 0.1, 2.2), PI * 0.85)
	await _wait_for(func() -> bool: return false, 3.0)
	await _shot("64f_everything_o_matic_running")


## The yard's day (docs/day-rhythm.md): morning, noon, evening, night with a
## floodlight, and the day report at 22:00.
func _day_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	var placed: PlacedObjects = scene.get_placed()
	scene.get_wallet().credit(200, "capture-flood", "test")
	for near: Vector2i in [Vector2i(28, -20), Vector2i(36, -14)]:
		_place_free(placed, "decor_floodlight", near, Callable())
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	if not scene.scrappy.is_active():
		scene.scrappy.activate(Vector3(16, 0, -10))
	scene.scrappy.global_position = Vector3(16, 0, -10)
	player.place(Vector3(15.0, 0.1, -9.0), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 13.0
	clock.speed = 0.0
	for shot: Array in [[6.6, "65a_day_morning"], [13.0, "65b_day_noon"], [20.4, "65c_day_evening"],
			[23.5, "65d_day_night"]]:
		clock.set_time(float(shot[0]))
		await _wait_for(func() -> bool: return false, 2.0)
		await _shot(str(shot[1]))
	scene.get_wallet().credit(340, "capture-sale", "ui.ledger.sale")
	scene.get_wallet().debit(60, "capture-build", "ui.ledger.build")
	scene.day_ledger.note_sold(17)
	scene.day_ledger.note_bale()
	clock.set_time(21.98)
	clock.speed = 1.0
	await _wait_for(func() -> bool: return scene.economy_hud.is_day_report_visible(), 6.0)
	clock.speed = 0.0
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("65e_day_report")


## The yard's week (docs/day-rhythm.md, Etappe 2): the trader at the gate and
## his offers, the price board, the bulky-waste pile and a thunderstorm.
func _week_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(11.0, 5)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var camera: Node = scene.get_node("GameplayCamera")
	camera._target_zoom = 10.0
	scene.week.force("trader")
	scene.week.price_offers(scene.item_catalog)
	scene._apply_week_event()
	scene.get_wallet().credit(120, "capture-trader", "test")
	player.place(Vector3(1.6, 0.1, -1.4), PI)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("66a_trader_at_the_gate")
	scene._open_trader(scene.trader_van)
	await _frames(20)
	await _shot("66b_trader_offers")
	scene.catalog_panel.close()
	scene.market.next_day()
	scene.market.next_day()
	scene._refresh_price_board()
	var counter: Node3D = scene.get_node("TestObjects/SellStation")
	player.place(counter.global_position + Vector3(-1.5, 0.1, 2.6), PI * 0.8)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("66c_price_board")
	scene.week.force("bulky")
	scene._apply_week_event()
	player.place(Vector3(6.5, 0.1, -5.0), PI * 0.8)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("66d_bulky_pile")
	scene.week.force("storm")
	scene._apply_week_event()
	clock.set_time(12.2)
	camera._target_zoom = 13.0
	player.place(Vector3(14.0, 0.1, -9.0), PI * 0.8)
	for step: int in 12:
		scene._update_storm(0.5)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("66e_thunderstorm")
	scene.day_lighting.flash = 1.0
	await _frames(2)
	await _shot("66f_lightning")


## The neighbours (docs/neighbors.md): coming in through the gate, chatting
## with Scrappy, Juri and at the counter.
func _neighbor_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(14.0, 3)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.get_wallet().credit(300, "capture-neighbors", "test")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	var scrappy: Node3D = scene.scrappy
	scrappy.activate(Vector3(4.0, 0, -6.0))
	player.place(Vector3(6.0, 0.1, -4.0), PI)
	scene.neighbors.visits = []
	scene.neighbors.force_visit("lotte", clock.minute)
	scene._update_neighbors()
	await _wait_for(func() -> bool: return false, 2.4)
	await _shot("68a_lotte_at_the_gate")
	await _wait_for(func() -> bool: return scene.visitor == null or scene.visitor.is_staying(), 20.0)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("68b_lotte_and_scrappy")
	scene._on_visitor_talk(scene.visitor)
	await _wait_for(func() -> bool: return false, 2.5)
	await _shot("68c_lotte_chat")
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	var juri: YardWorker = scene.get_worker()
	juri._presence = YardWorker.Presence.AVAILABLE
	juri.hire()
	juri.toggle_pause()
	await _wait_for(func() -> bool: return false, 1.0)
	scene.neighbors.force_visit("krull", clock.minute)
	scene._update_neighbors()
	scene.visitor.skip_to_goal()
	player.place(scene.visitor.global_position + Vector3(-1.2, 0.1, 2.4), PI * 0.8)
	await _wait_for(func() -> bool: return false, 4.5)
	scene.visitor.chatter_count = 1
	scene._on_visitor_chatter(scene.visitor)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("68d_benno_and_juri")
	await _wait_for(func() -> bool: return false, 2.5)
	await _shot("68e_juri_answers")
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	scene.neighbors.force_visit("pohl", clock.minute)
	scene._update_neighbors()
	scene.visitor.skip_to_goal()
	player.place(scene.visitor.global_position + Vector3(1.8, 0.1, 1.6), PI * 0.8)
	scene.neighbors.add_points("pohl", 9)
	scene._on_visitor_talk(scene.visitor)
	await _wait_for(func() -> bool: return false, 2.5)
	await _shot("68f_pohl_at_the_counter")


## The neighbours' stories (docs/neighbors.md, Etappe 2): Benno has something
## on his mind, asks, Mrs Pohl's copper roof arrives, the repair box at the
## gate and the photo at the end.
func _story_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(11.0, 3)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.get_wallet().credit(300, "capture-stories", "test")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.scrappy.activate(Vector3(4.0, 0, -6.0))
	player.place(Vector3(7.2, 0.1, -4.6), PI)
	scene.neighbors.add_points("krull", 3)
	scene.neighbors.add_points("pohl", 3)
	scene.neighbors.visits = []
	scene.neighbors.force_visit("krull", clock.minute)
	scene._update_neighbors()
	await _wait_for(func() -> bool: return scene.visitor == null or scene.visitor.is_staying(), 20.0)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("69a_benno_has_something_on_his_mind")
	scene._on_visitor_talk(scene.visitor)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("69b_benno_asks")
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	scene.neighbors.stories.chapter["pohl"] = 1
	scene.neighbors.force_visit("pohl", clock.minute)
	scene._update_neighbors()
	scene.visitor.skip_to_goal()
	scene._on_visitor_talk(scene.visitor)
	var pallet: Node3D = scene.get_deliveries()
	player.place(pallet.global_position + Vector3(-1.6, 0.1, -1.8), PI * 0.75)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("69c_pohls_copper_roof")
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	scene.yard_orders.apply_save_state({})
	scene.neighbors.stories.chapter["krull"] = 2
	scene.neighbors.stories.told["krull"] = false
	scene.neighbors.stories.ready_day["krull"] = 0
	scene.neighbors.force_visit("krull", clock.minute)
	scene._update_neighbors()
	scene.visitor.skip_to_goal()
	player.place(scene.REPAIR_BOX_AT + Vector3(-1.4, 0.1, -2.2), PI * 0.8)
	scene.visitor.global_position = scene.REPAIR_BOX_AT + Vector3(-1.3, 0, -0.9)
	scene.visitor.goal = player
	scene._on_visitor_talk(scene.visitor)
	await _wait_for(func() -> bool: return false, 0.5)
	scene._story_order_done("story_krull_3")
	await _wait_for(func() -> bool: return scene.album.has("story_krull"), 6.0)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("69d_repair_box_and_thanks")
	scene.open_album(scene.album.size() - 1)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("69e_album_benno")


## The region (docs/region.md): pickup and map at the gate, the map, a driver
## on the way, the load on the pallet.
func _region_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(10.0, 4)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene._story.set_flag("business_level_1")
	scene._story.set_flag("business_level_2")
	scene.get_wallet().credit(1300, "capture-region", "test")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.get_upgrades().purchase("pickup_truck", scene.get_wallet())
	scene.neighbors.visits = []
	scene.scrappy.activate(Vector3(6.0, 0, -6.0))
	var juri: YardWorker = scene.get_worker()
	juri._presence = YardWorker.Presence.AVAILABLE
	juri.hire()
	juri._search_stashes = false
	player.place(Vector3(10.5, 0.1, -3.0), PI * 0.8)
	await _wait_for(func() -> bool: return false, 1.5)
	await _shot("70a_pickup_and_map_at_the_gate")
	scene.open_region_map()
	scene.region_panel.select_place("farm")
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("70b_walts_map")
	scene.region_panel.close()
	scene.send_trip("farm", "juri")
	await _wait_for(func() -> bool: return juri.global_position.z > 1.5, 20.0)
	await _shot("70c_juri_walks_to_the_pickup")
	await _wait_for(func() -> bool: return scene.region.is_away(), 20.0)
	clock.speed = 1.0
	await _wait_for(func() -> bool: return false, 1.2)
	await _shot("70d_off_to_the_farm")
	scene.region.reveal("industry")
	scene.open_region_map()
	scene.region_panel.select_place("industry")
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("70e_map_trip_running")
	scene.region_panel.close()
	scene.region.trip["left"] = 2.0
	await _wait_for(func() -> bool: return not scene.region.has_trip(), 20.0)
	clock.speed = 0.0
	var pallet: Node3D = scene.get_deliveries()
	player.place(pallet.global_position + Vector3(1.2, 0.1, -1.4), PI * 0.75)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("70f_back_with_a_load")
	# Etappe 2: community projects.
	scene.get_wallet().credit(1500, "capture-projects", "test")
	scene.open_region_map()
	scene.region_panel.select_place("town")
	await _wait_for(func() -> bool: return false, 0.6)
	await _shot("71a_project_offer")
	scene.region_panel.close()
	scene.start_project("town")
	scene.open_region_map()
	scene.region_panel.select_place("town")
	await _wait_for(func() -> bool: return false, 0.6)
	await _shot("71b_project_running")
	scene.region_panel.close()
	for stage: int in 3:
		if stage > 0:
			scene.start_project("town")
		scene.projects.trips["town"] = 5
		var order_id: String = "project_town_%d" % (stage + 1)
		var definition: OrderDefinition = scene.yard_orders.table.get_definition(order_id)
		var ids: PackedStringArray = []
		var targets: Dictionary = definition.get_target_counts()
		for item_id: String in targets:
			for count: int in int(targets[item_id]):
				ids.append(item_id)
		var items: Array[ScrapItem] = []
		items.assign(scene.get_deliveries().deliver_items(ids))
		scene.yard_orders.deliver_items(items, scene.get_wallet())
	await _wait_for(func() -> bool: return scene.album.has("project_town"), 8.0)
	await _wait_for(func() -> bool: return false, 1.0)
	scene.open_region_map()
	scene.region_panel.select_place("town")
	await _wait_for(func() -> bool: return false, 0.6)
	await _shot("71c_workshop_open_again")
	# Talkarte: zoomed in on the town with its workshop, one place still in the fog.
	scene.region.reveal("greenbelt")
	scene.region_panel.refresh()
	scene.region_panel.zoom_by(2.4)
	scene.region_panel.center_on("town")
	await _wait_for(func() -> bool: return false, 0.5)
	await _shot("71e_map_zoomed_town")
	scene.region_panel.zoom_by(0.1)
	# Outposts (docs/outposts.md): the collection point at level 3, Hartwig at 1.
	scene.region.reveal("industry")
	for _level: int in 3:
		scene.outposts.advance("collection")
	scene.outposts.advance("workshop")
	scene.outposts.morning()
	scene.region_panel.business_level = 3
	scene.region_panel.select_place("industry")
	await _wait_for(func() -> bool: return false, 0.5)
	await _shot("71f_map_outposts")
	scene.region_panel.zoom_by(2.2)
	scene.region_panel.center_on("town")
	scene.region_panel.select_place("town")
	await _wait_for(func() -> bool: return false, 0.5)
	await _shot("71g_map_outpost_town")
	scene.region_panel.zoom_by(0.1)
	scene.region_panel.close()
	scene.open_album(scene.album.size() - 1)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("71d_album_workshop")


## Rail siding (docs/region.md, Etappe 3): track and ramp, the wagon with its
## load, bales on the ramp, the departure at 18:00.
func _rail_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(10.0, 4)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	for level: int in range(1, 5):
		scene._story.set_flag("business_level_%d" % level)
	scene._story.set_flag(RegionProjects.get_flag("railway"))
	scene.get_wallet().credit(3000, "capture-rail", "test")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.neighbors.visits = []
	scene.scrappy.activate(Vector3(20.0, 0, -30.0))
	scene._check_rail_offer()
	scene.get_upgrades().purchase(RailSiding.WARE, scene.get_wallet())
	player.place(Vector3(24.0, 0.1, -30.5), PI)
	await _wait_for(func() -> bool: return false, 1.5)
	await _shot("72a_siding_and_ramp")
	clock.set_time(7.0, 5)
	scene._rail_morning()
	await _wait_for(func() -> bool: return is_nan(scene._rail_wagon_target), 30.0)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("72b_wagon_with_load")
	var ids: PackedStringArray = []
	for index: int in 9:
		ids.append(["bale_steel", "bale_copper", "bale_wood"][index % 3])
	for item: ScrapItem in scene.get_deliveries().deliver_items(ids):
		scene.rail_ramp.accept_item(item)
	player.place(Vector3(26.0, 0.1, -32.0), PI * 0.9)
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("72c_bales_on_the_ramp")
	clock.set_time(18.0, 5)
	await _wait_for(func() -> bool: return false, 1.2)
	await _shot("72d_wagon_leaves")


## Walt's curiosity cabinet (docs/curiosities.md).
func _cabinet_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(10.0, 4)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(Vector3(10.0, 0, -12.5))
	var cabinet: CuriosityCabinet = scene.cabinet
	scene.get_node("GameplayCamera")._target_zoom = 8.0
	player.place(cabinet.global_position + Vector3(0.4, 0.1, 1.5), atan2(-0.4, -1.5))
	await _wait_for(func() -> bool: return false, 4.0)
	await _shot("73a_cabinet_empty")
	# A find in the yard: the stash with a sure chance.
	scene.curiosities.misses["stash"] = 30
	var stash_id: String = str(scene.yard_stashes._bodies.keys()[0])
	var body: Node3D = scene.yard_stashes.get_body(stash_id)
	scene._on_stash_searched(stash_id, [])
	player.place(body.global_position + Vector3(-0.6, 0.1, 2.2), PI)
	await _wait_for(func() -> bool: return false, 1.2)
	await _shot("73b_rare_find")
	for item_id: String in ["curio_pocket_watch", "curio_slide_rule", "curio_engraved_wrench", "curio_tin_robot",
			"curio_tin_truck", "curio_signal_lantern", "curio_ticket_punch", "curio_enamel_sign", "curio_miner_lamp"]:
		scene.curiosities.display(item_id)
	scene.cabinet.refresh()
	player.place(cabinet.global_position + Vector3(-0.5, 0.1, 1.9), atan2(0.5, -1.9))
	scene.scrappy.global_position = cabinet.global_position + Vector3(1.5, 0, 1.5)
	await _wait_for(func() -> bool: return false, 3.0)
	await _shot("73c_cabinet_filled")
	var inspection: Dictionary = cabinet.get_inspection(scene._context)
	scene.inspect_panel.open(inspection["title"], inspection["body"])
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("73d_cabinet_inspect")
	scene.inspect_panel.close()


## Walt's sales area as slabs and the movable cabinet.
func _fixture_shots(scene: Node, player: Node3D) -> void:
	scene.clock.speed = 0.0
	scene.clock.set_time(11.0, 3)
	scene.get_node("GameplayCamera")._target_zoom = 15.0
	player.place(Vector3(11.5, 0.0, -2.0), PI)
	await _wait_for(func() -> bool: return false, 3.0)
	await _shot("76a_sales_slabs")
	var placed: PlacedObjects = scene.placed
	var definition: PlaceableDefinition = placed.catalog.get_definition("paths_concrete")
	var moved: int = 0
	for entry: Dictionary in placed.get_entries():
		if entry["def"] == null or (entry["def"] as PlaceableDefinition).id != "paths_concrete" or moved >= 6:
			continue
		placed.move(str(entry["uid"]), BuildGrid.anchor_for(definition, Vector3(4.0 + moved, 0, -6.0), 0), 0)
		moved += 1
	var result: Dictionary = placed.move(scene.CABINET_UID, Vector2i(10, -18), 0)
	print("cabinet move: ", result)
	scene.get_node("GameplayCamera")._target_zoom = 15.0
	player.place(Vector3(7.0, 0.0, -4.0), PI)
	await _wait_for(func() -> bool: return false, 3.0)
	await _shot("76b_slabs_and_cabinet_moved")
	scene.dev_tools.open()
	scene.dev_tools._run("Alles bis Endspiel", scene.dev_tools.jump_to_endgame)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("76c_dev_tools")
	scene.dev_tools.close()
	scene.enter_build_mode()
	await _wait_for(func() -> bool: return false, 1.5)
	await _shot("76d_build_mode_hud")
	scene.exit_build_mode()
	scene.task_notes.set_collapsed(true)
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("76e_notes_folded")


## The player and the staff models (props_people.py): in a row, then at work.
func _people_shots(scene: Node, player: Node3D) -> void:
	scene.clock.speed = 0.0
	scene.clock.set_time(10.0, 0)
	scene.dev_tools.hire_all()
	if scene.letter_panel.visible:
		scene.letter_panel.close()
	var spot := Vector3(24, 0.1, -2)
	player.place(spot, -1.0)
	var index: int = 1
	for member: YardWorker in scene.get_staff():
		member.process_mode = Node.PROCESS_MODE_DISABLED
		member.global_position = spot + Vector3(index * 1.05, 0, index * 0.55)
		member.get_node("VisualRoot").rotation.y = -1.0
		index += 1
	scene.get_node("GameplayCamera")._target_zoom = 7.0
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("77a_people_row")
	for member: YardWorker in scene.get_staff():
		member.process_mode = Node.PROCESS_MODE_INHERIT
	scene.clock.speed = 1.0
	scene.get_node("GameplayCamera")._target_zoom = 13.0
	await _wait_for(func() -> bool: return false, 6.0)
	await _shot("77b_people_at_work")
	scene.get_node("GameplayCamera")._target_zoom = 7.0
	for action: String in ["move_right", "move_down", "move_left", "move_up"]:
		Input.action_press(action)
		await _wait_for(func() -> bool: return false, 0.7)
		await _shot("77c_walk_%s" % action.trim_prefix("move_"))
		Input.action_release(action)


## The main goal (docs/main-goal.md): tender letter, notes, finale, sign, book.
func _finale_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(9.0, 40)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(player.global_position + Vector3(1.0, 0, 0))
	scene._story.set_flag(MainGoal.LEVEL_FLAG)
	scene.business.sign.set_level(5, tr("business.level.5.name"))
	scene._main_goal_morning()
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("75a_tender_letter")
	scene.letter_panel.close()
	scene._goal_note("rail_bales", 18)
	scene._goal_note("truck_orders", 3)
	scene._goal_note("orders", 5)
	scene._goal_note("places", 1, "town")
	scene._goal_note("places", 1, "farm")
	scene.story_director.refresh_notes()
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("75b_tender_notes")
	clock.set_time(18.6, 44)
	scene._goal_note("rail_bales", 12)
	scene._goal_note("orders", 3)
	scene._goal_note("places", 1, "industry")
	scene._goal_note("places", 1, "railway")
	await _wait_for(func() -> bool: return false, 1.0)
	await _shot("75c_thank_you_letter")
	scene.letter_panel.close()
	scene.get_node("GameplayCamera")._target_zoom = 13.0
	player.place(Vector3(7.6, 0.0, -2.6), PI)
	scene.scrappy.global_position = Vector3(6.2, 0.0, -1.2)
	await _wait_for(func() -> bool: return false, 3.0)
	await _shot("75d_party_at_the_gate")
	scene._check_master({"earned": 400000, "bales": 2500, "machines": 20, "infrastructure": 14, "people": 7,
		"discoveries": 22}, false)
	scene.get_node("GameplayCamera")._target_zoom = 7.0
	player.place(Vector3(10.6, 0.0, -1.0), PI)
	await _wait_for(func() -> bool: return false, 2.5)
	await _shot("75e_sign_with_plaque")
	scene.open_stats_book()
	scene.stats_panel.turn(5)
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("75f_book_master")
	scene.stats_panel.close()


## Walt's ledger book (docs/stats-and-awards.md).
func _book_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(15.0, 12)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(player.global_position + Vector3(1.0, 0, 0))
	scene.get_wallet().credit(1800, "capture-book", "test")
	scene.get_wallet().debit(350, "capture-book-spend", "test")
	scene._note_sold(42)
	for index: int in 9:
		scene.stats.note_bale(["bale_steel", "bale_copper", "bale_wood"][index % 3])
	scene.stats.close_day({"day": 9, "profit": 640, "income": 910, "sold": 31, "bales": 9})
	scene.stats.add_play_time(2.0 * 3600.0 + 17.0 * 60.0)
	await _wait_for(func() -> bool: return false, 1.0)
	scene._check_awards()
	await _wait_for(func() -> bool: return false, 0.6)
	await _shot("74a_award_toast")
	scene.open_stats_book()
	await _wait_for(func() -> bool: return false, 0.8)
	await _shot("74b_book_business")
	scene.stats_panel.turn(3)
	await _wait_for(func() -> bool: return false, 0.4)
	await _shot("74c_book_records")
	scene.stats_panel.turn(1)
	await _wait_for(func() -> bool: return false, 0.4)
	await _shot("74d_book_awards")
	scene.stats_panel.close()


## Scrappy's photo album (docs/photo-album.md): real photos of a few moments,
## the board at his corner and the album itself.
func _album_shots(scene: Node, player: Node3D) -> void:
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(10.0, 3)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var scrappy: Node3D = scene.scrappy
	scrappy.activate(player.global_position + Vector3(1.0, 0, 0))
	var counter: Node3D = scene.get_node("TestObjects/SellStation")
	player.place(counter.global_position + Vector3(-1.0, 0.1, 2.2), PI * 0.8)
	scrappy.global_position = counter.global_position + Vector3(0.6, 0, 2.6)
	await _wait_for(func() -> bool: return false, 1.0)
	await scene.take_photo("first_sale", counter.global_position + Vector3(0, 0, 1.5), 0.0)
	clock.set_time(14.0, 5)
	scene.week.force("trader")
	scene.week.price_offers(scene.item_catalog)
	scene._apply_week_event()
	player.place(Vector3(1.6, 0.1, -1.4), PI)
	await _wait_for(func() -> bool: return false, 1.0)
	await scene.take_photo("trader", scene.trader_van.global_position + Vector3(0, 0, -1.5), 0.0)
	scene.week.force("storm")
	clock.set_time(12.2, 6)
	for step: int in 12:
		scene._update_storm(0.5)
	await _wait_for(func() -> bool: return false, 1.5)
	await scene.take_photo("storm", player.global_position, 0.0)
	scene.week.force("")
	for step: int in 12:
		scene._update_storm(0.5)
	clock.set_time(17.5, 7)
	var placed: PlacedObjects = scene.get_placed()
	scene.get_wallet().credit(200, "capture-charger", "test")
	# Away from the price board, so it does not hide the photo board.
	var board_at: Vector3 = scene.get_node("TestObjects/SellStation/PriceBoardStand").global_position
	if placed.get_nodes_of("scrappy_charger").is_empty():
		_place_free(placed, "scrappy_charger", Vector2i(16, -18), func(uid: String) -> bool:
			return placed.get_node_for(uid).global_position.distance_to(board_at) > 5.0)
	var chargers: Array[Node3D] = placed.get_nodes_of("scrappy_charger")
	if chargers.is_empty():
		push_error("no charger for the album shots")
		return
	var life: ScrappyLife = scrappy.life
	life.corner_stage = 4
	scene._sync_scrappy_charger()
	scrappy.global_position = chargers[0].global_position + chargers[0].global_basis.z * 1.2
	await _wait_for(func() -> bool: return false, 1.0)
	await scene.take_photo("corner", chargers[0].global_position, 0.0)
	scene.get_node("GameplayCamera")._target_zoom = 4.0
	player.place(chargers[0].global_position + Vector3(1.9, 0.1, 1.6), PI * 0.8)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("67a_photo_board")
	scene.open_album()
	await _frames(20)
	await _shot("67b_album_newest")
	scene.album_panel.turn(-3)
	await _frames(5)
	await _shot("67c_album_first_sale")
	scene.album_panel.turn(1)
	await _frames(5)
	await _shot("67d_album_trader")


## Scrappy's memory (docs/scrappy-memory.md): he wants to tell something, he
## tells it, and what he remembers.
func _scrappy_memory_shots(scene: Node, player: Node3D) -> void:
	var scrappy: Node = scene.scrappy
	var director: StoryDirector = scene.story_director
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	if not scrappy.is_active():
		scrappy.activate(player.global_position + Vector3(1, 0, 1))
	var memory: ScrappyMemory = scrappy.memory
	for memory_id: String in ["walt_workbench", "walt_gate", "walt_nail_heap", "woke"]:
		memory.remember(memory_id, "core")
	memory.remember("first_sale", "long")
	memory.remember("hired_juri", "long")
	for index: int in 9:
		memory.remember("cap", "personal")
	memory.tick(2000.0)
	scrappy.global_position = player.global_position + Vector3(1.2, 0, 1.0)
	scene.get_node("GameplayCamera")._target_zoom = 5.0
	director._speaking = false
	director._queue.clear()
	director.start_contact(memory.next_topic())
	await _wait_for(func() -> bool: return false, 1.2)
	await _shot("62zc_scrappy_contact")
	director.listen()
	await _wait_for(func() -> bool: return false, 1.6)
	await _shot("62zd_scrappy_tells")
	var talk: ScrappyInteraction = scrappy.get_node("Talk") as ScrappyInteraction
	var inspection: Dictionary = talk.get_inspection(scene._context)
	scene._open_modal()
	scene.inspect_panel.open(inspection["title"], inspection["body"])
	await _frames(20)
	await _shot("62ze_scrappy_journal")
	scene.inspect_panel.close()
	await _frames(5)


## Collection skip and shredder (docs/collection-bin.md, docs/shredder.md).
func _bin_shredder_shots(scene: Node, player: Node3D) -> void:
	var placed: PlacedObjects = scene.get_placed()
	for level: int in [1, 2, 3]:
		scene._story.set_flag("business_level_%d" % level)
	scene.get_wallet().credit(3000, "capture-binshred", "test")
	var bin_uid: String = _place_free(placed, "collection_bin", Vector2i(14, -22), Callable())
	var shred_uid: String = _place_free(placed, "shredder", Vector2i(24, -30), Callable())
	if bin_uid.is_empty() or shred_uid.is_empty():
		print("capture: no place for skip or shredder")
		return
	var bin: CollectionBin = placed.get_node_for(bin_uid) as CollectionBin
	var ids: PackedStringArray = []
	for index: int in 14:
		ids.append(["scrap_rusted_bolt", "scrap_empty_can", "scrap_wire_coil"][index % 3])
	bin.deposit(scene.get_deliveries().deliver_items(ids))
	var hatch: Interactable = bin.get_node("Hatch")
	player.place(bin.global_position + Vector3(1.5, 0.1, 2.4), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 9.0
	await _wait_for(func() -> bool: return false, 1.4)
	await _shot("62z_collection_skip")
	var shredder: ShredderMachine = placed.get_node_for(shred_uid) as ShredderMachine
	shredder.accept_item(scene.get_deliveries().deliver_items(PackedStringArray(["bulk_metal_beam"]))[0])
	shredder.accept_item(scene.get_deliveries().deliver_items(PackedStringArray(["device_broken_radio"]))[0])
	shredder.shred_once()
	shredder.shred_once()
	shredder.accept_item(scene.get_deliveries().deliver_items(PackedStringArray(["device_broken_toaster"]))[0])
	player.place(shredder.global_position + Vector3(2.8, 0.1, 3.4), PI * 0.8)
	scene.get_node("GameplayCamera")._target_zoom = 12.0
	await _wait_for(func() -> bool: return false, 1.6)
	await _shot("62za_shredder")


## Krull's wasteland before and after buying it (docs/yard-expansion.md).
func _expansion_shots(scene: Node, player: Node3D) -> void:
	var expansion: YardExpansion = scene.get_node_or_null("ExpansionEast") as YardExpansion
	if expansion == null:
		return
	var camera: Node = scene.get_node("GameplayCamera")
	player.place(Vector3(45.5, 0.1, -18.0), PI * 0.5)
	camera._target_zoom = 20.0
	await _wait_for(func() -> bool: return false, 1.2)
	await _shot("63_expansion_before")
	var upgrades: UpgradeProgress = scene.get_upgrades()
	scene.get_wallet().credit(1000, "capture-expansion", "test")
	if not upgrades.is_owned("yard_entrance"):
		upgrades.purchase("yard_entrance", scene.get_wallet())
	upgrades.purchase("yard_expansion_east", scene.get_wallet())
	await _wait_for(func() -> bool: return expansion.is_owned(), 1.0)
	player.place(Vector3(58.0, 0.1, -14.0), PI * 0.75)
	await _wait_for(func() -> bool: return false, 1.4)
	await _shot("64_expansion_after")


## Waits real time (physics runs at its own rate) until the condition holds.
## The look of the game (docs/graphics.md): the same views every time, to
## compare before and after a graphics change. A furnished mid-game yard, the
## staff and Scrappy at work; overview, close-ups and the times of day, with
## and without the HUD.
func _look_shots(scene: Node, player: Node3D, perspective: bool = false) -> void:
	var placed: PlacedObjects = scene.get_placed()
	for level: int in [1, 2, 3, 4]:
		scene._story.set_flag("business_level_%d" % level)
	scene.get_wallet().credit(20000, "capture-look", "test")
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	if not scene.scrappy.is_active():
		scene.scrappy.activate(Vector3(16, 0, -10))
	var press_uid: String = _place_free(placed, "scrap_press", Vector2i(14, -26), Callable())
	var press: Node3D = placed.get_node_for(press_uid) if not press_uid.is_empty() else null
	if press != null:
		_place_free(placed, "workshop", BuildGrid.world_to_cell(press.global_position) + Vector2i(9, 0),
			func(uid: String) -> bool: return (placed.get_node_for(uid) as YardBuilding).covers(press.global_position))
	_place_free(placed, "break_container", Vector2i(10, -14), Callable())
	_place_free(placed, "office_container", Vector2i(4, -20), Callable())
	for entry: Array in [["decor_floodlight", Vector2i(18, -16)], ["decor_floodlight", Vector2i(8, -24)],
			["decor_planter", Vector2i(12, -11)], ["decor_bench", Vector2i(14, -12)], ["storage_pallets", Vector2i(20, -22)],
			["storage_barrels", Vector2i(22, -18)], ["decor_tyres", Vector2i(6, -16)], ["decor_wheelbarrow", Vector2i(16, -14)]]:
		_place_free(placed, str(entry[0]), entry[1], Callable())
	var tools: Node = scene.get_node_or_null("HUD/DevTools")
	if tools == null:
		for node: Node in scene.find_children("DevTools", "", true, false):
			tools = node
	if tools != null:
		tools.hire_all()
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	var camera: Node = scene.get_node("GameplayCamera")
	var hud: Node = scene.get_node("HUD")
	var views: Array = [
		["look_01_overview", Vector3(16, 0.1, -16), 19.0, 11.0],
		["look_02_closeup", Vector3(13, 0.1, -18), 9.0, 10.0],
		["look_03_morning", Vector3(15, 0.1, -14), 13.0, 6.8],
		["look_04_noon", Vector3(15, 0.1, -14), 13.0, 13.0],
		["look_05_evening", Vector3(15, 0.1, -14), 13.0, 20.3],
		["look_06_night", Vector3(15, 0.1, -14), 13.0, 23.2],
		["look_07_gate", Vector3(8, 0.1, -2), 14.0, 16.5],
		["look_08_outside", Vector3(40, 0.1, -33), 17.0, 15.0],
		["look_10_northwest", Vector3(2, 0.1, -33), 19.0, 10.0],
		["look_11_gate_night", Vector3(4, 0.1, -1), 15.0, 22.6],
		["look_12_pond_night", Vector3(2, 0.1, -24), 15.0, 23.4],
		["look_13_gate_fire_night", Vector3(2, 0.1, -1), 9.0, 22.8],
		# Weather and seasons (docs/weather.md): [.., {day, weather, wetness}].
		["look_14_spring", Vector3(15, 0.1, -14), 13.0, 10.0, {"day": 5, "weather": "clear"}],
		["look_15_rain", Vector3(15, 0.1, -14), 13.0, 11.0, {"day": 10, "weather": "rain"}],
		["look_16_after_rain", Vector3(15, 0.1, -14), 13.0, 17.5, {"day": 10, "weather": "clear", "wetness": 0.9}],
		["look_17_fog", Vector3(15, 0.1, -14), 13.0, 7.5, {"day": 16, "weather": "fog"}],
		["look_18_autumn", Vector3(15, 0.1, -14), 13.0, 15.0, {"day": 20, "weather": "clear"}],
		["look_19_autumn_outside", Vector3(40, 0.1, -33), 17.0, 15.0, {"day": 20, "weather": "clear"}],
		["look_20_snow", Vector3(15, 0.1, -14), 13.0, 12.0, {"day": 26, "weather": "snow"}],
		["look_21_winter_evening", Vector3(8, 0.1, -2), 14.0, 19.8, {"day": 27, "weather": "clear"}],
		# Life on the yard (docs/yard-life.md): lanterns and windows, Rusty and the sparrows.
		["look_22_lanterns", Vector3(12, 0.1, -9), 15.0, 21.2, {"day": 3, "weather": "clear"}],
		["look_23_yard_life", Vector3(13, 0.1, -12), 7.5, 10.5, {"day": 3, "weather": "clear", "life": true}],
		# Yard decoration and photo mode (docs/yard-decoration.md, docs/photo-mode.md).
		["look_24_decoration", Vector3(38, 0.1, -24), 10.0, 17.2, {"day": 4, "weather": "clear", "decor": true}],
		["look_25_photo_mode", Vector3(37, 0.1, -22), 12.0, 17.6, {"day": 4, "weather": "clear", "decor": true,
			"photo": true}],
	]
	if perspective:
		views = [
			["persp_01_same_angle", Vector3(15, 0.1, -14), 14.0, 13.0, [-35.0, -45.0, 30.0, 35.0]],
			["persp_02_low_angle", Vector3(14, 0.1, -20), 14.0, 10.5, [-20.0, -35.0, 22.0, 50.0]],
			["persp_03_north_creek", Vector3(24, 0.1, -33), 14.0, 9.5, [-24.0, -20.0, 20.0, 50.0]],
			["persp_04_third_person", Vector3(9, 0.1, -9), 14.0, 17.5, [-12.0, -40.0, 8.5, 60.0]],
			["persp_05_evening_gate", Vector3(9, 0.1, -3), 14.0, 19.6, [-18.0, -60.0, 16.0, 50.0]],
		]
	for view: Array in views:
		if not _view.is_empty() and not str(view[0]).contains(_view):
			continue
		player.place(view[1], PI * 0.8)
		if perspective:
			var setting: Array = view[4]
			_perspective_view(scene, setting[0], setting[1], setting[2], setting[3])
		camera._target_zoom = float(view[2])
		var weather_setting: Dictionary = view[4] if view.size() > 4 and view[4] is Dictionary else {}
		if weather_setting.is_empty():
			clock.set_time(float(view[3]))
		else:
			_set_weather(scene, float(view[3]), weather_setting)
		if hud != null:
			hud.visible = false
		var photo: bool = bool(weather_setting.get("photo", false))
		if photo:
			# Photo mode starts where the camera is: let it arrive at the player first.
			await _wait_for(func() -> bool: return false, 1.5)
			_open_photo_look(scene)
		await _wait_for(func() -> bool: return false, 2.0)
		await _shot(str(view[0]))
		if photo:
			scene.photo_mode.exit()
	_set_weather(scene, 11.0, {"day": 1, "weather": "clear"})
	if hud != null:
		hud.visible = true
	if not _view.is_empty():
		return
	player.place(Vector3(15, 0.1, -14), PI * 0.8)
	camera._target_zoom = 14.0
	clock.set_time(11.0)
	await _wait_for(func() -> bool: return false, 2.0)
	await _shot("look_09_with_hud")


## Day (and so the season), weather and wet ground for a look view. Rain and
## snow fall from an hour before `hour`, fog lies until two hours after it.
func _set_weather(scene: Node, hour: float, setting: Dictionary) -> void:
	var day: int = int(setting.get("day", scene.clock.day))
	scene.clock.set_time(hour, day)
	var weather: YardWeather = scene.weather
	var kind: String = str(setting.get("weather", "clear"))
	weather.force(kind, day)
	if kind in ["rain", "snow"]:
		weather.start = hour * 60.0 - 60.0
		weather.end = hour * 60.0 + 240.0
	elif kind == "fog":
		weather.end = maxf(YardWeather.FOG_UNTIL, hour * 60.0 + 120.0)
	scene._wetness = float(setting.get("wetness", 0.0))
	scene._update_weather(0.0, true)
	scene._update_life(0.0, true)
	scene.birds.watch = scene.player
	if bool(setting.get("life", false)):
		_show_life(scene)
	if bool(setting.get("decor", false)):
		_show_decoration(scene)


## The new decorations and fences around the containers, the containers in new
## coats (docs/yard-decoration.md). Once per run.
func _show_decoration(scene: Node) -> void:
	if scene.has_meta("capture_decoration"):
		return
	scene.set_meta("capture_decoration", true)
	var placed: PlacedObjects = scene.get_placed()
	# Open ground east of the main path: a garden corner with a fence along the back.
	_place_free(placed, "break_container", Vector2i(84, -38), Callable())
	for entry: Array in [["paths_fence_picket", Vector2i(66, -58)], ["paths_fence_gate", Vector2i(74, -58)],
			["paths_fence_picket", Vector2i(78, -58)], ["paths_fence_tin", Vector2i(86, -58)],
			["decor_bunting", Vector2i(70, -50)], ["decor_spool_table", Vector2i(72, -46)],
			["decor_sunflowers", Vector2i(66, -46)], ["decor_scrap_robot", Vector2i(80, -48)],
			["decor_birdhouse", Vector2i(84, -52)], ["decor_lantern", Vector2i(68, -52)],
			["decor_lantern", Vector2i(80, -42)]]:
		_place_free(placed, str(entry[0]), entry[1], Callable())
	var coats: Array[int] = [3, 5]
	for entry: Dictionary in placed.get_entries():
		var placeable_id: String = (entry["def"] as PlaceableDefinition).id
		if placeable_id == "break_container":
			placed.set_paint(entry["uid"], coats.pop_front() if not coats.is_empty() else 4)
		elif placeable_id == "office_container":
			placed.set_paint(entry["uid"], 4)


## Photo mode with the warm filter, a vignette and the second lens, turned.
func _open_photo_look(scene: Node) -> void:
	var photo: PhotoMode = scene.photo_mode
	if not photo.enter():
		return
	photo.set_filter(1)
	photo.set_vignette(true)
	photo.turn(1)
	photo.tilt(-1)
	photo.set_lens(true)


## Rusty next to the player and a flock of sparrows that has just landed (the
## player stands closer than birds allow, so they do not watch for this shot).
func _show_life(scene: Node) -> void:
	scene._life_morning()
	var cat: YardCat = scene.cat
	cat.visible = true
	cat.global_position = Vector3(14.6, 0.0, -10.9)
	cat._enter(YardCat.State.SIT)
	var birds: YardBirds = scene.birds
	birds.watch = null
	birds.call_flock(Vector3(10.4, 0.0, -12.4))
	for bird: Dictionary in birds._birds:
		(bird["node"] as Node3D).global_position = bird["land"]
		bird["state"] = "sit"


func _wait_for(condition: Callable, seconds: float) -> void:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame


## P1 sequence: carried items, salvage, sell panel, upgrade panel, pause menu.
func _extra_shots(scene: Node, player: Node3D) -> void:
	scene.get_node("GameplayCamera")._target_zoom = 14.0
	for object_id: String in ["scrap_rusted_bolt_01", "scrap_empty_can_01", "scrap_wire_coil_01"]:
		var item: Interactable = scene.get_world_object(object_id)
		player.place(item.get_interaction_point() + Vector3(0, 0.1, 0.9), PI)
		await _frames(6)
		scene.get_node("Player/PlayerInteractor")._execute(item)
	var beam: Interactable = scene.get_world_object("bulk_metal_beam_01")
	player.place(beam.get_interaction_point() + Vector3(-0.4, 0.1, 1.2), PI)
	await _frames(60)
	await _shot("06_beam_salvage_prompt")
	var counter: Interactable = scene.get_world_object("station_sell_counter")
	player.place(counter.get_interaction_point() + Vector3(-0.3, 0.1, 0.3), PI * 0.5)
	await _frames(60)
	await _shot("07_sell_prompt_with_load")
	scene.get_node("Player/PlayerInteractor")._execute(counter)
	await _frames(20)
	await _shot("08_sell_panel")
	scene.get_node("HUD/SellPanel").get_node("%ConfirmButton").pressed.emit()
	await _frames(20)
	await _shot("09_after_sale")
	scene.get_wallet().credit(60, "capture-topup", "ui.ledger.sale")
	var desk: Interactable = scene.get_world_object("station_order_desk")
	player.place(desk.get_interaction_point() + Vector3(0, 0.1, 0.6), PI)
	await _frames(40)
	scene.get_node("Player/PlayerInteractor")._execute(desk)
	await _frames(20)
	await _shot("10_catalog_panel")
	var buttons: Array[Node] = scene.get_node("HUD/CatalogPanel").get_node("%Offers").find_children("*", "Button", true, false)
	buttons[0].pressed.emit()
	await _frames(10)
	scene.get_node("HUD/CatalogPanel").get_node("%Offers").find_children("*", "Button", true, false)[2].pressed.emit()
	await _frames(20)
	await _shot("11_catalog_bought")
	scene.get_node("HUD/CatalogPanel").close()
	await _frames(10)
	player.place(desk.get_interaction_point() + Vector3(-1.0, 0.1, 2.0), PI)
	await _frames(40)
	await _shot("11b_deliveries")
	var crate: Interactable = scene.get_world_object("source_storage_crate_01")
	player.place(crate.get_interaction_point() + Vector3(0, 0.1, 0.4), PI)
	await _frames(40)
	await _shot("11c_crate_prompt")
	scene.get_node("Player/PlayerInteractor")._execute(crate)
	await _frames(30)
	await _shot("11d_crate_opened")
	var figurine_source: Interactable = scene.get_world_object("source_old_toolbox_01")
	scene.get_node("Player/PlayerInteractor")._inspect_current()
	player.place(figurine_source.get_interaction_point() + Vector3(0.3, 0.1, 0.3), PI * 0.5)
	await _frames(40)
	scene.get_node("Player/PlayerInteractor")._inspect_current()
	await _frames(15)
	await _shot("11e_inspect_toolbox")
	scene.get_node("HUD/InspectPanel").close()
	scene._open_pause_menu()
	await _frames(10)
	await _shot("12_pause_menu")
	scene._close_pause_menu()
	var radio: Interactable = scene.get_world_object("device_broken_radio_01")
	player.place(radio.get_interaction_point() + Vector3(0, 0.1, 0.9), PI)
	await _frames(40)
	await _shot("13_radio_prompt")
	scene.get_node("Player/PlayerInteractor")._execute(radio)
	var table: Interactable = scene.get_world_object("station_dismantle_table")
	player.place(table.get_interaction_point() + Vector3(0.2, 0.1, 0.5), PI)
	await _frames(60)
	await _shot("14_dismantle_prompt")
	TranslationServer.set_locale("en")
	await _frames(30)
	await _shot("15_dismantle_prompt_en")


## Phase 6, T6: settings with keys, today's prices, the cabinet's outlines and
## the save slots (docs/settings-and-saves.md).
## Phase 6, T6: the restoration stand (docs/restoration.md).
func _restore_shots() -> void:
	var session: Node = root.get_node("GameSession")
	root.get_node("SaveService").delete_slot(0)
	TranslationServer.set_locale("de")
	session.start_new_game(0)
	await _frames(90)
	var scene: Node = current_scene
	scene.get_node("HUD/LetterPanel").close()
	scene.clock.speed = 0.0
	scene.clock.set_time(10.5, 12)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var stand: RestorationStand = scene.restoration_stand
	var player: Node3D = scene.get_node("Player")
	scene.get_node("GameplayCamera")._target_zoom = 7.5
	player.place(stand.get_interaction_point() + Vector3(0.6, 0.1, 1.2), atan2(-0.6, -1.2))
	await _frames(150)
	await _shot("81a_stand_empty")
	scene.restorations.stand_piece = "moped"
	scene.restorations.stand_step = 1
	stand.refresh()
	await _frames(30)
	await _shot("81b_moped_worn")
	var inspection: Dictionary = stand.get_inspection(scene._context)
	scene.inspect_panel.open(inspection["title"], inspection["body"])
	await _frames(30)
	await _shot("81c_stand_list")
	scene.inspect_panel.close()
	scene.restorations.stand_piece = "jukebox"
	scene.restorations.stand_step = 3
	stand.refresh()
	await _frames(30)
	await _shot("81d_jukebox_done")
	scene._on_interaction_finished(stand.object_id, stand.interact(scene._context))
	await _frames(30)
	await _shot("81e_keep_or_sell")
	scene.restoration_panel.close()
	scene.restorations.stand_piece = "tube_radio"
	scene.restorations.stand_step = 3
	stand.refresh()
	await _frames(30)
	await _shot("81f_radio_done")
	scene.restorations.stand_piece = ""
	stand.refresh()
	for decor: String in ["decor_jukebox", "decor_moped", "decor_tube_radio"]:
		scene.placed.grant(decor)
	scene.enter_build_mode()
	await _frames(20)
	var menu: Node = scene.get_node("HUD/BuildMenu")
	menu.open_catalog()
	menu.set_category("decor")
	await _frames(30)
	await _shot("81g_build_menu_earned")


func _quarry_shots() -> void:
	var session: Node = root.get_node("GameSession")
	root.get_node("SaveService").delete_slot(0)
	TranslationServer.set_locale("de")
	session.start_new_game(0)
	await _frames(90)
	var scene: Node = current_scene
	scene.get_node("HUD/LetterPanel").close()
	scene.clock.speed = 0.0
	scene.clock.set_time(9.5, 20)
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	var wallet: Wallet = scene.get_wallet()
	wallet.credit(5000, "capture-quarry", "test")
	scene.get_upgrades().purchase("yard_entrance", wallet)
	for level: int in range(1, 5):
		scene._story.set_flag("business_level_%d" % level)
	scene.get_upgrades().purchase("pickup_truck", wallet)
	scene._sync_region_props()
	scene.region.reveal("quarry")
	scene.outposts.levels["pit"] = 1
	scene.outposts.stock["pit"] = ["bulk_metal_beam", "mat_shredded_steel", "sealed_crate"]
	var player: Node3D = scene.get_node("Player")
	var camera: Node = scene.get_node("GameplayCamera")
	if scene.pickup != null:
		player.place(Vector3(11.4, 0.1, 4.4), PI * 0.75)
		await _frames(90)
		await _shot("82a_yard_pickup_drive")
	scene.drive_to_quarry()
	await _frames(20)
	await _shot("82b_fade")
	await _frames(120)
	await _shot("82c_arrived")
	camera._target_zoom = 19.0
	player.global_position = scene.quarry_site.at(Vector3(0.0, 0.1, 0.0))
	await _frames(120)
	await _shot("82d_pit_overview")
	camera._target_zoom = 11.0
	player.global_position = scene.quarry_site.at(Vector3(6.0, 0.1, 0.5))
	await _frames(90)
	await _shot("82e_excavator")
	var excavator: QuarrySpot = scene.quarry_site.machines["excavator"]
	scene._on_interaction_finished(excavator.object_id, excavator.interact(scene._context))
	scene._on_interaction_finished(excavator.object_id, excavator.interact(scene._context))
	await _frames(60)
	await _shot("82f_excavator_parts")
	player.global_position = scene.quarry_site.at(Vector3(8.0, 0.1, -8.0))
	await _frames(90)
	await _shot("82g_kalle_hut")
	var inspection: Dictionary = scene.quarry_site.kalle.get_inspection(scene._context)
	scene.inspect_panel.open(inspection["title"], inspection["body"])
	await _frames(20)
	await _shot("82h_kalle_text")
	scene.inspect_panel.close()
	player.global_position = scene.quarry_site.at(Vector3(-7.0, 0.1, 0.0))
	await _frames(90)
	await _shot("82i_sieve_dumper")
	scene.drive_home_from_quarry()
	await _frames(150)
	await _shot("82j_home_pallet")
	scene.main_goal.done = true
	scene._weekly_morning()
	scene._on_hud_tasks_requested()
	await _frames(30)
	await _shot("82k_weekly_note")


func _comfort_shots() -> void:
	var session: Node = root.get_node("GameSession")
	var save_service: Node = root.get_node("SaveService")
	for slot: int in save_service.SLOT_COUNT:
		save_service.delete_slot(slot)
	TranslationServer.set_locale("de")
	var ui: Node = current_scene.get_node("MenuUI")
	ui._open_settings()
	await _frames(20)
	await _shot("80a_menu_settings")
	var keys: KeyBindingsPanel = ui.get_keys_panel()
	keys.open({})
	keys.listen("interact")
	await _frames(20)
	await _shot("80b_key_list")
	keys.close()
	ui._close_settings()
	session.start_new_game(0)
	await _frames(90)
	var scene: Node = current_scene
	scene.get_node("HUD/LetterPanel").close()
	var clock: YardClock = scene.clock
	clock.speed = 0.0
	clock.set_time(10.0, 12)
	for day: int in 6:
		scene.market.next_day()
	scene.get_node("HUD/EconomyHud").get_node("%BusinessButton").pressed.emit()
	await _frames(30)
	await _shot("80c_business_prices")
	scene.get_node("HUD/BusinessPanel").close()
	for item_id: String in ["curio_pocket_watch", "curio_slide_rule", "curio_tin_robot", "curio_signal_lantern"]:
		scene.curiosities.display(item_id)
	var cabinet: CuriosityCabinet = scene.cabinet
	cabinet.refresh()
	var player: Node3D = scene.get_node("Player")
	scene.get_node("GameplayCamera")._target_zoom = 7.0
	player.place(cabinet.global_position + Vector3(0.4, 0.1, 1.6), atan2(-0.4, -1.6))
	await _frames(150)
	await _shot("80d_cabinet_outlines")
	var inspection: Dictionary = cabinet.get_inspection(scene._context)
	scene.inspect_panel.open(inspection["title"], inspection["body"])
	await _frames(30)
	await _shot("80e_cabinet_missing")
	scene.inspect_panel.close()
	scene._open_pause_menu()
	scene.get_node("HUD/PauseMenu").get_node("%SettingsButton").pressed.emit()
	await _frames(20)
	await _shot("80f_settings_in_game")
	scene.get_node("HUD/SettingsPanel").close()
	scene._close_pause_menu()
	scene.save_game()
	session.return_to_main_menu()
	await _frames(150)
	ui = current_scene.get_node("MenuUI")
	ui.open_slots(session.list_save_slots(), "load")
	await _frames(30)
	await _shot("80g_save_slots")
	ui.get_slots_panel().request_delete(0)
	await _frames(10)
	await _shot("80h_slot_confirm")
	ui.get_slots_panel().cancel()
	ui.get_slots_panel().close()
	ui.get_node("Root/MenuPanel/NewGameButton").pressed.emit()
	await _frames(10)
	await _shot("80i_new_game_place")


func _frames(count: int) -> void:
	for index: int in count:
		await process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(_out.path_join(shot_name + ".png")))
	print("captured ", shot_name)


## Look-dev: the same yard through a perspective camera (question: "3D view?").
func _perspective_shots(scene: Node, player: Node3D) -> void:
	await _look_shots(scene, player, true)


func _perspective_view(scene: Node, pitch: float, yaw: float, distance: float, fov: float) -> void:
	var rig: Node = scene.get_node("GameplayCamera")
	var camera: Camera3D = rig.get_camera()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = fov
	camera.far = 260.0
	var view_basis := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0))
	camera.transform = Transform3D(view_basis, view_basis.z * distance)
