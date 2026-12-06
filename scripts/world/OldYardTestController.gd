extends Node3D
## Coordinator of the Old Yard gameplay scene (docs/p0-implementation-readiness.md,
## sections 3.5 and 6; P1 additions in docs/p1-gameplay-loop.md).
##
## Restores player, world objects, wallet, carried items and upgrades from
## GameSession data, wires the components explicitly, routes interaction
## results to the HUD and creates the data snapshot on save requests.
## Performs no file I/O.

@export_group("Scene")
@export var player: CharacterBody3D
@export var player_start: Marker3D
@export var camera_rig: Node3D
@export var world_objects_root: Node3D
## Neighbors' drop-off spot (scripts/world/ScrapDeliveries.gd); optional.
@export var deliveries: ScrapDeliveries
## Searchable yard fixtures with slow refill (block 4); optional.
@export var yard_stashes: YardStashes
## Land that can be bought next to the yard (docs/yard-expansion.md); optional.
@export var expansion: YardExpansion
## Neighbor orders (F1, scripts/world/YardOrders.gd); optional.
@export var yard_orders: YardOrders
## The first employee (scripts/world/YardWorker.gd, P3a); optional.
@export var worker: YardWorker
## The second worker, Hanna (docs/second-employee.md); optional.
@export var worker2: YardWorker
## The third worker, Ole (docs/third-employee.md); optional.
@export var worker3: YardWorker
## Mira, the truck driver (docs/freight-truck.md).
@export var worker4: YardWorker
## Objects the player placed in build mode (scripts/build/PlacedObjects.gd); optional.
@export var placed: PlacedObjects
## Walt's nail heap (fixed in the yard), worked by the magnetic collector.
@export var nail_heap: Node3D
## "Reserved" sign on the empty machine pad; hidden once a machine stands.
@export var reserved_sign: Node3D
## Build mode and its menu (scripts/build/BuildMode.gd, scripts/ui/BuildMenu.gd); optional.
@export var build_mode: BuildMode
@export var build_menu: Control
@export_group("HUD")
@export var interaction_prompt: Control
@export var feedback_toast: Control
@export var inspect_panel: Control
@export var sell_panel: Control
@export var catalog_panel: Control
@export var staff_panel: Control
@export var pause_menu: Control
@export var economy_hud: Control
@export var controls_hint: Label
@export var debug_overlay: Control
@export_group("Presentation")
## World effects (dust, flying items, coins); optional.
@export var fx: Node3D
## Scene sound effects (scripts/audio/SoundFx.gd); optional.
@export var sound_fx: Node
@export_group("Story")
## Scrappy (scenes/scrappy/Scrappy.tscn); optional so P1 test scenes still run.
@export var scrappy: CharacterBody3D
@export var story_director: StoryDirector
@export var letter_panel: Control
@export var task_notes: Control
@export var speech_bubble: Control
## Walt's list (ui/hud/TaskListPanel.tscn); optional.
@export var task_list_panel: Control
## Neighbor order board (ui/hud/OrderBoardPanel.tscn, F2); optional.
@export var order_board_panel: Control
## Settings during play (ui/hud/SettingsPanel.tscn); optional.
@export var settings_panel: Control
## Business levels, gate sign and business sheet (docs/business-levels.md); optional.
@export var business: YardBusiness
## Offer sheet of the scrap intake (docs/scrap-intake.md); optional.
@export var intake_panel: Control
## Rebuilding Scrappy at the workbench (docs/scrappy-modules.md); optional.
@export var scrappy_panel: Control
## Speech bubble above the employee.
@export var staff_bubble: Control
@export_group("Data")
@export var item_catalog: ItemCatalog
@export var upgrade_catalog: UpgradeCatalog
@export var balance: PrototypeBalance

var _interactor: Node
var _animator: Node
var _hold_loop: AudioStreamPlayer
var _context := InteractionContext.new()
var _wallet: Wallet
var _inventory: CarryInventory
var _upgrades: UpgradeProgress
var _story: StoryState
var _letter_from_pause: bool = false
var _tasks_from_pause: bool = false
## Shared by all workers: who works on which piece, stash and tool.
var _work_claims: WorkClaims
## Speech bubbles of workers other than Juri.
var _staff_bubbles: Dictionary = {}
var _staging: bool = false
## Stable object ID -> Interactable placed in this scene.
var _objects: Dictionary = {}
var _modal_open: bool = false
var _restore_notes: PackedStringArray = []
## The placed magnetic collector, if any (P3b, now placed in build mode).
var magnet: MagnetCollector
var _restoring: bool = false


func _ready() -> void:
	_interactor = player.get_node("PlayerInteractor")
	_animator = player.get_node_or_null("PlayerAnimator")
	player.set_input_enabled(false)
	for problem: String in item_catalog.validate():
		push_error("OldYard: item catalog: " + problem)
	# Steps 1-2: static content is loaded; read the validated session state.
	_register_world_objects()
	var state: Dictionary = GameSession.get_current_state()
	_create_economy(state)
	_story = StoryState.new(state.get("story", {}))
	var saved_legacy: Variant = state.get("legacy", {})
	_legacy.apply_save_state(saved_legacy if typeof(saved_legacy) == TYPE_DICTIONARY else {})
	var saved_clock: Variant = state.get("clock", {})
	clock.apply_save_state(saved_clock if typeof(saved_clock) == TYPE_DICTIONARY else {})
	var saved_day: Variant = state.get("day", {})
	day_ledger.apply_save_state(saved_day if typeof(saved_day) == TYPE_DICTIONARY else {})
	var saved_market: Variant = state.get("market", {})
	if typeof(saved_market) == TYPE_DICTIONARY and not saved_market.is_empty():
		market.apply_save_state(saved_market)
	var saved_week: Variant = state.get("week", {})
	week.apply_save_state(saved_week if typeof(saved_week) == TYPE_DICTIONARY else {})
	var saved_weather: Variant = state.get("weather", {})
	weather.apply_save_state(saved_weather if typeof(saved_weather) == TYPE_DICTIONARY else {})
	var saved_stats: Variant = state.get("stats", {})
	stats.apply_save_state(saved_stats if typeof(saved_stats) == TYPE_DICTIONARY else {})
	var saved_goal: Variant = state.get("main_goal", {})
	main_goal.apply_save_state(saved_goal if typeof(saved_goal) == TYPE_DICTIONARY else {})
	var saved_album: Variant = state.get("album", {})
	album.apply_save_state(saved_album if typeof(saved_album) == TYPE_DICTIONARY else {})
	var saved_neighbors: Variant = state.get("neighbors", {})
	neighbors.apply_save_state(saved_neighbors if typeof(saved_neighbors) == TYPE_DICTIONARY else {})
	var saved_region: Variant = state.get("region", {})
	region.apply_save_state(saved_region if typeof(saved_region) == TYPE_DICTIONARY else {})
	var saved_projects: Variant = state.get("region_projects", {})
	projects.apply_save_state(saved_projects if typeof(saved_projects) == TYPE_DICTIONARY else {})
	var saved_outposts: Variant = state.get("outposts", {})
	outposts.apply_save_state(saved_outposts if typeof(saved_outposts) == TYPE_DICTIONARY else {})
	var saved_quarry: Variant = state.get("quarry", {})
	quarry.apply_save_state(saved_quarry if typeof(saved_quarry) == TYPE_DICTIONARY else {})
	var saved_weekly: Variant = state.get("weekly", {})
	weekly.apply_save_state(saved_weekly if typeof(saved_weekly) == TYPE_DICTIONARY else {})
	MarketPrices.current = market
	# Delivered items exist only at runtime; recreate them before their states.
	_setup_deliveries(state.get("deliveries", {}))
	_setup_placed(state.get("placed", {}))
	_setup_rail(state.get("rail", {}))
	_setup_curiosities(state.get("curiosities", {}))
	_setup_restorations(state.get("restorations", {}))
	_setup_stashes(state.get("stashes", {}))
	_setup_orders(state.get("orders", {}))
	# Steps 3-4: player, object states and carried items.
	_restore_player(state.get("player", {}))
	_restore_world_objects(state.get("world_objects", {}))
	# The employee claims the items he carries before the basket is checked.
	_setup_worker(state.get("employee", {}), state.get("employee2", {}), state.get("employee3", {}),
		state.get("employee4", {}))
	_setup_business(state.get("business", {}))
	_restore_inventory(state.get("inventory", []))
	_verify_storages()
	# Steps 5-7: camera snaps to the anchor, player gets its movement reference.
	camera_rig.set_follow_target(player.get_node("CameraAnchor"))
	camera_rig.activate()
	player.set_movement_camera(camera_rig.get_camera())
	# Step 8: interaction wiring.
	_context.player = player
	_context.inventory = _inventory
	_context.wallet = _wallet
	_context.item_catalog = item_catalog
	_context.upgrades = _upgrades
	_context.story = _story
	_interactor.setup(player.get_node("InteractionDetector"), player, player.get_facing_direction,
		interaction_prompt, _context)
	_interactor.interaction_finished.connect(_on_interaction_finished)
	_connect_stations()
	_setup_story(state.get("scrappy", {}))
	# Step 9: HUD and diagnostics.
	economy_hud.setup(_wallet, _inventory, _upgrades)
	_setup_day()
	_setup_life(state.get("life", {}))
	if economy_hud.has_signal("tasks_requested") and task_list_panel != null:
		economy_hud.tasks_requested.connect(_on_hud_tasks_requested)
	if economy_hud.has_signal("letter_requested") and letter_panel != null:
		economy_hud.letter_requested.connect(_on_hud_letter_requested)
	if economy_hud.has_signal("build_requested"):
		economy_hud.build_requested.connect(func() -> void:
			if not _modal_open and not _staging and build_mode != null and not build_mode.is_active():
				enter_build_mode())
		economy_hud.menu_requested.connect(func() -> void:
			if not _modal_open:
				_open_pause_menu())
	_connect_business()
	_setup_presentation()
	inspect_panel.closed.connect(_close_modal)
	sell_panel.closed.connect(_on_sell_panel_closed)
	catalog_panel.action_result.connect(_show_result)
	catalog_panel.closed.connect(_close_modal)
	if staff_panel != null:
		staff_panel.action_result.connect(_on_staff_result)
		staff_panel.closed.connect(_close_modal)
	if order_board_panel != null:
		order_board_panel.closed.connect(_close_modal)
	if intake_panel != null:
		intake_panel.closed.connect(_close_modal)
		intake_panel.action_result.connect(_show_result)
	if scrappy_panel != null:
		scrappy_panel.closed.connect(_close_modal)
		scrappy_panel.action_result.connect(func(result: Dictionary) -> void:
			_show_result(result)
			if result.get("success", false):
				_sound("clink", -6.0)
				if story_director != null:
					story_director.remember("rebuilt", "personal")
					story_director.say_event("rebuilt"))
	pause_menu.resume_requested.connect(_close_pause_menu)
	pause_menu.save_requested.connect(func() -> void: save_game())
	pause_menu.save_and_exit_requested.connect(_on_save_and_exit)
	pause_menu.exit_without_saving_requested.connect(GameSession.return_to_main_menu)
	if pause_menu.has_signal("letter_requested"):
		pause_menu.letter_requested.connect(_on_letter_requested)
	if task_list_panel != null:
		task_list_panel.closed.connect(_on_tasks_closed)
	if pause_menu.has_signal("tasks_requested") and task_list_panel != null:
		pause_menu.tasks_requested.connect(_on_tasks_requested)
	if pause_menu.has_signal("settings_requested") and settings_panel != null:
		pause_menu.settings_requested.connect(_on_settings_requested)
		settings_panel.setting_changed.connect(_on_setting_changed)
		settings_panel.closed.connect(func() -> void: pause_menu.open())
	debug_overlay.setup(player, camera_rig, _interactor, _debug_extra_lines)
	GameSession.save_completed.connect(_on_save_completed)
	_setup_build_mode()
	_setup_photo_mode()
	GraphicsQuality.apply(self, GameSession.get_setting(GameSession.SETTING_GRAPHICS_QUALITY))
	_update_controls_hint()
	# Step 10: release input once physics has seen the restored positions.
	await get_tree().physics_frame
	_set_gameplay_input(true)
	if letter_panel != null and GameSession.intro_enabled and not _story.has_flag(StoryDirector.FLAG_LETTER_READ):
		open_letter()
	elif story_director != null and not GameSession.intro_enabled:
		story_director.on_letter_closed()


func _unhandled_input(event: InputEvent) -> void:
	if build_mode != null and build_mode.is_active():
		if event.is_action_pressed("build_mode"):
			get_viewport().set_input_as_handled()
			exit_build_mode()
		elif event.is_action_pressed("pause_menu"):
			get_viewport().set_input_as_handled()
			if build_menu != null and build_menu.is_catalog_open():
				build_menu.close_catalog()
			elif not build_mode.cancel():
				exit_build_mode()
		return
	if event.is_action_pressed("build_mode") and not _modal_open and not _staging and build_mode != null:
		get_viewport().set_input_as_handled()
		enter_build_mode()
		return
	if event.is_action_pressed("pause_menu") and not _modal_open:
		get_viewport().set_input_as_handled()
		_open_pause_menu()
	elif event.is_action_pressed("drop_item") and not _modal_open:
		get_viewport().set_input_as_handled()
		drop_last_item()
	elif event.is_action_pressed("debug_save") and OS.is_debug_build() and not _modal_open:
		get_viewport().set_input_as_handled()
		save_game()
	elif event.is_action_pressed("debug_toggle_overlay"):
		get_viewport().set_input_as_handled()
		debug_overlay.toggle()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and controls_hint != null:
		_update_controls_hint()


## Builds the snapshot of all persistent runtime values and hands it to
## GameSession. Returns whether the save succeeded.
func save_game() -> bool:
	return GameSession.request_save(create_snapshot())


## Plain-data snapshot; no nodes or resources are serialized.
func create_snapshot() -> Dictionary:
	var position_value: Vector3 = player.global_position
	var objects: Dictionary = {}
	for object_id: String in _objects:
		var object_state: Dictionary = _objects[object_id].get_save_state()
		if not object_state.is_empty():
			objects[object_id] = object_state
	return {
		"player": {
			"position": [snappedf(position_value.x, 0.001), snappedf(position_value.y, 0.001),
				snappedf(position_value.z, 0.001)],
			"facing": snappedf(player.get_facing_yaw(), 0.0001),
		},
		"world_objects": objects,
		"wallet": _wallet.to_save_data(),
		"inventory": _inventory.to_save_data(),
		"upgrades": _upgrades.to_save_data(),
		"story": _story.to_save_data(),
		"scrappy": scrappy.get_save_state() if scrappy != null else {"state": "dormant", "follow": true},
		"deliveries": deliveries.get_save_state() if deliveries != null else {},
		"stashes": yard_stashes.get_save_state() if yard_stashes != null else {},
		"orders": yard_orders.get_save_state() if yard_orders != null else {},
		"employee": worker.get_save_state() if worker != null else {},
		"employee2": worker2.get_save_state() if worker2 != null else {},
		"employee3": worker3.get_save_state() if worker3 != null else {},
		"employee4": worker4.get_save_state() if worker4 != null else {},
		"placed": placed.get_save_state() if placed != null else {},
		"business": business.get_save_state() if business != null else {},
		"legacy": _legacy.get_save_state(),
		"clock": clock.get_save_state(),
		"day": day_ledger.get_save_state(),
		"market": market.get_save_state(),
		"week": week.get_save_state(),
		"weather": weather.get_save_state(),
		"life": get_life_save_state(),
		"album": album.get_save_state(),
		"neighbors": neighbors.get_save_state(),
		"region": region.get_save_state(),
		"region_projects": projects.get_save_state(),
		"outposts": outposts.get_save_state(),
		"quarry": quarry.get_save_state(),
		"weekly": weekly.get_save_state(),
		"rail": _rail_save_state(),
		"curiosities": curiosities.get_save_state(),
		"restorations": restorations.get_save_state(),
		"stats": stats.get_save_state(),
		"main_goal": main_goal.get_save_state(),
		# Short description for the main menu's save slots (docs/settings-and-saves.md).
		"summary": {"day": clock.day, "credits": _wallet.get_balance(),
			"level": placed.get_business_level() if placed != null else 1, "season": weather.get_season()},
	}


## Drops the most recently picked up item in front of the player.
func drop_last_item() -> bool:
	var object_id: String = _inventory.get_last_object_id()
	if object_id.is_empty():
		feedback_toast.show_message(tr("ui.inventory.nothing_to_drop"), false)
		return false
	var item: ScrapItem = _objects.get(object_id) as ScrapItem
	if item == null or not _inventory.remove(object_id):
		return false
	item.drop_at(_free_drop_position(), player.get_facing_yaw())
	_dust(item.global_position, 5, 0.12)
	_sound("thud", -4.0)
	feedback_toast.show_message(tr("ui.inventory.dropped").format({"name": item.get_display_name()}))
	return true


## Registered interactable for a stable ID (used by tests and diagnostics).
func get_world_object(object_id: String) -> Interactable:
	return _objects.get(object_id)


## Notes collected while restoring (unknown IDs, fallbacks).
func get_restore_notes() -> PackedStringArray:
	return _restore_notes


## Runtime systems, exposed read-only for tests and diagnostics.
func get_wallet() -> Wallet:
	return _wallet


func get_inventory() -> CarryInventory:
	return _inventory


func get_upgrades() -> UpgradeProgress:
	return _upgrades


func get_deliveries() -> ScrapDeliveries:
	return deliveries


func get_worker() -> YardWorker:
	return worker


func get_magnet() -> MagnetCollector:
	return magnet


func get_story() -> StoryState:
	return _story


## Opens Walt's letter as a modal sheet.
func open_letter() -> void:
	if letter_panel == null:
		return
	_open_modal()
	_sound("paper")
	letter_panel.open()


func _create_economy(state: Dictionary) -> void:
	var wallet_data: Dictionary = state.get("wallet", {})
	_wallet = Wallet.new(int(wallet_data.get("balance", balance.starting_credits)),
		int(wallet_data.get("sequence", 0)), wallet_data.get("ledger", []), balance.ledger_size)
	_upgrades = UpgradeProgress.new(upgrade_catalog, state.get("upgrades", []))
	_upgrades.flag_check = func(flag: String) -> bool: return _story != null and _story.has_flag(flag)
	for upgrade_id: Variant in state.get("upgrades", []):
		if not _upgrades.is_owned(str(upgrade_id)):
			_note("unknown upgrade id '%s' ignored" % upgrade_id)
	_inventory = CarryInventory.new(item_catalog, _carry_capacity())
	_upgrades.upgrade_purchased.connect(
		func(_definition: UpgradeDefinition) -> void: _inventory.set_capacity(_carry_capacity()))
	_upgrades.upgrade_purchased.connect(func(definition: UpgradeDefinition) -> void:
		if definition.id != LoadingDock.TRUCK_WARE or placed == null:
			return
		for dock: Node3D in placed.get_nodes_of("loading_dock"):
			(dock as LoadingDock).refresh_truck()
		_check_staff_arrivals())


func _carry_capacity() -> int:
	return balance.base_carry_capacity + _upgrades.get_bonus(UpgradeDefinition.STAT_CARRY_CAPACITY)


func _connect_stations() -> void:
	for target: Interactable in _objects.values():
		if target is SellStation:
			(target as SellStation).orders = yard_orders
			(target as SellStation).sale_completed.connect(_on_sale_completed)
		elif target is DismantleStation:
			(target as DismantleStation).set_world_objects(_objects)
		elif target is OrderDesk:
			(target as OrderDesk).refresh_deliveries(_upgrades)
			(target as OrderDesk).ware_bought.connect(_on_ware_bought)
		elif target is RepairBench:
			(target as RepairBench).bind_context(_context)
			(target as RepairBench).scrappy_restored.connect(_on_scrappy_restored)
		elif target.object_id == "p0_inspect_board_01" and yard_orders != null:
			target.set("orders", yard_orders)


func _register_world_objects() -> void:
	for node: Node in world_objects_root.find_children("*", "Interactable", true, false):
		var target := node as Interactable
		if _objects.has(target.object_id):
			push_error("OldYard: duplicate object_id '%s'." % target.object_id)
			continue
		_objects[target.object_id] = target
		if target is DismantleStation:
			(target as DismantleStation).item_spawned.connect(_on_runtime_item_spawned)
			(target as DismantleStation).item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))


func _restore_player(player_state: Dictionary) -> void:
	var start: Vector3 = player_start.global_position
	var facing: float = player_start.global_rotation.y
	if player_state.has("position"):
		var saved: Array = player_state["position"]
		start = Vector3(saved[0], saved[1], saved[2])
		facing = float(player_state.get("facing", facing))
	player.fallback_spawn = player_start.global_position
	if not player.place(start, facing):
		_note("player position outside the plot, using spawn")


func _restore_world_objects(saved_objects: Dictionary) -> void:
	# Stations first: they recreate runtime outputs whose own states follow.
	for object_id: String in saved_objects:
		if _objects.get(object_id) is DismantleStation:
			_objects[object_id].apply_save_state(saved_objects[object_id])
	for object_id: String in saved_objects:
		if _objects.get(object_id) is DismantleStation:
			continue
		if not _objects.has(object_id):
			_note("unknown object id '%s' ignored" % object_id)
			continue
		_objects[object_id].apply_save_state(saved_objects[object_id])


## Carried items must match world objects in state "carried". Mismatches are
## repaired towards a consistent state and noted instead of crashing.
func _restore_inventory(saved_ids: Array) -> void:
	for object_id: Variant in saved_ids:
		var item: ScrapItem = _objects.get(str(object_id)) as ScrapItem
		if item == null or not _inventory.restore(item.object_id, item.get_item_id()):
			_note("inventory entry '%s' ignored" % object_id)
			continue
		if item.get_state() != ScrapItem.State.CARRIED:
			item.set_state(ScrapItem.State.CARRIED)
	for target: Interactable in _objects.values():
		var item := target as ScrapItem
		if item != null and item.get_state() == ScrapItem.State.CARRIED and not _inventory.contains(item.object_id) \
				and not _staff_carries(item.object_id):
			_note("'%s' was carried but not in the inventory, returned to the yard" % item.object_id)
			item.set_state(ScrapItem.State.IN_WORLD)


func _note(text: String) -> void:
	_restore_notes.append(text)
	if OS.is_debug_build():
		push_warning("OldYard restore: " + text)


func _set_gameplay_input(enabled: bool) -> void:
	player.set_input_enabled(enabled)
	_interactor.set_enabled(enabled)


func _on_interaction_finished(target_id: String, result: Dictionary) -> void:
	_present_interaction(target_id, result)
	_report_story_event(target_id, result)
	_show_result(result)
	var data: Dictionary = result.get("panel_data", {})
	match result.get("panel", ""):
		"inspect":
			_open_modal()
			inspect_panel.open(data.get("title", ""), data.get("body", ""))
		"sell":
			_open_modal()
			sell_panel.open(data["station"])
		"catalog":
			_open_modal()
			catalog_panel.open(data["station"])
		"staff":
			if staff_panel != null:
				_open_modal()
				staff_panel.open(data["worker"])
		"orders":
			if order_board_panel != null:
				_open_modal()
				order_board_panel.open(data["orders"], item_catalog)
		"intake":
			if intake_panel != null:
				_open_modal()
				_sound("paper")
				intake_panel.open(data["intake"])
		"region":
			open_region_map()
		"scrappy":
			if scrappy_panel != null and scrappy != null:
				_open_modal()
				_sound("clink", -8.0)
				scrappy_panel.open(scrappy)
		"restore":
			if restoration_panel != null and restoration_stand != null:
				_open_modal()
				_sound("clink", -6.0)
				var piece: String = str(data.get("piece", ""))
				restoration_panel.open(piece, restoration_stand.piece_name(piece), int(data.get("value", 0)))


func _show_result(result: Dictionary) -> void:
	var message_key: String = result.get("message_key", "")
	if not message_key.is_empty():
		feedback_toast.show_message(tr(message_key).format(result.get("message_args", {})),
			result.get("success", false))


func _on_sale_completed(object_ids: Array, total: int) -> void:
	_sound("kaching")
	var sale_counter: Interactable = _first_of_type("SellStation")
	take_photo("first_sale", sale_counter.global_position if sale_counter != null else player.global_position)
	_note_sold(object_ids.size())
	if scrappy != null and scrappy.days != null:
		scrappy.days.note_sale(total)
	if sound_fx != null:
		sound_fx.play_burst("coins", 2, 0.25, -4.0)
	if fx != null:
		var counter: Interactable = _first_of_type("SellStation")
		if counter != null:
			fx.coins(counter.get_interaction_point(), 4 + total / 3)
	for object_id: Variant in object_ids:
		var item: ScrapItem = _objects.get(str(object_id)) as ScrapItem
		if item != null:
			item.set_state(ScrapItem.State.SOLD)
	if story_director != null:
		story_director.on_sale(total)


func _on_sell_panel_closed(result: Dictionary) -> void:
	_show_result(result)
	_close_modal()


func _open_modal() -> void:
	_modal_open = true
	_set_gameplay_input(false)


func _close_modal() -> void:
	_modal_open = false
	_set_gameplay_input(true)


func _open_pause_menu() -> void:
	_open_modal()
	get_tree().paused = true
	pause_menu.open()


func _close_pause_menu() -> void:
	pause_menu.close()
	get_tree().paused = false
	_close_modal()


func _on_save_and_exit() -> void:
	if save_game():
		GameSession.return_to_main_menu()


func _on_save_completed(success: bool, message_key: String) -> void:
	feedback_toast.show_message(tr(message_key), success)


## Position in front of the player that is not inside level geometry.
func _free_drop_position() -> Vector3:
	var base := Vector3(player.global_position.x, 0.0, player.global_position.z)
	var candidate: Vector3 = base + player.get_facing_direction() * 0.8
	var query := PhysicsPointQueryParameters3D.new()
	query.position = candidate + Vector3(0, 0.4, 0)
	query.collision_mask = 1
	if not get_world_3d().direct_space_state.intersect_point(query, 1).is_empty():
		return base
	return candidate


func _update_controls_hint() -> void:
	if build_mode != null and build_mode.is_active():
		var text: String = tr("build.controls").format({"undo": "Strg+Z" if TranslationServer.get_locale().begins_with("de")
			else "Ctrl+Z", "rotate": InputHints.key_name(&"build_rotate"), "done": InputHints.key_name(&"build_mode"),
			"move": KeyBindings.move_label()})
		controls_hint.text = text
		controls_hint.visible = false
		if build_menu != null and build_menu.has_method("set_controls_text"):
			build_menu.set_controls_text(text)
		return
	controls_hint.visible = true
	controls_hint.text = tr("ui.hud.controls").format({"move": KeyBindings.move_label(),
		"interact": InputHints.key_name(&"interact"), "drop": InputHints.key_name(&"drop_item"),
		"build": InputHints.key_name(&"build_mode"),
		"menu": InputHints.key_name(&"pause_menu")})


func _debug_extra_lines() -> String:
	var delivery_line: String = "-"
	if deliveries != null:
		delivery_line = "%s, next in %.0f s, waiting %d" % ["open" if deliveries.is_unlocked() else "locked",
			deliveries.get_seconds_until_next(), deliveries.get_waiting_count()]
	var staff_line: String = "-"
	if worker != null:
		staff_line = "%s %s, carrying %d, sold %d items" % [YardWorker.PRESENCE_NAMES[worker.get_presence()],
			worker.get_status(), worker.get_carried_items().size(), worker.get_stats()["items"]]
	var machine_line: String = "-"
	if magnet != null and is_instance_valid(magnet) and magnet.is_installed():
		machine_line = "%s, heap %d, crate %d, next in %.0f%%" % [magnet.get_status(), magnet.get_heap_remaining(),
			magnet.get_bin_count(), magnet.get_cycle_progress() * 100.0]
	return "Credits: %d  Carry: %d/%d  Upgrades: %s\nDeliveries: %s\nStaff: %s\nMagnet: %s\nRestore notes: %s" % [
		_wallet.get_balance(), _inventory.get_used_slots(), _inventory.get_capacity(),
		", ".join(_upgrades.to_save_data()), delivery_line, staff_line, machine_line,
		", ".join(_restore_notes) if not _restore_notes.is_empty() else "-"]


# --- Presentation (animation and effects; no gameplay rules) -----------------

func _setup_presentation() -> void:
	_interactor.hold_started.connect(_on_hold_started)
	_interactor.hold_ended.connect(_on_hold_ended)
	if _animator != null:
		_animator.setup(player, _interactor, player.get_node("VisualRoot/PlaceholderModel"))
		_animator.footstep.connect(_on_footstep)
		_inventory.changed.connect(_update_basket_load)
		_update_basket_load()


func _on_footstep(at: Vector3) -> void:
	_dust(at, 2, 0.07)
	_sound("step", -9.0)


func _update_basket_load() -> void:
	if _animator != null:
		_animator.set_load(float(_inventory.get_used_slots()) / float(_inventory.get_capacity()))


func _present_interaction(target_id: String, result: Dictionary) -> void:
	var target: Interactable = _objects.get(target_id)
	if not result.get("success", false):
		if not str(result.get("message_key", "")).is_empty():
			_sound("nope", -4.0)
		return
	if result.get("message_key", "") == "ui.item.pried_open":
		# The crate is already gone from the registry; its contents lie there.
		_sound("pry", -2.0)
		if _animator != null:
			_animator.play_pickup()
		return
	match result.get("panel", ""):
		"sell":
			_sound("bell")
			return
		"catalog":
			_sound("page")
			return
		"inspect":
			_sound("paper")
			return
		"staff":
			_sound("page")
			return
	if target == null:
		return
	if target is ScrapItem and (target as ScrapItem).get_state() == ScrapItem.State.CARRIED:
		_sound((target as ScrapItem).definition.pickup_sound)
		if _animator != null:
			_animator.play_pickup()
		if fx != null:
			var basket: Callable = _animator.get_basket_position if _animator != null else player.get_global_position
			fx.fly_to(target.get_node("VisualRoot"), basket, _on_item_arrived)
		if target is SalvageableScrap:
			_dust(target.global_position, 12, 0.3)
			_sound("creak")
	elif target is SearchSource:
		_dust(target.get_interaction_point(), 8, 0.2)
		if sound_fx != null:
			sound_fx.play_burst("pop", (target as SearchSource).contents.size(), 0.09)
	elif target is DismantleStation:
		_dust(target.get_interaction_point(), 8, 0.2)
		_sound("clink")
		if sound_fx != null:
			sound_fx.play_burst("pop", 2, 0.12)
	elif target.has_method("is_on") or target is FloodlightSwitch:
		_sound("switch")
	elif target is PlacedStorage:
		_sound("box", -2.0)


func _on_item_arrived() -> void:
	if _animator != null:
		_animator.bump_basket()
	_sound("basket", -3.0)


func _on_ware_bought(definition: UpgradeDefinition) -> void:
	_sound("phone")
	if story_director != null:
		story_director.on_purchase(definition)
	get_tree().create_timer(0.9).timeout.connect(_deliver.bind(definition.id))


func _deliver(ware_id: String) -> void:
	_sound("jingle")
	var delivery: Node3D = get_node_or_null("DeliveryArea/" + ware_id)
	if delivery != null:
		_dust(delivery.global_position, 10, 0.22)
		_sound("delivery")


func _on_hold_started(target: Interactable) -> void:
	_stop_hold_loop()
	if scrappy_hold_speed(target) > 1.0 and story_director != null:
		story_director.say_event("assist")
	var loop_name: String = ""
	if target is SearchSource:
		loop_name = "rummage"
	elif target is SalvageableScrap:
		loop_name = "hoist"
	elif target is DismantleStation:
		loop_name = "screw"
	elif target is ScrapItem and (target as ScrapItem).can_be_opened():
		loop_name = "hoist"
	if sound_fx != null and not loop_name.is_empty():
		_hold_loop = sound_fx.start_loop(loop_name, -2.0)


func _on_hold_ended(_target: Interactable) -> void:
	_stop_hold_loop()


func _stop_hold_loop() -> void:
	if sound_fx != null and _hold_loop != null:
		sound_fx.stop_loop(_hold_loop)
	_hold_loop = null


func _sound(sound_name: String, volume_db: float = 0.0) -> void:
	if sound_fx != null:
		sound_fx.play(sound_name, volume_db)


func _dust(at: Vector3, amount: int, size: float) -> void:
	if fx != null:
		fx.dust(Vector3(at.x, 0.0, at.z), amount, size)


