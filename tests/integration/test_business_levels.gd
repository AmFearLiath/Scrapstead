extends TestSuite
## Business levels (docs/business-levels.md): goals, counters, the level-up
## with its fee, the gate sign, the business sheet and the save game.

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
	scene.get_wallet().credit(amount, "business-test-%d" % _credits, "test")


func _buy(scene: Node, ware_id: String) -> void:
	var definition: UpgradeDefinition = scene.get_upgrades().get_catalog().get_definition(ware_id)
	_credit(scene, definition.price)
	scene.get_upgrades().purchase(ware_id, scene.get_wallet())


## Meets every goal of level 1: income, entrance, Juri, searches, orders.
func _reach_level_1_goals(scene: Node) -> void:
	_buy(scene, "yard_entrance")
	_credit(scene, 700)
	var progress: BusinessProgress = scene.get_node("Business").progress
	progress.add("searches", 8)
	progress.add("orders", 2)
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	deliveries.deliver_next()
	deliveries.deliver_next()
	for item: ScrapItem in deliveries.get_live_items():
		item.set_state(ScrapItem.State.SOLD)
	deliveries._timer = 100000.0
	_credit(scene, 40)
	check(scene.get_worker().hire()["success"], "Juri hired")


func test_level_data_and_texts() -> void:
	var levels: BusinessLevels = load("res://data/business/business_levels.tres")
	check(levels.validate().is_empty(), "levels valid: %s" % ", ".join(levels.validate()))
	check(levels.get_max_level() >= 3, "at least three levels above the start")
	var keys: PackedStringArray = []
	var fee: int = 0
	for index: int in levels.levels.size():
		var level: Dictionary = levels.get_level(index)
		keys.append(str(level["name"]))
		if index > 0:
			check(int(level["fee"]) > fee, "fees grow with the level")
			fee = int(level["fee"])
			for goal: Dictionary in level["goals"]:
				keys.append(str(goal["title"]))
			for unlock: Variant in level.get("unlocks", []):
				keys.append(str(unlock))
			for line: int in [1, 2]:
				keys.append("scrappy.business_level_%d.%d" % [index, line])
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_start_counts_income_and_refuses_early_level_up() -> void:
	var scene: Node = await _new_game()
	var business: YardBusiness = scene.get_node("Business")
	var progress: BusinessProgress = business.progress
	check_eq(progress.get_level(), 0, "start at level 0")
	check_eq(scene.get_node("YardSign").get_level(), 0, "the crooked plank at the gate")
	check(not progress.goals_met(), "goals open at the start")
	_credit(scene, 120)
	check_eq(progress.get_counter("earned"), 120, "income counted")
	var balance: int = scene.get_wallet().get_balance()
	check(not business.level_up()["success"], "no level-up with open goals")
	check_eq(scene.get_wallet().get_balance(), balance, "nothing charged")
	scene.get_wallet().debit(50, "business-test-spend", "test")
	check_eq(progress.get_counter("earned"), 120, "spending does not lower the earnings")


func test_level_up_charges_fee_sets_flag_and_changes_the_sign() -> void:
	var scene: Node = await _new_game()
	var business: YardBusiness = scene.get_node("Business")
	var hud_ready: Array = []
	business.ready_changed.connect(func(ready: bool) -> void: hud_ready.append(ready))
	var hinted: Array = []
	business.ready_hint.connect(func() -> void: hinted.append(true))
	_reach_level_1_goals(scene)
	await wait_physics_frames(2)
	business._refresh()
	check(business.progress.goals_met(), "level 1 goals met")
	check(hud_ready.has(true), "the HUD button lights up")
	check_eq(hinted.size(), 1, "one hint")
	business._refresh()
	check_eq(hinted.size(), 1, "the hint comes only once")
	var balance: int = scene.get_wallet().get_balance()
	var fee: int = business.progress.get_fee()
	check(business.level_up()["success"], "levelled up")
	check_eq(business.progress.get_level(), 1, "level 1")
	check_eq(scene.get_wallet().get_balance(), balance - fee, "fee paid")
	check(scene._story.has_flag("business_level_1"), "story flag for unlocks")
	check_eq(scene.get_node("YardSign").get_level(), 1, "new sign at the gate")
	check_eq(scene.get_node("YardSign").get_node("Label").text, "business.level.1.name", "new name on the sign")


func test_fee_must_be_affordable() -> void:
	var scene: Node = await _new_game()
	var business: YardBusiness = scene.get_node("Business")
	_reach_level_1_goals(scene)
	var wallet: Wallet = scene.get_wallet()
	wallet.debit(wallet.get_balance(), "business-test-empty", "test")
	var result: Dictionary = business.level_up()
	check(not result["success"], "no level-up without the fee")
	check_eq(result["message_key"], "ui.business.too_expensive", "says why")
	check_eq(business.progress.get_level(), 0, "still level 0")


func test_counters_for_bales_and_orders() -> void:
	var scene: Node = await _new_game()
	var business: YardBusiness = scene.get_node("Business")
	business.on_bale_pressed()
	business.on_bale_pressed()
	check_eq(business.progress.get_counter("bales"), 2, "bales counted")
	scene.yard_orders.order_completed.emit("order_pohl_wood_01", 14)
	check_eq(business.progress.get_counter("orders"), 1, "completed orders counted")
	business.progress._level = 1
	var states: Array = business.progress.get_goal_states()
	var bales: Dictionary = {}
	for state: Dictionary in states:
		if str(state["goal"]["condition"]).begins_with("bales:"):
			bales = state
	check_eq(bales.get("current"), 2, "progress shows the count")
	check_eq(bales.get("target"), 25, "and the target")


