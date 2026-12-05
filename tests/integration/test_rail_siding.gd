extends TestSuite
## Rail siding (docs/region.md, Etappe 3): offered after the station project
## and level 4, bought in the catalogue. Every second morning a freight wagon
## brings a big load; at 18:00 it leaves with the bales on the ramp.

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
	scene.clock.speed = 0.0
	_credit(scene, 100)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "rail-test-%d" % _credits, "test")


## Station project done and level 4: the siding is offered and bought.
func _buy_siding(scene: Node) -> void:
	unlock_business_level(scene, 4)
	scene._story.set_flag(RegionProjects.get_flag("railway"))
	scene._check_rail_offer()
	_credit(scene, 3000)
	scene.get_upgrades().purchase(RailSiding.WARE, scene.get_wallet())
	await wait_physics_frames(2)


## Bales put straight on the ramp.
func _bales_on_ramp(scene: Node, item_id: String, count: int) -> void:
	var ids: PackedStringArray = []
	for _index: int in count:
		ids.append(item_id)
	for item: ScrapItem in scene.get_deliveries().deliver_items(ids):
		scene.rail_ramp.accept_item(item)


func test_rail_model() -> void:
	var model := RailSiding.new(7)
	check(not model.is_built() and not model.is_wagon_day(2), "nothing before building")
	model.build(3)
	check(not model.is_wagon_day(3), "not on the day of building")
	check(model.is_wagon_day(4) and not model.is_wagon_day(5) and model.is_wagon_day(6), "every second morning")
	check_eq(model.get_next_wagon_day(5), 6, "next wagon")
	var cargo: Array = model.arrive(4)
	check(cargo.size() >= 10 and cargo.size() <= 13, "a big load: %d" % cargo.size())
	check(model.arrive(4).is_empty(), "once a day")
	check(not model.should_leave(4, 17.0 * 60.0), "stays until 18:00")
	check(model.should_leave(4, 18.0 * 60.0), "leaves at 18:00")
	check(model.should_leave(5, 7.0 * 60.0), "a wagon from yesterday leaves at once")
	var loaded := RailSiding.new()
	loaded.apply_save_state(model.get_save_state())
	check(loaded.wagon_here and loaded.start_day == 3 and loaded.wagon_day == 4, "saved")
	# Data: the ware, the orders and the texts.
	var ware: UpgradeDefinition = null
	for definition: UpgradeDefinition in (load("res://data/upgrades/upgrade_catalog.tres") as UpgradeCatalog).upgrades:
		if definition.id == RailSiding.WARE:
			ware = definition
	check(ware != null and ware.requires_flag == RailSiding.OFFER_FLAG, "the siding is in the catalogue")
	var table: OrderTable = load("res://data/orders/yard_orders.tres")
	var rail_orders: int = 0
	for definition: OrderDefinition in table.orders:
		if RailSiding.is_rail_order(definition):
			rail_orders += 1
			check(definition.freight, "rail orders are freight: " + definition.id)
	check_eq(rail_orders, 2, "two rail orders")
	for key: String in ["upgrade.rail_siding.name", "ui.rail.arrived", "ui.rail.departed", "ui.rail.rules",
			"album.caption.rail", "yard.rail_ramp"]:
		check(tr(key) != key, "translated: " + key)
	check(PhotoAlbum.MOMENTS.has("rail"), "a photo of the first wagon")


func test_offer_wagon_and_departure() -> void:
	var scene: Node = await _new_game()
	unlock_business_level(scene, 4)
	scene._check_rail_offer()
	check(not scene._story.has_flag(RailSiding.OFFER_FLAG), "not without the station project")
	await _buy_siding(scene)
	check(scene._story.has_flag(RailSiding.OFFER_FLAG), "offered")
	check(scene.owns_rail_siding(), "bought")
	check(scene.rail_ramp != null and scene.rail_ramp.is_inside_tree(), "the ramp stands")
	check(not (scene.get_node("LevelGeometry/Boundaries/FenceNorth/Panel5") as Node3D).visible, "gap in the fence")
	var rail_bed: Node3D = scene.get_node_or_null("OutsideScenery/RailBed") as Node3D
	check(rail_bed != null and rail_bed.get_child_count() > 0, "junk lies on the old railway bed")
	check(rail_bed != null and not rail_bed.visible, "the junk is cleared for the track")
	check(scene.get_node_or_null("OutsideScenery/RailBridge") != null, "a bridge carries the bed over the stream")
	check(not scene._chain_machines().has(scene.rail_ramp), "staff bring bales only while the wagon is in")
	var day: int = scene.clock.day
	scene.clock.set_time(6.5, day + 1)
	var objects_before: int = scene._objects.size()
	scene._rail_morning()
	check(scene.rail.wagon_here, "the wagon is in")
	check(scene.get_rail_notes().size() == 1, "on the notes")
	check(scene._chain_machines().has(scene.rail_ramp), "now the staff bring bales")
	check(scene.get_rail_status() == tr("ui.rail.status.here"), scene.get_rail_status())
	check(scene._objects.size() - objects_before >= 10, "the load lies at the ramp")
	# A rail order and bales on the ramp.
	check(scene.yard_orders.add_story_order("order_rail_steel"), "rail order active")
	_bales_on_ramp(scene, "bale_steel", 12)
	_bales_on_ramp(scene, "bale_wood", 2)
	check_eq(scene.rail_ramp.get_bale_count(), 14, "bales on the ramp")
	var balance: int = scene.get_wallet().get_balance()
	scene.clock.set_time(18.0, day + 1)
	scene._update_rail(0.1)
	check(not scene.rail.wagon_here, "left at 18:00")
	check_eq(scene.rail_ramp.get_bale_count(), 0, "took every bale")
	check_eq(scene.yard_orders.get_completion_count("order_rail_steel"), 1, "the rail order is done")
	var wood: ItemDefinition = scene.item_catalog.get_definition("bale_wood")
	var expected: int = 400 + 2 * roundi(MarketPrices.price_of(wood) * RailSiding.PRICE_FACTOR)
	check_eq(scene.get_wallet().get_balance() - balance, expected, "order plus wholesale for the rest")
	check(not scene.rail.is_wagon_day(day + 2) and scene.rail.is_wagon_day(day + 3), "every second morning")


func test_truck_leaves_rail_orders_and_save() -> void:
	var scene: Node = await _new_game()
	await _buy_siding(scene)
	check(scene.yard_orders.add_story_order("order_rail_steel"), "rail order active")
	var truck: Dictionary = scene.yard_orders.deliver_freight(["bale_steel", "bale_steel"], scene.get_wallet())
	check((truck["consumed"] as Array).is_empty(), "the company truck does not deliver rail orders")
	scene.clock.set_time(6.5, scene.clock.day + 1)
	scene._rail_morning()
	_bales_on_ramp(scene, "bale_copper", 3)
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.rail.wagon_here, "the wagon is still in")
	check(scene.rail_ramp != null and scene.rail_ramp.get_bale_count() == 3, "bales still on the ramp")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