func _first_of_type(type_name: String) -> Interactable:
	for target: Interactable in _objects.values():
		if target.get_script() != null and target.get_script().get_global_name() == type_name:
			return target
	return null


# --- Story (P2: letter, notes, Scrappy) --------------------------------------

func _setup_story(scrappy_state: Dictionary) -> void:
	if scrappy != null:
		scrappy.setup(player, _explore_candidates)
		var talk: ScrappyInteraction = scrappy.get_node("Talk") as ScrappyInteraction
		talk.bind(scrappy, player, story_director)
		talk.objects = _objects
		talk.gift_filter = _may_gift
		talk.follow_toggled.connect(_on_follow_toggled)
		scrappy.get_node("Animator").setup(scrappy, scrappy.get_node("VisualRoot/Model"))
		scrappy.explored.connect(_on_scrappy_explored)
		_setup_scrappy_modules()
		_setup_walt_legacy()
		if scrappy.days != null:
			# Continuing a game: he says good morning (docs/scrappy-work.md, Etappe 3).
			scrappy.days.greet_pending = _story.has_flag(StoryDirector.FLAG_RESTORED) and not scrappy_state.is_empty()
		if _story.has_flag(StoryDirector.FLAG_RESTORED):
			var saved: Dictionary = scrappy_state if not scrappy_state.is_empty() else {"state": "active"}
			for note: String in scrappy.apply_save_state(saved):
				_note(note)
			if not scrappy.is_active():
				_note("scrappy was restored but saved dormant, woken at the player")
				var awake: Dictionary = saved.duplicate(true)
				awake["state"] = "active"
				scrappy.apply_save_state(awake)
			if scrappy.cargo != null:
				for note: String in scrappy.cargo.verify_contents():
					_note(note)
			_show_scrappy_cargo()
		else:
			scrappy.set_dormant()
	for target: Interactable in _objects.values():
		if target is ScrappyHeadSite:
			(target as ScrappyHeadSite).set_listener(player)
			(target as ScrappyHeadSite).beeped.connect(func(volume_db: float) -> void: _sound("head_beep", volume_db))
	if story_director != null:
		story_director.setup(_story, scrappy, speech_bubble, task_notes, sound_fx, _upgrades, player)
		story_director.anchor_provider = _walt_place
		if deliveries != null:
			story_director.bind_deliveries(deliveries)
		if worker != null:
			story_director.bind_worker(worker)
		if magnet != null:
			story_director.bind_magnet(magnet)
		if placed != null:
			story_director.bind_placed(placed)
	if letter_panel != null:
		letter_panel.closed.connect(_on_letter_closed)
	if story_director != null:
		story_director.task_completed.connect(_on_task_completed)


# --- Scrappy's own life (docs/scrappy-life.md) ---------------------------------

var _tower_node: Node3D
var _tower_shown: Vector2i = Vector2i(-1, -1)
const CAP_COLOURS: Array[Color] = [Color(0.78, 0.25, 0.17), Color(0.85, 0.7, 0.2), Color(0.2, 0.55, 0.5),
	Color(0.75, 0.75, 0.72), Color(0.35, 0.5, 0.25)]


func _setup_scrappy_life() -> void:
	var life: ScrappyLife = scrappy.life
	if life == null:
		return
	life.spots_provider = _scrappy_spots
	life.workers_provider = func() -> Array:
		return get_staff().filter(func(member: YardWorker) -> bool: return member.is_hired())
	life.project_provider = _scrappy_project_spot
	life.charger_provider = func() -> Node3D:
		var chargers: Array[Node3D] = placed.get_nodes_of("scrappy_charger") if placed != null else []
		return chargers[0] if not chargers.is_empty() else null
	life.life_event.connect(_on_scrappy_life_event)
	scrappy.activity_started.connect(_on_scrappy_activity_started)


func _on_scrappy_activity_started(activity: Dictionary) -> void:
	if story_director == null:
		return
	match str(activity.get("kind", "")):
		"visit":
			story_director.say_event("visit_" + str(activity.get("id", "")))
		"favourite":
			story_director.say_event("favourite")
		"charge":
			story_director.say_event("charging")


## Places he may grow fond of: the workbench, the counter, the drop-off pallet,
## the nail heap, benches in the yard, his tower and the charger.
func _scrappy_spots() -> Array:
	var spots: Array = []
	var bench: Node3D = _first_of_type("RepairBench") as Node3D
	if bench != null:
		spots.append({"id": "workbench", "position": bench.global_position + bench.global_basis.z * 1.1,
			"look": bench.global_position})
	var counter: Interactable = _first_of_type("SellStation")
	if counter != null:
		spots.append({"id": "counter", "position": counter.get_interaction_point(), "look": counter.global_position})
	if deliveries != null:
		spots.append({"id": "drop_off", "position": deliveries.global_position + deliveries.global_basis.z * 1.8,
			"look": deliveries.global_position})
	if nail_heap != null:
		spots.append({"id": "nail_heap", "position": nail_heap.global_position + Vector3(1.6, 0, 1.6),
			"look": nail_heap.global_position})
	if placed != null:
		for node: Node3D in placed.get_nodes_of("decor_bench"):
			spots.append({"id": "bench_" + str(node.name), "position": node.global_position + node.global_basis.z,
				"look": node.global_position})
	var project: Dictionary = _scrappy_project_spot()
	if not project.is_empty():
		spots.append({"id": "project", "position": project["position"], "look": project["look"]})
	return spots


## His bottle-cap tower stands beside Walt's workbench.
func _scrappy_project_spot() -> Dictionary:
	var bench: Node3D = _first_of_type("RepairBench") as Node3D
	if bench == null:
		return {}
	var tower: Vector3 = bench.global_position + bench.global_basis.x * 1.7 + bench.global_basis.z * 0.8
	return {"position": tower + bench.global_basis.z * 0.55, "look": tower, "tower": tower}


func _on_scrappy_life_event(event: String, data: Dictionary) -> void:
	if story_director != null and event in ["cap_found", "tower_fell"]:
		story_director.remember("cap" if event == "cap_found" else "tower_fell", "personal")
	match event:
		"cap_found", "tower_grew":
			if story_director != null:
				story_director.say_event(event)
			if event == "tower_grew":
				_sound("clink", -12.0)
		"tower_fell":
			_sound("clink", -4.0)
			if sound_fx != null:
				sound_fx.play_burst("clink", 4, 0.06, -10.0)
			if story_director != null:
				story_director.say_event("tower_fell")
		"battery_low":
			feedback_toast.show_message(tr("scrappy.battery_low_toast" if bool(data.get("station", false))
				else "scrappy.battery_low_no_station"))
			if story_director != null:
				story_director.say_event("battery_low")
		"charged":
			if story_director != null:
				story_director.say_event("charged")
		"corner_built":
			_sound("screw", -6.0)
			feedback_toast.show_message(tr("scrappy.corner_built").format(
				{"part": tr("scrappy.corner." + str(data.get("key", "")))}), true)
			if story_director != null:
				story_director.say_event("corner_" + str(data.get("key", "")))
				story_director.remember("corner", "personal")
			if scrappy.days != null and int(data.get("stage", 0)) >= ScrappyLife.CORNER_COSTS.size():
				scrappy.days.dance()
			_sync_scrappy_charger()
			take_photo("corner", scrappy.global_position)
		"gift":
			_sound("scrappy_chirp", -2.0)
			scrappy.get_node("Animator").hop()
			if story_director != null:
				story_director.say_event("gift")
				story_director.remember("gift", "personal")
			_sync_scrappy_charger()
			take_photo("gift", scrappy.global_position)
	_update_scrappy_tower()


## Shows the tower and the loose caps that are not stacked yet.
func _update_scrappy_tower() -> void:
	if scrappy == null or scrappy.life == null:
		return
	var life: ScrappyLife = scrappy.life
	var project: Dictionary = _scrappy_project_spot()
	var wanted := Vector2i(life.tower, life.caps)
	if project.is_empty() or (wanted == _tower_shown and _tower_node != null):
		return
	_tower_shown = wanted
	if _tower_node == null:
		_tower_node = Node3D.new()
		_tower_node.name = "ScrappyTower"
		add_child(_tower_node)
	_tower_node.global_position = project["tower"]
	for child: Node in _tower_node.get_children():
		_tower_node.remove_child(child)
		child.queue_free()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.07
	mesh.bottom_radius = 0.075
	mesh.height = 0.03
	mesh.radial_segments = 10
	for index: int in life.caps:
		var cap := MeshInstance3D.new()
		cap.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = CAP_COLOURS[index % CAP_COLOURS.size()]
		material.metallic = 0.4
		material.roughness = 0.5
		cap.material_override = material
		_tower_node.add_child(cap)
		if index < life.tower:
			cap.position = Vector3(sin(index * 1.7) * 0.01, 0.016 + index * 0.033, cos(index * 1.3) * 0.01)
		else:
			var angle: float = float(index) * 2.4
			var radius: float = 0.2 + float(index % 4) * 0.08
			cap.position = Vector3(cos(angle) * radius, 0.015, sin(angle) * radius)
			cap.rotation = Vector3(0, angle, 0.2 * sin(angle))


func _sync_scrappy_charger() -> void:
	if placed == null or scrappy == null or scrappy.life == null:
		return
	for node: Node3D in placed.get_nodes_of("scrappy_charger"):
		(node as ScrappyCharger).set_charging(scrappy.life.is_charging())
		(node as ScrappyCharger).set_corner(scrappy.life.corner_stage, scrappy.life.gifts, item_catalog)
	_sync_photo_walls()


# --- Walt's legacy (docs/walts-legacy.md) --------------------------------------------

const WALT_SITE_UID := "yard_walt_machine_site"
var _legacy := WaltLegacy.new()
var walt_site: WaltMachineSite


func _prepare_walt_site() -> void:
	walt_site = get_node_or_null("TestObjects/WaltMachineSite") as WaltMachineSite
	if walt_site == null:
		return
	if _legacy.is_running():
		_retire_walt_site()
		return
	# Older saves may have built something where the ruin stands: it moves aside.
	var definition: PlaceableDefinition = placed.catalog.get_definition("everything_o_matic")
	var anchor: Vector2i = BuildGrid.anchor_for(definition, walt_site.global_position, 0)
	if _site_free(definition, anchor):
		return
	for distance: int in range(1, 60):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				if maxi(absi(dx), absi(dy)) != distance:
					continue
				var candidate: Vector2i = anchor + Vector2i(dx, dy)
				if _site_free(definition, candidate):
					walt_site.global_position = BuildGrid.object_center(definition, candidate, 0)
					_note("walt's machine moved aside to %s" % candidate)
					return


func _site_free(definition: PlaceableDefinition, anchor: Vector2i) -> bool:
	var area: Rect2 = placed.buildable_area
	for cell: Vector2i in BuildGrid.footprint_cells(definition, anchor, 0):
		var at: Vector3 = BuildGrid.cell_center(cell)
		if not area.has_point(Vector2(at.x, at.z)) or not placed.get_uid_at(cell).is_empty():
			return false
	return true


## The ruin leaves the yard: the machine stands there now.
func _retire_walt_site() -> void:
	walt_site.visible = false
	walt_site.collision_layer = 0
	(walt_site.get_node("Solid") as CollisionObject3D).collision_layer = 0
	walt_site.process_mode = Node.PROCESS_MODE_DISABLED


func _setup_walt_legacy() -> void:
	_legacy.legacy_event.connect(_on_legacy_event)
	if walt_site != null:
		walt_site.legacy = _legacy
		walt_site.scrappy = scrappy
		walt_site.wallet = _wallet
		walt_site.objects = _objects
		walt_site.sync_visuals()
		walt_site.stage_finished.connect(_on_walt_stage_finished)
	_inventory.changed.connect(_file_walt_papers)
	if economy_hud != null and economy_hud.has_signal("folder_requested"):
		economy_hud.folder_requested.connect(func() -> void: _open_walt_folder(-1))
		economy_hud.set_folder_visible.call_deferred(not _legacy.docs.is_empty())
	if story_director != null:
		var days_lines: Callable = story_director.extra_notes_provider
		story_director.extra_notes_provider = func() -> PackedStringArray:
			var lines: PackedStringArray = days_lines.call() if days_lines.is_valid() else PackedStringArray()
			var line: String = _legacy.get_note_line(_wallet.get_balance(), walt_site != null and walt_site.scrappy_near())
			if not line.is_empty():
				lines.append(line)
			return lines


func _update_walt_legacy(delta: float) -> void:
	if walt_site == null or _story == null or not _story.has_flag(StoryDirector.FLAG_RESTORED):
		return
	if not _legacy.discovered and walt_site.visible \
			and player.global_position.distance_to(walt_site.global_position) < WaltLegacy.DISCOVER_REACH:
		_legacy.discover()
	if _legacy.tick(delta) and _walt_papers_lying() == null:
		_scrappy_remembers_papers()


func _walt_papers_lying() -> ScrapItem:
	for target: Variant in _objects.values():
		var item: ScrapItem = target as ScrapItem
		if item != null and is_instance_valid(item) and item.get_item_id() == "walt_papers" \
				and item.get_state() == ScrapItem.State.IN_WORLD:
			return item
	return null


## A paper of Walt's turns up there (never two at once).
func _spawn_walt_papers(at: Vector3) -> ScrapItem:
	if yard_stashes == null or not _legacy.wants_paper() or _walt_papers_lying() != null:
		return null
	var item: ScrapItem = yard_stashes.spawn_found("walt_papers", at)
	if item != null:
		_sound("paper", -4.0)
		feedback_toast.show_message(tr("legacy.papers_turned_up"), true)
		if story_director != null:
			story_director.say_event("papers_turned_up")
	return item


## Nothing turned up for a while: Scrappy remembers where Walt put something.
func _scrappy_remembers_papers() -> void:
	var places: Array[Vector3] = []
	for place: String in ["workbench", "nail_heap"]:
		var at: Variant = _walt_place(place)
		if at is Vector3:
			places.append(at)
	if walt_site != null:
		places.append(walt_site.get_interaction_point() + Vector3(1.5, 0, 0))
	if places.is_empty():
		return
	var spot: Vector3 = places[_legacy.docs.size() % places.size()] + Vector3(0.9, 0.1, 0.9)
	var item: ScrapItem = _spawn_walt_papers(spot)
	if item != null and scrappy != null and scrappy.is_active():
		_scrappy_point_at(item.global_position)
		if story_director != null:
			story_director.say_event("papers_remembered", true)


## Papers in the basket are filed in Walt's folder at once and read.
func _file_walt_papers() -> void:
	for entry: Dictionary in _inventory.get_entries():
		var item: ScrapItem = _objects.get(entry["object_id"]) as ScrapItem
		if item == null or item.get_item_id() != "walt_papers":
			continue
		_inventory.remove(item.object_id)
		item.set_state(ScrapItem.State.SOLD)
		if _legacy.add_doc().is_empty():
			feedback_toast.show_message(tr("legacy.papers_nothing_new"))


## Walt's folder: every paper read so far; `index` -1 = the newest.
func _open_walt_folder(index: int) -> void:
	if _legacy.docs.is_empty() or letter_panel == null:
		return
	var pages: Array = []
	for doc: String in _legacy.docs:
		pages.append({"title": tr("legacy.doc.%s.title" % doc), "body": tr("legacy.doc.%s.body" % doc),
			"signature": tr("legacy.doc.%s.signature" % doc) if doc in ["note", "last"] else ""})
	_letter_from_pause = false
	if not letter_panel.visible:
		_open_modal()
	_sound("paper")
	letter_panel.open_pages(pages, index)


func _on_legacy_event(event: String, data: Dictionary) -> void:
	match event:
		"discovered":
			_sound("clink", -6.0)
			feedback_toast.show_message(tr("legacy.discovered"), true)
			if story_director != null:
				story_director.say_event("machine_seen", true)
				story_director.remember("walt_machine", "personal")
		"paper":
			var doc: String = str(data.get("doc", ""))
			economy_hud.set_folder_visible(true)
			feedback_toast.show_message(tr("legacy.paper_filed").format({"title": tr("legacy.doc.%s.title" % doc)}), true)
			if story_director != null:
				story_director.remember("walt_paper", "personal")
				if doc != "last":
					story_director.say_event("doc_" + doc, true)
			_open_walt_folder(_legacy.docs.size() - 1)
		"stage_done":
			_sound("screw", -2.0)
			if walt_site != null:
				_dust(walt_site.global_position + Vector3(0, 0.5, 2.2), 22, 0.45)
			if story_director != null and str(data.get("id", "")) != "safety":
				story_director.say_event("stage_" + str(data.get("id", "")), true)
		"repaired":
			_complete_walt_machine()
	if story_director != null:
		story_director.refresh_notes()


func _on_walt_stage_finished(_stage_id: String) -> void:
	if walt_site != null:
		walt_site.sync_visuals()


## The last stage: the ruin becomes the real machine at the same place.
func _complete_walt_machine() -> void:
	_story.set_flag(WaltLegacy.FLAG_RUNNING)
	var spot: Dictionary = placed.get_fixture_spot(WALT_SITE_UID)
	placed.release(WALT_SITE_UID)
	_fixtures.erase(WALT_SITE_UID)
	if walt_site != null:
		_retire_walt_site()
	placed.grant("everything_o_matic")
	var definition: PlaceableDefinition = placed.catalog.get_definition("everything_o_matic")
	var anchor: Vector2i = spot.get("anchor", BuildGrid.anchor_for(definition, walt_site.global_position, 0)) \
		if walt_site != null else Vector2i.ZERO
	var rot: int = int(spot.get("rot", 0))
	# The ruin's own keep-free spot is gone; loose pieces on its ground are
	# pushed out in front, so the machine can stand exactly where the ruin was.
	_after_layout_change()
	var footprint: Array[Vector2i] = BuildGrid.footprint_cells(definition, anchor, rot)
	var front: Vector3 = BuildGrid.object_center(definition, anchor, rot) \
		+ Vector3(0, 0.1, definition.get_size(rot).y * BuildGrid.CELL * 0.5 + 0.8)
	for target: Interactable in _objects.values():
		var item: ScrapItem = target as ScrapItem
		if item != null and item.get_state() == ScrapItem.State.IN_WORLD and item.is_inside_tree() \
				and footprint.has(BuildGrid.world_to_cell(item.global_position)):
			item.global_position = front + Vector3(randf_range(-1.5, 1.5), 0, randf_range(0.0, 0.6))
	var result: Dictionary = placed.place("everything_o_matic", anchor, rot)
	for distance: int in range(1, 30):
		if result.get("ok", false):
			break
		for offset: Vector2i in [Vector2i(distance, 0), Vector2i(-distance, 0), Vector2i(0, distance), Vector2i(0, -distance)]:
			result = placed.place("everything_o_matic", anchor + offset, rot)
			if result.get("ok", false):
				break
	await get_tree().physics_frame
	placed.rebuild_navigation()
	if result.get("ok", false):
		var machine: Node3D = placed.get_node_for(str(result["uid"]))
		_dust(machine.global_position + Vector3(0, 0.4, 2.0), 30, 0.6)
		feedback_toast.show_message(tr("legacy.machine_running"), true)
		take_photo("walt_machine", machine.global_position, 2.5)
		neighbors.add_news("walt_machine", clock.day)
	else:
		feedback_toast.show_message(tr("legacy.machine_in_storage"), true)
	_sound("van_horn", -10.0)
	if story_director != null:
		story_director.remember("walt_machine_running", "personal")
		for index: int in range(1, 4):
			story_director.say_line("scrappy.legacy_end.%d" % index)


## A quirk of Walt's machine: a line from Scrappy now and then.
func _on_machine_quirk(kind: String) -> void:
	if kind == "dust":
		var machines: Array[Node3D] = placed.get_nodes_of("everything_o_matic")
		if not machines.is_empty():
			_dust(machines[0].global_position + Vector3(-1.6, 2.4, -1.0), 8, 0.2)
	if story_director != null:
		story_director.say_event("quirk_" + kind)


# --- The yard's day (docs/day-rhythm.md) ---------------------------------------------

var clock := YardClock.new()
var day_ledger := DayLedger.new()
var day_lighting: DayLighting
var _clock_hud_timer: float = 0.0
var market := MarketPrices.new()
var week := WeekEvents.new()
var trader_van: TraderStand
var _price_board: Label3D
var _rain: GPUParticles3D
var _rain_loop: AudioStreamPlayer
var _thunder_timer: float = 6.0
const TRADER_VAN_SCENE: PackedScene = preload("res://scenes/events/TraderVan.tscn")
const TRADER_VAN_AT := Vector3(1.6, 0.0, 2.7)
const PRICE_ARROWS: Dictionary = {1: "↑", 0: "→", -1: "↓"}


func _exit_tree() -> void:
	if MarketPrices.current == market:
		MarketPrices.current = null


func _setup_day() -> void:
	day_lighting = DayLighting.new()
	day_lighting.name = "DayLighting"
	day_lighting.sun = get_node_or_null("Sun") as DirectionalLight3D
	day_lighting.world_environment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	day_lighting.clock = clock
	add_child(day_lighting)
	day_lighting.apply()
	_get_ambience().day_lighting = day_lighting
	clock.clock_event.connect(_on_clock_event)
	_wallet.balance_changed.connect(func(_balance: int, delta: int, reason: String) -> void:
		day_ledger.note_booking(delta, reason))
	_setup_week()
	_setup_album()
	_setup_neighbors()
	_setup_region()
	_setup_stats()
	_setup_main_goal()
	_setup_dev_tools()
	_update_weather(0.0, true)
	_refresh_clock_hud()


func _update_day(delta: float) -> void:
	clock.advance(delta)
	_update_storm(delta)
	_update_weather(delta)
	_update_life(delta)
	_update_neighbors()
	if scrappy != null:
		if scrappy.days != null:
			scrappy.days.night = clock.is_night()
		var animator: Node = scrappy.get_node_or_null("Animator")
		if animator != null and day_lighting != null:
			animator.set("night", day_lighting.get_night())
	_clock_hud_timer -= delta
	if _clock_hud_timer <= 0.0:
		_clock_hud_timer = 0.5
		_refresh_clock_hud()


func _refresh_clock_hud() -> void:
	if economy_hud != null and economy_hud.has_method("set_clock"):
		economy_hud.set_clock(clock.get_label(), clock.is_night())


func _on_clock_event(event: String, data: Dictionary) -> void:
	match event:
		"evening":
			_outposts_evening()
			_close_day(int(data.get("day", clock.day)))
			if visitor != null:
				visitor.leave()
		"morning":
			feedback_toast.show_message(tr("day.morning").format({"day": clock.day,
				"weekday": tr("day.weekday_long." + clock.get_weekday())}), true)
			_start_day_events()
			if scrappy != null and scrappy.days != null and scrappy.is_active():
				scrappy.days.greet_later(3.0)
	_refresh_clock_hud()


# --- Prices and the week (docs/day-rhythm.md, Etappe 2) ----------------------------

func _setup_week() -> void:
	MarketPrices.current = market
	week.price_offers(item_catalog)
	trader_van = TRADER_VAN_SCENE.instantiate() as TraderStand
	trader_van.position = TRADER_VAN_AT
	add_child(trader_van)
	trader_van.week = week
	trader_van.catalog = item_catalog
	trader_van.wallet = _wallet
	trader_van.drop_item = func(item_id: String, at: Vector3) -> ScrapItem:
		_sound("box", -4.0)
		return yard_stashes.spawn_found(item_id, at) if yard_stashes != null else null
	trader_van.offers_requested.connect(_open_trader)
	_apply_week_event()
	_build_price_board()
	if story_director != null:
		var before: Callable = story_director.extra_notes_provider
		story_director.extra_notes_provider = func() -> PackedStringArray:
			var lines: PackedStringArray = before.call() if before.is_valid() else PackedStringArray()
			var line: String = get_event_note()
			if not line.is_empty():
				lines.insert(0, line)
			lines.insert(1 if not line.is_empty() else 0, get_weather_note())
			return lines


## A new morning: new prices, the day's event, maybe Benno's hint.
func _start_day_events() -> void:
	market.next_day()
	var event: String = week.plan_day(clock.get_weekday(), clock.day)
	if event == "trader":
		week.add_curiosity_offer(_roll_curiosity("trader"))
	weather.plan_day(clock.day, event == "storm")
	neighbors.plan_day(clock.day, 0.0, _neighbor_guests())
	_story_mornings()
	_project_suppliers()
	_rail_morning()
	_main_goal_morning()
	_weekly_morning()
	_outposts_morning()
	week.price_offers(item_catalog)
	_apply_week_event()
	if event == "flea":
		neighbors.add_news("flea", clock.day)
	if not event.is_empty():
		feedback_toast.show_message(tr("events.%s.announce" % event), true)
		if event == "trader":
			_sound("van_horn", -6.0)
	_announce_weather()
	_life_morning()
	var hint: Dictionary = market.get_hint()
	if not hint.is_empty() and randf() < 0.5:
		feedback_toast.show_message(tr("events.hint." + ("up" if hint["up"] else "down")).format(
			{"group": tr("market.group." + str(hint["group"]))}))
	_refresh_price_board()
	if story_director != null:
		story_director.refresh_notes()


## Applies today's event to the yard (also after loading).
func _apply_week_event() -> void:
	if week.today == "flea":
		# Lotte sells along once her story is told (docs/neighbors.md).
		var bonus: float = WeekEvents.FLEA_BONUS + (LOTTE_FLEA_EXTRA if _story_done("lotte") else 0.0)
		for category: String in WeekEvents.FLEA_CATEGORIES:
			market.category_bonus[category] = bonus
	if trader_van != null:
		var here: bool = week.has_trader()
		trader_van.visible = here
		trader_van.collision_layer = 4 if here else 0
		(trader_van.get_node("Solid") as CollisionObject3D).collision_layer = 1 if here else 0
	if week.today == "bulky" and not week.bulky_done:
		_drop_bulky_pile()
	if weather.day == clock.day:
		var bonus: Dictionary = weather.get_price_bonus()
		for group: String in bonus["groups"]:
			market.bonus[group] = maxf(float(market.bonus.get(group, 1.0)), float(bonus["groups"][group]))
		for category: String in bonus["categories"]:
			market.category_bonus[category] = maxf(float(market.category_bonus.get(category, 1.0)),
				float(bonus["categories"][category]))


func _drop_bulky_pile() -> void:
	if yard_stashes == null:
		return
	week.bulky_done = true
	var gate: Vector3 = Vector3(5.2, 0.0, -1.7)
	var spot: Node3D = get_node_or_null("DropOffSpot") as Node3D
	if spot != null:
		gate = spot.global_position
	var index: int = 0
	for item_id: String in week.roll_pile():
		var angle: float = index * 0.9
		var at: Vector3 = gate + Vector3(cos(angle) * (1.0 + index * 0.18), 0.1, -1.2 - absf(sin(angle)) * 1.2)
		yard_stashes.spawn_found(item_id, at)
		index += 1
	_dust(gate + Vector3(0, 0, -1.6), 14, 0.4)


func _open_trader(stand: TraderStand) -> void:
	if catalog_panel == null or not catalog_panel.has_method("open_offers"):
		return
	_open_modal()
	_sound("bell", -4.0)
	catalog_panel.open_offers(tr("events.trader.name"), tr("events.trader.subtitle"), stand.get_panel_offers(),
		func(offer_id: String) -> Dictionary:
			var result: Dictionary = stand.buy(offer_id)
			catalog_panel.refresh_offers(stand.get_panel_offers())
			if result.get("success", false):
				_sound("coins", -4.0)
				take_photo("trader", stand.global_position + Vector3(0, 0, -1.5), 0.8)
			return result)


## Today's event (and the price of the moment) for the pinned note.
func get_event_note() -> String:
	if week.today.is_empty():
		return ""
	if week.today == "storm" and not week.is_storming(clock.minute) and clock.minute > week.storm_start:
		return ""
	return tr("events.%s.note" % week.today)


func _build_price_board() -> void:
	var counter: Node3D = get_node_or_null("TestObjects/SellStation") as Node3D
	if counter == null:
		return
	# A chalkboard on two posts beside the counter, turned to the camera.
	var board := Node3D.new()
	board.name = "PriceBoardStand"
	counter.add_child(board)
	board.global_position = counter.to_global(Vector3(-2.1, 0.0, 1.5))
	board.global_rotation = Vector3(0.0, deg_to_rad(-45.0), 0.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.3, 0.18)
	wood.roughness = 0.9
	var slate := StandardMaterial3D.new()
	slate.albedo_color = Color(0.16, 0.2, 0.18)
	slate.roughness = 1.0
	for side: float in [-0.85, 0.85]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.09, 2.3, 0.09)
		post_mesh.material = wood
		post.mesh = post_mesh
		post.position = Vector3(side, 1.15, -0.04)
		board.add_child(post)
	var frame := MeshInstance3D.new()
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(1.95, 1.6, 0.05)
	frame_mesh.material = wood
	frame.mesh = frame_mesh
	frame.position = Vector3(0.0, 1.45, 0.0)
	board.add_child(frame)
	var face := MeshInstance3D.new()
	var face_mesh := BoxMesh.new()
	face_mesh.size = Vector3(1.8, 1.45, 0.02)
	face_mesh.material = slate
	face.mesh = face_mesh
	face.position = Vector3(0.0, 1.45, 0.03)
	board.add_child(face)
	_price_board = Label3D.new()
	_price_board.name = "PriceBoard"
	_price_board.pixel_size = 0.0026
	_price_board.font_size = 56
	_price_board.outline_size = 0
	_price_board.modulate = Color(0.96, 0.94, 0.86)
	_price_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_board.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_price_board.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_price_board.width = 650.0
	_price_board.line_spacing = -4.0
	_price_board.position = Vector3(0.0, 2.12, 0.05)
	board.add_child(_price_board)
	_refresh_price_board()


func get_price_board_text() -> String:
	var lines: PackedStringArray = [tr("market.board.title")]
	for group: String in MarketPrices.GROUPS:
		lines.append("%s %d %% %s" % [tr("market.group." + group), market.get_percent(group),
			PRICE_ARROWS[market.get_trend(group)]])
	if week.today == "flea":
		lines.append(tr("market.board.flea_lotte" if _story_done("lotte") else "market.board.flea"))
	return "\n".join(lines)


func _refresh_price_board() -> void:
	if _price_board != null:
		_price_board.text = get_price_board_text()


# --- The neighbours (docs/neighbors.md) ----------------------------------------------

var neighbors := Neighbors.new()
var visitor: NeighborVisitor
var _visitor_bubble: Control
## Outside the gate, and just inside it.
const GATE_OUTSIDE := Vector3(8.0, 0.0, 3.2)
const GATE_INSIDE := Vector3(8.0, 0.0, -2.4)
const NEIGHBOR_REQUIRES := "yard_entrance"


func _setup_neighbors() -> void:
	if neighbors.visits.is_empty() and clock.day > 1:
		neighbors.plan_day(clock.day, clock.minute, _neighbor_guests())
	_restore_story_orders()
	_sync_repair_box()
	if story_director != null:
		var before: Callable = story_director.extra_notes_provider
		story_director.extra_notes_provider = func() -> PackedStringArray:
			var lines: PackedStringArray = before.call() if before.is_valid() else PackedStringArray()
			lines.append_array(get_story_notes())
			return lines
	if staff_bubble != null:
		_visitor_bubble = staff_bubble.duplicate()
		_visitor_bubble.name = "NeighborBubble"
		# Right after the staff bubble: under panels like the album.
		staff_bubble.add_sibling(_visitor_bubble)


## A told chapter's request belongs among the active orders (repairs a save).
func _restore_story_orders() -> void:
	if yard_orders == null:
		return
	for order_id: String in neighbors.stories.open_orders():
		if not yard_orders.is_active(order_id) and yard_orders.get_completion_count(order_id) == 0:
			yard_orders.add_story_order(order_id)


## Whether neighbours drop by at all: the yard must look open.
func neighbors_welcome() -> bool:
	return _upgrades != null and _upgrades.is_owned(NEIGHBOR_REQUIRES)


func _update_neighbors() -> void:
	if visitor != null:
		if visitor.is_gone() or not is_instance_valid(visitor):
			_remove_visitor()
		return
	var visit: Dictionary = neighbors.due_visit(clock.minute)
	if visit.is_empty():
		return
	if clock.minute > Neighbors.LAST_HOUR * 60.0 + 30.0 or clock.is_night() or not neighbors_welcome():
		visit["done"] = true
		return
	if week.is_storming(clock.minute):
		return
	start_visit(visit)


