extends TestSuite
## Familiarity at work (docs/neighbors.md, Etappe 3): neighbours who know you
## well tip on their orders, add something to their deliveries, Mrs Pohl sells
## cheaper, Lotte brings Scrappy presents, they talk about what happened on the
## yard, and the notes remind of open story requests.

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
	_credit(scene, 100)
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.clock.speed = 0.0
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "familiar-test-%d" % _credits, "test")


func _arrive(scene: Node, id: String) -> NeighborVisitor:
	if scene.visitor != null:
		scene.visitor.state = NeighborVisitor.State.GONE
		scene._update_neighbors()
	scene.neighbors.force_visit(id, scene.clock.minute)
	scene._update_neighbors()
	scene._visitor_bubble.hide()
	scene.visitor.skip_to_goal()
	return scene.visitor


func test_news_and_tips() -> void:
	var people := Neighbors.new(3)
	check_eq(people.take_news("krull", 4), "", "nothing happened yet")
	people.add_news("storm", 4)
	people.add_news("nonsense", 4)
	people.add_news("record", 5)
	check_eq(people.take_news("krull", 5), "record", "the newest first")
	check_eq(people.take_news("krull", 5), "storm", "then the older one")
	check_eq(people.take_news("krull", 5), "", "each once")
	check_eq(people.take_news("pohl", 5), "record", "everyone tells it themselves")
	check_eq(people.take_news("lotte", 4 + Neighbors.NEWS_DAYS + 1), "record", "old news is forgotten")
	people.add_news("storm", 20)
	check_eq(people.take_news("krull", 20), "storm", "a new storm is news again")
	check_eq(people.get_order_tip("krull"), 0.0, "strangers give no tips")
	people.add_points("krull", Neighbors.LEVEL_POINTS[2])
	check_near(people.get_order_tip("krull"), 0.1, 0.001, "familiar: 10 %")
	people.add_points("krull", Neighbors.LEVEL_POINTS[3])
	check_near(people.get_order_tip("krull"), 0.2, 0.001, "friends: 20 %")
	people.gift_day = 7
	var loaded := Neighbors.new()
	loaded.apply_save_state(people.get_save_state())
	check_eq(loaded.news, people.news, "news saved")
	check_eq(loaded.told_news.keys().size(), people.told_news.keys().size(), "who told what saved")
	check_eq(loaded.gift_day, 7, "Lotte's present day saved")


func test_tips_extras_and_cheaper_cellar() -> void:
	var scene: Node = await _new_game()
	# Tip on an order of a neighbour who knows you well.
	scene.neighbors.add_points("krull", Neighbors.LEVEL_POINTS[2])
	var before: int = scene.get_wallet().get_balance()
	scene._on_order_completed("order_krull_cans_01", 26)
	check_eq(scene.get_wallet().get_balance() - before, roundi(26 * 0.1), "Benno tips 10 %")
	before = scene.get_wallet().get_balance()
	scene._on_order_completed("order_lotte_bolts_01", 18)
	check_eq(scene.get_wallet().get_balance() - before, 0, "Lotte hardly knows you: no tip")
	# Deliveries: something extra on top.
	var deliveries: ScrapDeliveries = scene.get_deliveries()
	var count: int = deliveries.get_live_items().size()
	deliveries.deliver_items(PackedStringArray(["scrap_empty_can"]), {"sender": "neighbor.lotte", "note": "delivery.note.lotte_1"})
	check_eq(deliveries.get_live_items().size() - count, 1, "nothing extra from a stranger")
	count = deliveries.get_live_items().size()
	deliveries.deliver_items(PackedStringArray(["scrap_empty_can"]), {"sender": "neighbor.krull", "note": "delivery.note.krull_1"})
	check_eq(deliveries.get_live_items().size() - count, 2, "Benno adds something")
	var extra: String = deliveries.get_live_items()[-1].get_item_id()
	check(Array(scene.NEIGHBOR_EXTRAS[2]).has(extra), "something good: " + extra)
	scene.neighbors.add_points("krull", Neighbors.LEVEL_POINTS[3])
	count = deliveries.get_live_items().size()
	deliveries.deliver_items(PackedStringArray(["scrap_empty_can"]), {"sender": "neighbor.krull", "note": "delivery.note.krull_1"})
	extra = deliveries.get_live_items()[-1].get_item_id()
	check(Array(scene.NEIGHBOR_EXTRAS[3]).has(extra), "friends add something better: " + extra)
	count = deliveries.get_live_items().size()
	deliveries.deliver_items(PackedStringArray(["scrap_empty_can"]), {"sender": "neighbor.krull", "note": "x", "story": true})
	check_eq(deliveries.get_live_items().size() - count, 1, "story deliveries stay as they are")
	# Mrs Pohl's cellar finds at the intake.
	scene._story.set_flag("business_level_1")
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrap_intake")
	_credit(scene, placed.get_price(definition))
	var intake: ScrapIntake = null
	for dx: int in range(-12, 13):
		for dy: int in range(-12, 13):
			if intake == null and placed.check_placement(definition, Vector2i(30 + dx, -40 + dy), 0)["ok"]:
				intake = placed.get_node_for(str(placed.place("scrap_intake", Vector2i(30 + dx, -40 + dy), 0)["uid"]))
	check(intake != null, "intake placed")
	check(not scene.neighbors.news.has("machine"), "an intake is no machine")
	var full: Dictionary = intake.make_offer("pohl")
	intake.decline()
	intake._counter -= 1
	scene.neighbors.add_points("pohl", Neighbors.LEVEL_POINTS[2])
	var cheaper: Dictionary = intake.make_offer("pohl")
	check_eq(cheaper["items"], full["items"], "the same cellar finds")
	check(int(cheaper["price"]) < int(full["price"]), "but cheaper (%d < %d)" % [cheaper["price"], full["price"]])
	check(absf(float(cheaper["price"]) - float(full["price"]) * Neighbors.POHL_PRICE[2]) <= 1.5, "15 % off")
	intake.decline()
	intake._counter -= 1
	scene.neighbors.add_points("pohl", Neighbors.LEVEL_POINTS[3])
	check(int(intake.make_offer("pohl")["price"]) < int(cheaper["price"]), "friends: cheaper still")


