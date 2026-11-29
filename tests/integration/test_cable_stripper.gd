extends TestSuite
## Cable stripper (docs/cable-stripper.md): cables become bright copper, other
## copper passes through; tied to business level 2; works with belts, workers,
## orders and the save game.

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
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "stripper-test-%d" % _credits, "test")


func _place_near(scene: Node, placeable_id: String, near: Vector2i) -> String:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	_credit(scene, placed.get_price(definition))
	for distance: int in range(0, 24):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := near + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == distance and placed.check_placement(definition, anchor, 0)["ok"]:
					return placed.place(placeable_id, anchor, 0)["uid"]
	return ""


func _stripper(scene: Node) -> CableStripper:
	unlock_business_level(scene, 2)
	var uid: String = _place_near(scene, "cable_stripper", Vector2i(30, -40))
	check(not uid.is_empty(), "stripper placed")
	return scene.get_placed().get_node_for(uid) as CableStripper


## A loose piece of the given kind from the drop-off pallet.
func _piece(scene: Node, item_id: String) -> ScrapItem:
	return scene.get_deliveries().deliver_items(PackedStringArray([item_id]))[0]


func test_data_texts_and_level() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("cable_stripper")
	check(definition != null, "in the build catalog")
	check_eq(placed.get_offer_status(definition), "locked", "not at level 0")
	check_eq(placed.get_level_for_more(definition), 2, "from level 2")
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	var copper: ItemDefinition = catalog.get_definition("mat_bright_copper")
	check(copper != null and copper.model != null, "bright copper with a model")
	var coil: ItemDefinition = catalog.get_definition("scrap_wire_coil")
	var copper_group: MaterialGroup = load("res://data/materials/copper.tres")
	var bale: ItemDefinition = catalog.get_definition(copper_group.bale_item)
	check(copper.sell_value > float(bale.sell_value) / copper_group.pieces_per_bale,
		"stripping beats pressing a cable")
	check(copper.sell_value > coil.sell_value, "and selling it directly")
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["machine.cable_stripper.name", "machine.cable_stripper.description",
				"placeable.cable_stripper.description", "item.mat_bright_copper.name", "ui.stripper.detail",
				"ui.stripper.rules", "business.unlock.stripper", "seller.ewald",
				"order.pohl_bright_copper_01.title"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_strips_cables_and_passes_pipes() -> void:
	var scene: Node = await _new_game()
	var stripper: CableStripper = _stripper(scene)
	check(not stripper.can_accept("scrap_rusted_bolt"), "no steel")
	check(stripper.accept_item(_piece(scene, "scrap_wire_coil")), "takes a cable")
	check(stripper.accept_item(_piece(scene, "scrap_copper_pipe")), "takes a pipe")
	var first: ScrapItem = stripper.strip_once()
	check_eq(first.get_item_id(), "mat_bright_copper", "cable became bright copper")
	var second: ScrapItem = stripper.strip_once()
	check_eq(second.get_item_id(), "scrap_copper_pipe", "pipe passed through")
	check_eq(stripper.get_stripped_items(), [first], "only the copper counts as stripped")
	check_eq(stripper.get_stats(), {"stripped": 1, "passed": 1}, "stats")
	check(scene.get_world_object(first.object_id) == first, "product registered in the yard")


func test_runs_by_itself_and_stops_when_the_tray_is_full() -> void:
	var scene: Node = await _new_game()
	var stripper: CableStripper = _stripper(scene)
	for index: int in stripper.profile.tray_capacity + 1:
		stripper.accept_item(_piece(scene, "mat_copper_wire"))
	check_eq(stripper.get_status(), CableStripper.STATUS_WORKING, "working")
	for index: int in stripper.profile.tray_capacity + 2:
		stripper._process(stripper.get_cycle_seconds() + 0.01)
	check_eq(stripper.get_tray_count(), stripper.profile.tray_capacity, "tray filled")
	check_eq(stripper.get_status(), CableStripper.STATUS_TRAY_FULL, "stops when full")
	check_eq(stripper.get_hopper_count(), 1, "the rest waits")
	check_eq(scene.get_placed().remove(str(stripper.name))["message_key"], "build.problem.stripper_not_empty",
		"cannot be stored while full")


func test_player_feeds_only_fitting_pieces() -> void:
	var scene: Node = await _new_game()
	var stripper: CableStripper = _stripper(scene)
	for item_id: String in ["scrap_wire_coil", "scrap_rusted_bolt"]:
		var item: ScrapItem = _piece(scene, item_id)
		scene._context.inventory.add(item.object_id, item_id)
		item.set_state(ScrapItem.State.CARRIED)
	var hopper: StripperControls = stripper.get_node("Machine/Hopper")
	var result: Dictionary = hopper.interact(scene._context)
	check(result["success"], "fed")
	check_eq(stripper.get_hopper_count(), 1, "only the cable")
	check_eq(scene._context.inventory.get_entries().size(), 1, "the bolt stays in the basket")
	var controls: StripperControls = stripper.get_node("Machine/Controls")
	controls.interact(scene._context)
	check(not stripper.is_switched_on(), "switched off")


func test_belt_takes_pipes_on_and_leaves_the_copper() -> void:
	var scene: Node = await _new_game()
	var stripper: CableStripper = _stripper(scene)
	var placed: PlacedObjects = scene.get_placed()
	# The press stands in front of the stripper's output (front = +rows).
	var anchor: Vector2i = Vector2i.ZERO
	for entry: Dictionary in placed.get_entries():
		if entry["node"] == stripper:
			anchor = entry["anchor"]
	var press_uid: String = _place_near(scene, "scrap_press", anchor + Vector2i(0, 9))
	check(not press_uid.is_empty(), "press placed")
	var check_link: Dictionary = placed.links.check_link(str(stripper.name), press_uid, -1, "")
	if not check(check_link["ok"], "belt possible: %s" % str(check_link)):
		return
	var link: Dictionary = placed.links.link(str(stripper.name), press_uid, -1, "")
	stripper.accept_item(_piece(scene, "scrap_wire_coil"))
	stripper.accept_item(_piece(scene, "scrap_copper_pipe"))
	stripper.strip_once()
	stripper.strip_once()
	placed.links.send_once(int(link["link_id"]))
	var press: ScrapPress = placed.get_node_for(press_uid) as ScrapPress
	check_eq(press.get_hopper_count(), 1, "the pipe went on to the press")
	check_eq(stripper.get_tray_count(), 1, "the copper stays")
	var outputs: Array[ScrapItem] = scene._chain_outputs()
	check(outputs.has(stripper.get_stripped_items()[0]), "workers fetch the copper")
	# Only bright copper left on the tray: that is not a backed-up belt (feedback 29.11.).
	check(stripper.get_link_items().is_empty(), "nothing for the belt")
	if scene.story_director != null:
		check(scene.story_director._compute_machine_note() != "note.chain.belt_blocked", "no belt warning")


func test_juri_brings_cables_to_the_stripper() -> void:
	var scene: Node = await _new_game()
	var stripper: CableStripper = _stripper(scene)
	_place_near(scene, "scrap_press", Vector2i(40, -52))
	var juri: YardWorker = scene.get_worker()
	juri._carrying.assign([_piece(scene, "scrap_wire_coil")])
	check(juri._feed_target() == stripper, "cable goes to the stripper")
	juri._carrying.assign([_piece(scene, "scrap_copper_pipe")])
	check(juri._feed_target() is ScrapPress, "pipe goes to the press")
	juri._carrying.clear()


func test_survives_loading() -> void:
	var scene: Node = await _new_game()
	var stripper: CableStripper = _stripper(scene)
	stripper.accept_item(_piece(scene, "scrap_wire_coil"))
	stripper.accept_item(_piece(scene, "scrap_wire_coil"))
	stripper.strip_once()
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var restored: CableStripper = scene.get_placed().get_nodes_of("cable_stripper")[0] as CableStripper
	check_eq(restored.get_hopper_count(), 1, "infeed kept")
	check_eq(restored.get_tray_count(), 1, "copper on the tray kept")
	check_eq(restored.get_output_items()[0].get_item_id(), "mat_bright_copper", "still copper")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))


func test_orders_and_seller() -> void:
	var table: OrderTable = load("res://data/orders/yard_orders.tres")
	var order: OrderDefinition = table.get_definition("order_pohl_bright_copper_01")
	check(order != null and order.unlock_conditions.has("placed:cable_stripper"), "copper order after the stripper")
	var intake: IntakeTable = load("res://data/intake/intake_offers.tres")
	check(not intake.get_seller("ewald").is_empty(), "Ewald sells cables")
