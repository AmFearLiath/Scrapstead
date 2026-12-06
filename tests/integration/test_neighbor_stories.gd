extends TestSuite
## The neighbours' stories (docs/neighbors.md, Etappe 2): three chapters each,
## told on a visit and done as an order without a deadline; the end changes
## the yard (repair box, cellar finds, Lotte at the flea market).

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
	scene.get_wallet().credit(amount, "story-test-%d" % _credits, "test")


## Brings the neighbour in, lets them arrive and presses E.
func _visit_and_talk(scene: Node, id: String) -> NeighborVisitor:
	if scene.visitor != null:
		scene.visitor.state = NeighborVisitor.State.GONE
		scene._update_neighbors()
	# A storm rolled for the day keeps everyone at home; not what this test is about.
	if scene.week.today == "storm":
		scene.week.storm_start = -1.0
	scene.neighbors.force_visit(id, scene.clock.minute)
	scene._update_neighbors()
	var guest: NeighborVisitor = scene.visitor
	guest.skip_to_goal()
	(guest.get_node("Talk") as NeighborTalk).interact(scene._context)
	return guest


## Delivers what the order wants the real way (items on the pallet, then to the order).
func _fulfil(scene: Node, order_id: String) -> void:
	var definition: OrderDefinition = scene.yard_orders.table.get_definition(order_id)
	var ids: PackedStringArray = []
	var targets: Dictionary = definition.get_target_counts()
	for item_id: String in targets:
		for count: int in int(targets[item_id]):
			ids.append(item_id)
	var items: Array[ScrapItem] = []
	items.assign(scene.get_deliveries().deliver_items(ids))
	scene.yard_orders.deliver_items(items, scene.get_wallet())


func test_chapters_and_thanks() -> void:
	var stories := NeighborStories.new()
	check(not stories.can_tell("krull", 2, 0), "strangers tell no stories")
	check(stories.can_tell("krull", 2, 1), "once you know them they do")
	check_eq(NeighborStories.owner_of("story_pohl_2"), "pohl", "orders know their story")
	check_eq(NeighborStories.owner_of("order_pohl_wood_01"), "", "ordinary orders are no chapters")
	var chapter: Dictionary = stories.tell("krull")
	check_eq(str(chapter["order"]), "story_krull_1", "chapter one")
	check(not stories.can_tell("krull", 2, 1), "told once")
	check_eq(stories.open_orders(), PackedStringArray(["story_krull_1"]), "its request is open")
	check(stories.complete_order("story_krull_2", 2).is_empty(), "only the current chapter counts")
	var done: Dictionary = stories.complete_order("story_krull_1", 2)
	check_eq(int(done["chapter"]), 1, "chapter one done")
	check(not bool(done["finished"]), "story goes on")
	check(not stories.can_tell("krull", 2, 1), "next chapter not the same day")
	check(stories.can_tell("krull", 3, 0), "but the next one, even if acquaintance were lost")
	check(stories.wants_visit("krull", 2, 1), "a thank-you is waiting")
	check_eq(stories.take_thanks("krull"), 1, "thanks for chapter one")
	check_eq(stories.take_thanks("krull"), 0, "once")
	for number: int in [2, 3]:
		stories.tell("krull")
		done = stories.complete_order("story_krull_%d" % number, 3)
	check(bool(done["finished"]) and stories.is_finished("krull"), "three chapters and it's over")
	check(not stories.can_tell("krull", 9, 3), "nothing more to tell")
	var loaded := NeighborStories.new()
	loaded.apply_save_state(stories.get_save_state())
	check_eq(loaded.get_save_state(), stories.get_save_state(), "saved")
	loaded.apply_save_state({"chapter": {"krull": 99, "pohl": -3}, "told": {"krull": true}, "thanks": {"pohl": 5}})
	check_eq(loaded.get_chapter("krull"), 3, "chapter clamped")
	check(not loaded.is_told("krull"), "a finished story has nothing open")
	check_eq(loaded.get_chapter("pohl"), 0, "no negative chapter")
	check_eq(int(loaded.thanks["pohl"]), 0, "no thanks for chapters not done")
	# Planning: someone with a chapter to tell usually comes.
	var people := Neighbors.new(11)
	people.add_points("pohl", Neighbors.LEVEL_POINTS[1])
	var came: int = 0
	for day: int in range(2, 42):
		for visit: Dictionary in people.plan_day(day):
			if visit["id"] == "pohl":
				came += 1
	check(came >= 26, "Mrs Pohl comes most days with her story on her mind (%d/40)" % came)
	for day: int in range(2, 30):
		var ids: Array = people.plan_day(day, 0.0, ["lotte"]).map(func(visit: Dictionary) -> String: return visit["id"])
		check(ids.has("lotte"), "guests come for sure")