## Sends a neighbour in. Returns the visitor (null when one is already here).
func start_visit(visit: Dictionary) -> NeighborVisitor:
	if visitor != null:
		return null
	var id: String = str(visit["id"])
	neighbors.start_visit(visit)
	visitor = NeighborVisitor.new()
	add_child(visitor)
	visitor.build(id)
	if placed != null:
		visitor.navigation = placed.navigation
	var target: Node3D = _visit_target(id)
	var point: Vector3 = _visit_spot(target)
	visitor.start(GATE_OUTSIDE, GATE_INSIDE, point, target)
	visitor.arrived.connect(_on_visitor_arrived)
	visitor.chatter.connect(_on_visitor_chatter)
	visitor.talk_requested.connect(_on_visitor_talk)
	visitor.leaving.connect(func(guest: NeighborVisitor) -> void: neighbor_say(_level_line(guest.id, "bye")))
	var animator: Node = visitor.get_node_or_null("Animator")
	if animator != null and animator.has_signal("footstep"):
		animator.footstep.connect(func(_at: Vector3) -> void: _sound("step", -18.0))
	if _visitor_bubble != null:
		_visitor_bubble.setup(camera_rig.get_camera(), visitor.get_node("SpeechAnchor"))
	_sound("bell", -10.0)
	return visitor


## Whom they came for: their favourite partner if around, else the player.
func _visit_target(id: String) -> Node3D:
	match str(Neighbors.PEOPLE[id]["partner"]):
		"juri":
			if worker != null and worker.is_hired() and worker.visible:
				return worker
		"scrappy":
			if scrappy != null and scrappy.is_active():
				return scrappy
		"counter":
			var counter: Interactable = _first_of_type("SellStation")
			if counter != null:
				return counter
	return player


## Where they stand: a step in front of their target, on the gate's side.
func _visit_spot(target: Node3D) -> Vector3:
	var at: Vector3 = target.global_position
	if target is Interactable:
		at = (target as Interactable).get_interaction_point()
	var towards_gate: Vector3 = GATE_INSIDE - at
	towards_gate.y = 0.0
	var offset: Vector3 = towards_gate.normalized() * 1.3 if towards_gate.length() > 0.1 else Vector3(0, 0, 1.3)
	if target is Interactable:
		offset = offset.rotated(Vector3.UP, 0.6)
	return Vector3(at.x, 0.0, at.z) + offset


func _remove_visitor() -> void:
	if visitor != null and is_instance_valid(visitor):
		visitor.queue_free()
	visitor = null
	if _visitor_bubble != null:
		_visitor_bubble.hide()


func neighbor_say(key: String) -> void:
	if _visitor_bubble != null and visitor != null and tr(key) != key:
		_visitor_bubble.say(tr(key))


## A line by acquaintance: "neighbor.<id>.<kind>.<level>".
func _level_line(id: String, kind: String) -> String:
	return "neighbor.%s.%s.%d" % [id, kind, neighbors.get_level(id)]


func _on_visitor_arrived(guest: NeighborVisitor) -> void:
	var id: String = guest.id
	if _story_thanks(guest):
		return
	if neighbors.stories.can_tell(id, clock.day, neighbors.get_level(id)):
		# They have something on their mind: E to hear it.
		neighbor_say("story.%s.%d.hint" % [id, neighbors.stories.get_chapter(id) + 1])
		guest.extend_stay(90.0)
		return
	if _region_tip(guest):
		return
	var event: String = neighbors.take_news(id, clock.day) if neighbors.get_level(id) >= 1 else ""
	if not event.is_empty():
		neighbor_say("neighbor.%s.news.%s" % [id, event])
		return
	neighbor_say(_level_line(id, "hello"))


## While staying: a line about the yard, or a word with their partner who answers.
func _on_visitor_chatter(guest: NeighborVisitor) -> void:
	if guest.chatter_count > 3 or (_visitor_bubble != null and _visitor_bubble.is_speaking()):
		return
	var id: String = guest.id
	if id == "lotte" and guest.chatter_count == 2 and _lotte_gift(guest):
		return
	var partner: String = ""
	if guest.goal == worker and worker != null:
		partner = "juri"
	elif guest.goal == scrappy and scrappy != null:
		partner = "scrappy"
	if not partner.is_empty() and guest.chatter_count % 2 == 1:
		var index: int = neighbors.randi_range(1, 2)
		neighbor_say("neighbor.%s.to_%s.%d" % [id, partner, index])
		get_tree().create_timer(3.6).timeout.connect(_partner_reply.bind(partner, "neighbor.%s.reply_%s.%d" % [
			id, partner, index]))
		return
	neighbor_say("neighbor.%s.yard.%d" % [id, neighbors.randi_range(1, 3)])


func _partner_reply(partner: String, key: String) -> void:
	if visitor == null:
		return
	if partner == "juri" and worker != null:
		_on_worker_remark(key, worker)
	elif partner == "scrappy" and story_director != null:
		story_director.say_line(key)


func _on_visitor_talk(guest: NeighborVisitor) -> void:
	var id: String = guest.id
	guest.extend_stay(20.0)
	var closer: bool = neighbors.chat(id)
	if _story_tell(guest):
		return
	if closer:
		# Nothing on screen counts it - they just get warmer.
		neighbor_say(_level_line(id, "closer"))
	else:
		neighbor_say("neighbor.%s.chat.%d.%d" % [id, neighbors.get_level(id), neighbors.randi_range(1, 2)])


# --- The neighbours' stories (docs/neighbors.md, Etappe 2) ----------------------

## Lotte at the flea market: devices and collectibles fetch this much more.
const LOTTE_FLEA_EXTRA := 0.25
## Benno's repair box, just inside the gate.
const REPAIR_BOX_AT := Vector3(9.8, 0.0, -1.2)
const REPAIR_BOX_MODEL := "res://assets/models/repair_box.glb"
## Mrs Pohl's cellar finds every Saturday.
const POHL_CELLAR: PackedStringArray = ["find_brass_figurine", "device_broken_radio", "scrap_copper_pipe"]
var repair_box: RepairBox


func _story_done(id: String) -> bool:
	return _story != null and _story.has_flag(NeighborStories.get_flag(id))


## Who comes for sure today: Lotte on flea market days, once she sells along.
func _neighbor_guests() -> Array:
	if _story_done("lotte") and clock.get_weekday() == "wed":
		return ["lotte"]
	return []


## Morning effects of finished stories: Benno pays for repairs, Mrs Pohl
## sends her cellar finds on Saturdays.
func _story_mornings() -> void:
	if repair_box != null and not repair_box.waiting.is_empty():
		var paid: Dictionary = repair_box.collect(item_catalog)
		neighbors.repairs.clear()
		if int(paid["credits"]) > 0:
			_wallet.credit(int(paid["credits"]), _wallet.next_transaction_id("repair"), "ui.ledger.repair")
			feedback_toast.show_message(tr("ui.repair.paid").format(paid), true)
			_sound("coins", -6.0)
	if _story_done("pohl") and clock.get_weekday() == "sat" and deliveries != null:
		deliveries.deliver_items(POHL_CELLAR, {"sender": "neighbor.pohl", "note": "delivery.note.pohl_cellar",
			"story": true})


## A thank-you for the chapter just done; the last one ends the story with a
## photo. Returns whether something was said.
func _story_thanks(guest: NeighborVisitor) -> bool:
	var id: String = guest.id
	var number: int = neighbors.stories.take_thanks(id)
	if number <= 0:
		return false
	neighbor_say("story.%s.%d.thanks" % [id, number])
	if number >= NeighborStories.chapter_count(id):
		guest.extend_stay(45.0)
		take_photo("story_" + id, guest.global_position, 2.0)
	return true


## E while they have a chapter on their mind: they tell it and the request
## becomes an order (no deadline). Returns whether a chapter was told.
func _story_tell(guest: NeighborVisitor) -> bool:
	var id: String = guest.id
	if not neighbors.stories.can_tell(id, clock.day, neighbors.get_level(id)) or yard_orders == null:
		return false
	var number: int = neighbors.stories.get_chapter(id) + 1
	var chapter: Dictionary = neighbors.stories.tell(id)
	neighbor_say("story.%s.%d.ask" % [id, number])
	guest.extend_stay(30.0)
	yard_orders.add_story_order(str(chapter["order"]))
	var definition: OrderDefinition = yard_orders.table.get_definition(str(chapter["order"]))
	if definition != null:
		feedback_toast.show_message(tr("ui.story.request").format({"name": tr(Neighbors.get_name_key(id)),
			"title": tr(definition.title_key)}), true)
	var gift: Array = chapter.get("gift", [])
	if not gift.is_empty() and deliveries != null:
		var ids: PackedStringArray = []
		for item_id: Variant in gift:
			ids.append(str(item_id))
		deliveries.deliver_items(ids, {"sender": Neighbors.get_name_key(id),
			"note": "delivery.note.story_%s_%d" % [id, number], "story": true})
	if story_director != null:
		story_director.refresh_notes()
	return true


## A story order is done: the chapter is over (thanks on their next visit,
## or right away if they are here); the last one changes the yard.
func _story_order_done(order_id: String) -> void:
	var result: Dictionary = neighbors.stories.complete_order(order_id, clock.day)
	if result.is_empty():
		return
	var id: String = str(result["id"])
	if bool(result["finished"]):
		_story.set_flag(NeighborStories.get_flag(id))
		feedback_toast.show_message(tr("story.%s.finished" % id), true)
		match id:
			"krull":
				_sync_repair_box()
			"lotte":
				_apply_week_event()
				_refresh_price_board()
	if visitor != null and visitor.id == id and not visitor.is_gone():
		_story_thanks(visitor)


## Benno's repair box stands at the gate once his workshop is open again.
func _sync_repair_box() -> void:
	if repair_box != null or not _story_done("krull"):
		return
	repair_box = RepairBox.new()
	repair_box.name = "RepairBox"
	repair_box.object_id = "repair_box"
	repair_box.name_key = "ui.repair.name"
	repair_box.description_key = "ui.repair.description"
	repair_box.collision_layer = 4 | 1
	repair_box.collision_mask = 0
	repair_box.objects = _objects
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.85, 0.5, 0.55)
	shape.shape = box
	shape.position = Vector3(0, 0.25, 0)
	repair_box.add_child(shape)
	var model_scene: PackedScene = load(REPAIR_BOX_MODEL) as PackedScene
	if model_scene != null:
		repair_box.add_child(model_scene.instantiate())
	var sign := Label3D.new()
	sign.name = "Sign"
	sign.text = tr("ui.repair.sign")
	sign.pixel_size = 0.0022
	sign.font_size = 48
	sign.modulate = Color("2b211b")
	sign.outline_size = 0
	sign.autowrap_mode = TextServer.AUTOWRAP_WORD
	sign.width = 200.0
	sign.position = Vector3(0.3, 0.83, -0.24)
	sign.double_sided = true
	sign.shaded = true
	repair_box.add_child(sign)
	var point := Marker3D.new()
	point.name = "InteractionPoint"
	point.position = Vector3(0, 0, -0.7)
	repair_box.add_child(point)
	add_child(repair_box)
	repair_box.global_position = REPAIR_BOX_AT
	repair_box.rotation_degrees = Vector3(0, 180, 0)
	repair_box.waiting.assign(neighbors.repairs)
	repair_box.deposited.connect(func(_count: int) -> void:
		neighbors.repairs.assign(repair_box.waiting)
		_sound("clink", -6.0))


# --- Familiarity at work (docs/neighbors.md, Etappe 3) -------------------------

## What familiar neighbours put on top of a delivery, by level.
const NEIGHBOR_EXTRAS: Dictionary = {
	2: ["scrap_copper_pipe", "scrap_wire_coil"],
	3: ["mat_copper_wire", "mat_electronic_parts", "find_brass_figurine"],
}
## Lotte's presents for Scrappy's shelf.
const LOTTE_GIFTS: PackedStringArray = ["find_brass_figurine", "scrap_empty_can", "scrap_wire_coil"]


## A neighbour who knows you well adds something better to their delivery.
func _neighbor_extra(entry: Dictionary) -> void:
	var id: String = Neighbors.id_from_client(str(entry.get("sender", "")))
	if id.is_empty() or bool(entry.get("story", false)) or deliveries == null:
		return
	var level: int = neighbors.get_level(id)
	if level < Neighbors.FAMILIAR:
		return
	var pool: Array = NEIGHBOR_EXTRAS[level]
	var item_id: String = str(pool[neighbors.randi_range(0, pool.size() - 1)])
	deliveries.deliver_items(PackedStringArray([item_id]))
	feedback_toast.show_message(tr("ui.neighbor.extra").format({"name": tr(Neighbors.get_name_key(id)),
		"item": tr(item_catalog.get_definition(item_id).name_key)}))


## Lotte, when she knows you well, brings Scrappy a present (once a day at most).
func _lotte_gift(guest: NeighborVisitor) -> bool:
	if guest.goal != scrappy or scrappy == null or scrappy.life == null:
		return false
	if neighbors.get_level("lotte") < Neighbors.FAMILIAR or neighbors.gift_day == clock.day:
		return false
	neighbors.gift_day = clock.day
	var index: int = neighbors.randi_range(0, LOTTE_GIFTS.size() - 1)
	neighbor_say("neighbor.lotte.gift.%d" % (index + 1))
	scrappy.life.add_gift(LOTTE_GIFTS[index])
	return true


## Pinned notes: whose request from a story is still open.
func get_story_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if yard_orders == null or yard_orders.table == null:
		return lines
	for id: String in NeighborStories.CHAPTERS:
		if not neighbors.stories.is_told(id):
			continue
		var definition: OrderDefinition = yard_orders.table.get_definition(neighbors.stories.current_order(id))
		if definition != null:
			lines.append(tr("story.note").format({"name": tr(Neighbors.get_name_key(id)),
				"title": tr(definition.title_key)}))
	return lines


# --- The region and salvage trips (docs/region.md) ----------------------------------

const PICKUP_WARE := "pickup_truck"
const PICKUP_MODEL := "res://assets/models/pickup_truck.glb"
const REGION_BOARD_MODEL := "res://assets/models/region_board.glb"
## The pickup parks outside the gate, the map board stands beside it.
const PICKUP_AT := Vector3(12.8, 0.0, 3.8)
const REGION_BOARD_AT := Vector3(15.3, 0.0, 2.4)
## On the road: where the pickup is out of sight.
const PICKUP_ROAD_END := Vector3(12.8, 0.0, 40.0)
const PICKUP_DRIVE_SPEED := 5.0
## Way to the pickup: through the gate (via the yard's paths), then to its door.
const PICKUP_ROUTE: Array[Vector3] = [Vector3(8.0, 0.0, -1.6), Vector3(8.4, 0.0, 2.4), Vector3(11.5, 0.0, 4.3)]
var region := Region.new()
var region_panel: RegionMapPanel
var pickup: Node3D
var region_board: RegionBoard
## Real seconds of the pickup's drive out / in (presentation).
var _pickup_drive: float = 0.0
var _pickup_leaving: bool = false


func _setup_region() -> void:
	region_panel = RegionMapPanel.new()
	region_panel.name = "RegionMapPanel"
	var layer: Node = catalog_panel.get_parent() if catalog_panel != null else economy_hud.get_parent()
	layer.add_child(region_panel)
	region_panel.closed.connect(_close_modal)
	region_panel.order_done = func(order_id: String) -> bool:
		return yard_orders != null and yard_orders.get_completion_count(order_id) > 0
	region_panel.order_text = _order_targets_text
	region_panel.project_requested.connect(func(place: String) -> void:
		var result: Dictionary = start_project(place)
		_show_result(result)
		_sound("clink" if result.get("success", false) else "nope", -6.0)
		region_panel.refresh())
	region_panel.map_overlays = outposts.overlay_names
	region_panel.outpost_requested.connect(func(id: String) -> void:
		var result: Dictionary = advance_outpost(id)
		_show_result(result)
		_sound("clink" if result.get("success", false) else "nope", -6.0)
		region_panel.refresh())
	region_panel.send_requested.connect(func(place: String, driver: String) -> void:
		var result: Dictionary = send_trip(place, driver)
		_show_result(result)
		if result.get("success", false):
			_sound("van_horn", -10.0)
			region_panel.close()
		else:
			_sound("nope", -4.0))
	_upgrades.upgrade_purchased.connect(func(definition: UpgradeDefinition) -> void:
		if definition.id == PICKUP_WARE:
			_sync_region_props()
			_check_quarry_tip())
	_sync_region_props()
	_resume_trip()
	_setup_quarry()
	_setup_projects()
	_check_rail_offer()
	_check_quarry_tip()
	if story_director != null:
		var before: Callable = story_director.extra_notes_provider
		story_director.extra_notes_provider = func() -> PackedStringArray:
			var lines: PackedStringArray = before.call() if before.is_valid() else PackedStringArray()
			lines.append_array(get_region_notes())
			lines.append_array(get_quarry_notes())
			lines.append_array(get_project_notes())
			lines.append_array(get_rail_notes())
			lines.append_array(get_cabinet_notes())
			lines.append_array(get_restoration_notes())
			return lines


func owns_pickup() -> bool:
	return _upgrades != null and _upgrades.is_owned(PICKUP_WARE)


## Pickup and map board appear once the pickup is bought.
func _sync_region_props() -> void:
	if pickup != null or not owns_pickup():
		return
	pickup = StaticBody3D.new()
	pickup.name = "PickupTruck"
	(pickup as StaticBody3D).collision_layer = 1
	(pickup as StaticBody3D).collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.6, 4.6)
	shape.shape = box
	shape.position = Vector3(0, 0.8, 0)
	pickup.add_child(shape)
	var model_scene: PackedScene = load(PICKUP_MODEL) as PackedScene
	if model_scene != null:
		var model: Node3D = model_scene.instantiate() as Node3D
		model.name = "Model"
		pickup.add_child(model)
	add_child(pickup)
	_park_pickup()
	region_board = RegionBoard.new()
	region_board.name = "RegionBoard"
	region_board.object_id = "region_board"
	region_board.name_key = "ui.region.board"
	region_board.description_key = "ui.region.board_description"
	region_board.collision_layer = 4 | 1
	region_board.collision_mask = 0
	region_board.status_provider = get_pickup_status
	var board_shape := CollisionShape3D.new()
	var board_box := BoxShape3D.new()
	board_box.size = Vector3(1.8, 1.9, 0.3)
	board_shape.shape = board_box
	board_shape.position = Vector3(0, 0.95, 0)
	region_board.add_child(board_shape)
	var board_scene: PackedScene = load(REGION_BOARD_MODEL) as PackedScene
	if board_scene != null:
		region_board.add_child(board_scene.instantiate())
	var point := Marker3D.new()
	point.name = "InteractionPoint"
	point.position = Vector3(0, 0, 0.8)
	region_board.add_child(point)
	add_child(region_board)
	region_board.global_position = REGION_BOARD_AT
	_sync_quarry_drive()


func _park_pickup() -> void:
	if pickup == null:
		return
	pickup.global_position = PICKUP_AT
	pickup.rotation = Vector3.ZERO
	pickup.visible = true
	(pickup as StaticBody3D).collision_layer = 1


## One line for the board's prompt.
func get_pickup_status() -> String:
	if not region.has_trip():
		return tr("ui.region.pickup_ready")
	var member: YardWorker = _staff_by_id(region.get_trip_driver())
	var driver_name: String = member.get_display_name() if member != null else ""
	var key: String = "ui.region.trip_away" if region.is_away() else "ui.region.trip_boarding"
	return tr(key).format({"name": driver_name, "place": tr("region.%s.to" % region.get_trip_place()),
		"minutes": maxi(10, roundi(region.get_minutes_left() / 10.0) * 10)})


func _staff_by_id(id: String) -> YardWorker:
	for member: YardWorker in get_staff():
		if member.profile != null and member.profile.id == id:
			return member
	return null


## [{id, name, ok}] of the hired staff for the map.
func get_trip_drivers() -> Array:
	var drivers: Array = []
	for member: YardWorker in get_staff():
		if member.profile != null and member.is_hired():
			drivers.append({"id": member.profile.id, "name": member.get_display_name(),
				"ok": member.can_go_on_trip() and not region.has_trip()})
	return drivers


func open_region_map() -> void:
	if region_panel == null or region_panel.visible:
		return
	_open_modal()
	_sound("paper")
	region_panel.outposts = outposts
	region_panel.business_level = placed.get_business_level() if placed != null else 1
	region_panel.open(region, clock.day, item_catalog, get_trip_drivers(), projects)


## Sends `driver` to `place` with the pickup.
func send_trip(place: String, driver: String) -> Dictionary:
	if not owns_pickup():
		return Interactable.make_result(false, "ui.region.no_pickup")
	if quarry.inside:
		return Interactable.make_result(false, "ui.quarry.pickup_away")
	var reason: String = region.check_trip(place, clock.day)
	if not reason.is_empty():
		return Interactable.make_result(false, reason, {"day": region.get_ready_day(place)})
	var member: YardWorker = _staff_by_id(driver)
	if member == null or not member.can_go_on_trip():
		return Interactable.make_result(false, "ui.region.driver_busy")
	region.plan_trip(place, driver, clock.day)
	member.go_on_trip(PICKUP_ROUTE)
	return Interactable.make_result(true, "ui.region.sent", {"name": member.get_display_name(),
		"place": tr("region.%s.to" % place)})


## After loading: the driver walks to the pickup again or is still away.
func _resume_trip() -> void:
	if not region.has_trip():
		return
	var member: YardWorker = _staff_by_id(region.get_trip_driver())
	if member == null or not member.is_hired() or not owns_pickup():
		region.cancel()
		return
	if region.is_away():
		member.start_trip()
		if pickup != null:
			pickup.visible = false
			(pickup as StaticBody3D).collision_layer = 0
	else:
		member.go_on_trip(PICKUP_ROUTE)


func _connect_trip_driver(member: YardWorker) -> void:
	member.trip_boarded.connect(func() -> void:
		if region.has_trip() and not region.is_away() and member.profile != null \
				and member.profile.id == region.get_trip_driver():
			region.depart()
			_pickup_leaving = true
			_pickup_drive = 0.0
			_sound("van_horn", -10.0)
		else:
			member.end_trip(PICKUP_ROUTE[0]))


func _update_region(delta: float) -> void:
	if not region.has_trip():
		return
	var member: YardWorker = _staff_by_id(region.get_trip_driver())
	if member == null or not member.is_hired():
		region.cancel()
		_park_pickup()
		return
	if not region.is_away():
		return
	_animate_pickup(delta)
	if region.advance(delta * clock.speed * clock.get_rate()):
		_trip_back()


## Drives out of sight down the road; comes back for the last stretch.
func _animate_pickup(delta: float) -> void:
	if pickup == null:
		return
	var distance: float = PICKUP_AT.distance_to(PICKUP_ROAD_END)
	var drive_minutes: float = distance / PICKUP_DRIVE_SPEED * clock.get_rate()
	(pickup as StaticBody3D).collision_layer = 0
	if _pickup_leaving:
		_pickup_drive += delta * clock.speed
		var weight: float = clampf(_pickup_drive * PICKUP_DRIVE_SPEED / distance, 0.0, 1.0)
		pickup.global_position = PICKUP_AT.lerp(PICKUP_ROAD_END, weight)
		pickup.rotation.y = 0.0
		pickup.visible = weight < 1.0
		if weight >= 1.0:
			_pickup_leaving = false
		return
	var left: float = region.get_minutes_left()
	if left > drive_minutes:
		pickup.visible = false
		return
	var back: float = clampf(left / maxf(drive_minutes, 0.01), 0.0, 1.0)
	pickup.visible = true
	pickup.global_position = PICKUP_AT.lerp(PICKUP_ROAD_END, back)
	pickup.rotation.y = PI


## The pickup is back: the load goes onto the pallet, the driver back to work.
func _trip_back() -> Dictionary:
	var done: Dictionary = region.finish(clock.day)
	if done.is_empty():
		return done
	_park_pickup()
	_pickup_leaving = false
	var member: YardWorker = _staff_by_id(str(done["driver"]))
	if member != null:
		member.end_trip(PICKUP_ROUTE[0])
	var cargo: PackedStringArray = done["cargo"]
	var curio: String = _roll_curiosity("trip_" + str(done["place"]))
	if not curio.is_empty():
		cargo.append(curio)
	var worn: String = _roll_restoration("trip_" + str(done["place"]))
	if not worn.is_empty():
		cargo.append(worn)
	var stocked: PackedStringArray = outposts.collect(str(done["place"]))
	cargo.append_array(stocked)
	if deliveries != null and not cargo.is_empty():
		deliveries.deliver_items(cargo, {"region": done["place"]})
	feedback_toast.show_message(tr("ui.region.back").format({
		"name": member.get_display_name() if member != null else "",
		"place": tr("region.%s.from" % str(done["place"])), "count": cargo.size()}))
	_sound("van_horn", -8.0)
	if not stocked.is_empty():
		feedback_toast.show_message(tr("ui.outpost.collected").format({"count": stocked.size(),
			"name": tr(Outposts.get_name_key(Outposts.at_place(str(done["place"]))))}))
	projects.on_trip(str(done["place"]))
	_check_project(str(done["place"]))
	_goal_note("places", 1, str(done["place"]))
	if story_director != null:
		story_director.refresh_notes()
	return done


## A neighbour tells about a place on the map (once the pickup is there).
func _region_tip(guest: NeighborVisitor) -> bool:
	var place: String = Region.tip_of(guest.id)
	if place.is_empty() or region.is_known(place) or not owns_pickup() or neighbors.get_level(guest.id) < 1:
		return false
	region.reveal(place)
	neighbor_say("neighbor.%s.region_tip" % guest.id)
	feedback_toast.show_message(tr("ui.region.revealed").format({"place": tr(Region.get_name_key(place))}))
	return true


## The gravel pit shows up on Walt's map with business level 3 and the pickup
## (docs/region.md, Talkarte); no neighbour tells about it.
func _check_quarry_tip() -> bool:
	if region.is_known("quarry") or not owns_pickup() or not _story.has_flag(Region.QUARRY_TIP):
		return false
	region.reveal("quarry")
	feedback_toast.show_message(tr("ui.region.quarry_revealed"))
	return true


func get_region_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if owns_pickup() and region.trips_done == 0 and not region.has_trip():
		lines.append(tr("ui.region.note_first"))
	return lines


# --- Outposts in the valley (docs/outposts.md, Phase 6 T2) ----------------------

var outposts := Outposts.new()


## Buys an outpost or builds it up one level (on Walt's map).
func advance_outpost(id: String) -> Dictionary:
	var place: String = str(Outposts.OUTPOSTS.get(id, {}).get("place", ""))
	var level: int = placed.get_business_level() if placed != null else 1
	var reason: String = outposts.check_next(id, level, region.is_known(place))
	if not reason.is_empty():
		var needed: int = int(Outposts.OUTPOSTS.get(id, {}).get("business_level", 1))
		return Interactable.make_result(false, reason, {"level": needed,
			"place": tr(Region.get_name_key(place)) if not place.is_empty() else ""})
	var price: int = outposts.next_price(id)
	if not _wallet.can_afford(price):
		return Interactable.make_result(false, "ui.outpost.too_expensive", {"credits": price})
	_wallet.debit(price, _wallet.next_transaction_id("outpost"), "ui.ledger.outpost")
	var bought: bool = not outposts.is_owned(id)
	outposts.advance(id)
	if story_director != null:
		story_director.refresh_notes()
	return Interactable.make_result(true, "ui.outpost.bought" if bought else "ui.outpost.upgraded",
		{"name": tr(Outposts.get_name_key(id)), "level": outposts.get_level(id),
		"keeper": tr(str(Outposts.OUTPOSTS[id]["keeper_key"]))})


## Morning: the outposts gather parts; level 3 brings the stock over every other day.
func _outposts_morning() -> void:
	outposts.morning()
	if deliveries == null:
		return
	for id: String in outposts.deliveries_due(clock.day):
		var place: String = str(Outposts.OUTPOSTS[id]["place"])
		var items: PackedStringArray = outposts.collect(place)
		if items.is_empty():
			continue
		deliveries.deliver_items(items, {"sender": str(Outposts.OUTPOSTS[id]["keeper_key"])})
		feedback_toast.show_message(tr("ui.outpost.delivered").format({"count": items.size(),
			"keeper": tr(str(Outposts.OUTPOSTS[id]["keeper_key"])), "name": tr(Outposts.get_name_key(id))}))


## Evening: what the outposts earned on the spot goes into the day's books.
func _outposts_evening() -> void:
	var income: Dictionary = outposts.evening()
	var total: int = 0
	for id: String in income:
		total += int(income[id])
	if total <= 0:
		return
	_wallet.credit(total, _wallet.next_transaction_id("outpost"), "ui.ledger.outpost")
	feedback_toast.show_message(tr("ui.outpost.evening").format({"credits": total}))


# --- The walkable gravel pit (docs/quarry.md, Phase 6 T7) -------------------------

## Where the player stands in the yard after the drive home (the pickup's door).
const QUARRY_HOME_AT := Vector3(11.4, 0.0, 4.4)
var quarry := Quarry.new()
var quarry_site: QuarrySite
## E at the pickup in the yard: drive to the gravel pit yourself.
var _quarry_drive: QuarrySpot
var _travel_fade: ColorRect
var _travel_label: Label
var _travel_tween: Tween


func _setup_quarry() -> void:
	if quarry.inside:
		# Saved in the pit: the player starts in the yard; what lay in the pit comes home.
		_bring_quarry_items_home()
		quarry.inside = false
	_sync_quarry_drive()


## The spot on the yard pickup, once the pickup is there.
func _sync_quarry_drive() -> void:
	if _quarry_drive != null or pickup == null:
		return
	_quarry_drive = QuarrySpot.new()
	_quarry_drive.name = "QuarryDrive"
	_quarry_drive.object_id = "quarry_drive"
	_quarry_drive.name_key = "ui.quarry.pickup"
	_quarry_drive.collision_layer = 4
	_quarry_drive.collision_mask = 0
	_quarry_drive.player = player
	_quarry_drive.reach_half = Vector3(1.2, 0.0, 2.5)
	_quarry_drive.highlight_radius = 1.2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 1.6, 4.8)
	shape.shape = box
	shape.position = Vector3(0, 0.8, 0)
	_quarry_drive.add_child(shape)
	_quarry_drive.available = func() -> bool:
		return region.is_known("quarry") and pickup != null and pickup.visible and not region.has_trip()
	_quarry_drive.action = func() -> String: return "ui.action.quarry_drive"
	_quarry_drive.hold = func() -> float: return 0.6
	_quarry_drive.detail = func(_context: InteractionContext) -> String:
		return tr("ui.quarry.drive_detail").format({"minutes": int(Quarry.DRIVE_MINUTES)})
	_quarry_drive.requirements = func(_context: InteractionContext) -> Dictionary:
		var reason: String = Quarry.check_trip(region.is_known("quarry"), owns_pickup(), region.has_trip(),
			clock.minute / 60.0)
		return {"ok": reason.is_empty(), "message_key": reason,
			"message_args": {"hour": int(Quarry.LAST_DEPARTURE_HOUR)}}
	_quarry_drive.act = func(_context: InteractionContext) -> Dictionary:
		return drive_to_quarry()
	_quarry_drive.inspect = func() -> String: return tr("ui.quarry.drive_description")
	add_child(_quarry_drive)
	_quarry_drive.global_position = PICKUP_AT


func _ensure_quarry_site() -> void:
	if quarry_site != null:
		return
	quarry_site = QuarrySite.new()
	quarry_site.name = "QuarrySite"
	quarry_site.quarry = quarry
	quarry_site.player = player
	quarry_site.day_provider = func() -> int: return clock.day
	quarry_site.kalle_present = func() -> bool: return outposts.is_owned("pit")
	quarry_site.kalle_stock = func() -> int: return outposts.get_stock("pit").size()
	quarry_site.heap_searched.connect(func(_heap: String, items: PackedStringArray, at: Vector3) -> void:
		_drop_in_quarry(items, at)
		_dust(at, 10, 0.3)
		_sound("rummage", -6.0)
		_check_weekly())
	quarry_site.part_taken.connect(func(machine: String, _part: String, items: PackedStringArray, at: Vector3) -> void:
		_drop_in_quarry(items, at)
		_dust(at + Vector3(0, 0.6, 0), 16, 0.4)
		if fx != null:
			fx.sparks(at + Vector3(0, 1.0, 0))
		_sound("thud", -4.0)
		if quarry.is_stripped(machine):
			feedback_toast.show_message(tr("ui.quarry.machine_done").format({"name": tr("quarry.%s.name" % machine)}))
			if quarry.parts_left_total() == 0:
				take_photo("quarry", at + Vector3(0, 0.8, 0), 1.5)
		_check_weekly())
	quarry_site.kalle_asked.connect(_talk_to_kalle)
	quarry_site.home_requested.connect(func() -> void: drive_home_from_quarry())
	add_child(quarry_site)
	for spot: QuarrySpot in quarry_site.heaps.values() + quarry_site.machines.values():
		_objects[spot.object_id] = spot


