extends TestSuite
## Developer tools (docs/dev-tools.md) and the movable cabinet and sales slabs.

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
	scene.clock.speed = 0.0
	return scene


func _count_slabs(scene: Node) -> int:
	var count: int = 0
	for entry: Dictionary in scene.placed.get_entries():
		var definition: PlaceableDefinition = entry.get("def") as PlaceableDefinition
		if definition != null and definition.id == "paths_concrete":
			count += 1
	return count


func test_cabinet_and_slabs_are_movable() -> void:
	var scene: Node = await _new_game()
	var slabs: int = _count_slabs(scene)
	check(slabs >= 10 and slabs <= 30, "the sales area is laid as slabs (%d)" % slabs)
	check(scene._story.has_flag(scene.APRON_FLAG), "laid once")
	check(scene.placed.get_node_for(scene.CABINET_UID) == scene.cabinet, "the cabinet is a yard fixture")
	var result: Dictionary = scene.placed.move(scene.CABINET_UID, Vector2i(10, -18), 1)
	check(result.get("ok", false), "the cabinet moves: %s" % result)
	var moved_to: Vector3 = scene.cabinet.global_position
	check(moved_to.distance_to(scene.CABINET_AT) > 2.0, "somewhere else now")
	# A slab can go into storage and be laid again.
	var slab_uid: String = ""
	for entry: Dictionary in scene.placed.get_entries():
		if entry.get("def") != null and (entry["def"] as PlaceableDefinition).id == "paths_concrete":
			slab_uid = str(entry["uid"])
			break
	check(scene.placed.remove(slab_uid).get("ok", false), "a slab is picked up")
	check_eq(_count_slabs(scene), slabs - 1, "one slab less")
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(2)
	check(scene.cabinet.global_position.distance_to(moved_to) < 0.05, "the cabinet stays where it was moved")
	check_eq(_count_slabs(scene), slabs - 1, "no slabs laid again")


func test_dev_tools_reach_the_endgame() -> void:
	var scene: Node = await _new_game()
	var tools: DevTools = scene.dev_tools
	check(tools != null, "dev tools exist in debug builds")
	var balance: int = scene.get_wallet().get_balance()
	tools.add_money(1000)
	check_eq(scene.get_wallet().get_balance(), balance + 1000, "money")
	tools.toggle()
	check(tools.visible, "F12 panel opens")
	tools.toggle()
	tools.jump_to_endgame()
	await wait_process_frames(5)
	check(scene._story.has_flag(StoryDirector.FLAG_RESTORED), "Scrappy is awake")
	check_eq(scene.business.progress.get_level(), 5, "level 5")
	check(scene._legacy.is_running(), "Walt's machine runs")
	check(scene._story.has_flag(scene.PROJECTS_FLAG), "all projects done")
	check(scene.owns_rail_siding(), "rail siding bought")
	var hired: int = 0
	for member: YardWorker in scene.get_staff():
		if member.is_hired():
			hired += 1
	check_eq(hired, scene.get_staff().size(), "everyone hired")
	check(scene.curiosities.is_complete(), "cabinet full")
	check_eq(scene.neighbors.get_level("lotte"), 3, "friends with the neighbours")
	var day: int = scene.clock.day
	tools.next_morning()
	check_eq(scene.clock.day, day + 1, "next morning")
	check(scene.main_goal.is_running(), "the tender starts in the morning after level 5")
	if scene.letter_panel.visible:
		scene.letter_panel.close()
	tools.complete_tender()
	check(scene.main_goal.done, "main goal by dev tool")
	if scene.letter_panel.visible:
		scene.letter_panel.close()
	var before: float = scene.clock.minute
	tools.skip_hours(1.0)
	check(scene.clock.minute >= before + 59.0 or scene.clock.day > day + 1, "an hour later")
	tools.set_speed(5.0)
	check_eq(scene.clock.speed, 5.0, "clock speed")
	scene.clock.speed = 0.0


func test_dev_tools_set_the_weather() -> void:
	var scene: Node = await _new_game()
	var tools: DevTools = scene.dev_tools
	tools.set_weather("rain")
	check(scene.is_raining(), "rain at once")
	check_eq(float(scene.market.category_bonus.get(YardWeather.RAIN_CATEGORY, 1.0)), YardWeather.RAIN_BONUS,
		"rain bonus at once")
	tools.set_weather("snow")
	check(scene.is_snowing() and not scene.is_raining(), "snow instead of rain")
	tools.set_weather("fog")
	check(scene.day_lighting.fog > 0.5, "fog at once")
	check(not scene.is_snowing(), "no more snow")
	tools.set_weather("clear")
	check(scene.day_lighting.fog < 0.01 and not scene.is_raining(), "clear again")
	var season: String = YardWeather.season_of(scene.clock.day)
	tools.next_season()
	check(YardWeather.season_of(scene.clock.day) != season, "next season")
	check(YardWeather.is_season_start(scene.clock.day), "on its first day")


func test_dev_tools_call_yard_life() -> void:
	var scene: Node = await _new_game()
	var tools: DevTools = scene.dev_tools
	tools.call_cat()
	check(scene.cat.visible, "Rusty comes on the first day too")
	check(scene.cat.global_position.distance_to(scene.player.global_position) < 3.0, "next to the player")
	tools.call_sparrows()
	check(scene.birds.bird_count() >= YardBirds.FLOCK_MIN, "a flock comes in")