func test_bennos_workshop() -> void:
	var scene: Node = await _new_game()
	scene.clock.set_time(10.0, 3)
	scene.neighbors.visits = []
	scene.neighbors.force_visit("krull", scene.clock.minute)
	scene._update_neighbors()
	scene.visitor.skip_to_goal()
	check(scene._visitor_bubble.is_speaking(), "says hello")
	check(not scene.yard_orders.is_active("story_krull_1"), "strangers ask for nothing")
	scene.neighbors.add_points("krull", Neighbors.LEVEL_POINTS[1])
	for number: int in [1, 2, 3]:
		scene.clock.set_time(10.0, 3 + number)
		_visit_and_talk(scene, "krull")
		var order_id: String = "story_krull_%d" % number
		check(scene.yard_orders.is_active(order_id), "E: Benno tells chapter %d and asks" % number)
		check_eq(scene.yard_orders.get_active_orders().filter(func(view: Dictionary) -> bool:
			return (view["definition"] as OrderDefinition).id == order_id)[0]["remaining_seconds"], -1.0,
			"no deadline")
		_fulfil(scene, order_id)
		check(not scene.yard_orders.is_active(order_id), "chapter %d delivered" % number)
	check(scene._story.has_flag(NeighborStories.get_flag("krull")), "his story is over")
	check(scene.neighbors.stories.thanks["krull"] == 0, "he was still there and said thanks right away")
	var box: RepairBox = scene.repair_box
	check(box != null and box.is_inside_tree(), "the repair box stands at the gate")
	check(box.get_interaction_point().distance_to(scene.GATE_INSIDE) < 3.5, "near the gate")
	check(not box.check_requirements(scene._context)["ok"], "nothing to put in")
	var items: Array = scene.get_deliveries().deliver_items(PackedStringArray(["device_broken_radio",
		"device_broken_toaster", "scrap_empty_can"]))
	for item: ScrapItem in items:
		scene._context.inventory.add(item.object_id, item.get_item_id())
	var result: Dictionary = box.interact(scene._context)
	check(result["success"], "devices go in")
	check_eq(box.waiting.size(), 2, "only devices")
	check_eq(scene._context.inventory.get_entries().size(), 1, "the can stays in the basket")
	check_eq(scene.neighbors.repairs.size(), 2, "kept for saving")
	var expected: int = 0
	for item_id: String in ["device_broken_radio", "device_broken_toaster"]:
		expected += roundi(scene.item_catalog.get_definition(item_id).sell_value * RepairBox.REPAIR_FACTOR)
	var before: int = scene.get_wallet().get_balance()
	scene.clock.set_time(7.0, 7)
	scene._on_clock_event("morning", {"day": 7})
	check_eq(scene.get_wallet().get_balance() - before, expected, "Benno pays twice the scrap price")
	check(box.waiting.is_empty() and scene.neighbors.repairs.is_empty(), "box empty again")


