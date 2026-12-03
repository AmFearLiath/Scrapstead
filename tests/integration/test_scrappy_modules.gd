extends TestSuite
## Scrappy's modules (docs/scrappy-modules.md, scrappy-companion.md 3-6, 24,
## 29): parts turn up as the yard grows, the workbench fits them into slots,
## only fitting parts are accepted, the model and his abilities change, and
## everything survives a restart.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


## A new game with Scrappy repaired and next to the player.
func _game_with_scrappy() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	return scene


func _loose(scene: Node, item_id: String, at: Vector3) -> ScrapItem:
	var item: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray([item_id]))[0]
	item.global_position = at
	return item


func test_catalog_valid_and_translated() -> void:
	var catalog: ScrappyParts = load("res://data/scrappy/scrappy_parts.tres")
	check(catalog.validate().is_empty(), "parts valid: %s" % ", ".join(catalog.validate()))
	var slots_with_options: Dictionary = {}
	var keys: PackedStringArray = ["ui.action.scrappy_build", "scrappy.build.title", "scrappy.part_found",
		"scrappy.cargo.detail", "scrappy.effect.looks"]
	for part: ScrappyPart in catalog.parts:
		keys.append_array([part.name_key, part.description_key])
		if not part.found_line.is_empty():
			keys.append(part.found_line)
		for slot: String in ScrappyParts.SLOTS:
			if part.fits(slot):
				slots_with_options[slot] = int(slots_with_options.get(slot, 0)) + 1
	for slot: String in ScrappyParts.SLOTS:
		keys.append("scrappy.slot." + slot)
		check(int(slots_with_options.get(slot, 0)) >= 2, "%s has a choice" % slot)
	var lines: ScrappyLines = load("res://data/story/scrappy_lines.tres")
	for event: String in ["magnet", "finder", "rebuilt"]:
		for index: int in int(lines.get_rule(event).get("count", 0)):
			keys.append("scrappy.%s.%d" % [event, index + 1])
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_start_outfit_and_model() -> void:
	var scene: Node = await _game_with_scrappy()
	var scrappy: Node = scene.scrappy
	var build: ScrappyBuild = scrappy.build
	check_eq(build.get_equipped("body").id, "body_bucket", "paint bucket")
	check_eq(build.get_equipped("drive").id, "drive_skateboard", "skateboard")
	var model: Node3D = scrappy.get_node("VisualRoot/Model")
	check(model.get_node_or_null("Chassis/Wheel0") != null, "wheels to roll")
	check(model.get_node_or_null("Head/EyeL/LidL") != null, "eyes to blink")
	check(model.get_node_or_null("Head/Antenna") != null, "antenna on the head")
	check(model.get_node_or_null("Body/ArmL") != null and model.get_node("Body/ArmL").scale.x < 0.0, "left arm mirrored")
	check_eq(build.get_cargo(), 0, "the bucket carries nothing")
	check_eq(scrappy.get_speed_factor(), 1.0, "normal speed")


func test_parts_turn_up_and_fit_only_their_slot() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = scene.scrappy.build
	check(not build.owns("drive_wheels"), "no wheels yet")
	scene.business.progress.add("searches", 3)
	var toasts: Array = []
	build.part_found.connect(func(part: ScrappyPart) -> void: toasts.append(part.id))
	var found: Array[ScrappyPart] = scene.check_scrappy_parts()
	check(found.any(func(part: ScrappyPart) -> bool: return part.id == "drive_wheels"), "wheels after three searches")
	check(toasts.has("drive_wheels"), "announced")
	check(scene.check_scrappy_parts().is_empty(), "found only once")
	check_eq(build.equip("body", "drive_wheels")["message_key"], "scrappy.build.does_not_fit", "wheels are no body")
	check_eq(build.equip("drive", "")["message_key"], "scrappy.build.required", "never without a drive")
	check_eq(build.equip("drive", "drive_tracks")["message_key"], "scrappy.build.not_owned", "tracks not found yet")
	check(build.equip("drive", "drive_wheels")["success"], "wheels fitted")
	scene.scrappy.apply_outfit()
	check(build.get_speed_factor() > 1.2, "faster")
	check(build.get_ground_factor(true) > build.get_ground_factor(false), "wheels like gravel paths (S4)")
	check(scene.scrappy.get_node("VisualRoot/Model/Chassis/Wheel2") != null, "new model")
	check(build.equip("accessory", "")["success"], "the bow tie can come off")
	check_eq(build.equip("arm_left", "arm_claw")["message_key"], "scrappy.build.in_use", "one claw, one arm")


