extends TestSuite
## Scrap intake with scale (docs/scrap-intake.md): unlocked at business level
## 1; sellers offer loads, the player buys (goods to the pallet), haggles once
## or declines; offers time out and survive a restart.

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
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "intake-test-%d" % _credits, "test")


## Level 1 reached, intake placed. Returns the intake node.
func _place_intake(scene: Node) -> ScrapIntake:
	scene._story.set_flag("business_level_1")
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrap_intake")
	_credit(scene, placed.get_price(definition))
	for distance: int in range(0, 20):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := Vector2i(30 + dx, -40 + dy)
				if maxi(absi(dx), absi(dy)) == distance and placed.check_placement(definition, anchor, 0)["ok"]:
					var uid: String = placed.place("scrap_intake", anchor, 0)["uid"]
					return placed.get_node_for(uid) as ScrapIntake
	check(false, "intake placed")
	return null


func test_data_and_texts() -> void:
	var table: IntakeTable = load("res://data/intake/intake_offers.tres")
	var catalog: ItemCatalog = load("res://data/items/item_catalog.tres")
	check(table.validate(catalog).is_empty(), "offers valid: %s" % ", ".join(table.validate(catalog)))
	var keys: PackedStringArray = ["machine.scrap_intake.name", "machine.scrap_intake.description",
		"placeable.scrap_intake.description", "build.card.status.locked_level"]
	for seller: Dictionary in table.sellers:
		keys.append(str(seller["name"]))
		for note: Variant in seller["notes"]:
			keys.append(str(note))
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_locked_until_business_level_1() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrap_intake")
	check_eq(placed.get_offer_status(definition), "locked", "locked at the start")
	check(tr("build.card.status.locked_level").format({"level": "1"}).contains("1"), "says which level")
	scene._story.set_flag("business_level_1")
	check(placed.get_offer_status(definition) in ["buy", "too_expensive"], "for sale at level 1")


func test_offer_contents_and_price() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var offer: Dictionary = intake.make_offer("pohl")
	var seller: Dictionary = intake.table.get_seller("pohl")
	var items: Array = offer["items"]
	check(items.size() >= int(seller["min"]) and items.size() <= int(seller["max"]), "count in range")
	for item_id: String in items:
		check((seller["items"] as PackedStringArray).has(item_id), "%s from the seller's pool" % item_id)
	var value: int = intake.get_direct_value()
	check(int(offer["price"]) >= floori(value * float(seller["price_min"])) - 1
		and int(offer["price"]) <= ceili(value * float(seller["price_max"])) + 1, "price within the share")
	check(intake.get_pressed_value() > value, "copper is worth more pressed")
	check(intake.goods.visible and intake.offer_sign.visible, "goods and sign on the scale")


func test_buy_puts_goods_on_the_pallet() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	var offer: Dictionary = intake.make_offer("lotte")
	var price: int = int(offer["price"])
	scene.get_wallet().debit(scene.get_wallet().get_balance(), "intake-test-empty", "test")
	check_eq(intake.accept()["message_key"], "ui.intake.too_expensive", "not without money")
	_credit(scene, price + 5)
	var before: int = deliveries.get_live_items().size()
	var result: Dictionary = intake.accept()
	check(result["success"], "bought")
	check_eq(scene.get_wallet().get_balance(), 5, "price paid")
	check_eq(deliveries.get_live_items().size(), before + (offer["items"] as Array).size(), "goods on the pallet")
	check(not intake.has_offer(), "scale empty")
	check(not intake.goods.visible, "goods gone from the scale")
	check_eq(intake.get_seconds_until_next(), intake.table.interval_seconds, "next seller later")


func test_full_pallet_refuses() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	var filler: PackedStringArray = []
	for index: int in deliveries.get_free_slot_count() - 1:
		filler.append("scrap_rusted_bolt")
	deliveries.deliver_items(filler)
	intake.make_offer("lotte")
	_credit(scene, 500)
	var result: Dictionary = intake.accept()
	check(not result["success"], "no room")
	check_eq(result["message_key"], "ui.intake.pallet_full", "says why")
	check(intake.has_offer(), "seller keeps waiting")


