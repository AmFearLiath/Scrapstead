extends TestSuite
## Scrappy S4 (docs/scrappy-modules.md, section S4): many more parts, a paint
## slot and the abilities the concept asks for - assisting, ground-aware
## drives, digging up finds, post, and battery use per module.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _game_with_scrappy() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	return scene


## Gives Scrappy every part of the catalog.
func _own_all(scene: Node) -> ScrappyBuild:
	var build: ScrappyBuild = scene.scrappy.build
	for part: ScrappyPart in build.catalog.parts:
		build.add_part(part.id)
	return build


func test_catalog_has_plenty_and_texts() -> void:
	var catalog: ScrappyParts = load("res://data/scrappy/scrappy_parts.tres")
	check(catalog.validate().is_empty(), "parts valid: %s" % ", ".join(catalog.validate()))
	check(catalog.parts.size() >= 39, "lots of parts (%d)" % catalog.parts.size())
	var per_slot: Dictionary = {}
	for part: ScrappyPart in catalog.parts:
		per_slot[part.slot] = int(per_slot.get(part.slot, 0)) + 1
	for slot: String in ["drive", "body", "arm", "antenna", "accessory", "paint"]:
		check(int(per_slot.get(slot, 0)) >= 4, "%s: at least four kinds (%d)" % [slot, int(per_slot.get(slot, 0))])
	var lines: ScrappyLines = load("res://data/story/scrappy_lines.tres")
	var keys: PackedStringArray = ["scrappy.slot.paint", "scrappy.effect.assist", "scrappy.effect.dig",
		"scrappy.effect.mail", "scrappy.dig.found", "scrappy.mail.offer", "scrappy.effect.energy"]
	for terrain: String in ["wheels", "tracks", "legs", "hover"]:
		keys.append("scrappy.effect.terrain." + terrain)
	for event: String in ["dig", "assist", "mail"]:
		for index: int in int(lines.get_rule(event).get("count", 0)):
			keys.append("scrappy.%s.%d" % [event, index + 1])
	for part: ScrappyPart in catalog.parts:
		keys.append_array([part.name_key, part.description_key])
		if not part.found_line.is_empty():
			keys.append(part.found_line)
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_every_part_fits_and_builds() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = _own_all(scene)
	build.equip("arm_left", "")
	for part: ScrappyPart in build.catalog.parts:
		var slot: String = "arm_right" if part.slot == ScrappyPart.SLOT_ARM else part.slot
		var result: Dictionary = build.equip(slot, part.id)
		if not check(result["success"], "%s fits: %s" % [part.id, result["message_key"]]):
			continue
		scene.scrappy.apply_outfit()
		var model: Node3D = build.get_model()
		check(model != null and model.get_node_or_null("Head") != null and model.get_node_or_null("Chassis") != null,
			"%s: model complete" % part.id)
		if part.mount == "head_front" or part.mount == "neck" or part.slot == ScrappyPart.SLOT_ACCESSORY:
			check(model.find_child("Accessory", true, false) != null, "%s is worn" % part.id)
	var panel: Control = scene.scrappy_panel
	panel.open(scene.scrappy)
	check(panel.get_picker("paint").item_count >= 5, "paint picker lists the colours")
	panel.close()


func test_paint_tints_head_and_body() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = _own_all(scene)
	var before: Color = _first_albedo(build.get_model().get_node("Head"))
	check(build.equip("paint", "paint_rust")["success"], "painted")
	scene.scrappy.apply_outfit()
	var after: Color = _first_albedo(build.get_model().get_node("Head"))
	check(after != before, "head colour changed (%s -> %s)" % [before, after])
	check_eq(build.equip("paint", "")["message_key"], "scrappy.build.required", "never without paint")


func _first_albedo(root: Node) -> Color:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node
		if mesh_node.get_surface_override_material_count() > 0:
			var material: Material = mesh_node.get_active_material(0)
			if material is BaseMaterial3D:
				return (material as BaseMaterial3D).albedo_color
	return Color.BLACK


