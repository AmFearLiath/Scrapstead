extends TestSuite
## The neighbours (docs/neighbors.md, Etappe 1): Benno, Mrs Pohl and Lotte
## drop by, chat with you and their favourite on the yard, and how well you
## know them grows quietly; everything is saved.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game(open: bool = true) -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	if open:
		_credits += 1
		scene.get_wallet().credit(100, "neighbor-test-%d" % _credits, "test")
		scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.clock.speed = 0.0
	return scene


func test_acquaintance_and_day_plans() -> void:
	var people := Neighbors.new(5)
	check_eq(people.get_level("krull"), 0, "strangers at first")
	check(not people.add_points("krull", 2), "not yet known")
	check(people.add_points("krull", 1), "3 points: known")
	check_eq(people.get_level("krull"), 1, "level 1")
	people.add_points("krull", 100)
	check_eq(people.get_level("krull"), 3, "friends at most")
	check(not people.add_points("nobody", 5), "unknown neighbours are ignored")
	check_eq(Neighbors.id_from_client("neighbor.pohl"), "pohl", "orders know their client")
	check_eq(Neighbors.id_from_client("neighbor.kessler"), "", "the demolition firm is no visitor")
	check(people.plan_day(1).is_empty(), "day 1 stays quiet")
	for day: int in range(2, 80):
		var visits: Array = people.plan_day(day)
		check(visits.size() >= 1 and visits.size() <= 2, "one or two visits")
		var seen: Dictionary = {}
		for visit: Dictionary in visits:
			var minute: float = float(visit["minute"])
			check(not seen.has(visit["id"]), "nobody twice a day")
			seen[visit["id"]] = true
			check(minute >= float(Neighbors.PEOPLE[visit["id"]]["after"]) * 60.0 - 0.01, "not before their hour")
			check(minute <= Neighbors.LAST_HOUR * 60.0, "not after the late afternoon")
	check(people.plan_day(9, 18.0 * 60.0).is_empty(), "a game loaded in the evening gets no visits today")
	var visit: Dictionary = people.force_visit("lotte", 600.0)
	check(people.due_visit(599.0).is_empty(), "not yet due")
	check_eq(str(people.due_visit(600.0)["id"]), "lotte", "due at its minute")
	people.start_visit(visit)
	check(people.due_visit(600.0).is_empty(), "started visits are done")
	var before: int = people.get_points("lotte")
	people.chat("lotte")
	people.chat("lotte")
	check_eq(people.get_points("lotte") - before, Neighbors.CHAT_POINTS, "one chat per visit counts")
	var loaded := Neighbors.new()
	loaded.apply_save_state(people.get_save_state())
	check_eq(loaded.points, people.points, "acquaintance saved")
	check_eq(loaded.visits.size(), people.visits.size(), "today's visits saved")
	loaded.apply_save_state({"points": {"krull": -4, "x": 3}, "visits": [{"id": "x"}, "junk"]})
	check_eq(loaded.get_points("krull"), 0, "no negative acquaintance")
	check(loaded.visits.is_empty(), "junk dropped")


func test_lotte_visits_scrappy_and_chats() -> void:
	var scene: Node = await _new_game()
	scene.clock.set_time(14.0, 3)
	scene.neighbors.visits = []
	scene.neighbors.force_visit("lotte", scene.clock.minute)
	scene._update_neighbors()
	var guest: NeighborVisitor = scene.visitor
	check(guest != null, "Lotte comes in")
	check(guest.goal == scene.scrappy, "she came for Scrappy")
	check(guest.global_position.distance_to(scene.GATE_OUTSIDE) < 0.5, "through the gate")
	await wait_physics_frames(2)
	check(not guest.is_staying(), "on her way")
	guest.skip_to_goal()
	check(guest.is_staying(), "she stays a while")
	check(scene._visitor_bubble.is_speaking(), "and says hello")
	var talk: NeighborTalk = guest.get_node("Talk") as NeighborTalk
	check(talk.is_interaction_available(), "E: have a chat")
	var before: int = scene.neighbors.get_points("lotte")
	talk.interact(scene._context)
	talk.interact(scene._context)
	check_eq(scene.neighbors.get_points("lotte") - before, 1, "a chat makes you a bit better known")
	for count: int in 3:
		guest.chatter_count = count + 1
		scene._visitor_bubble.hide()
		scene._on_visitor_chatter(guest)
	check(scene._visitor_bubble.is_speaking(), "she chats on the yard")
	guest.leave()
	check(guest.state == NeighborVisitor.State.LEAVING, "and leaves again")
	guest.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	check(scene.visitor == null, "gone")
	check(scene.neighbors.due_visit(scene.clock.minute).is_empty(), "the visit is over")


