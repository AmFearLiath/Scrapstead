extends TestSuite
## Phase 6, T6 comfort (docs/settings-and-saves.md, docs/curiosities.md,
## docs/day-rhythm.md): today's prices in the business sheet, the cabinet's
## missing finds, overall volume and keys during play, and the save slots of
## the main menu.

const MENU: String = "res://scenes/menu/MainMenu.tscn"
const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _save: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_save = tree.root.get_node("SaveService")
	_session.intro_enabled = false
	_clear_slots()


func after_each() -> void:
	tree.paused = false
	_clear_slots()
	_session.set_setting(_session.SETTING_BINDINGS, {})
	_session.set_setting(_session.SETTING_MASTER_VOLUME, 1.0)


func _clear_slots() -> void:
	for slot: int in _save.SLOT_COUNT:
		_save.delete_slot(slot)
	_save.set_active_slot(0)


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene.clock.speed = 0.0
	return scene


## Waits for a scene by time, not frames (menu fades run on real time).
func _wait_for(path: String, max_ms: int = 10000) -> Node:
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < max_ms:
		await tree.process_frame
		var scene: Node = tree.current_scene
		if scene != null and scene.scene_file_path == path and scene.is_node_ready():
			return scene
	return null


func test_business_sheet_shows_todays_prices() -> void:
	var scene: Node = await _new_game()
	var market: MarketPrices = scene.market
	var before: int = market.get_history("steel").size()
	for day: int in 3:
		market.next_day()
	var days: int = mini(before + 3, MarketPrices.HISTORY_DAYS)
	check_eq(market.get_history("steel").size(), days, "one value per day")
	var panel: Control = scene.get_node("HUD/BusinessPanel")
	scene.get_node("HUD/EconomyHud").get_node("%BusinessButton").pressed.emit()
	await wait_process_frames(2)
	check(panel.get_node("%PriceCard").visible, "price card on the sheet")
	var rows: Node = panel.get_node("%PriceRows")
	for group: String in MarketPrices.GROUPS:
		var row: Node = rows.get_node_or_null("Price_" + group)
		if not check(row != null, "a row for " + group):
			continue
		check_eq((row.get_node("Percent") as Label).text, "%d %%" % market.get_percent(group), group + " percent")
		check_eq(row.get_node("Curve").values.size(), days, group + " curve over the days")
	var copy := MarketPrices.new()
	copy.apply_save_state(market.get_save_state())
	check_eq(copy.get_history("copper"), market.get_history("copper"), "the curve is kept in the save")
	panel.close()


func test_cabinet_shows_missing_finds_and_where() -> void:
	var scene: Node = await _new_game()
	var cabinet: CuriosityCabinet = scene.cabinet
	var total: int = Curiosities.SOURCES.size()
	check_eq(cabinet.get_node("Ghosts").get_child_count(), total, "every missing find as an outline")
	check_eq(cabinet.get_node("Pieces").get_child_count(), 0, "nothing displayed yet")
	var ghost: Node = cabinet.get_node("Ghosts").get_child(0)
	var meshes: Array[Node] = ghost.find_children("*", "MeshInstance3D", true, false)
	if ghost is MeshInstance3D:
		meshes.append(ghost)
	check(not meshes.is_empty() and (meshes[0] as MeshInstance3D).material_override != null
		and (meshes[0] as MeshInstance3D).material_override.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
		"outlines are see-through")
	var body: String = cabinet.get_inspection(scene._context)["body"]
	check(body.contains(tr("ui.cabinet.missing_count").format({"count": total})), "R counts the missing finds")
	var by_source: Dictionary = {}
	for item_id: String in Curiosities.SOURCES:
		by_source[Curiosities.get_source(item_id)] = item_id
	var rail_line: String = cabinet.get_missing_line(by_source["rail"])
	check(rail_line.contains(tr("cabinet.where.rail")), "says where it turns up")
	check(rail_line.contains(tr("cabinet.need.rail")), "says the siding is still missing")
	check(body.contains(rail_line), "the line is in the R view")
	var stash_find: String = by_source["stash"]
	check(not cabinet.get_missing_line(stash_find).contains("(" ), "searching the yard needs nothing")
	var items: Array = scene.get_deliveries().deliver_items([stash_find])
	check(items.size() == 1 and (items[0] as ScrapItem).interact(scene._context).get("success", false), "find picked up")
	check(cabinet.get_missing_line(stash_find, scene._curiosities_present()).contains(tr("ui.cabinet.lying_here")),
		"a find in the basket is named as found")
	check(cabinet.interact(scene._context).get("success", false), "displayed")
	check_eq(cabinet.get_node("Pieces").get_child_count(), 1, "the find stands on its shelf")
	check_eq(cabinet.get_node("Ghosts").get_child_count(), total - 1, "its outline is gone")