func test_assist_speeds_up_hold_actions_nearby() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = _own_all(scene)
	check(is_equal_approx(scene.scrappy_hold_speed(null), 1.0), "no help with the claw")
	check(build.equip("arm_right", "arm_spanner")["success"], "spanner fitted")
	scene.scrappy.global_position = scene.player.global_position + Vector3(1.5, 0, 0)
	check(scene.scrappy_hold_speed(null) > 1.0, "he helps nearby")
	scene.scrappy.global_position = scene.player.global_position + Vector3(9.0, 0, 0)
	check(is_equal_approx(scene.scrappy_hold_speed(null), 1.0), "not from far away")
	check(build.equip("arm_right", "arm_claw")["success"] and build.equip("body", "body_toolbox")["success"],
		"toolbox body instead")
	scene.scrappy.global_position = scene.player.global_position + Vector3(1.5, 0, 0)
	check(scene.scrappy_hold_speed(null) > 1.0, "the toolbox helps too")


func test_drives_and_ground() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = _own_all(scene)
	build.equip("drive", "drive_tracks")
	check(is_equal_approx(build.get_ground_factor(true), build.get_ground_factor(false)), "tracks: same everywhere")
	build.equip("drive", "drive_cart")
	check(build.get_ground_factor(true) > build.get_ground_factor(false), "castors like paths")
	build.equip("drive", "drive_hover")
	check(build.get_speed_factor() >= 1.4 and is_equal_approx(build.get_ground_factor(false), 1.0), "hover: fast, floats")
	build.equip("body", "body_barrel")
	check(build.get_speed_factor() < 1.5, "a full barrel slows him")


func test_battery_load_per_module() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = _own_all(scene)
	check(is_equal_approx(build.get_energy_load(), 0.0), "start outfit uses no extra battery")
	build.equip("antenna", "antenna_radar")
	build.equip("drive", "drive_hover")
	build.equip("arm_left", "arm_shovel")
	check(is_equal_approx(build.get_energy_load(), 3.0), "radar 1.5 + hover 1 + shovel 0.5")
	var life: ScrappyLife = scene.scrappy.life
	life.energy = 50.0
	life.tick_energy(10.0, build.get_energy_load(), false)
	var heavy: float = 50.0 - life.energy
	life.energy = 50.0
	life.tick_energy(10.0, 0.0, false)
	check(heavy > 50.0 - life.energy, "modules drain faster")


func test_shovel_digs_up_a_find_that_is_saved() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = _own_all(scene)
	check(build.equip("arm_left", "arm_shovel")["success"], "shovel fitted")
	var stashes: YardStashes = scene.yard_stashes
	var before: int = stashes.get_live_items().size()
	scene.scrappy.dig_now()
	check_eq(stashes.get_live_items().size(), before + 1, "a loose find in the yard")
	var found: ScrapItem = stashes.get_live_items()[-1]
	var found_id: String = found.object_id
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.get_world_object(found_id) != null, "the find is still there after loading")
	check(scene.scrappy.build.owns("arm_shovel"), "parts kept")
	check_eq(scene.scrappy.build.get_equipped("arm_left").id, "arm_shovel", "outfit kept")


func test_post_box_reports_new_offers() -> void:
	var scene: Node = await _game_with_scrappy()
	var build: ScrappyBuild = _own_all(scene)
	var label: Label = scene.feedback_toast.get_node("%Message") as Label
	label.text = ""
	scene._on_order_offered_for_scrappy("order_pohl_wood_01")
	check(label.text != tr("scrappy.mail.offer"), "no post without the post box")
	check(build.equip("body", "body_mailbox")["success"], "post box fitted")
	check(build.has_mail(), "he does the post")
	scene._on_order_offered_for_scrappy("order_pohl_wood_01")
	check_eq(label.text, tr("scrappy.mail.offer"), "he tells about the offer")