func test_lotte_gifts_news_and_notes() -> void:
	var scene: Node = await _new_game()
	scene.clock.set_time(14.0, 4)
	scene.neighbors.visits = []
	scene.neighbors.add_points("lotte", Neighbors.LEVEL_POINTS[2])
	var gifts: int = scene.scrappy.life.gifts.size()
	var guest: NeighborVisitor = _arrive(scene, "lotte")
	check(guest.goal == scene.scrappy, "she came for Scrappy")
	guest.chatter_count = 2
	scene._visitor_bubble.hide()
	scene._on_visitor_chatter(guest)
	check_eq(scene.scrappy.life.gifts.size() - gifts, 1, "a present for Scrappy's shelf")
	check(Array(scene.LOTTE_GIFTS).has(scene.scrappy.life.gifts[-1]), "one of hers")
	check(scene._visitor_bubble.is_speaking(), "and she says so")
	scene._visitor_bubble.hide()
	scene._on_visitor_chatter(guest)
	check_eq(scene.scrappy.life.gifts.size() - gifts, 1, "one a day")
	# News: they talk about what happened.
	scene._storm_begins()
	scene.neighbors.add_points("krull", Neighbors.LEVEL_POINTS[1])
	# (A chapter to tell would come first.)
	scene.neighbors.stories.ready_day["krull"] = 999
	_arrive(scene, "krull")
	check_eq(scene._visitor_bubble._label.text, tr("neighbor.krull.news.storm"), "Benno talks about the storm")
	_arrive(scene, "krull")
	check_eq(scene._visitor_bubble._label.text, tr(scene._level_line("krull", "hello")), "only once")
	scene.neighbors.add_news("machine", scene.clock.day)
	scene.neighbors.visit_count["pohl"] = 0
	_arrive(scene, "pohl")
	check_eq(scene._visitor_bubble._label.text, tr("neighbor.pohl.hello.0"), "strangers keep it to a greeting")
	# Notes remind of open requests.
	check(scene.get_story_notes().is_empty(), "nothing open")
	scene.neighbors.stories.ready_day["krull"] = 0
	scene.clock.set_time(10.0, 5)
	_arrive(scene, "krull")
	(scene.visitor.get_node("Talk") as NeighborTalk).interact(scene._context)
	var notes: PackedStringArray = scene.get_story_notes()
	check_eq(notes.size(), 1, "one open request")
	check(notes[0].contains(tr("order.story_krull_1.title")), "named: " + notes[0])
	check(scene.story_director.extra_notes_provider.call().has(notes[0]), "on the pinned note")
	for id: String in Neighbors.PEOPLE:
		for event: String in Neighbors.NEWS:
			var key: String = "neighbor.%s.news.%s" % [id, event]
			check(tr(key) != key, "translated: " + key)
	for key: String in ["neighbor.lotte.gift.1", "neighbor.lotte.gift.3", "ui.neighbor.tip", "ui.neighbor.extra",
			"ui.ledger.neighbor_tip", "story.note"]:
		check(tr(key) != key, "translated: " + key)