func test_benno_comes_for_juri_or_you() -> void:
	var scene: Node = await _new_game()
	scene.clock.set_time(10.0, 4)
	scene.neighbors.visits = []
	scene.neighbors.force_visit("krull", scene.clock.minute)
	scene._update_neighbors()
	check(scene.visitor != null and scene.visitor.goal == scene.player, "Juri not hired yet: Benno comes to you")
	scene.visitor.state = NeighborVisitor.State.GONE
	scene._update_neighbors()
	var juri: YardWorker = scene.get_worker()
	juri._presence = YardWorker.Presence.AVAILABLE
	_credits += 1
	scene.get_wallet().credit(100, "neighbor-test-%d" % _credits, "test")
	check(juri.hire()["success"], "Juri hired")
	scene.neighbors.force_visit("krull", scene.clock.minute)
	scene._update_neighbors()
	check(scene.visitor.goal == juri, "now he visits his old apprentice")
	var order: String = "order_krull_cans_01"
	var points: int = scene.neighbors.get_points("krull")
	scene._on_order_completed(order, 10)
	check_eq(scene.neighbors.get_points("krull") - points, Neighbors.ORDER_POINTS, "a finished order of his counts")


func test_no_visits_while_closed_at_night_or_in_a_storm() -> void:
	var scene: Node = await _new_game(false)
	scene.clock.set_time(11.0, 3)
	scene.neighbors.visits = []
	var visit: Dictionary = scene.neighbors.force_visit("pohl", scene.clock.minute)
	scene._update_neighbors()
	check(scene.visitor == null, "the yard does not look open yet")
	check(bool(visit["done"]), "so the visit is dropped")
	_credits += 1
	scene.get_wallet().credit(100, "neighbor-test-%d" % _credits, "test")
	scene.get_upgrades().purchase("yard_entrance", scene.get_wallet())
	scene.week.force("storm")
	scene.clock.set_time(12.5, 3)
	visit = scene.neighbors.force_visit("pohl", scene.clock.minute)
	scene._update_neighbors()
	check(scene.visitor == null and not bool(visit["done"]), "in a storm they wait")
	scene.week.force("")
	scene._update_neighbors()
	check(scene.visitor != null, "after the storm she comes")
	check(scene.visitor.goal is SellStation, "Mrs Pohl heads for the counter")
	scene.visitor.skip_to_goal()
	scene.clock.set_time(23.0, 3)
	scene._on_clock_event("evening", {"day": 3})
	check(scene.visitor.state == NeighborVisitor.State.LEAVING, "at closing time everyone goes home")


func test_neighbors_are_saved() -> void:
	var scene: Node = await _new_game()
	scene.neighbors.add_points("pohl", 9)
	scene.clock.set_time(9.0, 5)
	scene.neighbors.plan_day(5)
	var planned: int = scene.neighbors.visits.size()
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(scene.neighbors.get_level("pohl"), 2, "Mrs Pohl still knows you well")
	check_eq(scene.neighbors.visits.size(), planned, "today's visits kept")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
	for id: String in Neighbors.PEOPLE:
		for kind: String in ["hello.0", "hello.3", "chat.2.1", "closer.3", "bye.1", "yard.3", "description"]:
			var key: String = "neighbor.%s.%s" % [id, kind]
			check(tr(key) != key, "translated: " + key)
		check(ResourceLoader.exists(str(Neighbors.PEOPLE[id]["model"])), "model of " + id)
	for key: String in ["neighbor.krull.to_juri.2", "neighbor.krull.reply_juri.2", "neighbor.lotte.to_scrappy.1",
			"neighbor.lotte.reply_scrappy.1", "ui.action.chat"]:
		check(tr(key) != key, "translated: " + key)