func test_cargo_magnet_and_finder() -> void:
	var scene: Node = await _game_with_scrappy()
	var scrappy: Node = scene.scrappy
	var build: ScrappyBuild = scrappy.build
	for part_id: String in ["body_crate", "arm_magnet", "antenna_dish"]:
		build.add_part(part_id)
	check(build.equip("body", "body_crate")["success"], "crate fitted")
	check(build.equip("arm_right", "arm_magnet")["success"], "magnet fitted")
	check(build.equip("antenna", "antenna_dish")["success"], "dish fitted")
	scrappy.apply_outfit()
	var cargo: ScrappyCargo = scrappy.cargo
	check_eq(cargo.capacity, 3, "room for three")
	# Load him by hand.
	var coil: ScrapItem = _loose(scene, "scrap_wire_coil", scene.player.global_position)
	scene._context.inventory.add(coil.object_id, "scrap_wire_coil")
	coil.set_state(ScrapItem.State.CARRIED)
	check(cargo.is_interaction_available(), "offered with a full basket")
	check(cargo.interact(scene._context)["success"], "loaded")
	check(scene._context.inventory.is_empty(), "basket empty")
	check_eq(cargo.get_stored_ids().size(), 1, "he carries it")
	# A body with less room must not lose pieces.
	check_eq(build.equip("body", "body_bucket", cargo.get_stored_ids().size())["message_key"],
		"scrappy.build.cargo_full", "bucket refused while he carries")
	# Magnet arm: a bolt near him, but not one on the drop-off pallet.
	var pallet_bolt: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_rusted_bolt"]))[0]
	scrappy.global_position = scene.get_deliveries().global_position + Vector3(4.0, 0, 0)
	var free_bolt: ScrapItem = _loose(scene, "scrap_rusted_bolt", scrappy.global_position + Vector3(1.0, 0, 0))
	check(scrappy.magnet_pull() == free_bolt, "the free bolt jumps to him")
	check(pallet_bolt.get_state() == ScrapItem.State.IN_WORLD, "Juri's pallet stays untouched")
	check_eq(free_bolt.get_state(), ScrapItem.State.STORED, "bolt in his cargo")
	# Finder: a radio a few metres away gets a marker.
	var radio: ScrapItem = _loose(scene, "device_broken_radio", scrappy.global_position + Vector3(0, 0, 4.0))
	check(scrappy.look_for_finds().has(radio), "the dish spots the radio")
	await wait_process_frames(2)
	check(scene._find_markers.size() >= 1 and scene._find_markers[0].visible, "a marker over it")
	# Take everything back.
	check(cargo.interact(scene._context)["success"], "unloaded")
	check_eq(scene._context.inventory.get_entries().size(), 2, "coil and bolt in the basket")


func test_workbench_panel_and_save() -> void:
	var scene: Node = await _game_with_scrappy()
	var bench: RepairBench = scene._first_of_type("RepairBench") as RepairBench
	bench.bind_context(scene._context)
	check_eq(bench.get_action_key(), "ui.action.scrappy_build", "the bench rebuilds him")
	scene.scrappy.build.add_part("acc_hardhat")
	scene._on_interaction_finished(bench.object_id, bench.interact(scene._context))
	var panel: Control = scene.scrappy_panel
	check(panel.visible, "panel open")
	var picker: OptionButton = panel.get_picker("accessory")
	var hat_index: int = -1
	for index: int in picker.item_count:
		if str(picker.get_item_metadata(index)) == "acc_hardhat":
			hat_index = index
	check(hat_index >= 0, "the hard hat is offered")
	var body_picker: OptionButton = panel.get_picker("body")
	for index: int in body_picker.item_count:
		check(ScrappyPart.SLOT_BODY == scene.scrappy.build.catalog.get_part(str(body_picker.get_item_metadata(index))).slot,
			"only bodies in the body list")
	picker.select(hat_index)
	picker.item_selected.emit(hat_index)
	check_eq(scene.scrappy.build.get_equipped("accessory").id, "acc_hardhat", "hat on")
	check(scene.scrappy.get_node("VisualRoot/Model/Head/Accessory") != null, "on his head")
	panel.close()
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.scrappy.build.owns("acc_hardhat"), "found parts kept")
	check_eq(scene.scrappy.build.get_equipped("accessory").id, "acc_hardhat", "outfit kept")
	check(scene.scrappy.get_node("VisualRoot/Model/Head/Accessory") != null, "and shown")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