## Drives out with the pickup (fade), the clock moves on by the drive.
func drive_to_quarry() -> Dictionary:
	var reason: String = Quarry.check_trip(region.is_known("quarry"), owns_pickup(), region.has_trip(),
		clock.minute / 60.0)
	if not reason.is_empty():
		return Interactable.make_result(false, reason, {"hour": int(Quarry.LAST_DEPARTURE_HOUR)})
	_ensure_quarry_site()
	clock.skip(Quarry.DRIVE_MINUTES)
	quarry.inside = true
	quarry.visits += 1
	quarry_site.refresh()
	if pickup != null:
		pickup.visible = false
		(pickup as StaticBody3D).collision_layer = 0
	_move_player_to(quarry_site.at(QuarrySite.ARRIVE_AT), PI)
	_travel_fade_in(tr("ui.quarry.arrived"))
	_sound("van_horn", -10.0)
	feedback_toast.show_message(tr("ui.quarry.arrived_toast" if quarry.visits > 1 else "ui.quarry.first_visit"), true)
	_goal_note("places", 1, "quarry")
	if story_director != null:
		story_director.refresh_notes()
	return Interactable.make_result(true, "")


## Back to the yard: everything lying in the pit goes onto the pallet.
func drive_home_from_quarry(closing: bool = false) -> Dictionary:
	if not quarry.inside:
		return Interactable.make_result(false, "")
	var loaded: PackedStringArray = _bring_quarry_items_home()
	quarry.inside = false
	clock.skip(Quarry.DRIVE_MINUTES)
	_park_pickup()
	_move_player_to(QUARRY_HOME_AT, 0.0)
	_travel_fade_in(tr("ui.quarry.home"))
	_sound("van_horn", -8.0)
	var key: String = "ui.quarry.closing" if closing else ("ui.quarry.back" if not loaded.is_empty() \
		else "ui.quarry.back_empty")
	feedback_toast.show_message(tr(key).format({"count": loaded.size()}), true)
	if story_director != null:
		story_director.refresh_notes()
	return Interactable.make_result(true, "")


## Items lying in the pit go to the delivery pallet; returns their ids.
func _bring_quarry_items_home() -> PackedStringArray:
	var loaded := PackedStringArray()
	for target: Variant in _objects.values():
		var item: ScrapItem = target as ScrapItem
		if item == null or not is_instance_valid(item) or item.get_state() != ScrapItem.State.IN_WORLD:
			continue
		if not QuarrySite.contains(item.global_position):
			continue
		loaded.append(item.get_item_id())
		item.set_state(ScrapItem.State.PROCESSED)
	if deliveries != null and not loaded.is_empty():
		deliveries.deliver_items(loaded, {"region": "quarry"})
	return loaded


## Lays found pieces on the pit floor around `at`.
func _drop_in_quarry(items: PackedStringArray, at: Vector3) -> void:
	if yard_stashes == null:
		return
	for index: int in items.size():
		var angle: float = index * 2.1 + 0.4
		var spot: Vector3 = at + Vector3(cos(angle), 0.0, sin(angle)) * (0.5 + 0.25 * index)
		spot.y = QuarrySite.ORIGIN.y + 0.05
		yard_stashes.spawn_found(items[index], spot)


## Kalle hands over the pit outpost's stock (it comes home with the pickup).
func _talk_to_kalle() -> void:
	var items: PackedStringArray = outposts.collect("quarry")
	if items.is_empty():
		feedback_toast.show_message(tr("quarry.kalle.nothing"))
		return
	_drop_in_quarry(items, quarry_site.at(QuarrySite.KALLE_AT + Vector3(0.6, 0.0, 1.4)))
	feedback_toast.show_message(tr("quarry.kalle.stock").format({"count": items.size()}))
	_sound("clink", -6.0)
	quarry_site.refresh()


func _move_player_to(spot: Vector3, facing: float) -> void:
	player.global_position = spot + Vector3(0.0, 0.1, 0.0)
	player.velocity = Vector3.ZERO
	var visual: Node3D = player.get_node_or_null("VisualRoot") as Node3D
	if visual != null:
		visual.rotation.y = facing
	player.reset_physics_interpolation()
	camera_rig.set_follow_target(player.get_node("CameraAnchor"))


## Black screen with a line, then fading back in (the drive itself).
func _travel_fade_in(text: String) -> void:
	if _travel_fade == null:
		var layer: Node = economy_hud.get_parent() if economy_hud != null else self
		_travel_fade = ColorRect.new()
		_travel_fade.name = "TravelFade"
		_travel_fade.color = Color(0.06, 0.05, 0.04)
		_travel_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_travel_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_travel_fade)
		_travel_label = Label.new()
		_travel_label.set_anchors_preset(Control.PRESET_CENTER)
		_travel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_travel_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_travel_label.grow_vertical = Control.GROW_DIRECTION_BOTH
		_travel_label.add_theme_font_size_override("font_size", 30)
		_travel_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
		_travel_fade.add_child(_travel_label)
	_travel_label.text = text
	_travel_fade.visible = true
	_travel_fade.modulate.a = 1.0
	if _travel_tween != null:
		_travel_tween.kill()
	_travel_tween = create_tween()
	_travel_tween.tween_interval(0.9)
	_travel_tween.tween_property(_travel_fade, "modulate:a", 0.0, 0.8)
	_travel_tween.tween_callback(func() -> void: _travel_fade.visible = false)


## Each frame: the pit closes in the evening.
func _update_quarry() -> void:
	if quarry.inside and clock.minute >= Quarry.CLOSING_HOUR * 60.0:
		drive_home_from_quarry(true)


func get_quarry_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if quarry.inside:
		lines.append(tr("ui.quarry.note_inside").format({"heaps": quarry.count_ready_heaps(clock.day),
			"parts": quarry.parts_left_total()}))
	elif region.is_known("quarry") and owns_pickup() and quarry.visits == 0:
		lines.append(tr("ui.quarry.note_first"))
	return lines


# --- Community projects in the region (docs/region.md, Etappe 2) -----------------

var projects := RegionProjects.new()


func _setup_projects() -> void:
	_sync_improved_places()
	_restore_project_orders()


func _sync_improved_places() -> void:
	region.improved = {}
	for place: String in RegionProjects.PROJECTS:
		if projects.is_done(place):
			region.improved[place] = true


## "4× Copper wire, 1× Brass figure" for an order.
func _order_targets_text(order_id: String) -> String:
	var definition: OrderDefinition = yard_orders.table.get_definition(order_id) if yard_orders != null \
			and yard_orders.table != null else null
	if definition == null:
		return order_id
	var parts: PackedStringArray = []
	var targets: Dictionary = definition.get_target_counts()
	for item_id: String in targets:
		var item: ItemDefinition = item_catalog.get_definition(item_id)
		parts.append("%d× %s" % [int(targets[item_id]), tr(item.name_key) if item != null else item_id])
	return ", ".join(parts)


## A running stage's order belongs among the active orders (repairs a save).
func _restore_project_orders() -> void:
	if yard_orders == null:
		return
	for order_id: String in projects.open_orders():
		if not yard_orders.is_active(order_id) and yard_orders.get_completion_count(order_id) == 0:
			yard_orders.add_story_order(order_id)


func get_project_title(place: String) -> String:
	return tr("project.%s.title" % place)


## Starts the next stage of a place's project: pays the contribution and puts
## its order (if any) on the board.
func start_project(place: String) -> Dictionary:
	var reason: String = projects.check_start(place, region.is_known(place))
	if not reason.is_empty():
		return Interactable.make_result(false, reason)
	var entry: Dictionary = projects.current(place)
	var credits: int = int(entry["credits"])
	if not _wallet.can_afford(credits):
		return Interactable.make_result(false, "ui.project.cannot_afford", {"credits": credits})
	if credits > 0:
		_wallet.debit(credits, _wallet.next_transaction_id("project"), "ui.ledger.project")
	projects.start(place)
	var order_id: String = str(entry["order"])
	if not order_id.is_empty() and yard_orders != null:
		yard_orders.add_story_order(order_id)
	if story_director != null:
		story_director.refresh_notes()
	return Interactable.make_result(true, "ui.project.started", {"project": get_project_title(place),
		"n": projects.get_stage(place) + 1})


## Closes the running stage of `place` when everything it asks for is there.
func _check_project(place: String) -> bool:
	var order_done := func(order_id: String) -> bool:
		return yard_orders != null and yard_orders.get_completion_count(order_id) > 0
	if not projects.stage_complete(place, order_done):
		return false
	var number: int = projects.get_stage(place) + 1
	var finished: bool = projects.finish_stage(place)
	feedback_toast.show_message(tr("ui.project.stage_done").format({"project": get_project_title(place), "n": number}),
		true)
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		feedback_toast.show_message(tr("project.%s.%d.done" % [place, number]), true))
	_sound("jingle")
	if finished:
		_project_finished(place)
	if story_director != null:
		story_director.refresh_notes()
	return true


func _project_finished(place: String) -> void:
	_story.set_flag(RegionProjects.get_flag(place))
	_sync_projects_flag()
	_sync_improved_places()
	neighbors.add_news("project", clock.day)
	take_photo("project_" + place, pickup.global_position if pickup != null else PICKUP_AT, 4.0)
	_check_rail_offer()


## Weekly loads from the places whose project is done (Monday Kowalski, ...).
func _project_suppliers() -> void:
	if deliveries == null:
		return
	for place: String in RegionProjects.PROJECTS:
		var supplier: Dictionary = RegionProjects.PROJECTS[place]["supplier"]
		if supplier.is_empty() or not projects.is_done(place) or str(supplier["weekday"]) != clock.get_weekday():
			continue
		deliveries.deliver_items(PackedStringArray(supplier["items"]), {"sender": "region.%s.supplier" % place,
			"note": str(supplier["note"])})


## Notes: what the running stages still need.
func get_project_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	for place: String in projects.active:
		lines.append(tr("ui.project.note").format({"place": tr(Region.get_name_key(place)),
			"stage": tr("project.%s.%d" % [place, projects.get_stage(place) + 1])}))
	return lines


# --- Rail siding (docs/region.md, Etappe 3) ----------------------------------------

const RAIL_TRACK_MODEL := "res://assets/models/rail_track.glb"
const RAIL_BUFFER_MODEL := "res://assets/models/buffer_stop.glb"
const RAIL_WAGON_MODEL := "res://assets/models/freight_wagon.glb"
const RAIL_RAMP_MODEL := "res://assets/models/rail_ramp.glb"
const RAIL_ITEM_SCENE := "res://scenes/interaction/ScrapItem.tscn"
## The track runs outside the north fence along X; the ramp stands inside it.
const RAIL_Z := -38.6
const RAIL_FROM_X := -78.0
const RAIL_TO_X := 30.0
const RAIL_BUFFER_X := 32.0
const RAIL_RAMP_AT := Vector3(24.0, 0.0, -34.5)
## Where the wagon stops (beside the ramp) and where it comes from / goes to.
const RAIL_WAGON_STOP_X := 24.0
const RAIL_WAGON_AWAY_X := -80.0
const RAIL_WAGON_SPEED := 9.0
## Fence panels opened as the loading gap; scenery that stands on the track.
const RAIL_GAP_PANELS: PackedStringArray = ["LevelGeometry/Boundaries/FenceNorth/Panel5",
	"LevelGeometry/Boundaries/FenceNorth/Panel6"]
## The junk on the old railway bed (tools/make_scenery.py keeps the bed free otherwise).
const RAIL_CLEARED_SCENERY: PackedStringArray = ["OutsideScenery/RailBed"]

var rail := RailSiding.new()
var rail_ramp: RailRamp
var rail_controls: RailRampControls
var _rail_props: Node3D
var _rail_wagon: Node3D
## Target X of the wagon's slide; NAN while it stands still.
var _rail_wagon_target: float = NAN


func owns_rail_siding() -> bool:
	return _upgrades != null and _upgrades.is_owned(RailSiding.WARE)


## Called in _ready right after the placed objects, so the ramp's bales exist
## before the world object states are applied.
func _setup_rail(saved: Variant) -> void:
	var state: Dictionary = saved if typeof(saved) == TYPE_DICTIONARY else {}
	rail.apply_save_state(state)
	if owns_rail_siding() and not rail.is_built():
		rail.build(clock.day)
	_build_rail_siding()
	if rail_ramp != null:
		var ramp_state: Variant = state.get("ramp", {})
		rail_ramp.apply_placed_state(ramp_state if typeof(ramp_state) == TYPE_DICTIONARY else {})
	_upgrades.upgrade_purchased.connect(func(definition: UpgradeDefinition) -> void:
		if definition.id == RailSiding.WARE:
			_open_rail_siding())


## Story flags and level are known after _setup_story: offer the siding if due.
func _check_rail_offer() -> void:
	if _story == null or _story.has_flag(RailSiding.OFFER_FLAG) or owns_rail_siding():
		return
	if not RailSiding.may_offer(_story.has_flag):
		return
	_story.set_flag(RailSiding.OFFER_FLAG)
	if feedback_toast != null and not _restoring:
		feedback_toast.show_message(tr("ui.rail.offered"), true)


func _open_rail_siding() -> void:
	rail.build(clock.day)
	_build_rail_siding()
	_after_layout_change()
	feedback_toast.show_message(tr("ui.rail.opened"), true)
	_sound("thud", -2.0)
	for index: int in 5:
		_dust(Vector3(RAIL_RAMP_AT.x - 4.0 + index * 2.0, 0.0, RAIL_Z), 8, 0.3)


## Track, buffer stop, ramp and wagon; idempotent.
func _build_rail_siding() -> void:
	if _rail_props != null or not owns_rail_siding():
		return
	_rail_props = Node3D.new()
	_rail_props.name = "RailSiding"
	add_child(_rail_props)
	var x: float = RAIL_FROM_X
	while x <= RAIL_TO_X:
		_rail_model(RAIL_TRACK_MODEL, Vector3(x, 0.0, RAIL_Z), _rail_props)
		x += 4.0
	_rail_model(RAIL_BUFFER_MODEL, Vector3(RAIL_BUFFER_X, 0.0, RAIL_Z), _rail_props)
	for path: String in RAIL_GAP_PANELS + RAIL_CLEARED_SCENERY:
		var node: Node3D = get_node_or_null(path) as Node3D
		if node != null:
			node.visible = false
	_rail_wagon = _rail_model(RAIL_WAGON_MODEL, Vector3(RAIL_WAGON_AWAY_X, 0.0, RAIL_Z), _rail_props)
	if _rail_wagon != null:
		_rail_wagon.name = "FreightWagon"
		_rail_wagon.visible = rail.wagon_here
		if rail.wagon_here:
			_rail_wagon.position.x = RAIL_WAGON_STOP_X
	# The ramp: a bale pallet built in code with a sign post to talk to.
	rail_ramp = RailRamp.new()
	rail_ramp.name = "RailRamp"
	rail_ramp.item_catalog = item_catalog
	rail_ramp.item_scene = load(RAIL_ITEM_SCENE) as PackedScene
	rail_ramp.basket = _inventory
	add_child(rail_ramp)
	rail_ramp.global_position = RAIL_RAMP_AT
	_rail_model(RAIL_RAMP_MODEL, Vector3.ZERO, rail_ramp)
	_setup_bale_pallet(rail_ramp, RailRamp.RAMP_PREFIX)
	rail_controls = RailRampControls.new()
	rail_controls.name = "Controls"
	rail_controls.object_id = "rail_ramp_controls"
	rail_controls.name_key = "yard.rail_ramp"
	rail_controls.description_key = "upgrade.rail_siding.description"
	rail_controls.highlight_radius = 1.0
	rail_controls.collision_layer = 4
	rail_controls.collision_mask = 0
	rail_controls.ramp = rail_ramp
	rail_controls.status_provider = get_rail_status
	rail_controls.price_factor_provider = curiosities.get_rail_price_factor
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.0, 1.0, 2.6)
	shape.shape = box
	shape.position = Vector3(0, 0.5, 0)
	rail_controls.add_child(shape)
	rail_ramp.add_child(rail_controls)


func _rail_model(path: String, at: Vector3, parent: Node3D) -> Node3D:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return null
	var model: Node3D = scene.instantiate() as Node3D
	parent.add_child(model)
	model.position = at
	return model


## Morning: a wagon left over from yesterday goes, today's wagon comes.
func _rail_morning() -> void:
	if not rail.is_built():
		return
	if rail.should_leave(clock.day, clock.minute):
		_rail_wagon_leaves()
	var cargo: Array = rail.arrive(clock.day)
	if cargo.is_empty():
		return
	var curio: String = _roll_curiosity("rail")
	if not curio.is_empty():
		cargo.append(curio)
	var worn: String = _roll_restoration("rail")
	if not worn.is_empty():
		cargo.append(worn)
	if _rail_wagon != null:
		_rail_wagon.visible = true
		_rail_wagon.position.x = RAIL_WAGON_AWAY_X
		_rail_wagon_target = RAIL_WAGON_STOP_X
	var index: int = 0
	for item_id: Variant in cargo:
		if yard_stashes == null:
			break
		var at: Vector3 = RAIL_RAMP_AT + Vector3(-3.6 + (index % 7) * 1.2, 0.1, 2.2 + (index / 7) * 1.0)
		yard_stashes.spawn_found(str(item_id), at)
		index += 1
	_dust(RAIL_RAMP_AT + Vector3(0, 0, 2.6), 14, 0.4)
	_sound("van_horn", -8.0)
	feedback_toast.show_message(tr("ui.rail.arrived").format({"count": cargo.size()}), true)
	if rail.wagons == 1:
		take_photo("rail", RAIL_RAMP_AT + Vector3(0, 0, 1.0), 6.0)


## 18:00: the wagon takes the bales on the ramp and leaves.
func _rail_wagon_leaves() -> void:
	var bales: Array = rail_ramp.load_wagon() if rail_ramp != null else []
	var result: Dictionary = rail.depart(bales, yard_orders, _wallet, item_catalog, curiosities.get_rail_price_factor())
	if _rail_wagon != null:
		_rail_wagon_target = RAIL_WAGON_AWAY_X
	if bales.is_empty():
		feedback_toast.show_message(tr("ui.rail.departed_empty"))
		return
	_note_sold(bales.size())
	_goal_note("rail_bales", bales.size())
	_sound("van_horn", -8.0)
	_sound("kaching", -6.0)
	var line: String = tr("ui.rail.departed").format({"count": bales.size(), "sale": result["sale"]})
	for order_id: Variant in result.get("orders", []):
		var definition: OrderDefinition = yard_orders.table.get_definition(str(order_id))
		if definition != null:
			line += "\n" + tr("ui.dock.order_done").format({"title": tr(definition.title_key),
				"reward": definition.reward_credits})
	feedback_toast.show_message(line, true)


func _update_rail(delta: float) -> void:
	if not rail.is_built():
		return
	if rail.should_leave(clock.day, clock.minute):
		_rail_wagon_leaves()
	if _rail_wagon == null or is_nan(_rail_wagon_target):
		return
	var step: float = RAIL_WAGON_SPEED * delta
	var gap: float = _rail_wagon_target - _rail_wagon.position.x
	# Slows down on the last metres before the ramp.
	if _rail_wagon_target == RAIL_WAGON_STOP_X:
		step *= clampf(absf(gap) / 6.0, 0.15, 1.0)
	if absf(gap) <= step:
		_rail_wagon.position.x = _rail_wagon_target
		_rail_wagon.visible = _rail_wagon_target == RAIL_WAGON_STOP_X
		_rail_wagon_target = NAN
	else:
		_rail_wagon.position.x += signf(gap) * step


## One line for the ramp's prompt.
func get_rail_status() -> String:
	if rail.wagon_here:
		return tr("ui.rail.status.here")
	var next: int = rail.get_next_wagon_day(clock.day + 1)
	if next == clock.day + 1:
		return tr("ui.rail.status.tomorrow")
	return tr("ui.rail.status.next").format({"day": next})


func get_rail_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if rail.wagon_here and rail_ramp != null:
		lines.append(tr("ui.rail.note.here").format({"bales": rail_ramp.get_bale_count(),
			"capacity": rail_ramp.capacity}))
	elif _story != null and _story.has_flag(RailSiding.OFFER_FLAG) and not owns_rail_siding():
		lines.append(tr("ui.rail.note.offer"))
	return lines


func _rail_save_state() -> Dictionary:
	var state: Dictionary = rail.get_save_state()
	if rail_ramp != null:
		state["ramp"] = rail_ramp.get_placed_state()
	return state


# --- Walt's curiosity cabinet (docs/curiosities.md, Phase 5 Etappe 1) -------------

const CABINET_MODEL := "res://assets/models/curiosity_cabinet.glb"
## In front of the shed, between its door and the workbench.
const CABINET_AT := Vector3(8.55, 0.0, -14.66)
## The cabinet is a yard fixture: movable in build mode like the workbench.
const CABINET_UID := "yard_curiosity_cabinet"

var curiosities := Curiosities.new()
var cabinet: CuriosityCabinet


func _setup_curiosities(saved: Variant) -> void:
	curiosities.apply_save_state(saved if typeof(saved) == TYPE_DICTIONARY else {})
	curiosities.set_completed.connect(_on_cabinet_set_done)
	cabinet = CuriosityCabinet.new()
	cabinet.name = "CuriosityCabinet"
	cabinet.object_id = "curiosity_cabinet"
	cabinet.name_key = "yard.curiosity_cabinet"
	cabinet.highlight_radius = 0.9
	cabinet.collision_layer = 4
	cabinet.collision_mask = 0
	cabinet.curiosities = curiosities
	cabinet.catalog = item_catalog
	cabinet.objects = _objects
	cabinet.source_lock = get_curiosity_source_lock
	cabinet.present_provider = _curiosities_present
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 2.0, 0.9)
	shape.shape = box
	shape.position = Vector3(0, 1.0, 0.2)
	cabinet.add_child(shape)
	var model: PackedScene = load(CABINET_MODEL) as PackedScene
	if model != null:
		cabinet.add_child(model.instantiate())
	var solid := StaticBody3D.new()
	solid.name = "Solid"
	solid.collision_layer = 1
	solid.collision_mask = 0
	var solid_shape := CollisionShape3D.new()
	var solid_box := BoxShape3D.new()
	solid_box.size = Vector3(1.36, 2.0, 0.55)
	solid_shape.shape = solid_box
	solid_shape.position = Vector3(0, 1.0, 0)
	solid.add_child(solid_shape)
	cabinet.add_child(solid)
	add_child(cabinet)
	cabinet.global_position = CABINET_AT
	if placed != null:
		placed.adopt(cabinet, CABINET_UID, "yard.curiosity_cabinet", true, Vector2i(3, 2))
		_fixtures[CABINET_UID] = cabinet
		if _saved_yard.has(CABINET_UID):
			placed.apply_yard_state({CABINET_UID: _saved_yard[CABINET_UID]})
		_after_layout_change()
	cabinet.refresh()
	cabinet.displayed.connect(_on_cabinet_displayed)
	_apply_cabinet_bonuses()


## The bonuses of full collections (lazy ones read `curiosities` directly).
func _apply_cabinet_bonuses() -> void:
	region.extra_count = curiosities.get_extra_cargo()
	if scrappy != null and scrappy.life != null:
		scrappy.life.cap_bonus = curiosities.get_cap_bonus()


## Rare finds that exist right now (yard, basket, storage), so none comes twice.
func _curiosities_present() -> PackedStringArray:
	var present: PackedStringArray = []
	for target: Variant in _objects.values():
		var item: ScrapItem = target as ScrapItem
		if item == null or not is_instance_valid(item) or not Curiosities.is_curiosity(item.get_item_id()):
			continue
		if item.get_state() in [ScrapItem.State.SOLD, ScrapItem.State.PROCESSED]:
			continue
		present.append(item.get_item_id())
	return present


## What a source of rare finds still needs before it brings any ("" = open now).
func get_curiosity_source_lock(source: String) -> String:
	match source:
		"dig":
			return "" if scrappy != null and scrappy.build != null and scrappy.build.has_dig() else "cabinet.need.dig"
		"wreck":
			return "" if placed != null and not placed.get_nodes_of("wreck_bay").is_empty() else "cabinet.need.wreck"
		"rail":
			return "" if rail != null and rail.is_built() else "cabinet.need.rail"
	if source.begins_with("trip_"):
		return "" if region != null and region.is_known(source.trim_prefix("trip_")) else "cabinet.need.trip"
	return ""


## A try at a source; returns the find's id or "".
func _roll_curiosity(source: String) -> String:
	return curiosities.roll(source, _curiosities_present())


## A try at a source that drops the find right here.
func _maybe_spawn_curiosity(source: String, at: Vector3) -> ScrapItem:
	if yard_stashes == null:
		return null
	var item_id: String = _roll_curiosity(source)
	if item_id.is_empty():
		return null
	var item: ScrapItem = yard_stashes.spawn_found(item_id, at)
	if item != null:
		_dust(at, 10, 0.2)
		_sound("bell", -10.0)
		feedback_toast.show_message(tr("ui.cabinet.found").format({"item": item.get_display_name()}), true)
	return item


func _on_cabinet_displayed(item_ids: PackedStringArray) -> void:
	_sound("bell", -6.0)
	_dust(cabinet.global_position + cabinet.global_basis.z * 0.5 + Vector3(0, 0.8, 0), 8, 0.15)
	if story_director != null:
		story_director.say_event("cabinet")
		story_director.refresh_notes()


func _on_cabinet_set_done(set_id: String) -> void:
	_apply_cabinet_bonuses()
	if feedback_toast != null and not _restoring:
		feedback_toast.show_message(tr("ui.cabinet.set_done").format({"set": tr("cabinet.set.%s" % set_id),
			"bonus": tr("cabinet.bonus.%s" % set_id)}), true)
	if scrappy != null and scrappy.is_active() and scrappy.days != null:
		scrappy.days.dance()
	if story_director != null:
		story_director.say_event("cabinet_set", true)
		story_director.remember("cabinet", "personal")
	take_photo("cabinet_full" if curiosities.is_complete() else "cabinet_set",
		cabinet.global_position + cabinet.global_basis.z * 1.4 + Vector3(0, 0.6, 0), 1.6)


## Gifts for Scrappy: rare finds the cabinet still misses stay in the basket.
func _may_gift(item_id: String) -> bool:
	return not Curiosities.is_curiosity(item_id) or curiosities.displayed.has(item_id)


func get_cabinet_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if _inventory == null:
		return lines
	for entry: Dictionary in _inventory.get_entries():
		var item_id: String = str(entry["item_id"])
		if Curiosities.is_curiosity(item_id) and not curiosities.displayed.has(item_id):
			lines.append(tr("ui.cabinet.note").format({"item": tr("item.%s.name" % item_id)}))
			break
	return lines


# --- Restoring rare finds (docs/restoration.md, Phase 6 T6) -------------------------

const STAND_MODEL := "res://assets/models/restoration_stand.glb"
## East of the workbench, against the back fence; the front faces the yard.
const STAND_AT := Vector3(15.0, 0.0, -15.0)
## A yard fixture like the cabinet: movable in build mode.
const STAND_UID := "yard_restoration_stand"

var restorations := Restorations.new()
var restoration_stand: RestorationStand
var restoration_panel: RestorationPanel


func _setup_restorations(saved: Variant) -> void:
	restorations.apply_save_state(saved if typeof(saved) == TYPE_DICTIONARY else {})
	var stand := RestorationStand.new()
	stand.name = "RestorationStand"
	stand.object_id = "restoration_stand"
	stand.name_key = "yard.restoration_stand"
	stand.highlight_radius = 1.3
	stand.collision_layer = 4
	stand.collision_mask = 0
	stand.restorations = restorations
	stand.objects = _objects
	stand.source_lock = get_curiosity_source_lock
	stand.gate = _restoration_gate
	stand.present_provider = _restorations_present
	stand.price_factor = func() -> float: return market.get_factor("collectibles")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 1.6, 1.5)
	shape.shape = box
	shape.position = Vector3(0, 0.8, 0.15)
	stand.add_child(shape)
	var model: PackedScene = load(STAND_MODEL) as PackedScene
	if model != null:
		stand.add_child(model.instantiate())
	var solid := StaticBody3D.new()
	solid.name = "Solid"
	solid.collision_layer = 1
	solid.collision_mask = 0
	var solid_shape := CollisionShape3D.new()
	var solid_box := BoxShape3D.new()
	solid_box.size = Vector3(2.9, 1.0, 1.1)
	solid_shape.shape = solid_box
	solid_shape.position = Vector3(0, 0.5, 0)
	solid.add_child(solid_shape)
	stand.add_child(solid)
	var point := Marker3D.new()
	point.name = "InteractionPoint"
	point.position = Vector3(-0.2, 0.0, 0.8)
	stand.add_child(point)
	add_child(stand)
	stand.global_position = STAND_AT
	restoration_stand = stand
	if placed != null:
		placed.adopt(stand, STAND_UID, "yard.restoration_stand", true, Vector2i(6, 3))
		_fixtures[STAND_UID] = stand
		if _saved_yard.has(STAND_UID):
			placed.apply_yard_state({STAND_UID: _saved_yard[STAND_UID]})
		_after_layout_change()
	stand.bind_context(_context)
	stand.refresh()
	stand.piece_placed.connect(_on_restoration_placed)
	stand.step_done.connect(_on_restoration_step)
	restoration_panel = RestorationPanel.new()
	var hud: Node = get_node_or_null("HUD")
	(hud if hud != null else self).add_child(restoration_panel)
	restoration_panel.chosen.connect(_on_restoration_chosen)
	restoration_panel.closed.connect(_close_modal)


## Worn finds turn up once Scrappy is back on his feet ("" = now).
func _restoration_gate() -> String:
	return "" if _story != null and _story.has_flag(StoryDirector.FLAG_RESTORED) else "restore.need.scrappy"


## Pieces lying in the yard, basket or storage right now (one at a time).
func _restorations_present() -> PackedStringArray:
	var present: PackedStringArray = []
	for target: Variant in _objects.values():
		var item: ScrapItem = target as ScrapItem
		if item == null or not is_instance_valid(item):
			continue
		var piece: String = Restorations.piece_of_item(item.get_item_id())
		if piece.is_empty() or item.get_state() in [ScrapItem.State.SOLD, ScrapItem.State.PROCESSED]:
			continue
		present.append(piece)
	return present


## A try at a source for a worn find; returns its item id or "".
func _roll_restoration(source: String) -> String:
	if not _restoration_gate().is_empty():
		return ""
	var item_id: String = restorations.roll(source, _restorations_present())
	if item_id.is_empty():
		return ""
	if feedback_toast != null:
		feedback_toast.show_message(tr("ui.restore.found").format({"item": tr("item.%s.name" % item_id)}), true)
	if story_director != null:
		story_director.say_event("restore_found")
	return item_id


## A try that drops the worn find right here.
func _maybe_spawn_restoration(source: String, at: Vector3) -> ScrapItem:
	if yard_stashes == null:
		return null
	var item_id: String = _roll_restoration(source)
	if item_id.is_empty():
		return null
	var item: ScrapItem = yard_stashes.spawn_found(item_id, at)
	if item != null:
		_dust(at, 12, 0.3)
		_sound("bell", -10.0)
	return item


func _on_restoration_placed(_piece: String) -> void:
	_sound("thud", -6.0)
	_dust(restoration_stand.global_position + Vector3(0, 0.4, 0.3), 10, 0.25)
	if story_director != null:
		story_director.refresh_notes()


func _on_restoration_step(_piece: String, finished: bool) -> void:
	var at: Vector3 = restoration_stand.global_position + Vector3(0, 0.7, 0.3)
	_dust(at, 8, 0.2)
	_sound("clink", -6.0)
	if fx != null:
		fx.flecks(at, 6)
	if finished:
		_sound("bell", -4.0)
		if fx != null:
			fx.sparks(at, 18)
		if scrappy != null and scrappy.is_active() and scrappy.days != null:
			scrappy.days.dance()
		if story_director != null:
			story_director.say_event("restored", true)
		take_photo("restored", at, 1.6)
	if story_director != null:
		story_director.refresh_notes()


