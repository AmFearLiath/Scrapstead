extends TestSuite
## Prices of the day and the yard's week (docs/day-rhythm.md, Etappe 2):
## prices move and apply to every sale, the flea market, the bulky-waste pile,
## the travelling trader and the thunderstorm; everything is saved.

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
	scene.get_wallet().credit(amount, "market-test-%d" % _credits, "test")


func _catalog() -> ItemCatalog:
	return load("res://data/items/item_catalog.tres")


func test_prices_move_within_bounds() -> void:
	var catalog: ItemCatalog = _catalog()
	var coil: ItemDefinition = catalog.get_definition("scrap_wire_coil")
	var wood: ItemDefinition = catalog.get_definition("scrap_wood_offcut")
	check_eq(coil.market_group, "copper", "wire coil is copper")
	check_eq(wood.market_group, "", "wood has a fixed price")
	var saved: MarketPrices = MarketPrices.current
	MarketPrices.current = null
	check_eq(MarketPrices.price_of(coil), coil.sell_value, "no market: catalogue value")
	var market := MarketPrices.new(7)
	MarketPrices.current = market
	market.today["copper"] = 1.3
	check_eq(MarketPrices.price_of(coil), roundi(coil.sell_value * 1.3), "copper at 130 %")
	check_eq(MarketPrices.price_of(wood), wood.sell_value, "wood unchanged")
	market.category_bonus["device"] = 1.5
	var radio: ItemDefinition = catalog.get_definition("device_broken_radio")
	market.today["electronics"] = 1.0
	check_eq(MarketPrices.price_of(radio), roundi(radio.sell_value * 1.5), "flea market bonus")
	var moved: bool = false
	for day: int in 60:
		market.next_day()
		for group: String in MarketPrices.GROUPS:
			var factor: float = float(market.today[group])
			check(factor >= MarketPrices.MIN_FACTOR and factor <= MarketPrices.MAX_FACTOR, "within 80-130 %")
			if absf(factor - 1.0) > 0.05:
				moved = true
	check(moved, "prices actually move")
	check(market.category_bonus.is_empty(), "bonuses last one day")
	var loaded := MarketPrices.new(1)
	loaded.apply_save_state(market.get_save_state())
	check_eq(loaded.today, market.today, "today saved")
	check_eq(loaded.tomorrow, market.tomorrow, "tomorrow saved (Benno's hint stays true)")
	loaded.apply_save_state({"today": {"steel": 9.0}})
	check_near(float(loaded.today["steel"]), MarketPrices.MAX_FACTOR, 0.001, "bad values are clamped")
	market.today["steel"] = 1.0
	market.tomorrow["steel"] = 1.2
	for group: String in ["copper", "aluminium", "electronics", "collectibles"]:
		market.tomorrow[group] = market.today[group]
	check_eq(market.get_hint(), {"group": "steel", "up": true}, "hint: steel goes up")
	MarketPrices.current = saved


func test_week_plan() -> void:
	var week := WeekEvents.new(3)
	check_eq(week.plan_day("mon", 1), "", "day 1 stays quiet")
	check_eq(week.plan_day("mon", 8), "bulky", "Monday: bulky waste")
	check_eq(week.plan_day("wed", 3), "flea", "Wednesday: flea market")
	check_eq(week.plan_day("fri", 5), "trader", "Friday: trader")
	check_eq(week.offers.size(), WeekEvents.TRADER_OFFERS, "three offers")
	var ids: Dictionary = {}
	for offer: Dictionary in week.offers:
		ids[offer["item_id"]] = true
	check_eq(ids.size(), WeekEvents.TRADER_OFFERS, "three different pieces")
	week.price_offers(_catalog())
	for offer: Dictionary in week.offers:
		check(int(offer["price"]) > 0, "priced")
	var storms: int = 0
	for day: int in 200:
		if week.plan_day("tue", 2 + day) == "storm":
			storms += 1
			check(week.storm_start >= 600.0 and week.storm_start <= 1020.0, "storm between 10 and 17")
	check(storms > 15 and storms < 80, "storms now and then (%d of 200)" % storms)
	week.force("storm")
	check(week.is_storming(12.5 * 60.0), "storming at 12:30")
	check(not week.is_storming(15.0 * 60.0), "over by 15:00")
	week.force("trader")
	var loaded := WeekEvents.new()
	loaded.apply_save_state(week.get_save_state())
	check_eq(loaded.today, "trader", "event saved")
	check_eq(loaded.offers.size(), week.offers.size(), "offers saved")
	loaded.apply_save_state({"today": "meteor"})
	check_eq(loaded.today, "", "unknown events are dropped")


func test_sales_use_todays_price() -> void:
	var scene: Node = await _new_game()
	var market: MarketPrices = scene.market
	check(MarketPrices.current == market, "the yard's market is current")
	market.today["copper"] = 1.25
	var coil: ScrapItem = scene.get_deliveries().deliver_items(PackedStringArray(["scrap_wire_coil"]))[0]
	scene._context.inventory.add(coil.object_id, "scrap_wire_coil")
	coil.set_state(ScrapItem.State.CARRIED)
	var station: SellStation = scene.get_node("TestObjects/SellStation")
	station.interact(scene._context)
	var quote: Dictionary = station.create_quote()
	var expected: int = roundi(coil.definition.sell_value * 1.25)
	check_eq(int(quote["regular_total"]), expected, "the counter pays today's copper price")
	var before: int = scene.get_wallet().get_balance()
	check(station.confirm_sale(quote)["success"], "sold")
	check_eq(scene.get_wallet().get_balance() - before, expected, "booked at today's price")
	check(scene.get_price_board_text().contains("125"), "the price board shows 125 %")
	scene._exit_tree()
	check(MarketPrices.current == null, "leaving the yard clears the market")
	MarketPrices.current = market


