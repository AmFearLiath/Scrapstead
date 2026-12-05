extends TestSuite
## The main goal (docs/main-goal.md, Phase 5 Etappe 3): level 5, the district's
## tender week, the finale and the master rating.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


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
	return scene


func test_tender_model_and_master_rating() -> void:
	var goal := MainGoal.new()
	check(not goal.may_start(3, false), "no tender before level 5")
	check(goal.may_start(3, true), "level 5: the tender may start")
	goal.start(3)
	check(goal.is_running() and goal.get_end_day() == 9 and goal.get_days_left(3) == 7, "seven days")
	check(not goal.note("places", 1, "town"), "one place is not all")
	check(not goal.note("places", 1, "town"), "the same place counts once")
	check_eq(goal.get_progress("places"), 1, "one place")
	check(not goal.note("unknown"), "unknown parts are ignored")
	goal.note("rail_bales", 30)
	goal.note("truck_orders", 3)
	check(goal.is_part_done("rail_bales") and not goal.is_part_done("orders"), "parts done one by one")
	# The week runs out: no penalty, a new tender three days later.
	check(not goal.check_day(9), "the last day still counts")
	check(goal.check_day(10), "day 10: the week is over")
	check(not goal.is_running() and goal.next_day == 13 and goal.get_progress("rail_bales") == 0, "reset, retry on day 13")
	check(not goal.may_start(12, true) and goal.may_start(13, true), "retry after three days")
	goal.start(13)
	goal.note("rail_bales", 40)
	goal.note("truck_orders", 3)
	goal.note("orders", 8)
	for place: String in ["town", "farm", "industry"]:
		check(not goal.note("places", 1, place), "%s: not done yet" % place)
	check(goal.note("places", 1, "railway"), "the fourth place completes the tender")
	goal.set_done_day(15)
	check(goal.done and goal.done_day == 15 and not goal.is_running(), "main goal reached")
	check(not goal.may_start(20, true), "no tender after the main goal")
	# Master rating.
	var snapshot: Dictionary = {"earned": 90000, "bales": 1300, "machines": 20, "infrastructure": 10, "people": 7,
		"discoveries": 9}
	check_eq(MainGoal.category_medal("economy", snapshot), 1, "economy bronze")
	check_eq(MainGoal.category_medal("recycling", snapshot), 2, "recycling silver")
	check_eq(MainGoal.category_medal("automation", snapshot), 3, "automation gold")
	check_eq(MainGoal.category_medal("discoveries", snapshot), 0, "discoveries none")
	check_eq(goal.overall_medal(snapshot), 1, "the main goal alone is bronze")
	var gold: Dictionary = {"earned": 400000, "bales": 2500, "machines": 20, "infrastructure": 14, "people": 7,
		"discoveries": 22}
	check_eq(goal.overall_medal(gold), 3, "gold everywhere")
	check_eq(MainGoal.new().overall_medal(gold), 0, "nothing without the main goal")
	# Save state.
	goal.medal = 2
	var copy := MainGoal.new()
	copy.apply_save_state(goal.get_save_state())
	check(copy.done and copy.done_day == 15 and copy.tenders == 2 and copy.medal == 2, "saved and loaded")
	var running := MainGoal.new()
	running.start(4)
	running.note("places", 1, "farm")
	running.note("orders", 2)
	copy.apply_save_state(running.get_save_state())
	check(copy.is_running() and copy.get_progress("places") == 1 and copy.get_progress("orders") == 2, "running tender")
	copy.apply_save_state({"places": ["nowhere", "farm", "farm"], "progress": {"bogus": 4, "orders": -3}})
	check(copy.places.size() == 1 and copy.get_progress("orders") == 0 and not copy.progress.has("bogus"), "sanitised")