## Keep the finished piece for the yard (storage) or sell it to a collector.
func _on_restoration_chosen(choice: String) -> void:
	if restoration_stand == null or not restorations.is_finished():
		return
	var piece: String = restorations.stand_piece
	var name_text: String = restoration_stand.piece_name(piece)
	var at: Vector3 = restoration_stand.global_position + Vector3(0, 0.8, 0.3)
	if choice == Restorations.CHOICE_SOLD:
		var value: int = restoration_stand.get_value(piece)
		if _wallet.credit(value, _wallet.next_transaction_id("restore"), "ui.ledger.restore_sale") != Wallet.Result.OK:
			return
		restoration_stand.take_off(choice)
		_sound("kaching")
		if fx != null:
			fx.coins(at, 6 + value / 40)
		feedback_toast.show_message(tr("ui.restore.sold").format({"piece": name_text, "value": value}), true)
	elif choice == Restorations.CHOICE_KEPT:
		restoration_stand.take_off(choice)
		if placed != null:
			placed.grant(Restorations.decor_of(piece))
		_sound("bell", -6.0)
		feedback_toast.show_message(tr("ui.restore.kept").format({"piece": name_text}), true)
	else:
		return
	_dust(at, 10, 0.2)
	if story_director != null:
		story_director.refresh_notes()


## A note while a worn find waits in the basket or on the stand.
func get_restoration_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if restoration_stand == null:
		return lines
	if restorations.has_piece():
		var piece: String = restorations.stand_piece
		if restorations.is_finished():
			lines.append(tr("ui.restore.note_finished").format({"piece": restoration_stand.piece_name(piece)}))
		else:
			lines.append(tr("ui.restore.note_step").format({"piece": restoration_stand.piece_name(piece),
				"step": tr(str(restorations.get_step()["key"])),
				"needs": restoration_stand.needs_text(restorations.get_step(), _context, false)}))
		return lines
	if _inventory == null:
		return lines
	for entry: Dictionary in _inventory.get_entries():
		var piece: String = Restorations.piece_of_item(str(entry["item_id"]))
		if not piece.is_empty() and not restorations.is_done(piece):
			lines.append(tr("ui.restore.note_bring").format({"piece": restoration_stand.piece_name(piece)}))
			break
	return lines


# --- Scrappy's photo album (docs/photo-album.md) ----------------------------------

var album := PhotoAlbum.new()
var album_panel: PhotoAlbumPanel
## moment -> Texture2D (loaded once).
var _album_textures: Dictionary = {}
var _photo_pending: Dictionary = {}


func _setup_album() -> void:
	album.clear_orphans()
	album_panel = PhotoAlbumPanel.new()
	album_panel.name = "PhotoAlbumPanel"
	var layer: Node = catalog_panel.get_parent() if catalog_panel != null else economy_hud.get_parent()
	layer.add_child(album_panel)
	album_panel.closed.connect(_close_modal)
	if economy_hud.has_signal("album_requested"):
		economy_hud.album_requested.connect(open_album)
	_refresh_album()


func _refresh_album() -> void:
	if economy_hud != null and economy_hud.has_method("set_album_visible"):
		economy_hud.set_album_visible(album.size() > 0)
	_sync_photo_walls()


func _sync_photo_walls() -> void:
	if placed == null:
		return
	var textures: Array = []
	for entry: Dictionary in album.entries:
		var moment: String = str(entry["moment"])
		# The wall at the charger is Scrappy's: his moments, not photo mode's.
		if PhotoAlbum.is_own(moment):
			continue
		if not _album_textures.has(moment):
			_album_textures[moment] = PhotoAlbum.load_texture(entry)
		textures.append(_album_textures[moment])
	for node: Node3D in placed.get_nodes_of("scrappy_charger"):
		var wall: PhotoWall = (node as ScrappyCharger).set_photos(textures)
		if not wall.album_requested.is_connected(open_album):
			wall.album_requested.connect(open_album)


func open_album(start: int = -1) -> void:
	if album.size() == 0 or album_panel == null or album_panel.visible:
		return
	_open_modal()
	_sound("page", -6.0)
	album_panel.open(album.entries, start)


## Scrappy takes a picture of a special moment (once per game). `subject` is
## what the photo is centred on; `delay` lets the moment unfold first.
func take_photo(moment: String, subject: Vector3, delay: float = 1.2) -> void:
	if album.has(moment) or _photo_pending.has(moment) or not PhotoAlbum.MOMENTS.has(moment):
		return
	# It's Scrappy's album: no photos before he is awake.
	if scrappy == null or not scrappy.is_active():
		return
	_photo_pending[moment] = true
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if not is_inside_tree():
		return
	var image: Image = await _snap(subject)
	_photo_pending.erase(moment)
	if album.add(moment, clock.day, image).is_empty():
		return
	_sound("shutter", -4.0)
	feedback_toast.show_message(tr("album.new_photo").format({"count": album.size()}))
	if story_director != null:
		story_director.say_event("photo")
	_refresh_album()


## Renders the yard around `subject` with a camera of its own (no HUD, works
## wherever the player is). Null without a renderer (headless tests).
func _snap(subject: Vector3) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var viewport := SubViewport.new()
	viewport.size = PhotoAlbum.SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.msaa_3d = Viewport.MSAA_4X
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9.0
	camera.far = 120.0
	camera.basis = Basis.from_euler(Vector3(deg_to_rad(-35.0), deg_to_rad(-45.0), 0.0))
	camera.position = subject + Vector3(0, 0.8, 0) + camera.basis.z * 40.0
	viewport.add_child(camera)
	add_child(viewport)
	camera.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	viewport.queue_free()
	return image


# --- Photo mode (docs/photo-mode.md) ------------------------------------------------

var photo_mode: PhotoMode


func _setup_photo_mode() -> void:
	photo_mode = PhotoMode.new()
	photo_mode.name = "PhotoMode"
	photo_mode.scene = self
	photo_mode.camera_rig = camera_rig
	add_child(photo_mode)
	if economy_hud.has_signal("photo_requested"):
		economy_hud.photo_requested.connect(open_photo_mode)


func open_photo_mode() -> bool:
	return photo_mode != null and photo_mode.enter()


## Not over an open panel, in build mode, during a story scene or the pause.
func can_open_photo_mode() -> bool:
	if _modal_open or _staging or get_tree().paused:
		return false
	return build_mode == null or not build_mode.is_active()


## Photo mode glues a copy of each picture into the album.
func add_own_photo(image: Image) -> bool:
	if album.add_own(clock.day, image).is_empty():
		return false
	var kept: Dictionary = {}
	for entry: Dictionary in album.entries:
		kept[str(entry["moment"])] = true
	for moment: Variant in _album_textures.keys():
		if not kept.has(moment):
			_album_textures.erase(moment)
	_refresh_album()
	return true


# --- The storm ------------------------------------------------------------------

func _update_storm(delta: float) -> void:
	if day_lighting == null:
		return
	var storming: bool = week.is_storming(clock.minute)
	day_lighting.overcast = move_toward(day_lighting.overcast, _sky_overcast(), delta * 0.25)
	if storming and not week.storm_done:
		week.storm_done = true
		_storm_begins()
	_set_rain((storming and day_lighting.overcast > 0.3) or _weather_raining())
	if storming:
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			_thunder_timer = week.randf_range(7.0, 18.0)
			day_lighting.flash = 1.0
			_sound("thunder", -8.0)


func _storm_begins() -> void:
	feedback_toast.show_message(tr("events.storm.begins"), true)
	take_photo("storm", player.global_position, 4.0)
	neighbors.add_news("storm", clock.day)
	if story_director != null:
		story_director.say_event("storm")
	if yard_stashes == null:
		return
	var centre: Vector3 = Vector3(14.0, 0.0, -12.0)
	for item_id: String in week.roll_wind():
		var at: Vector3 = centre + Vector3(week.randf_range(-6.0, 6.0), 0.1, week.randf_range(-5.0, 5.0))
		yard_stashes.spawn_found(item_id, at)


func _set_rain(on: bool) -> void:
	if on and _rain == null:
		_rain = _make_rain()
		player.add_child(_rain)
		# Splashes on the ground, as a child of the rain (they go with it).
		var splashes: GPUParticles3D = WeatherFx.make_rain_splashes()
		splashes.position = Vector3(0.0, 0.03 - _rain.position.y, 0.0)
		_rain.add_child(splashes)
		if sound_fx != null:
			_rain_loop = sound_fx.start_loop("rain", -10.0)
	elif not on and _rain != null:
		_rain.queue_free()
		_rain = null
		if sound_fx != null and _rain_loop != null:
			sound_fx.stop_loop(_rain_loop)
		_rain_loop = null


func is_raining() -> bool:
	return _rain != null


static func _make_rain() -> GPUParticles3D:
	var rain := GPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = 1400
	rain.lifetime = 0.9
	rain.position = Vector3(0, 9, 0)
	rain.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 16, 32))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(14, 0.5, 14)
	process.direction = Vector3(0.15, -1, 0.1)
	process.spread = 2.0
	process.initial_velocity_min = 13.0
	process.initial_velocity_max = 16.0
	process.gravity = Vector3(0, -9.8, 0)
	rain.process_material = process
	var streak := QuadMesh.new()
	streak.size = Vector2(0.018, 0.55)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.72, 0.78, 0.88, 0.3)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = material
	rain.draw_pass_1 = streak
	return rain


# --- Weather and seasons (docs/weather.md, Phase 6 T3) --------------------------

var weather := YardWeather.new()
var _snow: GPUParticles3D
var _drift: GPUParticles3D
var _drift_season: String = ""
var _ground_cover: Decal
var _ground_cover_key: String = ""
var _weather_timer: float = 0.0
## How wet the ground is (0 dry .. 1 soaked); dries slowly after the rain.
var _wetness: float = 0.0
var _landscape: Landscape


## How grey the sky is: the thunderstorm or the day's weather.
func _sky_overcast() -> float:
	var storm: float = 1.0 if week.is_storming(clock.minute) else 0.0
	return maxf(storm, weather.get_overcast(clock.minute) if weather.day == clock.day else 0.0)


func _weather_raining() -> bool:
	return weather.day == clock.day and weather.is_raining(clock.minute)


func is_snowing() -> bool:
	return _snow != null


## Rain, snow, fog, wet ground, the season's colours and the rain jackets.
## `force` applies everything at once (start, loading, tests, dev tools).
func _update_weather(delta: float, force: bool = false) -> void:
	if day_lighting == null:
		return
	var today: bool = weather.day == clock.day
	if force:
		day_lighting.overcast = _sky_overcast()
		_set_rain((week.is_storming(clock.minute) and day_lighting.overcast > 0.3) or _weather_raining())
	var fog_target: float = weather.get_fog(clock.minute) if today else 0.0
	day_lighting.fog = fog_target if force else move_toward(day_lighting.fog, fog_target, delta * 0.1)
	_set_snow(today and weather.is_snowing(clock.minute))
	var raining: bool = is_raining()
	_wetness = 1.0 if force and raining else move_toward(_wetness, 1.0 if raining else 0.0,
		delta * (0.04 if raining else 0.003))
	_weather_timer -= delta
	if not force and _weather_timer > 0.0:
		return
	_weather_timer = 1.0
	var season: String = YardWeather.season_of(clock.day)
	_dress_people(raining or is_snowing() or season == "winter")
	_set_drift(season if not raining else "")
	var progress: float = float((maxi(clock.day, 1) - 1) % YardWeather.SEASON_DAYS) / float(YardWeather.SEASON_DAYS - 1)
	var look: Dictionary = WeatherFx.season_look(season, progress)
	var snow: float = float(look["snow"]) + (0.15 if is_snowing() else 0.0)
	if _landscape == null or not is_instance_valid(_landscape):
		_landscape = get_tree().get_first_node_in_group(Landscape.GROUP) as Landscape
	if _landscape != null:
		_landscape.set_season(look["meadow"], look["leaves"], clampf(snow, 0.0, 1.0), float(look["fallen"]))
		_landscape.set_wetness(_wetness, raining)
		var wind: float = 1.0
		if week.is_storming(clock.minute):
			wind = 2.0
		elif raining or is_snowing():
			wind = 1.4
		elif day_lighting.fog > 0.3:
			wind = 0.4
		_landscape.set_wind(wind)
	_set_ground_cover(season, float(look["fallen"]) if season == "autumn" else float(look["roofs"]))


func _set_snow(on: bool) -> void:
	if on and _snow == null:
		_snow = WeatherFx.make_snow()
		player.add_child(_snow)
	elif not on and _snow != null:
		_snow.queue_free()
		_snow = null


## Blossom in spring, leaves in autumn, drifting around the player.
func _set_drift(season: String) -> void:
	if season == _drift_season:
		return
	_drift_season = season
	if _drift != null:
		_drift.queue_free()
		_drift = null
	_drift = WeatherFx.make_drift(season)
	if _drift != null:
		player.add_child(_drift)


## Fallen leaves (autumn, drawn by the terrain) or snow (winter: the terrain
## on the ground, a decal on the roofs of the yard).
func _set_ground_cover(season: String, amount: float) -> void:
	var owned: bool = expansion != null and expansion.is_owned()
	var key: String = "%s_%d_%s" % [season, roundi(amount * 10.0), owned] if amount > 0.0 else ""
	if key == _ground_cover_key:
		return
	_ground_cover_key = key
	if _ground_cover != null:
		_ground_cover.queue_free()
		_ground_cover = null
	if season != "winter" or key.is_empty():
		return
	var area: Rect2 = Rect2(0.0, -36.0, 72.0 if owned else 48.0, 36.0)
	_ground_cover = WeatherFx.make_roof_snow(amount, area.get_center(), area.size + Vector2(4.0, 4.0))
	if _ground_cover != null:
		add_child(_ground_cover)


## "autumn" or "winter" while leaves or snow lie on the yard, else "".
func get_ground_cover() -> String:
	return _ground_cover_key.get_slice("_", 0)


func _dress_people(on: bool) -> void:
	for person: Node in [player, worker, worker2, worker3, worker4]:
		if person != null:
			WeatherFx.dress(person, on)


## Morning messages: a new season, and the day's weather.
func _announce_weather() -> void:
	if YardWeather.is_season_start(clock.day):
		feedback_toast.show_message(tr("weather.season_start." + YardWeather.season_of(clock.day)), true)
	match weather.kind:
		"rain", "snow":
			feedback_toast.show_message(tr("weather.today." + weather.kind).format({"hour": int(weather.start / 60.0)}))
		"fog":
			feedback_toast.show_message(tr("weather.today.fog"))
	_update_weather(0.0, true)


## The season starting today ("" on other days), for the morning notes.
func get_weather_season_start() -> String:
	return YardWeather.season_of(clock.day) if YardWeather.is_season_start(clock.day) else ""


## Season and weather of today for the pinned notes.
func get_weather_note() -> String:
	var kind: String = weather.kind if weather.day == clock.day else "clear"
	var text: String = tr("weather.kind." + kind)
	if kind in ["rain", "snow"] and clock.minute < weather.start:
		text = tr("weather.note_from").format({"weather": text, "hour": int(weather.start / 60.0)})
	return tr("weather.note").format({"season": tr("weather.season." + YardWeather.season_of(clock.day)),
		"weather": text})


## 22:00: the day report card and a word from Scrappy; the next day counts afresh.
func _close_day(day: int) -> Dictionary:
	var report: Dictionary = day_ledger.close_day(day)
	stats.close_day(report)
	_check_awards()
	var event: String = "day_record" if bool(report["record"]) else ("day_quiet" if bool(report["quiet"]) \
		else ("day_good" if int(report["profit"]) > 0 else "day_meh"))
	var line: String = ""
	if story_director != null and scrappy != null and scrappy.is_active():
		var rule: Dictionary = story_director.lines.get_rule(event) if story_director.lines != null else {}
		var count: int = int(rule.get("count", 1))
		line = tr("scrappy.%s.%d" % [event, randi_range(1, maxi(count, 1))])
		if bool(report["record"]) and scrappy.days != null:
			scrappy.days.dance()
	if bool(report["record"]):
		take_photo("first_record", player.global_position)
		neighbors.add_news("record", day)
	economy_hud.show_day_report(report, tr("day.weekday_long." + YardClock.WEEKDAYS[(day - 1) % 7]), line)
	_sound("paper", -6.0)
	return report


# --- Life on the yard (docs/yard-life.md, Phase 6 T4) ------------------------------

## Rusty's favourite spots (the nearest free cell if something stands there).
const CAT_SPOTS: Array[Vector3] = [Vector3(4.0, 0.0, -3.5), Vector3(12.5, 0.0, -9.0), Vector3(21.0, 0.0, -15.5),
	Vector3(30.0, 0.0, -19.5), Vector3(8.0, 0.0, -27.0), Vector3(17.0, 0.0, -31.0), Vector3(40.0, 0.0, -12.0)]
## Where sparrows land: open ground in the yard ...
const BIRD_GROUND: Array[Vector2] = [Vector2(6.0, -6.0), Vector2(14.0, -12.5), Vector2(26.0, -17.0),
	Vector2(37.0, -28.0), Vector2(12.0, -30.0), Vector2(42.0, -6.0)]
## ... and the tops of the fences (heights from a ray, see _refresh_perches).
const BIRD_FENCE: Array[Vector2] = [Vector2(10.0, -36.0), Vector2(23.0, -36.0), Vector2(36.0, -36.0),
	Vector2(0.0, -14.0), Vector2(0.0, -27.0), Vector2(48.0, -20.0)]
## Lanterns along the gravel paths (movable yard fixtures): the gate path, the
## main path east, the side path to the storage and the one to Walt's machine.
## Perches on built things: placeable id -> spot on top in the object's space.
const BIRD_TOPS: Dictionary = {"decor_birdhouse": Vector3(0.0, 1.95, 0.0),
	"paths_fence_picket": Vector3(0.0, 1.0, 0.0), "paths_fence_tin": Vector3(0.66, 1.68, 0.0)}
const LANTERN_SPOTS: Array[Vector3] = [Vector3(9.75, 0.0, -2.25), Vector3(6.25, 0.0, -11.25),
	Vector3(16.25, 0.0, -9.75), Vector3(29.25, 0.0, -9.75), Vector3(20.75, 0.0, -20.25), Vector3(24.25, 0.0, -25.75)]
## Income that sends coins flying into the credits display.
const COIN_REASONS: PackedStringArray = ["ui.ledger.sale", "ui.ledger.order", "ui.ledger.neighbor_tip"]
const MUSIC := "res://assets/audio/music/%s.wav"

var ambience: YardAmbience
var cat: YardCat
var birds: YardBirds
var machine_fx: MachineFx
var _coin_bursts: int = 0
var _life_timer: float = 0.0
var _perch_timer: float = 0.0
var _chirp_timer: float = 3.0


func _get_ambience() -> YardAmbience:
	if ambience == null:
		ambience = YardAmbience.new()
		add_child(ambience)
	return ambience


func _setup_life(saved: Variant) -> void:
	var state: Dictionary = saved if typeof(saved) == TYPE_DICTIONARY else {}
	cat = YardCat.new()
	cat.name = "YardCat"
	add_child(cat)
	cat.global_position = CAT_SPOTS[0]
	cat.spots = CAT_SPOTS
	cat.watch = player
	cat.navigation = placed.navigation if placed != null else null
	cat.petted.connect(func() -> void: _sound("purr", -6.0))
	var saved_cat: Variant = state.get("cat", {})
	cat.apply_save_state(saved_cat if typeof(saved_cat) == TYPE_DICTIONARY else {})
	cat.visible = clock.day >= YardCat.FIRST_DAY
	birds = YardBirds.new()
	birds.name = "YardBirds"
	add_child(birds)
	birds.watch = player
	for spot: Vector2 in BIRD_GROUND:
		birds.perches.append(Vector3(spot.x, 0.0, spot.y))
	machine_fx = MachineFx.new()
	machine_fx.name = "MachineFx"
	machine_fx.fx = fx
	machine_fx.placed = placed
	add_child(machine_fx)
	_wallet.balance_changed.connect(func(_balance: int, delta: int, reason: String) -> void:
		if delta > 0 and reason in COIN_REASONS:
			_coin_burst(delta))
	_update_life(0.0, true)


func get_life_save_state() -> Dictionary:
	return {"cat": cat.get_save_state()} if cat != null else {}


## Morning: Rusty turns up on his first day and stays.
func _life_morning() -> void:
	if cat == null or cat.visible or clock.day < YardCat.FIRST_DAY:
		return
	cat.visible = true
	feedback_toast.show_message(tr("cat.arrived"), true)


## Once a second (at once with `force`): sparrows only by day and in dry
## weather, the evening lights, glowing windows on new containers, the music
## of the hour.
func _update_life(delta: float, force: bool = false) -> void:
	if day_lighting == null:
		return
	_life_timer -= delta
	if not force and _life_timer > 0.0:
		return
	_life_timer = 1.0
	var wet: bool = is_raining() or is_snowing() or week.is_storming(clock.minute)
	if birds != null:
		birds.allowed = day_lighting.get_night() < 0.5 and not wet
		_perch_timer -= 1.0
		if _perch_timer <= 0.0 or force:
			_perch_timer = 20.0
			_refresh_perches()
		_chirp(1.0)
	if ambience != null:
		if placed != null:
			for placeable_id: String in YardAmbience.WINDOWS:
				for building: Node3D in placed.get_nodes_of(placeable_id):
					ambience.dress_windows(building, placeable_id)
			for lantern: Node3D in placed.get_nodes_of("decor_lantern"):
				ambience.dress_lantern(lantern)
		ambience.update_glow()
	var music: MusicPlayer = get_node_or_null("Music") as MusicPlayer
	if music != null:
		music.play_mood(load(MUSIC % get_music_mood()) as AudioStream, 1.0 if force else 6.0)


## Fence tops where a ray from above finds them (physics is ready after the
## first frames), open ground where nothing has been built.
func _refresh_perches() -> void:
	if birds == null or not is_inside_tree():
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var perches: Array[Vector3] = []
	for spot: Vector2 in BIRD_FENCE:
		var query := PhysicsRayQueryParameters3D.create(Vector3(spot.x, 6.0, spot.y), Vector3(spot.x, -1.0, spot.y), 1)
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty() and float((hit["position"] as Vector3).y) > 0.6:
			perches.append(hit["position"])
	# Bird houses and the fences built in the yard (local spot on top).
	if placed != null:
		for placeable_id: String in BIRD_TOPS:
			for node: Node3D in placed.get_nodes_of(placeable_id):
				perches.append(node.global_transform * (BIRD_TOPS[placeable_id] as Vector3))
	for spot: Vector2 in BIRD_GROUND:
		var at := Vector3(spot.x, 0.0, spot.y)
		if placed != null and placed.navigation != null and placed.navigation.is_ready() \
				and placed.navigation.is_solid(BuildGrid.world_to_cell(at)):
			continue
		perches.append(at)
	if perches.size() >= 2:
		birds.perches = perches


## Sparrows chirp now and then while the player is near them.
func _chirp(delta: float) -> void:
	_chirp_timer -= delta
	if _chirp_timer > 0.0 or birds == null or not birds.has_flock():
		return
	_chirp_timer = randf_range(2.0, 6.0)
	if birds.distance_to_nearest(player.global_position) < 14.0:
		_sound("sparrow", -14.0)


## A handful of coins from the player to the credits display.
func _coin_burst(credits: int) -> void:
	_coin_bursts += 1
	if economy_hud == null or not economy_hud.has_method("get_credits_anchor") or camera_rig == null:
		return
	var camera: Camera3D = camera_rig.get_camera()
	if camera == null or not camera.is_inside_tree():
		return
	var burst := CoinBurst.new()
	economy_hud.add_child(burst)
	var from: Vector2 = camera.unproject_position(player.global_position + Vector3(0.0, 1.3, 0.0)) \
		- economy_hud.get_global_rect().position
	burst.launch(from, economy_hud.get_credits_anchor(), credits)


func get_coin_bursts() -> int:
	return _coin_bursts


func get_lanterns() -> Array[Node3D]:
	return ambience.get_lanterns() if ambience != null else []


func get_window_glow() -> float:
	return ambience.get_window_glow() if ambience != null else 0.0


## The piece for this moment: the fest after the main goal (its day, then
## Saturday evenings), rain and snow, morning, evening and night, the day.
func get_music_mood() -> String:
	var hour: float = clock.minute / 60.0
	if main_goal.done and (clock.day == main_goal.done_day or (clock.get_weekday() == "sat" and hour >= 17.0)):
		return "yard_party"
	var today: bool = weather.day == clock.day
	if week.is_storming(clock.minute) or (today and weather.is_falling(clock.minute)):
		return "rain_on_tin"
	# A restored jukebox or radio in the yard plays when the player is near.
	var nearby: String = _decor_music()
	if not nearby.is_empty():
		return nearby
	if hour >= 6.0 and hour < 10.0:
		return "morning_coffee"
	if hour >= 19.0 or hour < 6.0:
		return "evening_lanterns"
	return "old_yard_shuffle"



## Music of a restored piece near the player (docs/restoration.md), else "".
const DECOR_MUSIC: Dictionary = {"decor_jukebox": "yard_party", "decor_tube_radio": "every_scrap_has_a_story"}
const DECOR_MUSIC_RANGE := 6.0


func _decor_music() -> String:
	if placed == null or player == null:
		return ""
	for placeable_id: String in DECOR_MUSIC:
		for node: Node3D in placed.get_nodes_of(placeable_id):
			if node.global_position.distance_to(player.global_position) <= DECOR_MUSIC_RANGE:
				return str(DECOR_MUSIC[placeable_id])
	return ""


## Lanterns along the paths as movable yard fixtures. In an older save a spot
## that something was built on stays empty (unless the lantern was moved).
func _add_lanterns() -> void:
	for index: int in LANTERN_SPOTS.size():
		var uid: String = "yard_lantern_%d" % (index + 1)
		if placed.is_adopted(uid):
			continue
		var spot: Vector3 = LANTERN_SPOTS[index]
		if not _saved_yard.has(uid) and not placed.get_uid_at(BuildGrid.world_to_cell(spot)).is_empty():
			continue
		var lantern: Node3D = _get_ambience().make_lantern(index + 1)
		add_child(lantern)
		lantern.global_position = spot
		placed.adopt(lantern, uid, "yard.lantern", true, Vector2i(1, 1))
		_fixtures[uid] = lantern


# --- Walt's ledger book: statistics and awards (docs/stats-and-awards.md) --------

const AWARD_CHECK_SECONDS := 3.0

var stats := YardStats.new()
var stats_panel: StatsBookPanel
var _award_timer: float = AWARD_CHECK_SECONDS


func _setup_stats() -> void:
	# Old saves: the best day comes from the day ledger.
	if stats.get_record("best_profit") == 0 and day_ledger.record_profit > 0:
		stats.records["best_profit"] = {"value": day_ledger.record_profit, "day": day_ledger.record_day}
	stats_panel = StatsBookPanel.new()
	stats_panel.name = "StatsBookPanel"
	var layer: Node = catalog_panel.get_parent() if catalog_panel != null else economy_hud.get_parent()
	layer.add_child(stats_panel)
	stats_panel.closed.connect(_close_modal)
	if economy_hud.has_signal("book_requested"):
		economy_hud.book_requested.connect(open_stats_book)
	_wallet.balance_changed.connect(func(_balance: int, delta: int, _reason: String) -> void:
		stats.note_booking(delta, clock.day))
	stats.award_earned.connect(_on_award_earned)
	# What an old save has earned already counts quietly.
	_check_awards(true)


func _note_sold(count: int = 1) -> void:
	day_ledger.note_sold(count)
	stats.note_sold(count)


func _note_bale(bale: ScrapItem) -> void:
	day_ledger.note_bale()
	if bale != null:
		stats.note_bale(bale.get_item_id())


func _update_stats(delta: float) -> void:
	stats.add_play_time(delta)
	_award_timer -= delta
	if _award_timer <= 0.0:
		_award_timer = AWARD_CHECK_SECONDS
		_check_awards()


var _quiet_awards: bool = false


func _check_awards(quiet: bool = false) -> PackedStringArray:
	_quiet_awards = quiet
	var snapshot: Dictionary = get_stats()
	var earned: PackedStringArray = stats.check_awards(snapshot, clock.day)
	_quiet_awards = false
	_check_master(snapshot, quiet)
	_check_weekly(snapshot)
	return earned


func _on_award_earned(award_id: String) -> void:
	if _quiet_awards or _restoring or feedback_toast == null:
		return
	feedback_toast.show_message(tr("ui.award.earned").format({"name": tr("award.%s.name" % award_id),
		"condition": tr("award.%s.condition" % award_id)}), true)
	_sound("bell", -4.0)
	if story_director != null:
		story_director.say_event("award")


## One snapshot of every number the book shows and the awards check.
func get_stats() -> Dictionary:
	var snapshot: Dictionary = {"day": clock.day, "balance": _wallet.get_balance()}
	var progress: BusinessProgress = business.progress if business != null else null
	for counter: String in ["earned", "bales", "orders", "intake", "searches", "dismantled"]:
		snapshot[counter] = progress.get_counter(counter) if progress != null else 0
	snapshot["level"] = progress.get_level() if progress != null else 0
	var staff: int = 0
	for member: YardWorker in [worker, worker2, worker3, worker4]:
		if member != null and member.is_hired():
			staff += 1
	snapshot["staff"] = staff
	snapshot["photos"] = album.size()
	var stories: int = 0
	for id: String in NeighborStories.CHAPTERS:
		if _story_done(id):
			stories += 1
	snapshot["stories"] = stories
	snapshot["trips"] = region.trips_done
	snapshot["places"] = region.known.size()
	var done: int = 0
	for place: String in RegionProjects.PROJECTS:
		if projects.is_done(place):
			done += 1
	snapshot["projects"] = done
	snapshot["wagons"] = rail.wagons
	snapshot["rail_bales"] = rail.bales_sent
	snapshot["cabinet"] = curiosities.displayed.size()
	snapshot["cabinet_sets"] = curiosities.get_done_sets().size()
	snapshot["walt_machine"] = 1 if _legacy.is_running() else 0
	snapshot["corner"] = scrappy.life.corner_stage if scrappy != null and scrappy.life != null else 0
	snapshot["cat_pets"] = cat.pets if cat != null else 0
	snapshot["quarry_visits"] = quarry.visits
	snapshot["quarry_parts"] = quarry.salvaged
	snapshot["weekly_done"] = weekly.done_count
	_fill_master_counts(snapshot)
	stats.fill(snapshot)
	snapshot["best_profit"] = maxi(int(snapshot["best_profit"]), day_ledger.record_profit)
	return snapshot


func open_stats_book(start: int = 0) -> void:
	if stats_panel == null or stats_panel.visible:
		return
	_open_modal()
	_sound("page", -6.0)
	stats_panel.open(get_stats_pages(), start)


func _stat_row(key: String, value: Variant) -> Array:
	return [tr("stats." + key), NumberFormat.integer(int(value)) if value is int else str(value)]


