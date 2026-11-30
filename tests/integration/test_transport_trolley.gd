extends TestSuite
## Transport trolleys (docs/transport-trolley.md): a ware in Walt's catalog from
## business level 2; every worker carries three pieces more and moves heavy
## pieces without the handcart.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "trolley-test-%d" % _credits, "test")


func test_trolley_from_level_2() -> void:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	var upgrades: UpgradeProgress = scene.get_upgrades()
	var definition: UpgradeDefinition = upgrades.get_catalog().get_definition("staff_trolley")
	check(definition != null, "in Walt's catalog")
	_credit(scene, definition.price + 200)
	check_eq(upgrades.check_purchase("staff_trolley", scene.get_wallet()),
		UpgradeProgress.PurchaseResult.MISSING_REQUIREMENT, "not before level 2")
	var desk: OrderDesk = scene.get_world_object("station_order_desk") as OrderDesk
	desk.interact(scene._context)
	check_eq(desk.buy("staff_trolley")["message_key"], "ui.catalog.locked_level", "the catalog says from which level")
	upgrades.purchase("yard_entrance", scene.get_wallet())
	var juri: YardWorker = scene.get_worker()
	juri._presence = YardWorker.Presence.AVAILABLE
	check(juri.hire()["success"], "Juri hired")
	check_eq(juri.get_carry_capacity(), juri.profile.carry_capacity, "two pieces without a trolley")
	var beam: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["bulk_metal_beam"]))[0]
	check_eq(juri.tool_needed_for(beam), YardWorker.TOOL_CART, "heavy pieces need the handcart")
	unlock_business_level(scene, 2)
	check(desk.buy("staff_trolley")["success"], "bought at level 2")
	check_eq(juri.get_carry_capacity(), juri.profile.carry_capacity + definition.bonus, "three more per trip")
	check_eq(juri.tool_needed_for(beam), "", "heavy pieces go on the trolley")
	check(juri._trolley_visual != null and juri._trolley_visual.visible, "he pushes it")
	var pieces: Array[ScrapItem] = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_rusted_bolt",
		"scrap_rusted_bolt", "scrap_empty_can"]))
	juri._carrying.assign(pieces)
	juri._update_cart_load()
	check_eq(juri._trolley_visual.get_node("Load").get_child_count(), 3, "the load lies on it")
	juri._carrying.clear()
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["upgrade.staff_trolley.name", "upgrade.staff_trolley.description",
				"upgrade.staff_trolley.bought", "ui.catalog.effect.staff_capacity", "ui.catalog.requires_level",
				"ui.catalog.locked_level", "business.unlock.trolley"]:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")