func test_settings_during_play_have_volume_and_keys() -> void:
	var scene: Node = await _new_game()
	scene._open_pause_menu()
	scene.get_node("HUD/PauseMenu").get_node("%SettingsButton").pressed.emit()
	await wait_process_frames(2)
	var panel: Control = scene.get_node("HUD/SettingsPanel")
	var grid: GridContainer = panel.get_node("PanelContainer/Content/Grid")
	check_eq(str(grid.get_child(6).name), "MasterLabel", "overall volume above music")
	(grid.get_node("MasterSlider") as HSlider).value = 0.6
	check_near(_session.get_setting(_session.SETTING_MASTER_VOLUME), 0.6, 0.001, "overall volume stored")
	(grid.get_node("KeysButton") as Button).pressed.emit()
	var keys: KeyBindingsPanel = panel.get_keys_panel()
	check(keys.visible, "key list open")
	keys.listen("interact")
	check(keys.press_key(KEY_G), "new key taken")
	check_eq(_session.get_setting(_session.SETTING_BINDINGS), {"interact": KEY_G}, "key stored")
	check_eq(KeyBindings.get_key("interact"), KEY_G, "key applied")
	check_eq(InputHints.key_name(&"interact"), "G", "prompts show the new key")
	keys.close()
	panel.close()
	check(not keys.visible and not panel.visible, "both closed")
	scene._close_pause_menu()


func test_save_slots_in_the_main_menu() -> void:
	var scene: Node = await _new_game()
	scene.clock.day = 5
	check(scene.save_game(), "saved in game 1")
	var info: Dictionary = _save.get_slot_info(0)
	check_eq(info["state"], "ok", "game 1 holds a game")
	check_eq(int(info["summary"].get("day", 0)), 5, "the summary knows the day")
	_session.return_to_main_menu()
	var menu: Node = await _wait_for(MENU)
	await wait_process_frames(2)
	var ui: Node = menu.get_node("MenuUI")
	ui.get_node("Root/MenuPanel/SlotsButton").pressed.emit()
	var slots: SaveSlotsPanel = ui.get_slots_panel()
	check(slots.visible and slots.mode == "load", "the save games open")
	var rows: Node = slots.get_node("Content/Rows")
	check_eq(rows.get_child_count(), 3, "three places")
	var detail: String = (rows.get_node("Slot0").find_child("Detail", true, false) as Label).text
	check(detail.contains(tr("ui.slots.day").format({"day": 5})), "game 1 shows its day")
	check(not (rows.get_node("Slot0/LoadButton") as Button).disabled, "game 1 can be loaded")
	check((rows.get_node("Slot1/LoadButton") as Button).disabled and (rows.get_node("Slot1/DeleteButton") as Button).disabled,
		"a free place has nothing to load or delete")
	slots.close()
	ui.get_node("Root/MenuPanel/NewGameButton").pressed.emit()
	await wait_process_frames(1)
	check(slots.visible and slots.mode == "new", "a new game asks for a place")
	slots.request_new(0)
	check(slots.is_confirming(), "a used place asks first")
	slots.cancel()
	check(slots.visible and not slots.is_confirming(), "no keeps the list")
	slots.request_new(1)
	var second: Node = await _wait_for(YARD)
	check(second != null, "a free place starts at once")
	if second == null:
		return
	await wait_physics_frames(3)
	check_eq(_session.get_active_slot(), 1, "playing in game 2")
	check(second.save_game(), "saved in game 2")
	check_eq(_save.get_newest_slot(), 1, "game 2 is the newest")
	check_eq(_save.get_slot_info(0)["state"], "ok", "game 1 untouched")
	_session.return_to_main_menu()
	menu = await _wait_for(MENU)
	await wait_process_frames(2)
	ui = menu.get_node("MenuUI")
	ui.get_node("Root/MenuPanel/SlotsButton").pressed.emit()
	slots = ui.get_slots_panel()
	slots.request_delete(1)
	check(slots.is_confirming(), "deleting asks first")
	slots.confirm()
	check_eq(_save.get_slot_info(1)["state"], "empty", "game 2 deleted")
	check(not (ui.get_node("Root/MenuPanel/ContinueButton") as Button).disabled, "game 1 still continues")
	check(_session.continue_game(), "continue takes game 1")
	var third: Node = await _wait_for(YARD)
	check(third != null and _session.get_active_slot() == 0, "back in game 1")
	if third != null:
		await wait_physics_frames(2)
		check_eq(third.clock.day, 5, "on day 5")


func test_broken_and_old_saves() -> void:
	# A damaged place is shown but cannot be loaded; the others stay usable.
	DirAccess.make_dir_recursive_absolute(_save.save_directory)
	var file := FileAccess.open(_save.get_slot_path(2), FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	check_eq(_save.get_slot_info(2)["state"], "broken", "damaged place recognised")
	check_eq(_save.get_newest_slot(), -1, "nothing to continue")
	check(not _session.has_valid_save(), "continue stays off")
	# A save without summary (from before T6) still lists and loads.
	var data: Dictionary = _session.create_initial_state()
	_save.set_active_slot(0)
	check(_save.save_game(data)["ok"], "old style save written")
	var info: Dictionary = _save.get_slot_info(0)
	check(info["state"] == "ok" and float(info["summary"].get("saved_at", 0.0)) > 0.0, "file time stands in")
	check_eq(_save.get_newest_slot(), 0, "the old game continues")
	data["summary"] = "nonsense"
	check(not _save.save_game(data)["ok"], "a summary must be a dictionary")
	check_eq(_save.get_slot_path(7), _save.get_slot_path(2), "slot numbers are clamped")