## The pages of the book, built from one snapshot.
func get_stats_pages() -> Array:
	var data: Dictionary = get_stats()
	var minutes: int = int(data["play_minutes"])
	var business_rows: Array = [_stat_row("day", data["day"]),
		[tr("stats.play_time"), tr("stats.play_time_value").format({"hours": minutes / 60, "minutes": minutes % 60})],
		[tr("stats.level"), tr(business.progress.get_name_key()) if business != null and business.progress != null \
			else str(data["level"])],
		_stat_row("earned", data["earned"]), _stat_row("spent", data["spent"]), _stat_row("balance", data["balance"]),
		_stat_row("staff", data["staff"]), _stat_row("photos", data["photos"]), _stat_row("stories", data["stories"]),
		_stat_row("cat_pets", data["cat_pets"])]
	var recycling_rows: Array = [_stat_row("sold", data["sold"]), _stat_row("bales", data["bales"])]
	for key: String in YardStats.BALE_KEYS.values():
		recycling_rows.append(_stat_row(key, data[key]))
	recycling_rows.append_array([_stat_row("dismantled", data["dismantled"]), _stat_row("searches", data["searches"]),
		_stat_row("intake", data["intake"]), [tr("stats.cabinet"), "%d / %d" % [data["cabinet"],
		Curiosities.SOURCES.size()]]])
	var region_rows: Array = [_stat_row("orders", data["orders"]), _stat_row("trips", data["trips"]),
		[tr("stats.places"), "%d / %d" % [data["places"], Region.PLACES.size()]],
		[tr("stats.projects"), "%d / %d" % [data["projects"], RegionProjects.PROJECTS.size()]],
		[tr("stats.outposts"), "%d / %d" % [outposts.owned_count(), Outposts.OUTPOSTS.size()]],
		_stat_row("wagons", data["wagons"]), _stat_row("rail_bales", data["rail_bales"]),
		_stat_row("quarry_visits", data["quarry_visits"]), _stat_row("quarry_parts", data["quarry_parts"]),
		_stat_row("weekly_done", data["weekly_done"])]
	var record_rows: Array = []
	for key: String in YardStats.RECORDS:
		var value: int = int(data[key])
		var day: int = stats.get_record_day(key)
		if key == "best_profit" and day == 0:
			day = day_ledger.record_day
		var text: String = tr("stats.record.none") if value <= 0 else tr("stats.record.value").format({
			"value": NumberFormat.integer(value) + (" Cr" if key in ["best_profit", "best_income", "biggest_booking"] \
				else ""), "day": day})
		record_rows.append([tr("stats.record." + key), text, value <= 0])
	var award_rows: Array = []
	for award_id: String in YardStats.AWARDS:
		if stats.has_award(award_id):
			award_rows.append(["✓ " + tr("award.%s.name" % award_id),
				tr("stats.award.earned").format({"day": int(stats.awards[award_id])})])
		else:
			award_rows.append([tr("award.%s.name" % award_id), tr("award.%s.condition" % award_id), true])
	return [{"title": tr("stats.page.business"), "rows": business_rows},
		{"title": tr("stats.page.recycling"), "rows": recycling_rows},
		{"title": tr("stats.page.region"), "rows": region_rows},
		{"title": tr("stats.page.records"), "rows": record_rows},
		{"title": tr("stats.page.awards").format({"count": stats.awards.size(), "total": YardStats.AWARDS.size()}),
			"rows": award_rows},
		{"title": tr("stats.page.master"), "rows": _master_rows(data)}]


# --- Developer tools (docs/dev-tools.md) -------------------------------------------

var dev_tools: DevTools


## F12 in debug builds: shortcuts to any point of the game.
func _setup_dev_tools() -> void:
	if not OS.is_debug_build():
		return
	dev_tools = DevTools.new()
	dev_tools.name = "DevTools"
	dev_tools.scene = self
	var layer: Node = catalog_panel.get_parent() if catalog_panel != null else economy_hud.get_parent()
	layer.add_child(dev_tools)


# --- Main goal: the valley's recycling network (docs/main-goal.md) ----------------

const PARTY_BUNTING_MODEL := "res://assets/models/party_bunting.glb"
const PARTY_LANTERNS_MODEL := "res://assets/models/party_lanterns.glb"
const PARTY_TABLE_MODEL := "res://assets/models/party_table.glb"
const MASTER_PLAQUE_MODEL := "res://assets/models/master_plaque.glb"
## The party is held at the gate: bunting over the entrance, the table and the
## guests on the road just outside, where nobody builds.
const PARTY_BUNTING_AT := Vector3(8.0, 0.0, 0.7)
const PARTY_LANTERNS_AT := Vector3(6.4, 0.0, 3.6)
const PARTY_TABLE_AT := Vector3(6.4, 0.0, 2.4)
## Guest -> [position, yaw].
const PARTY_GUESTS: Dictionary = {
	"krull": [Vector3(5.0, 0.0, 2.0), 1.9],
	"pohl": [Vector3(7.9, 0.0, 2.1), -1.7],
	"lotte": [Vector3(6.6, 0.0, 3.3), 3.1],
}
## Upgrades that count as infrastructure in the master rating.
const INFRASTRUCTURE_WARES: PackedStringArray = ["yard_entrance", "yard_expansion_east", "rail_siding"]
const PROJECTS_FLAG := "region_projects_all"
var main_goal := MainGoal.new()
var _party: Node3D
var _plaque: Node3D


func _setup_main_goal() -> void:
	_sync_projects_flag()
	if main_goal.done:
		_build_party()
	main_goal.medal = maxi(main_goal.medal, main_goal.overall_medal(get_stats()))
	_sync_plaque()
	if story_director != null:
		var before: Callable = story_director.extra_notes_provider
		story_director.extra_notes_provider = func() -> PackedStringArray:
			var lines: PackedStringArray = before.call() if before.is_valid() else PackedStringArray()
			lines.append_array(get_goal_notes())
			lines.append_array(get_weekly_notes())
			return lines


## Level 5 needs all four community projects; one flag for the level sheet.
func _sync_projects_flag() -> void:
	if _story == null or _story.has_flag(PROJECTS_FLAG):
		return
	for place: String in RegionProjects.PROJECTS:
		if not projects.is_done(place):
			return
	_story.set_flag(PROJECTS_FLAG)


## Morning: a running tender may run out; after level 5 a new one starts.
func _main_goal_morning() -> void:
	if main_goal.check_day(clock.day):
		feedback_toast.show_message(tr("ui.goal.missed"), true)
	if main_goal.may_start(clock.day, _story.has_flag(MainGoal.LEVEL_FLAG)):
		main_goal.start(clock.day)
		feedback_toast.show_message(tr("ui.goal.started"), true)
		_sound("bell", -4.0)
		_open_goal_letter("tender")


## Counts a part of the tender; the last part finishes the main goal.
func _goal_note(part: String, amount: int = 1, place: String = "") -> void:
	if not main_goal.is_running():
		return
	if main_goal.note(part, amount, place):
		_finish_main_goal()
	elif story_director != null:
		story_director.refresh_notes()


func _finish_main_goal() -> void:
	main_goal.set_done_day(clock.day)
	_story.set_flag(MainGoal.DONE_FLAG)
	_wallet.credit(MainGoal.REWARD, _wallet.next_transaction_id("goal"), "ui.ledger.main_goal")
	feedback_toast.show_message(tr("ui.goal.done"), true)
	_sound("kaching", -2.0)
	if sound_fx != null:
		sound_fx.play_burst("pop", 6, 0.12, -6.0)
	_build_party()
	_dust(PARTY_TABLE_AT, 20, 0.4)
	if scrappy != null and scrappy.days != null:
		scrappy.days.dance()
	take_photo("finale", PARTY_TABLE_AT + Vector3(0, 0.8, 0), 2.5)
	if story_director != null:
		for index: int in range(1, 3):
			story_director.say_line("scrappy.finale.%d" % index)
		story_director.refresh_notes()
	_check_awards()
	_open_goal_letter("done")


## The district's letters (tender / thanks); only over a free screen.
func _open_goal_letter(kind: String) -> void:
	if letter_panel == null or _modal_open or _restoring:
		return
	_letter_from_pause = false
	_open_modal()
	_sound("paper")
	letter_panel.open_pages([{"title": tr("goal.letter.%s.title" % kind), "body": tr("goal.letter.%s.body" % kind),
		"signature": tr("goal.letter.signature")}], 0, "goal.letter.close")


## Bunting, lanterns, the table and the three neighbours; stays up for good.
func _build_party() -> void:
	if _party != null:
		return
	_party = Node3D.new()
	_party.name = "Party"
	add_child(_party)
	for entry: Array in [[PARTY_BUNTING_MODEL, PARTY_BUNTING_AT, 0.0], [PARTY_LANTERNS_MODEL, PARTY_LANTERNS_AT, 0.0],
			[PARTY_TABLE_MODEL, PARTY_TABLE_AT, 0.0]]:
		var scene: PackedScene = load(str(entry[0])) as PackedScene
		if scene == null:
			continue
		var prop: Node3D = scene.instantiate() as Node3D
		prop.position = entry[1]
		prop.rotation.y = float(entry[2])
		_party.add_child(prop)
	for id: String in PARTY_GUESTS:
		var scene: PackedScene = load(str(Neighbors.PEOPLE[id]["model"])) as PackedScene
		if scene == null:
			continue
		var guest: Node3D = scene.instantiate() as Node3D
		guest.name = "Guest_" + id
		guest.position = PARTY_GUESTS[id][0]
		guest.rotation.y = float(PARTY_GUESTS[id][1])
		_party.add_child(guest)


## The gold plaque under the sign's board once the master rating is gold.
func _sync_plaque() -> void:
	var sign: YardSign = business.sign if business != null else null
	if sign == null or main_goal.medal < 3 or _plaque != null:
		return
	var scene: PackedScene = load(MASTER_PLAQUE_MODEL) as PackedScene
	if scene == null:
		return
	_plaque = scene.instantiate() as Node3D
	_plaque.name = "MasterPlaque"
	_plaque.position = Vector3(0, 1.02, 0.1)
	sign.add_child(_plaque)


## The overall master rating went up (checked with the awards).
func _check_master(snapshot: Dictionary, quiet: bool) -> void:
	var medal: int = main_goal.overall_medal(snapshot)
	if medal <= main_goal.medal:
		return
	main_goal.medal = medal
	_sync_plaque()
	if not quiet and not _restoring and feedback_toast != null:
		feedback_toast.show_message(tr("ui.goal.master").format({"medal": tr("stats.master." + MainGoal.MEDALS[medal])}),
			true)
		_sound("bell", -4.0)


func get_goal_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if main_goal.is_running():
		lines.append(tr("ui.goal.note.title").format({"days": main_goal.get_days_left(clock.day)}))
		for part: String in MainGoal.PART_ORDER:
			var target: int = int(MainGoal.PARTS[part])
			lines.append(("✓ " if main_goal.is_part_done(part) else "") + tr("ui.goal.note." + part).format(
				{"current": mini(main_goal.get_progress(part), target), "target": target}))
	elif not main_goal.done and main_goal.next_day > clock.day and _story.has_flag(MainGoal.LEVEL_FLAG):
		lines.append(tr("ui.goal.note.retry").format({"day": main_goal.next_day}))
	return lines


## Master-rating counts for the snapshot (docs/main-goal.md).
func _fill_master_counts(snapshot: Dictionary) -> void:
	var machines: int = 0
	var infrastructure: int = 0
	if placed != null:
		for entry: Dictionary in placed.get_entries():
			var definition: PlaceableDefinition = entry.get("def") as PlaceableDefinition
			if definition == null:
				continue
			if definition.category == PlaceableDefinition.CATEGORY_MACHINES:
				machines += 1
			elif definition.category in [PlaceableDefinition.CATEGORY_BUILDINGS, PlaceableDefinition.CATEGORY_STORAGE]:
				infrastructure += 1
	if _upgrades != null:
		for ware: String in INFRASTRUCTURE_WARES:
			if _upgrades.is_owned(ware):
				infrastructure += 1
	var friends: int = 0
	for id: String in Neighbors.PEOPLE:
		if neighbors.get_level(id) >= Neighbors.LEVEL_POINTS.size() - 1:
			friends += 1
	snapshot["machines"] = machines
	snapshot["infrastructure"] = infrastructure
	snapshot["friends"] = friends
	snapshot["people"] = int(snapshot["staff"]) + friends
	snapshot["discoveries"] = curiosities.displayed.size() + _legacy.docs.size() + region.known.size()
	snapshot["main_goal"] = 1 if main_goal.done else 0
	snapshot["master_gold"] = 1 if main_goal.overall_medal(snapshot) >= 3 else 0


## The book's master page.
func _master_rows(data: Dictionary) -> Array:
	var rows: Array = []
	for category: String in MainGoal.CATEGORY_ORDER:
		var rule: Array = MainGoal.CATEGORIES[category]
		var value: int = int(data.get(str(rule[0]), 0))
		var medal: int = MainGoal.category_medal(category, data)
		var medal_text: String = tr("stats.master." + (MainGoal.MEDALS[medal] if medal > 0 else "none"))
		var text: String
		if medal == 0:
			text = tr("stats.master.value_none").format({"value": NumberFormat.integer(value),
				"next": NumberFormat.integer(int(rule[1]))})
		elif medal >= 3:
			text = tr("stats.master.value_top").format({"medal": medal_text, "value": NumberFormat.integer(value)})
		else:
			text = tr("stats.master.value").format({"medal": medal_text, "value": NumberFormat.integer(value),
				"next": NumberFormat.integer(int(rule[medal + 1]))})
		rows.append([tr("stats.master.category." + category), text, medal == 0])
	var overall: int = main_goal.overall_medal(data)
	rows.append([tr("stats.master.overall"), tr("stats.master." + MainGoal.MEDALS[overall]) if overall > 0 \
		else tr("stats.master.open"), overall == 0])
	return rows


# --- Weekly tasks after the main goal (docs/weekly-challenges.md, Phase 6 T7) ------

var weekly := WeeklyChallenges.new()


## Morning: a week ends, a new task comes once the main goal is reached.
func _weekly_morning() -> void:
	var outcome: String = weekly.morning(clock.day, main_goal.done, _weekly_has(), get_stats())
	if outcome.begins_with("missed"):
		feedback_toast.show_message(tr("ui.weekly.missed"))
	if outcome.ends_with("started"):
		feedback_toast.show_message(tr("ui.weekly.started").format({"task": get_weekly_task_text()}), true)
		_sound("bell", -6.0)
		if story_director != null:
			story_director.refresh_notes()


func _weekly_has() -> Dictionary:
	return {"pickup": owns_pickup(), "rail": _upgrades != null and _upgrades.is_owned("rail_siding"),
		"quarry": owns_pickup() and region.is_known("quarry")}


## Checks the task against the statistics (with the awards, and after pit work).
func _check_weekly(snapshot: Dictionary = {}) -> void:
	if not weekly.is_running() or weekly.done:
		return
	var data: Dictionary = snapshot if not snapshot.is_empty() else get_stats()
	if not weekly.check(data):
		if story_director != null and snapshot.is_empty():
			story_director.refresh_notes()
		return
	_wallet.credit(weekly.reward, _wallet.next_transaction_id("weekly"), "ui.ledger.weekly")
	feedback_toast.show_message(tr("ui.weekly.done").format({"credits": weekly.reward}), true)
	_sound("kaching", -4.0)
	if sound_fx != null:
		sound_fx.play_burst("pop", 4, 0.12, -8.0)
	if story_director != null:
		story_director.say_event("weekly_done")
		story_director.refresh_notes()


## "60 Ballen pressen" style text of this week's task.
func get_weekly_task_text() -> String:
	if not weekly.is_running():
		return ""
	return tr("weekly.task." + weekly.task).format({"target": NumberFormat.integer(weekly.target)})


func get_weekly_notes() -> PackedStringArray:
	var lines: PackedStringArray = []
	if not weekly.is_running():
		return lines
	if weekly.done:
		lines.append(tr("ui.weekly.note_done").format({"days": weekly.get_days_left(clock.day)}))
		return lines
	var data: Dictionary = get_stats()
	lines.append(tr("ui.weekly.note").format({"task": get_weekly_task_text(),
		"current": NumberFormat.integer(weekly.get_progress(data)), "target": NumberFormat.integer(weekly.target),
		"days": weekly.get_days_left(clock.day), "credits": NumberFormat.integer(weekly.reward)}))
	return lines


# --- Scrappy's days (docs/scrappy-work.md, Etappe 3) -----------------------------

const PROJECT_OFFSETS: Dictionary = {"birdhouse": -0.9, "soapbox": 0.2, "bolt": 1.2}
const SCRAPPY_PROJECTS_SCENE: PackedScene = preload("res://assets/models/scrappy_projects.glb")
const BOLT_SCENE: PackedScene = preload("res://assets/models/scrappy_bolt.glb")
var _projects_node: Node3D
var _projects_shown: String = "?"
var _bolt: Node3D
var _bolt_time: float = 0.0


func _setup_scrappy_days() -> void:
	var days := ScrappyDays.new(self)
	scrappy.days = days
	days.days_event.connect(_on_scrappy_days_event)
	if scrappy.life != null:
		scrappy.life.extra_provider = func() -> Array:
			var pad: Node3D = scrappy.life.charger_provider.call() if scrappy.life.charger_provider.is_valid() else null
			return days.extra_activities(scrappy.life, _scrappy_tinker_spot(), pad)
	scrappy.activity_started.connect(days.on_activity_started)
	scrappy.activity_finished.connect(func(activity: Dictionary) -> void:
		days.on_activity_finished(activity, scrappy.life))
	if story_director != null:
		story_director.extra_notes_provider = func() -> PackedStringArray:
			return days.get_note_lines() if scrappy.is_active() else PackedStringArray()


## Where his projects stand: a free patch beside Walt's workbench, past the tower.
func _scrappy_projects_transform() -> Variant:
	var bench: Node3D = _first_of_type("RepairBench") as Node3D
	if bench == null:
		return null
	var basis: Basis = bench.global_basis.orthonormalized()
	return Transform3D(basis, bench.global_position + basis.x * 3.6 + basis.z * 1.0)


## Where he tinkers on the current project ({} = nothing to tinker on).
func _scrappy_tinker_spot() -> Dictionary:
	var site: Variant = _scrappy_projects_transform()
	if site == null or scrappy.days == null or scrappy.days.get_project_id().is_empty():
		return {}
	var at: Transform3D = site
	var bench_x: float = float(PROJECT_OFFSETS.get(scrappy.days.get_project_id(), 0.0))
	var target: Vector3 = at.origin + at.basis.x * bench_x
	return {"position": target + at.basis.z * 0.75, "look": target}


func _update_scrappy_days(delta: float) -> void:
	if scrappy == null or scrappy.days == null:
		return
	scrappy.days.tick(delta, scrappy)
	_sync_scrappy_projects()
	_update_bolt(delta)


## Shows the phases of his projects that stand (scrappy_projects.glb groups).
func _sync_scrappy_projects() -> void:
	var days: ScrappyDays = scrappy.days
	var wanted: String = "%d/%d" % [days.project, days.phase]
	if wanted == _projects_shown and _projects_node != null:
		return
	var site: Variant = _scrappy_projects_transform()
	if site == null:
		return
	_projects_shown = wanted
	if _projects_node == null:
		_projects_node = SCRAPPY_PROJECTS_SCENE.instantiate() as Node3D
		_projects_node.name = "ScrappyProjects"
		add_child(_projects_node)
	_projects_node.global_transform = site
	var started: bool = days.project > 0 or days.phase > 0
	for entry: Dictionary in ScrappyDays.PROJECTS:
		var id: String = str(entry["id"])
		var built: int = days.phases_built(id)
		var prefix: String = id.capitalize().replace(" ", "")
		for index: int in range(1, (entry["phases"] as Array).size() + 1):
			var group: Node3D = _projects_node.find_child("%s%d" % [prefix, index], true, false) as Node3D
			if group != null:
				# Bolt leaves his crate once he is finished and trots after Scrappy.
				group.visible = index <= built and not (id == "bolt" and days.has_bolt())
	_projects_node.visible = started


## Bolt trots after Scrappy, wags his tail and sniffs around.
func _update_bolt(delta: float) -> void:
	var wanted: bool = scrappy.days.has_bolt() and scrappy.is_active()
	if not wanted:
		if _bolt != null:
			_bolt.visible = false
		return
	if _bolt == null:
		_bolt = BOLT_SCENE.instantiate() as Node3D
		_bolt.name = "Bolt"
		add_child(_bolt)
		_bolt.global_position = scrappy.global_position - scrappy.global_basis.z * 0.8
	_bolt.visible = true
	_bolt_time += delta
	var to_scrappy: Vector3 = scrappy.global_position - _bolt.global_position
	to_scrappy.y = 0.0
	var distance: float = to_scrappy.length()
	if distance > 12.0:
		_bolt.global_position = scrappy.global_position - to_scrappy.normalized() * 1.0
	elif distance > 1.0:
		var step: Vector3 = to_scrappy.normalized() * minf(distance - 0.9, delta * clampf(distance * 2.0, 1.5, 6.0))
		_bolt.global_position += step
		_bolt.look_at(_bolt.global_position + to_scrappy, Vector3.UP, true)
	_bolt.global_position.y = scrappy.global_position.y
	var tail: Node3D = _bolt.find_child("Tail", true, false) as Node3D
	if tail != null:
		tail.rotation.y = sin(_bolt_time * 14.0) * 0.6
	var head: Node3D = _bolt.find_child("Head", true, false) as Node3D
	if head != null:
		head.rotation.x = sin(_bolt_time * 2.0) * 0.12 + (0.25 if distance < 1.0 and sin(_bolt_time * 0.7) > 0.6 else 0.0)


func _on_scrappy_days_event(event: String, data: Dictionary) -> void:
	var project_name: String = tr("scrappy.project." + str(data.get("project", "")))
	match event:
		"parts_taken":
			_sound("clink", -8.0)
			if story_director != null:
				story_director.say_event("parts_taken")
		"parts_complete":
			if story_director != null:
				story_director.say_event("parts_complete")
		"phase_built":
			_sound("screw", -6.0)
			feedback_toast.show_message(tr("scrappy.phase_built").format({"project": project_name}))
		"project_done":
			_sound("scrappy_chirp", -2.0)
			feedback_toast.show_message(tr("scrappy.project_done").format({"project": project_name}), true)
			if story_director != null:
				story_director.say_event("project_" + str(data.get("project", "")))
				story_director.remember("project", "personal")
		"wish":
			if story_director != null:
				story_director.say_event("wish_" + str(data.get("kind", "")))
		"wish_done":
			_sound("scrappy_chirp", -2.0)
			scrappy.get_node("Animator").hop()
			feedback_toast.show_message(tr("scrappy.wish_done").format({"caps": int(data.get("caps", 0))}))
			if story_director != null:
				story_director.say_event("wish_done")
				story_director.remember("wish", "personal")
		"dream":
			if story_director != null:
				story_director.say_event("dream")
				story_director.remember("dream", "personal")
		"greeting", "newspaper", "sulk", "sulk_over", "record", "sleep":
			if story_director != null:
				story_director.say_event(event)
	if story_director != null and event in ["parts_taken", "parts_complete", "phase_built", "project_done", "wish",
			"wish_done", "wish_expired"]:
		story_director.refresh_notes()
	_update_scrappy_tower()


# --- Scrappy's modules (docs/scrappy-modules.md) ------------------------------

var _find_markers: Array[Label3D] = []
var _parts_check_timer: float = 0.0


func _setup_scrappy_modules() -> void:
	_setup_scrappy_life()
	if scrappy.cargo != null:
		scrappy.cargo.objects = _objects
		scrappy.cargo.context = _context
		scrappy.cargo.contents_changed.connect(_show_scrappy_cargo)
	scrappy.finds_provider = _scrappy_finds
	scrappy.pickup_provider = _scrappy_pickups
	scrappy.path_provider = func(at: Vector3) -> bool:
		return placed != null and placed.get_ground_factor(at) > 1.0
	scrappy.dug_up.connect(_on_scrappy_dug_up)
	scrappy.jobs = ScrappyJobs.new(self)
	scrappy.jobs_provider = scrappy.jobs.next_job
	_setup_scrappy_days()
	scrappy.activity_finished.connect(_on_scrappy_job_done)
	scrappy.mode_changed.connect(func(new_mode: String) -> void:
		if story_director != null:
			story_director.say_event("mode_" + new_mode))
	if _interactor != null:
		_interactor.hold_speed_provider = scrappy_hold_speed
	if yard_orders != null:
		yard_orders.order_offered.connect(_on_order_offered_for_scrappy)
	scrappy.finds_changed.connect(_on_scrappy_finds)
	scrappy.magnet_picked.connect(func(_item: ScrapItem) -> void:
		_sound("clink", -10.0)
		if story_director != null:
			story_director.say_event("magnet"))
	scrappy.outfit_applied.connect(_show_scrappy_cargo)
	if scrappy.build != null:
		scrappy.build.part_found.connect(_on_scrappy_part_found)


## Valuable things the finder antenna points at: devices, finds, crates, beams,
## pieces worth 8 Cr or more lying around, and stashes with something left.
func _scrappy_finds(center: Vector3, radius: float) -> Array:
	var result: Array = []
	for target: Interactable in _objects.values():
		if not is_instance_valid(target) or not target.is_inside_tree() or not target is ScrapItem:
			continue
		var item: ScrapItem = target as ScrapItem
		if item.get_state() != ScrapItem.State.IN_WORLD or item.definition == null:
			continue
		var offset: Vector3 = item.global_position - center
		offset.y = 0.0
		if offset.length() > radius:
			continue
		var owner_node: Node = item.get_parent()
		if owner_node != null and owner_node.has_method("holds_output") and owner_node.holds_output(item):
			continue
		if item.definition.sell_value >= 8 or item.definition.category in ["device", "collectible", "sealed", "document"] \
				or item is SalvageableScrap:
			result.append(item)
	if yard_stashes != null and yard_stashes.table != null:
		for definition: StashDefinition in yard_stashes.table.stashes:
			var body: YardStash = yard_stashes.get_body(definition.id)
			if body == null or yard_stashes.get_charges(definition.id) <= 0:
				continue
			var offset: Vector3 = body.global_position - center
			offset.y = 0.0
			if offset.length() <= radius:
				result.append(body)
	return result


## What the magnet arm may take: bolts and cans lying free in the yard - never
## from the drop-off pallet (Juri's work), a machine, a storage or a wreck mat,
## and never a piece a worker is going for.
func _scrappy_pickups(center: Vector3, reach: float) -> Array:
	var result: Array = []
	for target: Interactable in _objects.values():
		var item: ScrapItem = target as ScrapItem
		if item == null or not is_instance_valid(item) or item.get_state() != ScrapItem.State.IN_WORLD:
			continue
		if item.definition == null or not item.definition.id in ["scrap_rusted_bolt", "scrap_empty_can"]:
			continue
		var owner_node: Node = item.get_parent()
		if owner_node != null and (owner_node.has_method("holds_output") or owner_node.has_method("offers_pickup")):
			continue
		if deliveries != null and item.global_position.distance_to(deliveries.global_position) < 2.5:
			continue
		if _work_claims != null and _work_claims.holder("item:" + item.object_id) != null:
			continue
		if item.global_position.distance_to(center) <= reach:
			result.append(item)
	return result


func _on_scrappy_finds(targets: Array) -> void:
	while _find_markers.size() < targets.size():
		var marker := Label3D.new()
		marker.text = "*"
		marker.font_size = 96
		marker.outline_size = 18
		marker.modulate = Color(1.0, 0.86, 0.35)
		marker.outline_modulate = Color(0.25, 0.16, 0.08)
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.no_depth_test = true
		marker.pixel_size = 0.006
		marker.name = "ScrappyFind%d" % _find_markers.size()
		add_child(marker)
		_find_markers.append(marker)
	for index: int in _find_markers.size():
		var marker: Label3D = _find_markers[index]
		marker.visible = index < targets.size() and is_instance_valid(targets[index])
		if marker.visible:
			marker.global_position = (targets[index] as Node3D).global_position + Vector3(0, 1.0, 0)
	if not targets.is_empty() and story_director != null:
		story_director.say_event("finder")


## Carried pieces sit visibly on Scrappy's body (not in the fridge).
func _show_scrappy_cargo() -> void:
	if scrappy == null or scrappy.cargo == null or scrappy.build == null:
		return
	var model: Node3D = scrappy.build.get_model()
	if model == null:
		return
	var load_root: Node3D = model.get_node_or_null("CargoLoad") as Node3D
	if load_root == null:
		load_root = Node3D.new()
		load_root.name = "CargoLoad"
		model.add_child(load_root)
	load_root.position = scrappy.build.get_cargo_socket()
	for child: Node in load_root.get_children():
		child.queue_free()
	var body: ScrappyPart = scrappy.build.get_equipped("body")
	if body != null and body.id == "body_fridge":
		return
	var index: int = 0
	for object_id: String in scrappy.cargo.get_stored_ids():
		var item: ScrapItem = _objects.get(object_id) as ScrapItem
		if item == null or item.definition == null or item.definition.model == null:
			continue
		var piece: Node3D = item.definition.model.instantiate()
		load_root.add_child(piece)
		piece.position = Vector3((index % 2) * 0.14 - 0.07, int(index / 2) * 0.08, 0.0)
		piece.scale = Vector3.ONE * 0.8
		index += 1


## What the shovel turns up (weights, docs/scrappy-modules.md).
const SCRAPPY_DIG_FINDS: Array = [["scrap_copper_pipe", 25], ["scrap_wire_coil", 25], ["mat_electronic_parts", 20],
	["sealed_crate", 15], ["find_brass_figurine", 15]]
var _dig_count: int = 0


## Shovel arm: a find comes out of the ground where he dug.
func _on_scrappy_dug_up(at: Vector3) -> ScrapItem:
	if yard_stashes == null:
		return null
	_dig_count += 1
	# Walt's papers come first (docs/walts-legacy.md).
	if _legacy.paper_from("dig", 0.0) and _walt_papers_lying() == null:
		var papers: ScrapItem = _spawn_walt_papers(at)
		if papers != null:
			_dust(at, 12, 0.25)
			return papers
	var curio: ScrapItem = _maybe_spawn_curiosity("dig", at)
	if curio != null:
		if story_director != null:
			story_director.say_event("dig")
		return curio
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("scrappy-dig-%d-%d" % [_dig_count, int(at.x * 10.0)])
	var roll: int = rng.randi_range(1, 100)
	var item_id: String = SCRAPPY_DIG_FINDS[0][0]
	for entry: Array in SCRAPPY_DIG_FINDS:
		roll -= int(entry[1])
		if roll <= 0:
			item_id = str(entry[0])
			break
	var item: ScrapItem = yard_stashes.spawn_found(item_id, at)
	if item != null:
		_dust(at, 12, 0.25)
		_sound("rummage", -6.0)
		feedback_toast.show_message(tr("scrappy.dig.found").format({"item": item.get_display_name()}), true)
		if story_director != null:
			story_director.say_event("dig")
	return item


## A job in work mode is done (docs/scrappy-work.md): effects, sounds, titles.
func _on_scrappy_job_done(activity: Dictionary) -> Dictionary:
	var kind: String = str(activity.get("kind", ""))
	if not kind.begins_with("job_") or scrappy.jobs == null:
		return {}
	var job_kind: String = kind.trim_prefix("job_")
	var rank_before: int = scrappy.jobs.get_rank(job_kind)
	var result: Dictionary = scrappy.jobs.finish(scrappy, activity)
	_show_scrappy_cargo()
	match job_kind:
		"warden":
			var machine: Node3D = activity.get("machine")
			if machine != null and is_instance_valid(machine):
				_scrappy_point_at(machine.global_position)
			feedback_toast.show_message(tr("scrappy.warden.report").format(
				{"machine": tr(_machine_label(machine))}), false)
		"deliver", "collect":
			if int(result["count"]) > 0:
				_sound("clink", -12.0)
		"strip":
			if int(result["count"]) > 0:
				_sound("screw", -10.0)
	if story_director != null and int(result["count"]) > 0:
		story_director.say_event("job_" + job_kind)
	if scrappy.jobs.get_rank(job_kind) > rank_before:
		feedback_toast.show_message(tr("scrappy.rank_up").format({"title": scrappy.jobs.get_title(job_kind)}), true)
		scrappy.get_node("Animator").hop()
		if scrappy.days != null:
			scrappy.days.dance()
		_sound("scrappy_chirp", -2.0)
	return result


func _machine_label(machine: Node3D) -> String:
	if machine == null or not is_instance_valid(machine):
		return ""
	if machine.get("profile") != null and "name_key" in machine.get("profile"):
		return str(machine.get("profile").name_key)
	return YardBuilding.machine_name_key(machine)


var _point_marker: Label3D


## A big bobbing arrow over a spot for a few seconds (machine warden).
func _scrappy_point_at(at: Vector3) -> void:
	if _point_marker == null:
		_point_marker = Label3D.new()
		_point_marker.text = "!"
		_point_marker.font_size = 140
		_point_marker.outline_size = 24
		_point_marker.modulate = Color(1.0, 0.55, 0.25)
		_point_marker.outline_modulate = Color(0.2, 0.12, 0.08)
		_point_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_point_marker.no_depth_test = true
		_point_marker.pixel_size = 0.006
		_point_marker.name = "ScrappyPointer"
		add_child(_point_marker)
	_point_marker.global_position = at + Vector3(0, 2.6, 0)
	_point_marker.visible = true
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if is_instance_valid(_point_marker):
			_point_marker.visible = false)


## Spanner arm or toolbox body: hold actions within 4 m of him run faster.
func scrappy_hold_speed(_target: Interactable) -> float:
	if scrappy == null or not scrappy.is_active() or scrappy.build == null or not scrappy.build.has_assist():
		return 1.0
	if scrappy.life != null and scrappy.life.is_low():
		return 1.0
	if scrappy.global_position.distance_to(player.global_position) > SCRAPPY_ASSIST_REACH:
		return 1.0
	return SCRAPPY_ASSIST_SPEED


const SCRAPPY_ASSIST_REACH := 4.0
const SCRAPPY_ASSIST_SPEED := 1.4