func test_sheet_opens_from_the_hud_and_lists_goals() -> void:
	var scene: Node = await _new_game()
	var panel: Control = scene.get_node("HUD/BusinessPanel")
	scene.get_node("HUD/EconomyHud").get_node("%BusinessButton").pressed.emit()
	await wait_process_frames(2)
	check(panel.visible, "sheet open")
	var goals: int = panel.get_node("%GoalRows").get_child_count()
	check_eq(goals, 5, "five goals for level 1")
	check(panel.get_node("%LevelUpButton").disabled, "level-up locked")
	panel.close()
	await wait_process_frames(1)
	_reach_level_1_goals(scene)
	scene.get_node("HUD/EconomyHud").get_node("%BusinessButton").pressed.emit()
	await wait_process_frames(2)
	check(not panel.get_node("%LevelUpButton").disabled, "level-up possible")
	panel.get_node("%LevelUpButton").pressed.emit()
	await wait_process_frames(2)
	check_eq(scene.get_node("Business").progress.get_level(), 1, "levelled up from the sheet")
	panel.close()


func test_level_and_counters_survive_loading() -> void:
	var scene: Node = await _new_game()
	var business: YardBusiness = scene.get_node("Business")
	_reach_level_1_goals(scene)
	business.level_up()
	business.on_bale_pressed()
	var earned: int = business.progress.get_counter("earned")
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	business = scene.get_node("Business")
	check_eq(business.progress.get_level(), 1, "level kept")
	check_eq(business.progress.get_counter("earned"), earned, "earnings kept")
	check_eq(business.progress.get_counter("bales"), 1, "bales kept")
	check_eq(scene.get_node("YardSign").get_level(), 1, "sign kept")
	check(scene._story.has_flag("business_level_1"), "flag kept")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))


func test_old_save_without_business_block() -> void:
	var progress := BusinessProgress.new(load("res://data/business/business_levels.tres"))
	var story := StoryState.new()
	progress.apply_save_state({}, story, 340)
	check_eq(progress.get_level(), 0, "level 0")
	check_eq(progress.get_counter("earned"), 340, "balance as start value for the earnings")
	progress.apply_save_state({"level": 99, "earned": -5}, story)
	check_eq(progress.get_level(), progress.levels.get_max_level(), "level clamped")
	check_eq(progress.get_counter("earned"), 0, "no negative earnings")
	check(story.has_flag("business_level_%d" % progress.get_level()), "flags follow the level")
	var service: Node = tree.root.get_node("SaveService")
	check(not service._is_valid_business({"level": "x"}), "broken business block rejected")
	check(service._is_valid_business({"level": 1, "earned": 10}), "valid block accepted")


func test_machines_are_tied_to_the_levels() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	var press: PlaceableDefinition = placed.catalog.get_definition("scrap_press")
	var sorter: PlaceableDefinition = placed.catalog.get_definition("sorter")
	check_eq(placed.get_offer_status(press), "locked", "no press at level 0")
	check_eq(placed.get_level_for_more(press), 1, "press from level 1")
	check_eq(placed.get_offer_status(sorter), "locked", "no sorter at level 0")
	check_eq(placed.get_level_for_more(sorter), 2, "sorter from level 2")
	_credit(scene, 2000)
	check(not placed.place("scrap_press", Vector2i(30, -40), 0)["ok"], "placing refused at level 0")
	unlock_business_level(scene, 1)
	check_eq(placed.get_business_level(), 1, "level read from the flags")
	check_eq(placed.get_offer_status(press), "buy", "one press at level 1")
	var uid: String = ""
	for dx: int in range(-8, 8):
		if uid.is_empty() and placed.check_placement(press, Vector2i(30 + dx, -40), 0)["ok"]:
			uid = placed.place("scrap_press", Vector2i(30 + dx, -40), 0)["uid"]
	check(not uid.is_empty(), "press placed at level 1")
	check_eq(placed.get_offer_status(press), "limit", "only one at level 1")
	check_eq(placed.get_level_for_more(press), 2, "more from level 2")
	unlock_business_level(scene, 2)
	check_eq(placed.get_offer_status(press), "buy", "up to three at level 2")
	check(placed.get_offer_status(sorter) in ["buy", "available"], "sorter at level 2")
	# A press moved into storage can always be placed again.
	scene._story = StoryState.new()
	placed._story = scene._story
	check_eq(placed.get_business_level(), 0, "back to level 0 (old save)")
	check(placed.remove(uid)["ok"], "press into storage")
	check_eq(placed.get_offer_status(press), "available", "stored press can be placed again")



## The level limits are the only caps on machines: no old fixed maximum may
## cut them short (feedback 29.11.: three presses at level 3 instead of five).
func test_no_fixed_maximum_below_the_level_limits() -> void:
	var catalog: PlaceableCatalog = load("res://data/placeables/placeable_catalog.tres")
	for definition: PlaceableDefinition in catalog.placeables:
		if definition.level_limits.is_empty() or definition.max_count == 0:
			continue
		var highest: int = 0
		for limit: int in definition.level_limits:
			highest = maxi(highest, limit)
		check(definition.max_count >= highest, "%s: max_count %d below level limit %d" % [definition.id,
			definition.max_count, highest])
	var stripper: PlaceableDefinition = catalog.get_definition("cable_stripper")
	var sorter: PlaceableDefinition = catalog.get_definition("sorter")
	for level: int in range(4):
		var strippers: int = stripper.level_limits[mini(level, stripper.level_limits.size() - 1)]
		var sorters: int = sorter.level_limits[mini(level, sorter.level_limits.size() - 1)]
		check(strippers <= sorters, "level %d: no more cable strippers than sorting machines" % level)