func test_haggle_once() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var price: int = int(intake.make_offer("bodo")["price"])
	var chance: float = intake.get_haggle_chance()
	check(chance >= 0.2 and chance <= 0.85, "chance in bounds")
	check(intake.haggle(0.0)["success"], "haggling worked")
	check_eq(int(intake.get_offer()["price"]), maxi(int(round(price * (1.0 - intake.table.haggle_discount))), 1),
		"15 % off")
	check_eq(intake.haggle(0.0)["message_key"], "ui.intake.haggle_done", "only once")
	intake.decline()
	price = int(intake.make_offer("bodo")["price"])
	check(not intake.haggle(0.999)["success"], "haggling failed")
	check_eq(int(intake.get_offer()["price"]), price, "price stays")


func test_arrival_timeout_and_decline() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var arrived: Array = []
	var left: Array = []
	intake.offer_arrived.connect(func(offer: Dictionary) -> void: arrived.append(offer))
	intake.offer_left.connect(func(offer: Dictionary) -> void: left.append(offer))
	intake._process(intake.get_seconds_until_next() + 0.1)
	check_eq(arrived.size(), 1, "a seller arrives on time")
	intake._process(intake.table.wait_seconds + 1.0)
	check_eq(left.size(), 1, "and leaves after waiting")
	check(not intake.has_offer(), "scale empty")
	intake.make_offer()
	intake.decline()
	check_eq(left.size(), 1, "declining is not a timeout")
	check(not intake.has_offer(), "declined")


func test_panel_from_the_scale() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var scale: IntakeScale = intake.get_node("Scale")
	check(not scale.interact(scene._context)["success"], "nothing to see without an offer")
	var offer: Dictionary = intake.make_offer("krull")
	_credit(scene, int(offer["price"]))
	scene._on_interaction_finished(scale.object_id, scale.interact(scene._context))
	await wait_process_frames(2)
	var panel: Control = scene.get_node("HUD/IntakePanel")
	check(panel.visible, "offer sheet open")
	check(panel.get_node("%Lines").get_child_count() > 0, "lists the goods")
	panel.get_node("%BuyButton").pressed.emit()
	await wait_process_frames(2)
	check(not panel.visible, "closed after buying")
	check(not intake.has_offer(), "bought from the sheet")


func test_offer_survives_loading() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var offer: Dictionary = intake.make_offer("pohl")
	intake.haggle(0.999)
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	var restored: ScrapIntake = null
	for entry: Dictionary in scene.get_placed().get_entries():
		if entry["node"] is ScrapIntake:
			restored = entry["node"] as ScrapIntake
	check(restored != null, "intake still there")
	if restored == null:
		return
	check(restored.has_offer(), "offer still waiting")
	check_eq(restored.get_offer()["items"], offer["items"], "same goods")
	check_eq(int(restored.get_offer()["price"]), int(offer["price"]), "same price")
	check(bool(restored.get_offer()["haggled"]), "haggling already used")
	check(restored.goods.visible, "goods visible again")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))


## Growing business (docs/scrap-intake.md): sellers come more often, new
## sellers join at level 2 and 3, and level 3 allows a second intake.
func test_intake_grows_with_the_business() -> void:
	var scene: Node = await _new_game()
	var intake: ScrapIntake = _place_intake(scene)
	var table: IntakeTable = intake.table
	check_eq(intake.get_level(), 1, "level from the yard")
	check(table.get_interval(3) < table.get_interval(2) and table.get_interval(2) < table.get_interval(1),
		"sellers come more often per level")
	var ids_at: Callable = func(level: int) -> PackedStringArray:
		var ids: PackedStringArray = []
		for seller: Dictionary in table.get_sellers_for(level):
			ids.append(str(seller["id"]))
		return ids
	check(not ids_at.call(1).has("brandt") and ids_at.call(2).has("brandt"), "Brandt from level 2")
	check(not ids_at.call(2).has("kessler") and ids_at.call(3).has("kessler"), "Kessler from level 3")
	for index: int in 12:
		var offer: Dictionary = intake.make_offer()
		check(ids_at.call(1).has(str(offer["seller"])), "only level-1 sellers at level 1")
		intake.decline()
	unlock_business_level(scene, 3)
	intake.make_offer()
	intake.decline()
	check_eq(intake.get_seconds_until_next(), table.get_interval(3), "shorter wait at level 3")
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrap_intake")
	check_eq(placed.get_level_limit(definition), 2, "a second intake at level 3")
	for seller: Dictionary in table.sellers:
		check(int(seller["max"]) <= 6, "%s fits the drop-off pallet (6 places)" % seller["id"])