## Post box body: he tells about every new order offer.
func _on_order_offered_for_scrappy(_order_id: String) -> void:
	if scrappy == null or not scrappy.is_active() or scrappy.build == null or not scrappy.build.has_mail():
		return
	feedback_toast.show_message(tr("scrappy.mail.offer"), true)
	_sound("scrappy_chirp", -6.0)
	if story_director != null:
		story_director.say_event("mail")


func _on_scrappy_part_found(part: ScrappyPart) -> void:
	if story_director != null:
		story_director.remember("part_" + part.id, "personal")
	feedback_toast.show_message(tr("scrappy.part_found").format({"part": tr(part.name_key)}), true)
	_sound("scrappy_chirp", -4.0)
	if story_director != null and not part.found_line.is_empty():
		story_director.say_line(part.found_line)


## Parts turn up as the yard grows (unlock conditions of the catalog).
func check_scrappy_parts() -> Array[ScrappyPart]:
	var found: Array[ScrappyPart] = []
	if scrappy == null or scrappy.build == null or scrappy.build.catalog == null \
			or not _story.has_flag(StoryDirector.FLAG_RESTORED):
		return found
	for part: ScrappyPart in scrappy.build.catalog.parts:
		if scrappy.build.owns(part.id) or not _scrappy_part_condition(part.unlock):
			continue
		if scrappy.build.add_part(part.id):
			found.append(part)
	return found


func _scrappy_part_condition(condition: String) -> bool:
	if condition == "start":
		return true
	var kind: String = condition.get_slice(":", 0)
	var value: String = condition.get_slice(":", 1)
	if kind == "level":
		return placed != null and placed.get_business_level() >= int(value)
	if kind in BusinessLevels.COUNTERS:
		return business != null and business.progress != null and business.progress.get_counter(kind) >= int(value)
	return business != null and business.is_condition_met(condition)


func _process(delta: float) -> void:
	_update_day(delta)
	_update_region(delta)
	_update_quarry()
	_update_rail(delta)
	_update_stats(delta)
	_update_scrappy_days(delta)
	_update_walt_legacy(delta)
	_parts_check_timer -= delta
	if _parts_check_timer <= 0.0:
		_parts_check_timer = 2.0
		check_scrappy_parts()
		_update_scrappy_tower()
	_sync_scrappy_charger()


## Where a Walt memory place is now (fixtures can be moved; docs/scrappy-memory.md).
func _walt_place(place: String) -> Variant:
	match place:
		"workbench":
			var bench: Node3D = _first_of_type("RepairBench") as Node3D
			return bench.global_position + bench.global_basis.z * 0.9 if bench != null else null
		"nail_heap":
			return nail_heap.global_position if nail_heap != null else null
		"counter":
			var counter: Interactable = _first_of_type("SellStation")
			return counter.get_interaction_point() if counter != null else null
	return null


## Things Scrappy may wander to and look at: loose finds and unsearched sources.
func _explore_candidates() -> Array:
	var result: Array = []
	for target: Interactable in _objects.values():
		if not target.is_interaction_available():
			continue
		if target is ScrapItem and (target as ScrapItem).get_state() == ScrapItem.State.IN_WORLD:
			result.append(target)
		elif target is SearchSource:
			result.append(target)
	return result


func _report_story_event(target_id: String, result: Dictionary) -> void:
	if story_director == null:
		return
	var target: Interactable = _objects.get(target_id)
	if not result.get("success", false):
		if not str(result.get("message_key", "")).is_empty():
			story_director.on_refused()
		return
	if target is ScrapItem and (target as ScrapItem).get_state() == ScrapItem.State.CARRIED:
		story_director.on_item_picked_up((target as ScrapItem).definition)
		if _inventory.get_used_slots() >= _inventory.get_capacity():
			story_director.on_basket_full()
	elif target is SearchSource:
		story_director.on_searched()
	elif target is DismantleStation:
		story_director.on_dismantled()
	elif target is ScrappyHeadSite or target is RedToolbox:
		_dust(target.get_interaction_point(), 10, 0.22)
		_sound("creak" if target is ScrappyHeadSite else "clink")


func _on_letter_closed() -> void:
	_sound("paper")
	if story_director != null:
		story_director.on_letter_closed()
	if _letter_from_pause:
		_letter_from_pause = false
		pause_menu.open()
	else:
		_close_modal()


func _on_letter_requested() -> void:
	_letter_from_pause = true
	pause_menu.close()
	letter_panel.open()


func _on_follow_toggled(following: bool) -> void:
	_sound("scrappy_chirp", -4.0)
	scrappy.get_node("Animator").hop()
	if story_director != null:
		story_director.on_follow_toggled(following)


func _on_scrappy_explored(target: Node3D) -> void:
	if story_director != null:
		story_director.on_explored(target)


## Staging of the repair: camera closes in, sparks, Scrappy wakes and talks.
func _on_scrappy_restored() -> void:
	if scrappy == null:
		return
	_staging = true
	_set_gameplay_input(false)
	var bench: Interactable = _first_of_type("RepairBench")
	var spot: Vector3 = Vector3(10.5, 0.0, -13.0)
	if bench != null:
		spot = bench.global_position + bench.global_basis.z * 1.2
	scrappy.global_position = spot
	camera_rig.focus_on(scrappy, 8.5)
	_sound("spark")
	for index: int in 4:
		get_tree().create_timer(0.25 * index).timeout.connect(_repair_sparks.bind(spot))
	await get_tree().create_timer(1.2).timeout
	_sound("scrappy_wake")
	var to_player: Vector3 = player.global_position - spot
	scrappy.activate(spot, atan2(to_player.x, to_player.z))
	scrappy.get_node("Animator").hop()
	take_photo("scrappy_awake", spot, 2.0)
	_dust(spot, 10, 0.2)
	if story_director != null:
		story_director.play_wake_sequence()
	await get_tree().create_timer(1.4).timeout
	camera_rig.end_focus()
	_staging = false
	if not _modal_open:
		_set_gameplay_input(true)


func _repair_sparks(at: Vector3) -> void:
	if fx != null and fx.has_method("sparks"):
		fx.sparks(at + Vector3(0, 0.5, 0), 12)
	_sound("spark", -6.0)


# --- Neighbors' deliveries ---------------------------------------------------

func _setup_deliveries(saved: Dictionary) -> void:
	if deliveries == null:
		return
	deliveries.setup(_upgrades)
	deliveries.item_spawned.connect(_on_delivery_item_spawned)
	deliveries.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	deliveries.delivery_arrived.connect(_on_delivery_arrived)
	deliveries.apply_save_state(saved)


func _on_delivery_item_spawned(item: ScrapItem) -> void:
	if _objects.has(item.object_id):
		push_error("OldYard: duplicate delivered object_id '%s'." % item.object_id)
		return
	_objects[item.object_id] = item
	item.interaction_state_changed.connect(func(_target: Interactable) -> void:
		if story_director != null:
			story_director.refresh_notes())


func _on_delivery_arrived(entry: Dictionary, items: Array) -> void:
	for member: YardWorker in get_staff():
		member.on_delivery_arrived()
	for item: Variant in items:
		if item is Node3D:
			_dust((item as Node3D).global_position, 6, 0.14)
	# Bought goods (docs/scrap-intake.md) were announced at the scale already;
	# deliveries without a sender (tools, tests) need no message either.
	if bool(entry.get("bought", false)) or str(entry.get("sender", "")).is_empty():
		_sound("thud", -6.0)
		return
	feedback_toast.show_message(tr("ui.delivery.arrived").format({
		"sender": tr(str(entry.get("sender", ""))), "note": tr(str(entry.get("note", "")))}))
	_sound("van_horn", -8.0)
	get_tree().create_timer(0.6).timeout.connect(_sound.bind("delivery", -4.0))
	if story_director != null:
		story_director.on_delivery()
	_neighbor_extra(entry)


# --- Searchable yard fixtures (block 4) ----------------------------------------

func _setup_stashes(saved: Dictionary) -> void:
	if yard_stashes == null:
		return
	yard_stashes.item_spawned.connect(_on_runtime_item_spawned)
	yard_stashes.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	yard_stashes.searched.connect(_on_stash_searched)
	yard_stashes.apply_save_state(saved)
	yard_stashes.setup(self, player)


func _on_stash_searched(stash_id: String, items: Array) -> void:
	if _legacy.paper_from("stash", randf()):
		var body: Node3D = yard_stashes.get_body(stash_id)
		if body != null:
			_spawn_walt_papers(body.global_position + Vector3(0.6, 0.1, 0.6))
	var stash_body: Node3D = yard_stashes.get_body(stash_id)
	if stash_body != null:
		_maybe_spawn_curiosity("stash", stash_body.global_position + Vector3(-0.6, 0.1, 0.6))
		_maybe_spawn_restoration("stash", stash_body.global_position + Vector3(0.7, 0.1, -0.7))
	for item: Variant in items:
		if item is Node3D:
			_dust((item as Node3D).global_position, 5, 0.12)
	_sound("clink", -8.0)
	if story_director != null:
		story_director.refresh_notes()


# --- Neighbor orders (F1) -----------------------------------------------------

func _setup_orders(saved: Dictionary) -> void:
	if yard_orders == null:
		return
	yard_orders.apply_save_state(saved)
	yard_orders.setup(_story, _upgrades, placed)
	yard_orders.order_offered.connect(_on_order_offered)
	yard_orders.order_completed.connect(_on_order_completed)
	yard_orders.order_expired.connect(_on_order_expired)


func _on_order_offered(order_id: String) -> void:
	var title: String = order_id
	if yard_orders.table != null:
		var definition: OrderDefinition = yard_orders.table.get_definition(order_id)
		if definition != null:
			title = tr(definition.title_key)
	feedback_toast.show_message(tr("ui.order.new_offer").format({"title": title}), true)


func _on_order_completed(order_id: String, reward: int) -> void:
	var title: String = order_id
	if yard_orders.table != null:
		var definition: OrderDefinition = yard_orders.table.get_definition(order_id)
		if definition != null:
			title = tr(definition.title_key)
			var neighbor_id: String = Neighbors.id_from_client(definition.client_key)
			if not neighbor_id.is_empty():
				var tip: int = roundi(reward * neighbors.get_order_tip(neighbor_id))
				neighbors.add_points(neighbor_id, Neighbors.ORDER_POINTS)
				if tip > 0:
					_wallet.credit(tip, _wallet.next_transaction_id("tip"), "ui.ledger.neighbor_tip")
					feedback_toast.show_message(tr("ui.neighbor.tip").format({"name": tr(definition.client_key),
						"credits": tip}))
			_story_order_done(order_id)
			if not definition.freight:
				_goal_note("orders")
			elif not RailSiding.is_rail_order(definition):
				_goal_note("truck_orders")
			var project_place: String = RegionProjects.place_of_order(order_id)
			if not project_place.is_empty():
				_check_project(project_place)
	feedback_toast.show_message(tr("ui.order.completed").format({"title": title, "credits": reward}), true)


func _on_order_expired(order_id: String) -> void:
	var title: String = order_id
	if yard_orders.table != null:
		var definition: OrderDefinition = yard_orders.table.get_definition(order_id)
		if definition != null:
			title = tr(definition.title_key)
	feedback_toast.show_message(tr("ui.order.expired").format({"title": title}), false)


# --- Staff: Juri (P3a) and Hanna (docs/second-employee.md) ---------------------

func _staff_carries(object_id: String) -> bool:
	for member: YardWorker in get_staff():
		if member.is_carrying(object_id):
			return true
	return false


## All yard workers of the scene, Juri first.
func get_staff() -> Array[YardWorker]:
	var staff: Array[YardWorker] = []
	for member: YardWorker in [worker, worker2, worker3, worker4]:
		if member != null:
			staff.append(member)
	return staff


func _setup_worker(saved: Dictionary, saved2: Dictionary = {}, saved3: Dictionary = {},
		saved4: Dictionary = {}) -> void:
	_work_claims = WorkClaims.new()
	for member: YardWorker in get_staff():
		_work_claims.register(member)
	if worker != null:
		_setup_one_worker(worker, saved)
	if worker2 != null:
		_setup_one_worker(worker2, saved2)
	if worker3 != null:
		_setup_one_worker(worker3, saved3)
	if worker4 != null:
		_setup_one_worker(worker4, saved4)
	_check_staff_arrivals()


func _setup_one_worker(member: YardWorker, saved: Dictionary) -> void:
	member.claims = _work_claims
	member.setup(_wallet, _objects, deliveries)
	_connect_trip_driver(member)
	member.stashes = yard_stashes
	member.orders = yard_orders
	member.rest_provider = _bench_rest_spot
	member.machines_provider = _chain_machines
	member.outputs_provider = _chain_outputs
	member.machine_channel_provider = _incoming_channel
	member.storages_provider = _placed_storages
	member.work_factor_provider = _work_factor_at
	member.bins_provider = func() -> Array: return placed.get_nodes_of("collection_bin") if placed != null else []
	member.bays_provider = func() -> Array: return placed.get_nodes_of("wreck_bay") if placed != null else []
	member.docks_provider = func() -> Array: return placed.get_nodes_of("loading_dock") if placed != null else []
	member.fed_machine.connect(func(machine: Node3D, _count: int) -> void:
		_dust(machine.global_position + Vector3(0, 1.0, 0), 5, 0.12)
		_sound("clink", -10.0))
	if placed != null:
		member.navigation = placed.navigation
		member.ground_factor = placed.get_ground_factor
	member.set_upgrades(_upgrades)
	member.apply_save_state(saved)
	member.picked_up.connect(_on_worker_picked_up.bind(member))
	member.sold.connect(_on_worker_sold.bind(member))
	member.remark.connect(_on_worker_remark.bind(member))
	member.presence_changed.connect(_on_worker_presence_changed.bind(member))
	member.dismantled.connect(_on_worker_dismantled.bind(member))
	member.pried_open.connect(func(crate: ScrapItem) -> void:
		_dust(crate.global_position, 12, 0.25)
		_sound("pry", -4.0)
		if sound_fx != null:
			sound_fx.play_burst("pop", 3, 0.1, -8.0))
	var animator: Node = member.get_node_or_null("Animator")
	if animator != null:
		animator.setup(member, member, member.get_node("VisualRoot/PlaceholderModel"))
		animator.footstep.connect(func(_at: Vector3) -> void: _sound("step", -16.0))
		_update_worker_load(member)
	var bubble: Control = _bubble_for(member)
	if bubble != null:
		bubble.setup(camera_rig.get_camera(), member.get_node("SpeechAnchor"))


## Every worker gets a speech bubble of their own (Juri uses the scene's).
func _bubble_for(member: YardWorker) -> Control:
	if staff_bubble == null:
		return null
	if member == worker:
		return staff_bubble
	if not _staff_bubbles.has(member):
		var bubble: Control = staff_bubble.duplicate()
		bubble.name = "StaffBubble_" + member.name
		# Right beside the template: below letters, books and menus.
		staff_bubble.add_sibling(bubble)
		_staff_bubbles[member] = bubble
	return _staff_bubbles[member]


## Workers who arrive on conditions (Hanna: Juri hired and a press standing).
func _check_staff_arrivals() -> void:
	for member: YardWorker in get_staff():
		if member.get_presence() != YardWorker.Presence.ABSENT or not member.arrives_on_conditions():
			continue
		var profile: EmployeeProfile = member.profile
		var ready: bool = true
		if not profile.requires_hired.is_empty():
			ready = false
			for other: YardWorker in get_staff():
				if other.profile != null and other.profile.id == profile.requires_hired and other.is_hired():
					ready = true
		if ready and not profile.requires_placed.is_empty():
			ready = placed != null and placed.count_placed(profile.requires_placed) > 0
		if ready and not profile.requires_owned.is_empty():
			ready = _upgrades != null and _upgrades.is_owned(profile.requires_owned)
		if ready:
			member.arrive()


func _update_worker_load(member: YardWorker = worker) -> void:
	if member == null:
		return
	var animator: Node = member.get_node_or_null("Animator")
	if animator != null and animator.has_method("set_load"):
		animator.set_load(float(member.get_carried_items().size()) / float(maxi(member.get_carry_capacity(), 1)))


func _on_worker_picked_up(item: ScrapItem, member: YardWorker) -> void:
	var animator: Node = member.get_node_or_null("Animator")
	if animator != null:
		animator.play_pickup()
	_sound(item.definition.pickup_sound, -8.0)
	if fx != null and animator != null:
		fx.fly_to(item.get_node("VisualRoot"), animator.get_basket_position, animator.bump_basket)
	_update_worker_load(member)
	if story_director != null:
		story_director.refresh_notes()


func _on_worker_sold(count: int, total: int, wage: int, member: YardWorker) -> void:
	_note_sold(count)
	_update_worker_load(member)
	_sound("kaching", -7.0)
	if fx != null and member.counter_spot != null:
		var counter: Interactable = _first_of_type("SellStation")
		fx.coins(counter.get_interaction_point() if counter != null else member.counter_spot.global_position,
			2 + total / 4)
	feedback_toast.show_message(tr("ui.staff.sold").format({"name": member.get_display_name(), "count": count,
		"total": total, "wage": wage, "net": total - wage}), true)


func _on_worker_remark(line_key: String, member: YardWorker) -> void:
	# A new remark replaces an unfinished one; idle chatter never interrupts.
	var bubble: Control = _bubble_for(member)
	if bubble == null or not member.visible:
		return
	if line_key.contains(".idle.") and bubble.is_speaking():
		return
	# One employee talks at a time; bubbles never pile up on the screen.
	for other: Control in _staff_bubbles.values():
		if other != bubble and other.is_speaking():
			return
	bubble.say(tr(line_key))


func _on_worker_presence_changed(presence: YardWorker.Presence, member: YardWorker) -> void:
	_dust(member.global_position, 8, 0.18)
	_update_worker_load(member)
	var first_ever: bool = member == worker and not _story.has_flag(StoryDirector.FLAG_FIRST_HIRE)
	if presence == YardWorker.Presence.HIRED and not _restoring and story_director != null and member.profile != null:
		story_director.remember("hired_" + member.profile.id, "long")
	if presence == YardWorker.Presence.AVAILABLE and (first_ever or member != worker) and not _restoring \
			and not member.is_hired():
		feedback_toast.show_message(tr("ui.staff.appeared").format({"name": member.get_display_name()}))
	_check_staff_arrivals()


func _on_staff_result(result: Dictionary) -> void:
	_show_result(result)
	if not result.get("success", false):
		_sound("nope", -4.0)
		return
	match result.get("message_key", ""):
		"ui.staff.hired":
			_sound("kaching", -6.0)
			_check_staff_arrivals()
			if story_director != null:
				story_director.on_staff_hired()
			take_photo("first_worker", player.global_position)
		"ui.staff.dismissed":
			_sound("thud", -6.0)
			if story_director != null:
				story_director.on_staff_dismissed()
		_:
			_sound("switch", -4.0)


# --- Placed objects and the first machine (P3b, build system) ---------------

func get_placed() -> PlacedObjects:
	return placed


func _setup_placed(saved: Dictionary) -> void:
	if placed == null:
		return
	placed.setup(_upgrades, _wallet, _story)
	placed.object_placed.connect(_on_object_placed)
	placed.object_removed.connect(_on_object_removed)
	placed.changed.connect(_update_reserved_sign)
	placed.protected_provider = _loose_scrap_cells
	placed.validator.hint_source = _placement_hints
	# Bought land first: objects saved on it must fit the bigger plot.
	if expansion != null and _upgrades.is_owned(expansion.ware_id):
		expansion.apply(true)
		placed.set_buildable_area(expansion.buildable_area)
		# The player may have been saved on the new land.
		player.valid_area = expansion.buildable_area
	_restoring = true
	for note: String in placed.apply_save_state(saved):
		_note(note)
	var yard: Variant = saved.get("yard", {})
	_saved_yard = (yard as Dictionary).duplicate() if typeof(yard) == TYPE_DICTIONARY else {}
	_adopt_yard()
	# Fixtures adopted later (Walt's cabinet) take their saved spot themselves.
	var early: Dictionary = _saved_yard.duplicate()
	early.erase(CABINET_UID)
	early.erase(STAND_UID)
	for note: String in placed.apply_yard_state(early):
		_note(note)
	_lay_sales_apron()
	_restoring = false
	placed.access_provider = _access_points
	placed.access_origin = Vector3(8.0, 0.0, -2.5)
	placed.rebuild_navigation()
	_after_layout_change()
	placed.changed.connect(_after_layout_change)
	var saved_links: Variant = saved.get("links", [])
	for note: String in placed.links.apply_save_state(saved_links if typeof(saved_links) == TYPE_ARRAY else []):
		_note(note)
	placed.links.link_blocked.connect(_on_link_blocked)
	placed.changed.connect(_check_staff_arrivals)
	_upgrades.upgrade_purchased.connect(_on_upgrade_for_expansion)
	placed.links.changed.connect(_sync_press_channels)
	_sync_press_channels()
	placed.changed.connect(_apply_building_effects)
	_apply_building_effects()
	placed.links.linked.connect(func(_link_id: int) -> void:
		if story_director != null and not _restoring:
			story_director.on_linked())
	_update_reserved_sign()


func _on_link_blocked(_link_id: int, blocked: bool) -> void:
	feedback_toast.show_message(tr("build.link_blocked" if blocked else "build.link_free"), not blocked)


## Fixtures on bought land become movable like the rest of the yard.
const EXPANSION_NAMES: Dictionary = {"KrullsWreck": "yard.krulls_wreck", "KrullsHeap": "yard.krulls_heap",
	"TyreTower": "yard.tyre_tower", "DeadTree": "yard.dead_tree", "Rock": "yard.rock"}


func _adopt_expansion() -> void:
	if expansion == null or not expansion.is_owned():
		return
	for node: Node3D in expansion.get_fixtures():
		var uid: String = "yard_" + node.name.to_snake_case()
		if placed.is_adopted(uid):
			continue
		var name_key: String = "yard.expansion_fixture"
		for prefix: String in EXPANSION_NAMES:
			if node.name.begins_with(prefix):
				name_key = EXPANSION_NAMES[prefix]
		placed.adopt(node, uid, name_key, true)
		_fixtures[uid] = node


func _on_upgrade_for_expansion(definition: UpgradeDefinition) -> void:
	if expansion != null and definition.id == expansion.ware_id and not expansion.is_owned():
		_open_expansion()


## The land was just bought: fence moves, build area and paths grow.
func _open_expansion() -> void:
	expansion.apply(true)
	placed.set_buildable_area(expansion.buildable_area)
	player.valid_area = expansion.buildable_area
	_adopt_expansion()
	# Disabled barriers leave the physics space with the next physics step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	placed.rebuild_navigation()
	_after_layout_change()
	feedback_toast.show_message(tr("ui.expansion.opened"), true)
	take_photo("expansion", Vector3(expansion.land_area.position.x + 4.0, 0, -8.0), 1.5)
	for index: int in 8:
		_dust(Vector3(expansion.land_area.position.x, 0, -2.0 - index * 4.5), 10, 0.3)
	_sound("thud", -2.0)
	if story_director != null:
		story_director.say_event("expansion_opened", true)


## Everything built into the yard becomes movable in build mode
## (docs/building-system.md): buildings, props, stations, the pallet, the heap.
const YARD_FIXTURES: Array = [
	["LevelGeometry/Walls/WorkshopShed", "yard.workshop", true],
	["LevelGeometry/Walls/SalesKiosk", "yard.kiosk", true],
	["LevelGeometry/Walls/WallSegment", "yard.wall", true],
	["LevelGeometry/Walls/Girder0", "yard.girder", true],
	["LevelGeometry/Walls/Girder1", "yard.girder", true],
	["LevelGeometry/Walls/Girder2", "yard.girder", true],
	["LevelGeometry/Walls/Girder3", "yard.girder", true],
	["LevelGeometry/Obstacles/StorageZoneA/Crates1", "yard.crates", true],
	["LevelGeometry/Obstacles/StorageZoneA/Crates2", "yard.crates", true],
	["LevelGeometry/Obstacles/StorageZoneA/Shelf", "yard.shelf", true],
	["LevelGeometry/Obstacles/StorageZoneA/Barrels", "yard.barrels", true],
	["LevelGeometry/Obstacles/StorageZoneA/SmallScrapPile", "yard.scrap_pile", true],
	["LevelGeometry/Obstacles/ScrapYardB/LargeScrapHeap", "yard.scrap_heap_large", true],
	["LevelGeometry/Obstacles/ScrapYardB/SmallScrapHeap", "yard.scrap_heap_small", true],
	["LevelGeometry/Obstacles/ScrapYardB/CarWreck", "yard.car_wreck", true],
	["LevelGeometry/Obstacles/ScrapYardB/EngineBlock", "yard.engine_block", true],
	["LevelGeometry/Obstacles/ScrapYardB/Container", "yard.container", true],
	["LevelGeometry/Obstacles/WorkAreaD/Pallets", "yard.pallets", true],
	["LevelGeometry/Obstacles/WorkAreaD/Tyres", "yard.tyres", true],
	["LevelGeometry/Obstacles/WaltsWheelbarrow", "yard.wheelbarrow", true],
	["LevelGeometry/Obstacles/Planter", "yard.planter", true],
	["TestObjects/SellStation", "yard.sell_counter", true],
	["TestObjects/OrderDesk", "yard.order_desk", true],
	["TestObjects/Workbench", "yard.workbench", true],
	["TestObjects/DismantleStation", "yard.dismantle_table", true],
	["TestObjects/InspectTestObject", "yard.notice_board", true],
	["TestObjects/UseTestObject", "yard.floodlight", true],
	["TestObjects/source_small_scrap_pile_01", "yard.source_pile", true],
	["TestObjects/source_old_toolbox_01", "yard.source_toolbox", true],
	["TestObjects/source_storage_crate_01", "yard.source_crate", true],
	["TestObjects/source_rusted_drum_01", "yard.source_drum", true],
	["TestObjects/ScrappyHeadSite", "yard.head_heap", true],
	["TestObjects/RedToolbox", "yard.red_toolbox", true],
	["TestObjects/WaltMachineSite", "legacy.site.name", true, Vector2i(12, 8)],
	["DropOffSpot", "yard.drop_off", false, Vector2i(6, 4)],
	["NailHeap", "yard.nail_heap", false, Vector2i(4, 4)],
	["DeliveryArea/tool_crowbar", "yard.tool_crowbar", false, Vector2i(2, 2)],
	["DeliveryArea/tool_hoist", "yard.tool_hoist", false, Vector2i(3, 3)],
	["DeliveryArea/upgrade_handcart", "yard.tool_handcart", false, Vector2i(3, 4)],
]

const APRON_FLAG := "sales_apron_laid"
## Walt's old concrete sales area (6 x 5 m) in front of the kiosk.
const APRON_RECT := Rect2(8.5, -8.0, 6.0, 5.0)


## The sales area used to be painted on the ground; now it is laid once as
## concrete slabs that can be moved, stored or sold back like any path.
func _lay_sales_apron() -> void:
	if _story == null or _story.has_flag(APRON_FLAG) or placed == null:
		return
	_story.set_flag(APRON_FLAG)
	var definition: PlaceableDefinition = placed.catalog.get_definition("paths_concrete")
	if definition == null:
		return
	for x: int in int(APRON_RECT.size.x):
		for z: int in int(APRON_RECT.size.y):
			var center := Vector3(APRON_RECT.position.x + 0.5 + x, 0.0, APRON_RECT.position.y + 0.5 + z)
			var anchor: Vector2i = BuildGrid.anchor_for(definition, center, 0)
			if not placed.check_placement(definition, anchor, 0)["ok"]:
				continue
			placed.grant("paths_concrete")
			placed.place("paths_concrete", anchor, 0)


## uid -> node of adopted yard fixtures.
var _fixtures: Dictionary = {}
## Saved moves of the yard fixtures (for fixtures adopted after the layout).
var _saved_yard: Dictionary = {}
## Helper spots relative to the fixture they belong to: spot -> [fixture node, local transform].
var _spot_links: Dictionary = {}


func _adopt_yard() -> void:
	_prepare_walt_site()
	for fixture: Array in YARD_FIXTURES:
		var node: Node3D = get_node_or_null(str(fixture[0])) as Node3D
		if node == null or (node == walt_site and _legacy.is_running()):
			continue
		var uid: String = "yard_" + node.name.to_snake_case()
		var size: Vector2i = fixture[3] if fixture.size() > 3 else Vector2i.ZERO
		placed.adopt(node, uid, str(fixture[1]), bool(fixture[2]), size)
		_fixtures[uid] = node
	_add_lanterns()
	_adopt_expansion()
	if worker == null:
		return
	var links: Array = [[worker.counter_spot, "TestObjects/SellStation"], [worker.station_spot, "TestObjects/DismantleStation"],
		[worker.rest_spot, "DropOffSpot"], [worker.cart_spot, "DeliveryArea/upgrade_handcart"],
		[worker2.rest_spot if worker2 != null else null, "DropOffSpot"],
		[worker2.wait_spot if worker2 != null else null, "DropOffSpot"],
		[worker3.rest_spot if worker3 != null else null, "DropOffSpot"],
		[worker3.wait_spot if worker3 != null else null, "DropOffSpot"],
		[worker4.rest_spot if worker4 != null else null, "DropOffSpot"],
		[worker4.wait_spot if worker4 != null else null, "DropOffSpot"],
		[worker.crowbar_spot, "DeliveryArea/tool_crowbar"], [worker.hoist_spot, "DeliveryArea/tool_hoist"]]
	for link: Array in links:
		var spot: Node3D = link[0]
		var owner_node: Node3D = get_node_or_null(str(link[1])) as Node3D
		if spot != null and owner_node != null:
			_spot_links[spot] = [owner_node, owner_node.global_transform.affine_inverse() * spot.global_transform]


## Helper spots follow the station, pallet or tool they belong to.
func _update_staff_spots() -> void:
	for spot: Node3D in _spot_links:
		var link: Array = _spot_links[spot]
		spot.global_transform = (link[0] as Node3D).global_transform * (link[1] as Transform3D)


func _fixture_uid_of(node: Node) -> String:
	for uid: String in _fixtures:
		var fixture: Node = _fixtures[uid]
		if fixture == node or fixture.is_ancestor_of(node):
			return uid
	return ""


func _fixture_uid_near(spot: Node3D) -> String:
	if _spot_links.has(spot):
		return _fixture_uid_of(_spot_links[spot][0])
	return ""


## Places that must stay reachable from the gate after any build action.
func _access_points() -> Array:
	var points: Array = []
	for target: Interactable in _objects.values():
		if target is ScrapItem or not target.is_inside_tree() or not target.is_interaction_available():
			continue
		points.append({"position": target.get_interaction_point(), "name": target.name_key,
			"uid": _fixture_uid_of(target)})
	if deliveries != null:
		points.append({"position": deliveries.global_position + deliveries.global_basis.z * 1.4,
			"name": "yard.drop_off", "uid": _fixture_uid_of(deliveries)})
	return points


func _on_object_placed(uid: String, node: Node3D) -> void:
	if not _restoring and (node is ScrapPress or node is SortingMachine or node is CableStripper or node is CarPress
			or node is ShredderMachine or node is MagnetCollector or node is WreckBay):
		neighbors.add_news("machine", clock.day)
	if node is MagnetCollector:
		_setup_magnet(node as MagnetCollector)
	elif node is ScrapPress:
		_setup_press(node as ScrapPress, uid)
	elif node is SortingMachine:
		_setup_sorter(node as SortingMachine, uid)
	elif node is LoadingDock:
		_setup_loading_dock(node as LoadingDock, uid)
	elif node is BalePallet:
		_setup_bale_pallet(node as BalePallet, uid)
	elif node is ScrapIntake:
		_setup_intake(node as ScrapIntake, uid)
	elif node is CableStripper:
		_setup_stripper(node as CableStripper, uid)
	elif node is WreckBay:
		_setup_wreck_bay(node as WreckBay, uid)
	elif node is CarPress:
		_setup_car_press(node as CarPress, uid)
	elif node is YardBuilding:
		_setup_building(node as YardBuilding, uid)
	elif node is CollectionBin:
		_setup_collection_bin(node as CollectionBin, uid)
	elif node is EverythingOMatic:
		_setup_shredder(node as ShredderMachine, uid)
		(node as EverythingOMatic).quirk.connect(_on_machine_quirk)
	elif node is ShredderMachine:
		_setup_shredder(node as ShredderMachine, uid)
	for storage: Node in node.find_children("*", "PlacedStorage", true, false):
		(storage as PlacedStorage).objects = _objects
		(storage as PlacedStorage).context = _context
		_setup_storage_supply(storage as PlacedStorage)
	if not _restoring:
		_dust(node.global_position, 16, 0.32)
		_sound("thud", -2.0)
		if story_director != null:
			for entry: Dictionary in placed.get_entries():
				if entry["uid"] == uid:
					story_director.on_placed((entry["def"] as PlaceableDefinition).id)


