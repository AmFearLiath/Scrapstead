extends TestSuite
## The yard's day (docs/day-rhythm.md): a clock with day and night, the light
## following it, the day report at 22:00, Scrappy sleeping at night; saved.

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


func test_clock_runs_a_day_in_twenty_minutes() -> void:
	var clock := YardClock.new()
	var events: Array[String] = []
	clock.clock_event.connect(func(event: String, _data: Dictionary) -> void: events.append(event))
	check_eq(clock.day, 1, "day 1")
	check_eq(clock.get_weekday(), "mon", "starts on a Monday")
	check_eq(clock.get_hour(), 8, "at 8 o'clock")
	check(not clock.is_night(), "by day")
	clock.set_time(6.0)
	var seconds: float = 0.0
	while clock.day == 1 and seconds < 3000.0:
		clock.advance(0.5)
		seconds += 0.5
	check_eq(clock.day, 2, "a new day")
	check_near(seconds, YardClock.DAY_SECONDS + YardClock.NIGHT_SECONDS, 3.0, "6:00 to 6:00 takes 20 minutes")
	check_eq(events, ["evening", "morning"], "evening, then morning")
	check_eq(clock.get_weekday(), "tue", "Tuesday")
	clock.set_time(12.0)
	check_near(clock.get_daylight(), 1.0, 0.001, "full light at noon")
	clock.set_time(2.0)
	check(clock.is_night(), "night at 2")
	check_near(clock.get_daylight(), 0.0, 0.001, "dark at 2")
	clock.set_time(20.5)
	check(clock.get_daylight() > 0.1 and clock.get_daylight() < 0.9, "dusk in between")
	clock.set_time(23.0, 7)
	check_eq(clock.get_weekday(), "sun", "day 7 is a Sunday")
	clock.advance(200.0)
	check_eq(clock.day, 8, "big steps never skip the morning")
	var loaded := YardClock.new()
	loaded.apply_save_state(clock.get_save_state())
	check_eq(loaded.day, clock.day, "day saved")
	check_near(loaded.minute, clock.minute, 0.1, "time saved")
	loaded.apply_save_state({"day": -3, "minute": 99999})
	check(loaded.day == 1 and loaded.minute < 1440.0, "bad values are clamped")


func test_ledger_counts_and_closes_the_day() -> void:
	var ledger := DayLedger.new()
	ledger.note_booking(120, "ui.ledger.sale")
	ledger.note_booking(30, "ui.ledger.order")
	ledger.note_booking(50, "ui.ledger.sale")
	ledger.note_booking(-40, "ui.ledger.build")
	ledger.note_sold(5)
	ledger.note_bale()
	var report: Dictionary = ledger.close_day(1)
	check_eq(int(report["income"]), 200, "income")
	check_eq(int(report["spent"]), 40, "spent")
	check_eq(int(report["profit"]), 160, "profit")
	check_eq(str(report["best_source"]), "ui.ledger.sale", "most from the counter")
	check_eq(int(report["best_amount"]), 170, "170 from the counter")
	check(not bool(report["record"]), "the first day is no record yet")
	check_eq(ledger.income, 0, "the next day counts afresh")
	ledger.note_booking(300, "ui.ledger.sale")
	check(bool(ledger.close_day(2)["record"]), "more profit: a record")
	check(bool(ledger.close_day(3)["quiet"]), "nothing happened: a quiet day")
	var loaded := DayLedger.new()
	ledger.note_booking(10, "ui.ledger.sale")
	loaded.apply_save_state(ledger.get_save_state())
	check_eq(loaded.income, 10, "running day saved")
	check_eq(loaded.record_profit, 300, "record saved")


func test_hud_light_and_day_report_in_the_yard() -> void:
	var scene: Node = await _new_game()
	var clock: YardClock = scene.clock
	check_eq(clock.day, 1, "a new game starts on day 1")
	await wait_process_frames(40)
	check(scene.economy_hud.get_clock_text().contains("08:"), "HUD shows the time: " + scene.economy_hud.get_clock_text())
	var sun: DirectionalLight3D = scene.get_node("Sun")
	clock.set_time(12.0)
	await wait_process_frames(2)
	var noon: float = sun.light_energy
	clock.set_time(1.0)
	await wait_process_frames(2)
	check(sun.light_energy < noon * 0.4, "moonlight at night (%.2f / %.2f)" % [sun.light_energy, noon])
	clock.set_time(12.0)
	_credits += 1
	scene.get_wallet().credit(80, "day-test-%d" % _credits, "ui.ledger.sale")
	scene.day_ledger.note_sold(3)
	check_eq(scene.day_ledger.income, 80, "the wallet feeds the day ledger")
	clock.set_time(21.99)
	clock.advance(5.0)
	await wait_process_frames(2)
	check(scene.economy_hud.is_day_report_visible(), "the day report shows at 22:00")
	var text: String = scene.economy_hud.get_day_report_text()
	check(text.contains("80"), "with the income: " + text)
	check_eq(scene.day_ledger.income, 0, "the ledger starts afresh")
	check(not scene._modal_open, "the report does not block the game")
	scene.economy_hud.hide_day_report()
	check(not scene.economy_hud.is_day_report_visible(), "and can be put away")
	clock.set_time(5.95)
	clock.advance(10.0)
	check_eq(clock.day, 2, "morning of day 2")


func test_scrappy_sleeps_at_night() -> void:
	var scene: Node = await _new_game()
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	var days: ScrappyDays = scene.scrappy.days
	var pad := Node3D.new()
	scene.add_child(pad)
	pad.global_position = scene.player.global_position + Vector3(3, 0, 0)
	scene.clock.set_time(12.0)
	scene._update_day(0.01)
	check(not days.night, "awake by day")
	var by_day: Array = days.extra_activities(scene.scrappy.life, {}, pad)
	for option: Array in by_day:
		check(not bool(option[1].get("sleep", false)), "no sleeping by day")
	scene.clock.set_time(23.0)
	scene._update_day(0.01)
	check(days.night, "night")
	var options: Array = days.extra_activities(scene.scrappy.life, {}, pad)
	check_eq(options.size(), 1, "at night only one thing to do")
	check(bool(options[0][1].get("sleep", false)), "sleep on the charger")
	check_eq(str(options[0][1]["kind"]), "nap", "as a nap with z Z z")
	var animator: Node = scene.scrappy.get_node("Animator")
	check(float(animator.get("night")) > 0.9, "his head lamp knows it is night")
	pad.queue_free()


func test_clock_and_day_are_saved() -> void:
	var scene: Node = await _new_game()
	scene.clock.set_time(15.5, 4)
	_credits += 1
	scene.get_wallet().credit(42, "day-test-%d" % _credits, "ui.ledger.sale")
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(scene.clock.day, 4, "day 4")
	check_eq(scene.clock.get_hour(), 15, "around 15 o'clock")
	check_eq(scene.day_ledger.income, 42, "today's income kept")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
	for key: String in ["day.label", "day.weekday.wed", "day.weekday_long.sun", "ui.day_report.title",
			"scrappy.day_record.2", "scrappy.sleep.1", "day.morning"]:
		check(tr(key) != key, "translated: " + key)