func test_pohls_roof_and_lottes_stand() -> void:
	var scene: Node = await _new_game()
	scene.neighbors.add_points("pohl", Neighbors.LEVEL_POINTS[1])
	scene.neighbors.add_points("lotte", Neighbors.LEVEL_POINTS[1])
	scene.neighbors.visits = []
	scene.clock.set_time(14.0, 2)
	_visit_and_talk(scene, "pohl")
	_fulfil(scene, "story_pohl_1")
	scene.clock.set_time(14.0, 3)
	var waiting: int = scene.get_deliveries().get_live_items().size()
	_visit_and_talk(scene, "pohl")
	check(scene.yard_orders.is_active("story_pohl_2"), "the copper roof chapter")
	check_eq(scene.get_deliveries().get_live_items().size() - waiting, 6, "the old copper roof arrives")
	_fulfil(scene, "story_pohl_2")
	scene.clock.set_time(14.0, 4)
	_visit_and_talk(scene, "pohl")
	_fulfil(scene, "story_pohl_3")
	check(scene._story.has_flag(NeighborStories.get_flag("pohl")), "the roof is done")
	# Saturdays: her cellar finds (day 6 is a Saturday).
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	waiting = scene.get_deliveries().get_live_items().size()
	scene.clock.set_time(7.0, 6)
	check_eq(scene.clock.get_weekday(), "sat", "Saturday")
	scene._on_clock_event("morning", {"day": 6})
	check_eq(scene.get_deliveries().get_live_items().size() - waiting, Array(scene.POHL_CELLAR).size(),
		"cellar finds on the pallet")
	# Lotte, then the flea market (Wednesday is day 3, 10, ...).
	for number: int in [1, 2, 3]:
		scene.clock.set_time(14.0, 6 + number)
		_visit_and_talk(scene, "lotte")
		_fulfil(scene, "story_lotte_%d" % number)
	check(scene._story.has_flag(NeighborStories.get_flag("lotte")), "Lotte's stand is a success")
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	scene.clock.set_time(7.0, 10)
	check_eq(scene.clock.get_weekday(), "wed", "Wednesday")
	scene._on_clock_event("morning", {"day": 10})
	check_eq(scene.week.today, "flea", "flea market")
	check_near(float(scene.market.category_bonus.get("device", 1.0)),
		WeekEvents.FLEA_BONUS + scene.LOTTE_FLEA_EXTRA, 0.001, "she sells along: a bit more")
	check(scene.neighbors.visits.any(func(visit: Dictionary) -> bool: return visit["id"] == "lotte"),
		"and she comes by on flea market days")
	check(scene._price_board.text.contains(tr("market.board.flea_lotte")), "the board says so")


func test_story_saved_and_translated() -> void:
	var scene: Node = await _new_game()
	scene.neighbors.add_points("lotte", Neighbors.LEVEL_POINTS[1])
	scene.neighbors.visits = []
	scene.clock.set_time(14.0, 3)
	_visit_and_talk(scene, "lotte")
	check(scene.yard_orders.is_active("story_lotte_1"), "chapter told")
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.neighbors.stories.is_told("lotte"), "still told")
	check(scene.yard_orders.is_active("story_lotte_1"), "her request is still open")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
	# A save that lost the order gets it back.
	scene.yard_orders.apply_save_state({})
	scene._restore_story_orders()
	check(scene.yard_orders.is_active("story_lotte_1"), "lost request restored")
	for id: String in NeighborStories.CHAPTERS:
		for number: int in range(1, NeighborStories.chapter_count(id) + 1):
			for kind: String in ["hint", "ask", "thanks"]:
				var key: String = "story.%s.%d.%s" % [id, number, kind]
				check(tr(key) != key, "translated: " + key)
			var order_id: String = "story_%s_%d" % [id, number]
			var definition: OrderDefinition = scene.yard_orders.table.get_definition(order_id)
			check(definition != null and not definition.repeatable and definition.time_limit_minutes == 0.0,
				"order " + order_id)
			check(not definition.is_unlocked(scene._story, scene.get_upgrades()), "never offered on its own")
			check(tr(definition.title_key) != definition.title_key, "title of " + order_id)
		for key: String in ["story.%s.finished" % id, "album.caption.story_" + id]:
			check(tr(key) != key, "translated: " + key)
		check(PhotoAlbum.MOMENTS.has("story_" + id), "a photo at the end")
	for key: String in ["ui.repair.name", "ui.repair.paid", "ui.repair.sign", "ui.story.request",
			"delivery.note.story_pohl_2", "delivery.note.pohl_cellar", "market.board.flea_lotte", "ui.ledger.repair"]:
		check(tr(key) != key, "translated: " + key)
	check(ResourceLoader.exists(scene.REPAIR_BOX_MODEL), "repair box model")