func _on_object_removed(_uid: String) -> void:
	if magnet != null and not is_instance_valid(magnet):
		magnet = null
	for entry: Dictionary in placed.get_entries():
		if entry["node"] is MagnetCollector:
			return
	if magnet != null and magnet.is_queued_for_deletion():
		magnet = null
		if story_director != null:
			story_director.bind_magnet(null)


func _verify_storages() -> void:
	if placed == null:
		return
	for entry: Dictionary in placed.get_entries():
		for storage: Node in (entry["node"] as Node).find_children("*", "PlacedStorage", true, false):
			for note: String in (storage as PlacedStorage).verify_contents():
				_note(note)


## Presses and the sorting machine for Juri's processing chain.
func _chain_machines() -> Array[Node3D]:
	var machines: Array[Node3D] = []
	if placed == null:
		return machines
	machines.append_array(_press_nodes())
	machines.append_array(placed.get_nodes_of("cable_stripper"))
	machines.append_array(placed.get_nodes_of("shredder"))
	machines.append_array(placed.get_nodes_of("everything_o_matic"))
	# The sorting machine only makes sense for Juri when a belt takes something
	# away from it; otherwise its bins would just fill up.
	for sorter: Node3D in placed.get_nodes_of("sorter"):
		if not _linked_channels(sorter).is_empty():
			machines.append(sorter)
	# Bales go to the loading dock instead of the counter once a truck and a
	# driver are there (docs/freight-truck.md).
	if _driver_hired():
		for dock: Node3D in placed.get_nodes_of("loading_dock"):
			if (dock as LoadingDock).has_truck():
				machines.append(dock)
	# While the freight wagon is in, bales go to the rail ramp (docs/region.md).
	if rail_ramp != null and rail.wagon_here:
		machines.append(rail_ramp)
	return machines


func _driver_hired() -> bool:
	for member: YardWorker in get_staff():
		if member.is_hired() and member.profile != null and member.profile.focus == "freight":
			return true
	return false


## What Juri may fetch from machines: bales on press trays, and pieces in
## sorter bins that no belt takes away.
func _chain_outputs() -> Array[ScrapItem]:
	var items: Array[ScrapItem] = []
	if placed == null:
		return items
	for press: Node3D in _press_nodes():
		if _linked_channels(press).is_empty():
			items.append_array((press as ScrapPress).get_output_items())
	for pallet: Node3D in placed.get_nodes_of("bale_pallet"):
		items.append_array((pallet as BalePallet).get_output_items())
	# Cable stripper: bright copper always; pass-through pieces only when no
	# belt takes them on (docs/cable-stripper.md).
	for stripper: Node3D in placed.get_nodes_of("cable_stripper"):
		if _linked_channels(stripper).is_empty():
			items.append_array((stripper as CableStripper).get_output_items())
		else:
			items.append_array((stripper as CableStripper).get_stripped_items())
	for car_press: Node3D in placed.get_nodes_of("car_press"):
		if _linked_channels(car_press).is_empty():
			items.append_array((car_press as CarPress).get_output_items())
	for shredder: Node3D in placed.get_nodes_of("shredder") + placed.get_nodes_of("everything_o_matic"):
		if _linked_channels(shredder).is_empty():
			items.append_array((shredder as ShredderMachine).get_output_items())
	for sorter: Node3D in placed.get_nodes_of("sorter"):
		var linked: PackedStringArray = _linked_channels(sorter)
		for group: MaterialGroup in (sorter as SortingMachine).profile.groups:
			if not linked.has(group.id):
				items.append_array((sorter as SortingMachine).get_output_items(group.id))
	return items


func _linked_channels(machine: Node3D) -> PackedStringArray:
	var channels: PackedStringArray = []
	var uid: String = str(machine.name)
	for link: Dictionary in placed.links.get_links():
		if link["from"] == uid and not link["blocked"]:
			channels.append(str(link["channel"]))
	return channels


func _incoming_channel(machine: Node3D) -> String:
	if placed == null or machine == null:
		return ""
	var uid: String = str(machine.name)
	for link: Dictionary in placed.links.get_links():
		if link["to"] == uid and not link["blocked"]:
			return str(link["channel"])
	return ""


## Juri waits on a bench if there is one (the nearest to the pallet).
func _bench_rest_spot() -> Dictionary:
	if placed == null:
		return {}
	var best: Dictionary = {}
	var best_distance: float = INF
	var anchor: Vector3 = deliveries.global_position if deliveries != null else Vector3.ZERO
	for node: Node3D in placed.get_nodes_of("decor_bench"):
		var seat: Vector3 = node.global_position + node.global_basis.z * 0.75
		var distance: float = seat.distance_to(anchor)
		if distance < best_distance:
			best_distance = distance
			best = {"position": seat, "yaw": node.global_rotation.y}
	return best


func _physics_process(_delta: float) -> void:
	if placed == null:
		return
	player.speed_factor = placed.get_ground_factor(player.global_position)


func _update_reserved_sign() -> void:
	if reserved_sign != null and placed != null:
		reserved_sign.visible = placed.count_placed("magnet_collector") == 0


func _setup_magnet(machine: MagnetCollector) -> void:
	magnet = machine
	magnet.setup(_upgrades, _objects, nail_heap)
	magnet.item_spawned.connect(_on_magnet_item_spawned)
	magnet.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	magnet.piece_collected.connect(_on_magnet_piece_collected)
	magnet.refilled.connect(_on_magnet_refilled)
	var animator: Node = magnet.get_node_or_null("Animator")
	if animator != null:
		animator.touched_down.connect(func() -> void: _sound("clink", -12.0))
	if story_director != null and story_director.has_method("bind_magnet") and not _restoring:
		story_director.bind_magnet(magnet)
		story_director.on_machine_installed()


## The scrap press (docs/scrap-press.md): bales join the registry.
func _setup_press(press: ScrapPress, uid: String) -> void:
	press.item_spawned.connect(_on_runtime_item_spawned)
	press.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	press.setup(_objects, uid)
	press.bale_pressed.connect(func(bale: ScrapItem) -> void: _note_bale(bale))
	press.bale_pressed.connect(func(bale: ScrapItem) -> void:
		_dust(bale.global_position, 10, 0.18)
		take_photo("first_bale", bale.global_position)
		_sound("thud", -4.0)
		if story_director != null:
			story_director.on_bale_pressed()
		if business != null:
			business.on_bale_pressed())
	press.piece_fed.connect(func(_item_id: String) -> void: _sound("clink", -14.0))


## Storages as machine buffers (docs/storage-supply.md).
func _setup_storage_supply(storage: PlacedStorage) -> void:
	storage.placed = placed
	if yard_orders != null:
		storage.keep_item = yard_orders.needs_item
	if storage.supplied.is_connected(_on_storage_supplied):
		return
	storage.supplied.connect(_on_storage_supplied)


func _on_storage_supplied(_item: ScrapItem, machine: Node3D) -> void:
	_sound("clink", -12.0)
	_dust(machine.get_port_position("in"), 4, 0.1)


func _placed_storages() -> Array:
	var storages: Array = []
	if placed == null:
		return storages
	for entry: Dictionary in placed.get_entries():
		for storage: Node in (entry["node"] as Node).find_children("*", "PlacedStorage", true, false):
			storages.append(storage)
	return storages


## The cable stripper (docs/cable-stripper.md): its products join the registry.
func _setup_stripper(stripper: CableStripper, uid: String) -> void:
	stripper.item_spawned.connect(_on_runtime_item_spawned)
	stripper.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	stripper.setup(_objects, uid)
	stripper.piece_fed.connect(func(_item_id: String) -> void: _sound("clink", -14.0))
	stripper.piece_done.connect(func(item: ScrapItem, stripped: bool) -> void:
		_sound("wire" if stripped else "clink", -10.0)
		if stripped:
			_dust(item.global_position, 4, 0.1))


## Shredder (docs/shredder.md): its pieces join the registry.
func _setup_shredder(shredder: ShredderMachine, uid: String) -> void:
	shredder.item_spawned.connect(_on_runtime_item_spawned)
	shredder.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	shredder.setup(_objects, uid)
	shredder.piece_fed.connect(func(_item_id: String) -> void: _sound("thud", -10.0))
	shredder.shredded.connect(func(_input_id: String, outputs: Array) -> void:
		_sound("tin", -6.0)
		if not outputs.is_empty():
			_dust((outputs[0] as Node3D).global_position, 10, 0.18))


## Collection bin (docs/collection-bin.md): Becker collects and pays.
func _setup_collection_bin(bin: CollectionBin, uid: String) -> void:
	bin.setup(_wallet)
	var hatch: CollectionBinHatch = bin.get_node_or_null("Hatch") as CollectionBinHatch
	if hatch != null:
		hatch.objects = _objects
		hatch.object_id += "_" + uid
	bin.contents_changed.connect(func() -> void: _sound("tin", -8.0))
	bin.collected.connect(func(_total: int, count: int, _wages: int) -> void: _note_sold(count))
	bin.collected.connect(func(total: int, count: int, _wages: int) -> void:
		_sound("kaching", -4.0)
		_sound("van_horn", -10.0)
		_dust(bin.global_position, 14, 0.3)
		feedback_toast.show_message(tr("ui.bin.collected").format({"count": count, "total": total}), true))


## Business buildings (docs/yard-buildings.md): effects follow the layout.
func _setup_building(building: YardBuilding, uid: String) -> void:
	building.placed = placed
	for node: Node in building.find_children("*", "Interactable", true, false):
		(node as Interactable).object_id += "_" + uid
	_apply_building_effects.call_deferred()


func _buildings() -> Array[YardBuilding]:
	var result: Array[YardBuilding] = []
	if placed == null:
		return result
	for entry: Dictionary in placed.get_entries():
		if entry["node"] is YardBuilding:
			result.append(entry["node"] as YardBuilding)
	return result


## Workshops speed up machines in reach, offices add order slots.
func _apply_building_effects() -> void:
	if placed == null:
		return
	var buildings: Array[YardBuilding] = _buildings()
	for entry: Dictionary in placed.get_entries():
		var node: Node3D = entry["node"]
		if not YardBuilding.is_workshop_machine(node):
			continue
		var factor: float = 1.0
		for building: YardBuilding in buildings:
			if building.kind == YardBuilding.Kind.WORKSHOP and building.covers(node.global_position):
				factor = minf(factor, building.time_factor)
		node.set("speed_factor", factor)
	if yard_orders != null:
		var slots: int = 0
		var offers: float = 1.0
		for building: YardBuilding in buildings:
			if building.kind == YardBuilding.Kind.OFFICE:
				slots = maxi(slots, building.extra_orders)
				offers = minf(offers, building.offer_factor)
		yard_orders.extra_slots = slots
		yard_orders.offer_factor = offers


## Work time factor for a worker standing at `point` (break container in reach;
## Scrappy holding parts for him, docs/scrappy-work.md).
func _work_factor_at(point: Vector3) -> float:
	var factor: float = 1.0
	if scrappy != null and scrappy.is_active() and scrappy.get_activity().get("kind", "") == "job_help" 			and scrappy.global_position.distance_to(point) < 2.5:
		factor *= 0.8
	for building: YardBuilding in _buildings():
		if building.kind == YardBuilding.Kind.BREAK_ROOM and building.covers(point):
			factor = minf(factor, building.time_factor)
	# Walt's tools in the cabinet (docs/curiosities.md).
	return factor * curiosities.get_work_factor()


## Wreck bay (docs/car-wrecks.md): the tow truck brings wrecks, parts join the registry.
func _setup_wreck_bay(bay: WreckBay, uid: String) -> void:
	bay.item_spawned.connect(_on_runtime_item_spawned)
	bay.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	bay.placed = placed
	bay.setup(_objects, _wallet, uid)
	bay.wreck_arrived.connect(func() -> void:
		_dust(bay.global_position, 18, 0.35)
		_sound("van_horn", -8.0)
		feedback_toast.show_message(tr("ui.wreck.arrived").format({"tow": tr(bay.table.tow_name_key)})))
	bay.part_removed.connect(func(item: ScrapItem) -> void:
		if _legacy.paper_from("wreck", randf()):
			_spawn_walt_papers(bay.parts_mat.global_position + Vector3(0.3, 0.1, 0.3))
		_maybe_spawn_curiosity("wreck", bay.parts_mat.global_position + Vector3(-0.3, 0.1, 0.3))
		_maybe_spawn_restoration("wreck", bay.parts_mat.global_position + Vector3(0.5, 0.1, -0.4))
		if story_director != null:
			story_director.remember("wreck", "long")
		_sound("clink", -8.0)
		_dust(item.global_position, 5, 0.12))
	bay.body_left.connect(func(by_press: bool, _credits: int) -> void:
		if not by_press:
			_sound("van_horn", -10.0))


## Car press (docs/car-wrecks.md): bodies from wreck bays in reach become car bales.
func _setup_car_press(press: CarPress, uid: String) -> void:
	press.item_spawned.connect(_on_runtime_item_spawned)
	press.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	press.placed = placed
	press.setup(_objects, uid)
	press.body_pulled.connect(func(bay: WreckBay) -> void:
		_dust(bay.global_position, 14, 0.3)
		_sound("thud", -4.0))
	press.bale_done.connect(func(bale: ScrapItem) -> void: _note_bale(bale))
	press.bale_done.connect(func(bale: ScrapItem) -> void:
		_dust(bale.global_position, 12, 0.22)
		_sound("thud", -2.0)
		if business != null:
			business.on_bale_pressed())


## The sorting machine (docs/processing-chain.md): sorted pieces join the registry.
func _setup_sorter(sorter: SortingMachine, uid: String) -> void:
	sorter.item_spawned.connect(_on_runtime_item_spawned)
	sorter.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	sorter.setup(_objects, uid)
	sorter.piece_fed.connect(func(_item_id: String) -> void: _sound("clink", -14.0))
	sorter.piece_sorted.connect(func(_item: ScrapItem, _channel: String) -> void: _sound("clink", -16.0))


## The scrap intake (docs/scrap-intake.md): sellers arrive, bought goods go to the pallet.
func _setup_intake(intake: ScrapIntake, uid: String) -> void:
	intake.setup(_wallet, deliveries, uid)
	intake.level_provider = placed.get_business_level
	# Mrs Pohl lets her cellar finds go cheaper to people she knows well.
	intake.price_factor = func(seller_id: String) -> float:
		return Neighbors.POHL_PRICE[neighbors.get_level("pohl")] if seller_id == "pohl" else 1.0
	intake.offer_arrived.connect(func(offer: Dictionary) -> void:
		_sound("bell", -8.0)
		_dust(intake.global_position + Vector3(0, 0.3, 0.2), 8, 0.16)
		feedback_toast.show_message(tr("ui.intake.arrived").format({"seller": tr(str(offer["name"])),
			"count": (offer["items"] as Array).size(), "price": offer["price"]}), true))
	intake.offer_left.connect(func(offer: Dictionary) -> void:
		feedback_toast.show_message(tr("ui.intake.left").format({"seller": tr(str(offer["name"]))})))
	intake.offer_bought.connect(func(_offer: Dictionary) -> void:
		if business != null:
			business.on_intake_bought()
		_sound("kaching", -6.0)
		_dust(intake.global_position + Vector3(0, 0.3, 0.2), 10, 0.2))


## Loading dock and company truck (docs/freight-truck.md).
func _setup_loading_dock(dock: LoadingDock, uid: String) -> void:
	_setup_bale_pallet(dock, uid)
	dock.placed = placed
	dock.orders = yard_orders
	dock.wallet = _wallet
	dock.basket = _inventory
	dock.truck_owned = func() -> bool: return _upgrades != null and _upgrades.is_owned(LoadingDock.TRUCK_WARE)
	if worker4 != null and worker4.profile != null:
		dock.driver_wage = worker4.profile.wage_per_item
	dock.refresh_truck()
	dock.truck_departed.connect(func(count: int) -> void: _note_sold(count))
	dock.truck_departed.connect(func(count: int) -> void:
		_sound("van_horn", -8.0)
		_dust(dock.global_position, 14, 0.3)
		feedback_toast.show_message(tr("ui.dock.departed").format({"count": count,
			"minutes": NumberFormat.decimal(dock.trip_seconds / 60.0, 1)})))
	dock.truck_returned.connect(func(result: Dictionary) -> void:
		_sound("van_horn", -10.0)
		_sound("kaching", -6.0)
		if fx != null:
			fx.coins(dock.get_driver_spot(), 3 + int(result.get("net", 0)) / 40)
		var line: String = tr("ui.dock.returned").format({"count": result["bales"], "sale": result["sale"],
			"wage": result["wage"], "net": result["net"]})
		for order_id: String in result.get("orders", []):
			var definition: OrderDefinition = yard_orders.table.get_definition(order_id)
			if definition != null:
				line += "\n" + tr("ui.dock.order_done").format({"title": tr(definition.title_key),
					"reward": definition.reward_credits})
		feedback_toast.show_message(line, true)
		if story_director != null:
			story_director.remember("truck_trip", "long"))


func _setup_bale_pallet(pallet: BalePallet, uid: String) -> void:
	pallet.item_spawned.connect(_on_runtime_item_spawned)
	pallet.item_removed.connect(func(object_id: String) -> void: _objects.erase(object_id))
	pallet.setup(_objects, uid)
	pallet.bale_received.connect(func(_item_id: String) -> void: _sound("thud", -12.0))


func _on_magnet_item_spawned(item: ScrapItem) -> void:
	if _objects.has(item.object_id):
		push_error("OldYard: duplicate machine object_id '%s'." % item.object_id)
		return
	_objects[item.object_id] = item


func _on_magnet_piece_collected(item: ScrapItem, _from_heap: bool) -> void:
	_dust(item.global_position, 4, 0.1)
	_sound("thud", -12.0)


func _on_magnet_refilled(amount: int) -> void:
	feedback_toast.show_message(tr(magnet.profile.refill_message_key).format({"amount": amount}))
	_sound("van_horn", -10.0)
	get_tree().create_timer(0.7).timeout.connect(_sound.bind("delivery", -6.0))
	if nail_heap != null:
		_dust(nail_heap.global_position, 14, 0.3)


## Areas the yard needs to keep working: the gate, the helpers' spots and the
## space in front of every station. Returns [cells, owners]: cell -> reason,
## cell -> uid of the fixture it belongs to (that fixture may move over it).
func _build_protected() -> Array:
	var cells: Dictionary = {}
	var owners: Dictionary = {}
	_protect_rect(cells, Rect2(5.4, -1.6, 5.2, 1.6), "gate")
	if worker != null:
		var spots: Array = [worker.wait_spot, worker.rest_spot, worker.crowbar_spot, worker.hoist_spot, worker.cart_spot,
				worker.counter_spot, worker.station_spot]
		if worker2 != null:
			spots.append_array([worker2.wait_spot, worker2.rest_spot])
		if worker3 != null:
			spots.append_array([worker3.wait_spot, worker3.rest_spot])
		if worker4 != null:
			spots.append_array([worker4.wait_spot, worker4.rest_spot])
		for spot: Node3D in spots:
			if spot != null:
				_protect_circle(cells, spot.global_position, 0.5, "route", owners, _fixture_uid_near(spot))
	for target: Interactable in _objects.values():
		if target is ScrapItem or not target.is_inside_tree():
			continue
		if placed != null and placed.is_ancestor_of(target):
			continue
		if target == walt_site and _legacy.is_running():
			continue
		_protect_circle(cells, target.get_interaction_point(), 0.7, "station", owners, _fixture_uid_of(target))
	if repair_box != null and repair_box.is_inside_tree():
		_protect_circle(cells, repair_box.global_position, 0.8, "station", owners)
	# The price board beside the counter (docs/day-rhythm.md, Etappe 2) moves with it.
	if _price_board != null and _price_board.is_inside_tree():
		var stand: Node3D = _price_board.get_parent() as Node3D
		_protect_circle(cells, stand.global_position, 1.0, "station", owners, _fixture_uid_of(stand))
	# Walt's cabinet (docs/curiosities.md) keeps its front free.
	if cabinet != null:
		_protect_circle(cells, cabinet.get_interaction_point(), 0.7, "station", owners, CABINET_UID)
	# So does the restoration stand (docs/restoration.md).
	if restoration_stand != null:
		_protect_circle(cells, restoration_stand.get_interaction_point(), 0.7, "station", owners, STAND_UID)
	# The rail ramp stays free (docs/region.md, Etappe 3).
	if rail_ramp != null:
		_protect_rect(cells, Rect2(RAIL_RAMP_AT.x - 2.6, RAIL_RAMP_AT.z - 1.4, 5.2, 2.8), "station")
	return [cells, owners]


func _build_protected_cells() -> Dictionary:
	return _build_protected()[0]


## Re-applies everything that depends on the layout: helper spots, keep-free
## areas and the walkable grid.
func _after_layout_change() -> void:
	if placed == null:
		return
	_update_staff_spots()
	_sync_press_channels()
	var protected: Array = _build_protected()
	placed.set_static_protected(protected[0], protected[1])


func _sync_press_channels() -> void:
	if placed == null:
		return
	for node: Node3D in _press_nodes():
		var press: ScrapPress = node as ScrapPress
		if press != null:
			press.dedicated_group = _incoming_channel(press)
			press.update_material_sign()


## Scrap presses and the wood bundler (same machine, docs/processing-chain.md).
func _press_nodes() -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	if placed != null:
		nodes.append_array(placed.get_nodes_of("scrap_press"))
		nodes.append_array(placed.get_nodes_of("wood_bundler"))
	return nodes


## Non-blocking notes for the preview: e.g. whether the nail heap is in reach.
func _placement_hints(definition: PlaceableDefinition, anchor: Vector2i, rotation_steps: int) -> PackedStringArray:
	var hints: PackedStringArray = []
	if definition.id == "magnet_collector" and nail_heap != null:
		var basis := Basis(Vector3.UP, BuildGrid.rotation_y(rotation_steps))
		var column: Vector3 = BuildGrid.object_center(definition, anchor, rotation_steps) 			+ basis * (MagnetCollector.SCENE_OFFSET + MagnetCollector.COLUMN)
		var offset: Vector3 = nail_heap.global_position - column
		offset.y = 0.0
		var in_reach: bool = offset.length() >= MagnetCollector.HEAP_REACH_MIN 			and offset.length() <= MagnetCollector.HEAP_REACH_MAX
		hints.append("build.hint.heap_in_reach" if in_reach else "build.hint.heap_out_of_reach")
	return hints


## Loose scrap lying in the yard: nothing gets built on top of it.
func _loose_scrap_cells() -> Dictionary:
	var cells: Dictionary = {}
	for target: Interactable in _objects.values():
		var item: ScrapItem = target as ScrapItem
		if item != null and item.get_state() == ScrapItem.State.IN_WORLD and item.is_inside_tree():
			cells[BuildGrid.world_to_cell(item.global_position)] = "scrap"
	return cells


func _chain(root: Node3D, end: Node3D) -> Array:
	var points: Array = []
	if root != null:
		for child: Node in root.get_children():
			if child is Marker3D:
				points.append((child as Marker3D).global_position)
	if end != null:
		points.append(end.global_position)
	return points


func _nearest(points: Array, to: Vector3) -> Vector3:
	var best: Vector3 = points[0]
	for point: Vector3 in points:
		if point.distance_to(to) < best.distance_to(to):
			best = point
	return best


func _protect_rect(cells: Dictionary, rect: Rect2, reason: String) -> void:
	var from: Vector2i = BuildGrid.world_to_cell(Vector3(rect.position.x, 0, rect.position.y))
	var to: Vector2i = BuildGrid.world_to_cell(Vector3(rect.end.x, 0, rect.end.y))
	for x: int in range(from.x, to.x + 1):
		for y: int in range(from.y, to.y + 1):
			cells[Vector2i(x, y)] = reason


func _protect_circle(cells: Dictionary, center: Vector3, radius: float, reason: String, owners: Dictionary = {},
		owner: String = "") -> void:
	var from: Vector2i = BuildGrid.world_to_cell(center - Vector3(radius, 0, radius))
	var to: Vector2i = BuildGrid.world_to_cell(center + Vector3(radius, 0, radius))
	for x: int in range(from.x, to.x + 1):
		for y: int in range(from.y, to.y + 1):
			var cell := Vector2i(x, y)
			var offset: Vector3 = BuildGrid.cell_center(cell) - Vector3(center.x, 0, center.z)
			if offset.length() <= radius + BuildGrid.CELL * 0.5 and not cells.has(cell):
				cells[cell] = reason
				if not owner.is_empty():
					owners[cell] = owner


func _protect_segment(cells: Dictionary, a: Vector3, b: Vector3, half_width: float, reason: String) -> void:
	var length: float = Vector2(b.x - a.x, b.z - a.z).length()
	var steps: int = maxi(1, ceili(length / (BuildGrid.CELL * 0.5)))
	for index: int in steps + 1:
		_protect_circle(cells, a.lerp(b, float(index) / steps), half_width, reason)


## Outputs a station created at runtime join the object registry.
func _on_runtime_item_spawned(item: ScrapItem) -> void:
	if _objects.has(item.object_id):
		push_error("OldYard: duplicate runtime object_id '%s'." % item.object_id)
		return
	_objects[item.object_id] = item


func _on_worker_dismantled(_input: ScrapItem, _outputs: Array, member: YardWorker) -> void:
	_update_worker_load(member)
	if member.dismantle_station != null:
		_dust(member.dismantle_station.get_interaction_point(), 8, 0.2)
	_sound("clink", -8.0)
	if sound_fx != null:
		sound_fx.play_burst("pop", 2, 0.12, -8.0)


# --- Business levels (docs/business-levels.md) -----------------------------------

func _setup_business(saved: Dictionary) -> void:
	if business == null:
		return
	var stations: Array = []
	for target: Interactable in _objects.values():
		if target is DismantleStation:
			stations.append(target)
	business.setup(_wallet, _story, _upgrades, placed, func() -> Array: return get_staff(), yard_orders, saved,
		yard_stashes, stations)


func _connect_business() -> void:
	if business == null or business.progress == null:
		return
	if economy_hud.has_signal("business_requested"):
		economy_hud.business_requested.connect(func() -> void:
			_open_modal()
			_sound("paper")
			business.open_panel())
		economy_hud.set_business_ready(business.progress.goals_met())
		business.ready_changed.connect(economy_hud.set_business_ready)
	if business.panel != null:
		business.panel.closed.connect(_close_modal)
	business.ready_hint.connect(func() -> void:
		_sound("bell", -6.0)
		feedback_toast.show_message(tr("ui.business.ready_hint").format(
			{"name": tr(business.progress.get_name_key(business.progress.get_level() + 1))}), true))
	business.refused.connect(func(message_key: String) -> void:
		feedback_toast.show_message(tr(message_key), false))
	business.levelled_up.connect(_on_business_levelled_up)


func _on_business_levelled_up(level: int) -> void:
	if scrappy != null and scrappy.days != null:
		scrappy.days.dance()
	_sound("kaching", -4.0)
	if sound_fx != null:
		sound_fx.play_burst("pop", 4, 0.12, -6.0)
	if business.sign != null:
		_dust(business.sign.global_position + Vector3(0, 1.2, 0), 18, 0.3)
	feedback_toast.show_message(tr("ui.business.levelled_up").format(
		{"name": tr(business.progress.get_name_key())}), true)
	take_photo("business_level", business.sign.global_position if business.sign != null else player.global_position)
	_check_rail_offer()
	_check_quarry_tip()
	if story_director != null:
		story_director.remember("level_%d" % level, "long")
		story_director.say_event("business_level_%d" % level, true)
		story_director.refresh_notes()


# --- Walt's list (P4) ----------------------------------------------------------

func _on_tasks_requested() -> void:
	_tasks_from_pause = true
	pause_menu.close()
	_sound("paper")
	task_list_panel.open(story_director.get_task_states() if story_director != null else [])


func _on_hud_tasks_requested() -> void:
	_tasks_from_pause = false
	_open_modal()
	_sound("paper")
	task_list_panel.open(story_director.get_task_states() if story_director != null else [])


func _on_hud_letter_requested() -> void:
	_letter_from_pause = false
	_open_modal()
	_sound("paper")
	letter_panel.open()


func _on_tasks_closed() -> void:
	_sound("paper")
	if _tasks_from_pause:
		_tasks_from_pause = false
		pause_menu.open()
	else:
		_close_modal()


func _on_task_completed(entry: Dictionary, all_done: bool) -> void:
	var key: String = "ui.tasks.all_done_toast" if all_done else "ui.tasks.completed"
	feedback_toast.show_message(tr(key).format({"task": tr(str(entry.get("title", "")))}), true)
	get_tree().create_timer(0.4).timeout.connect(_sound.bind("paper", -4.0))


# --- Settings during play (P4) ---------------------------------------------------

func _on_settings_requested() -> void:
	pause_menu.close()
	settings_panel.open(GameSession.get_setting(GameSession.SETTING_LOCALE),
		GameSession.get_setting(GameSession.SETTING_WINDOW_MODE),
		GameSession.get_setting(GameSession.SETTING_MUSIC_VOLUME),
		GameSession.get_setting(GameSession.SETTING_SFX_VOLUME),
		GameSession.get_setting(GameSession.SETTING_GRAPHICS_QUALITY),
		GameSession.get_setting(GameSession.SETTING_MASTER_VOLUME),
		GameSession.get_setting(GameSession.SETTING_BINDINGS))


func _on_setting_changed(key: String, value: Variant) -> void:
	if not GameSession.set_setting(key, value):
		push_warning("OldYard: setting %s=%s was rejected." % [key, value])
	settings_panel.show_values(GameSession.get_setting(GameSession.SETTING_LOCALE),
		GameSession.get_setting(GameSession.SETTING_WINDOW_MODE),
		GameSession.get_setting(GameSession.SETTING_MUSIC_VOLUME),
		GameSession.get_setting(GameSession.SETTING_SFX_VOLUME),
		GameSession.get_setting(GameSession.SETTING_GRAPHICS_QUALITY),
		GameSession.get_setting(GameSession.SETTING_MASTER_VOLUME),
		GameSession.get_setting(GameSession.SETTING_BINDINGS))
	GraphicsQuality.apply(self, GameSession.get_setting(GameSession.SETTING_GRAPHICS_QUALITY))
	if key == "sfx_volume":
		_sound("clink")
	elif key == "bindings" or key == "locale":
		_update_controls_hint()


# --- Build mode -------------------------------------------------------------------

func _setup_build_mode() -> void:
	if build_mode == null or placed == null:
		return
	build_mode.action_result.connect(_on_build_result)
	if build_menu != null:
		build_menu.setup(build_mode, placed)
		build_menu.done_requested.connect(exit_build_mode)
		_wallet.balance_changed.connect(func(_balance: int, _delta: int, _reason: String) -> void: build_menu.refresh())


func enter_build_mode() -> void:
	if build_mode == null or build_mode.is_active():
		return
	if quarry.inside:
		feedback_toast.show_message(tr("ui.quarry.no_building"))
		return
	_set_gameplay_input(false)
	player.velocity = Vector3.ZERO
	_after_layout_change()
	build_mode.enter(player.global_position)
	if task_notes != null:
		task_notes.visible = false
	if economy_hud.has_method("set_sidebar_visible"):
		economy_hud.set_sidebar_visible(false)
	_sound("page")
	_update_controls_hint()


func exit_build_mode() -> void:
	if build_mode == null or not build_mode.is_active():
		return
	build_mode.exit(player.get_node("CameraAnchor"))
	placed.rebuild_navigation()
	_after_layout_change()
	if task_notes != null:
		task_notes.visible = true
	if economy_hud.has_method("set_sidebar_visible"):
		economy_hud.set_sidebar_visible(true)
	_set_gameplay_input(true)
	_sound("page")
	_update_controls_hint()


func _on_build_result(result: Dictionary) -> void:
	var key: String = result.get("message_key", "")
	if key.is_empty():
		return
	feedback_toast.show_message(tr(key).format(result.get("message_args", {})), result.get("ok", false))
	if not result.get("ok", false):
		_sound("nope", -4.0)
	elif key == "build.removed":
		_sound("box", -2.0)
	elif key in ["build.undone", "build.redone", "build.moved"]:
		_sound("click")