func test_level_five_tender_and_finale() -> void:
	var levels: BusinessLevels = load("res://data/business/business_levels.tres")
	var conditions: Array = []
	for goal_entry: Dictionary in levels.levels[5]["goals"]:
		conditions.append(str(goal_entry["condition"]))
	check(conditions.has("flag:region_projects_all") and conditions.has("owns:rail_siding")
		and conditions.has("flag:walt_machine_running") and conditions.has("earned:80000"), "level 5: %s" % [conditions])
	check(tr("business.level.5.name") != "business.level.5.name", "level 5 has a name")
	var scene: Node = await _new_game()
	# All four projects set the flag for the level sheet.
	check(not scene._story.has_flag(scene.PROJECTS_FLAG), "no projects yet")
	for place: String in RegionProjects.PROJECTS:
		scene.projects.stage[place] = RegionProjects.stage_count(place)
	scene._sync_projects_flag()
	check(scene._story.has_flag(scene.PROJECTS_FLAG), "all projects done")
	# The sign has a level-5 model.
	scene.business.sign.set_level(5, "business.level.5.name")
	check_eq(scene.business.sign.get_level(), 5, "level-5 sign")
	# No tender before level 5.
	scene._main_goal_morning()
	check(not scene.main_goal.is_running(), "no tender without level 5")
	scene._story.set_flag(MainGoal.LEVEL_FLAG)
	scene._main_goal_morning()
	check(scene.main_goal.is_running() and scene.main_goal.start_day == scene.clock.day, "the tender started")
	check(scene.letter_panel.visible, "the district's letter is open")
	scene.letter_panel.close()
	check(not scene._modal_open, "letter closed")
	var notes: String = "\n".join(scene.get_goal_notes())
	check(notes.contains(tr("ui.goal.note.rail_bales").format({"current": 0, "target": 30})), "notes: %s" % notes)
	# Neighbour orders and truck orders count through the real hook.
	for index: int in 8:
		scene._on_order_completed("order_krull_cans_01", 10)
	check_eq(scene.main_goal.get_progress("orders"), 8, "neighbour orders")
	for index: int in 3:
		scene._on_order_completed("order_freight_hartwig_steel", 100)
	check_eq(scene.main_goal.get_progress("truck_orders"), 3, "truck orders")
	check_eq(scene.main_goal.get_progress("orders"), 8, "freight is no neighbour order")
	scene._goal_note("rail_bales", 30)
	for place: String in ["town", "farm", "industry"]:
		scene._goal_note("places", 1, place)
	check(scene.main_goal.is_running(), "one place still missing")
	var balance: int = scene.get_wallet().get_balance()
	scene._goal_note("places", 1, "railway")
	check(scene.main_goal.done and scene._story.has_flag(MainGoal.DONE_FLAG), "main goal reached")
	check_eq(scene.get_wallet().get_balance(), balance + MainGoal.REWARD, "reward paid")
	check(scene._party != null and scene._party.get_child_count() == 6, "party: three props, three guests")
	check(scene.letter_panel.visible, "the thank-you letter")
	scene.letter_panel.close()
	check(scene.stats.has_award("network"), "award: recycling network")
	check_eq(scene.main_goal.medal, 1, "master rating: bronze")
	check(scene.get_goal_notes().is_empty(), "no notes after the goal")
	# The book has the master page last.
	var pages: Array = scene.get_stats_pages()
	var master: Dictionary = pages[pages.size() - 1]
	check_eq(str(master["title"]), tr("stats.page.master"), "master page")
	check_eq((master["rows"] as Array).size(), MainGoal.CATEGORY_ORDER.size() + 1, "six categories and overall")
	# Gold puts the plaque on the sign.
	check(scene._plaque == null, "no plaque yet")
	scene._check_master({"earned": 400000, "bales": 2500, "machines": 20, "infrastructure": 14, "people": 7,
		"discoveries": 22}, false)
	check(scene.main_goal.medal == 3 and scene._plaque != null, "gold: plaque on the sign")
	# Save and continue: the party stays, the goal stays done.
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(2)
	check(scene.main_goal.done and scene.main_goal.medal == 3, "goal restored")
	check(scene._party != null and scene._plaque != null, "party and plaque restored")
	scene._main_goal_morning()
	check(not scene.main_goal.is_running(), "no new tender")


func test_missed_tender_and_master_counts() -> void:
	var scene: Node = await _new_game()
	scene._story.set_flag(MainGoal.LEVEL_FLAG)
	scene._main_goal_morning()
	scene.letter_panel.close()
	scene._goal_note("rail_bales", 12)
	scene.clock.day += MainGoal.DAYS
	scene._main_goal_morning()
	check(not scene.main_goal.is_running() and scene.main_goal.next_day == scene.clock.day + MainGoal.RETRY_DAYS,
		"missed, retry later")
	check("\n".join(scene.get_goal_notes()).contains(str(scene.main_goal.next_day)), "notes tell the retry day")
	scene.clock.day = scene.main_goal.next_day
	scene._main_goal_morning()
	check(scene.main_goal.is_running() and scene.main_goal.get_progress("rail_bales") == 0, "a fresh tender")
	scene.letter_panel.close()
	var data: Dictionary = scene.get_stats()
	for key: String in ["machines", "infrastructure", "people", "discoveries", "main_goal", "master_gold"]:
		check(data.has(key), "snapshot has %s" % key)
	check_eq(int(data["people"]), int(data["staff"]) + int(data["friends"]), "people = staff + friends")