func test_bulky_flea_and_trader() -> void:
	var scene: Node = await _new_game()
	var week: WeekEvents = scene.week
	var before: int = scene.yard_stashes.get_live_items().size()
	week.force("bulky")
	scene._apply_week_event()
	check_eq(scene.yard_stashes.get_live_items().size() - before, WeekEvents.BULKY_PIECES, "a pile at the gate")
	scene._apply_week_event()
	check_eq(scene.yard_stashes.get_live_items().size() - before, WeekEvents.BULKY_PIECES, "only once")
	week.force("flea")
	scene._apply_week_event()
	var toaster: ItemDefinition = _catalog().get_definition("device_broken_toaster")
	scene.market.today["electronics"] = 1.0
	check_eq(MarketPrices.price_of(toaster), roundi(toaster.sell_value * 1.5), "flea market: +50 %")
	scene.market.next_day()
	week.force("trader")
	week.price_offers(_catalog())
	scene._apply_week_event()
	var van: TraderStand = scene.trader_van
	check(van.visible and van.is_interaction_available(), "the van is at the gate")
	var offers: Array = van.get_panel_offers()
	check_eq(offers.size(), 3, "three offers in the panel")
	var balance: int = scene.get_wallet().get_balance()
	if balance > 0:
		scene.get_wallet().debit(balance, scene.get_wallet().next_transaction_id("t"), "test")
	check_eq(str(van.get_panel_offers()[0]["status"]), "insufficient_funds", "no money, no deal")
	check(not van.buy(str(offers[0]["id"]))["success"], "cannot buy without credits")
	_credit(scene, 100)
	var live: int = scene.yard_stashes.get_live_items().size()
	var result: Dictionary = van.buy(str(offers[0]["id"]))
	check(result["success"], "bought")
	check_eq(scene.get_wallet().get_balance(), 100 - int(offers[0]["price"]), "paid the price")
	check_eq(scene.yard_stashes.get_live_items().size(), live + 1, "the piece lies in front of the van")
	check_eq(str(van.get_panel_offers()[0]["status"]), "sold", "sold")
	check(not van.buy(str(offers[0]["id"]))["success"], "not twice")
	scene._open_trader(van)
	check(scene.catalog_panel.visible, "E opens the offers")
	scene.catalog_panel.close()
	week.force("")
	scene._apply_week_event()
	check(not van.visible and van.collision_layer == 0, "gone on other days")


func test_storm_rain_and_wind() -> void:
	var scene: Node = await _new_game()
	var week: WeekEvents = scene.week
	week.force("storm")
	scene.clock.set_time(11.0)
	scene._update_storm(0.1)
	check(not scene.is_raining(), "dry before the storm")
	var live: int = scene.yard_stashes.get_live_items().size()
	scene.clock.set_time(12.1)
	for step: int in 20:
		scene._update_storm(0.5)
	check(scene.is_raining(), "it rains")
	check(scene.day_lighting.overcast > 0.9, "the light is dimmer")
	check_eq(scene.yard_stashes.get_live_items().size() - live, WeekEvents.STORM_WIND_PIECES,
		"the wind brought scrap")
	check(not scene.get_event_note().is_empty(), "the note mentions the storm")
	scene.clock.set_time(15.0)
	for step: int in 20:
		scene._update_storm(0.5)
	check(not scene.is_raining(), "the rain stops")
	check_eq(scene.yard_stashes.get_live_items().size() - live, WeekEvents.STORM_WIND_PIECES, "no more wind pieces")


func test_morning_brings_prices_and_events_and_is_saved() -> void:
	var scene: Node = await _new_game()
	scene.clock.set_time(5.9, 4)
	scene.clock.advance(5.0)
	check_eq(scene.clock.day, 5, "Friday, day 5")
	check_eq(scene.week.today, "trader", "the trader comes on Fridays")
	check(scene.trader_van.visible, "the van is there")
	check(not scene.market.yesterday.is_empty(), "new prices")
	var today: Dictionary = scene.market.today.duplicate()
	var offer_item: String = str(scene.week.offers[0]["item_id"])
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	for group: String in MarketPrices.GROUPS:
		check_near(float(scene.market.today[group]), float(today[group]), 0.0001, "price kept: " + group)
	check_eq(scene.week.today, "trader", "event kept")
	check_eq(str(scene.week.offers[0]["item_id"]), offer_item, "same offers")
	check(scene.trader_van.visible, "the van is still there")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
	for key: String in ["events.trader.announce", "events.storm.begins", "market.group.copper", "market.board.title",
			"events.hint.up", "ui.catalog.status.buy", "scrappy.storm.2", "ui.ledger.trader"]:
		check(tr(key) != key, "translated: " + key)
