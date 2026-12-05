extends TestSuite
## Walt's ledger book (docs/stats-and-awards.md, Phase 5 Etappe 2): new
## counters, records, awards and the book itself.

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
	scene.clock.speed = 0.0
	return scene


func _credit(scene: Node, amount: int) -> void:
	_credits += 1
	scene.get_wallet().credit(amount, "stats-test-%d" % _credits, "test")


func test_stats_model() -> void:
	var stats := YardStats.new()
	stats.note_booking(-40, 2)
	stats.note_booking(250, 2)
	stats.note_booking(90, 3)
	check_eq(stats.spent, 40, "spending counted")
	check(stats.get_record("biggest_booking") == 250 and stats.get_record_day("biggest_booking") == 2, "biggest booking")
	stats.note_sold(3)
	stats.note_bale("bale_copper")
	stats.note_bale("bale_copper")
	stats.note_bale("scrap_empty_can")
	check(stats.sold == 3 and int(stats.bales.get("bales_copper", 0)) == 2 and stats.bales.size() == 1, "sold, bales")
	stats.close_day({"day": 4, "profit": 300, "income": 500, "sold": 12, "bales": 6})
	stats.close_day({"day": 5, "profit": 100, "income": 900, "sold": 2, "bales": 0})
	check(stats.get_record("best_profit") == 300 and stats.get_record_day("best_profit") == 4, "best profit day")
	check(stats.get_record("best_income") == 900 and stats.get_record_day("best_income") == 5, "best takings day")
	check_eq(stats.get_record("best_bales"), 6, "most bales")
	var earned: Array = []
	stats.award_earned.connect(func(award_id: String) -> void: earned.append(award_id))
	var snapshot: Dictionary = {"earned": 1200, "day": 5}
	stats.fill(snapshot)
	var awards: PackedStringArray = stats.check_awards(snapshot, 5)
	check(awards.has("first_sale") and awards.has("thousand") and not awards.has("fifty_thousand"), "awards: %s" % awards)
	check_eq(earned.size(), awards.size(), "signalled")
	check(stats.check_awards(snapshot, 6).is_empty(), "each award once")
	stats.add_play_time(125.0)
	var loaded := YardStats.new()
	loaded.apply_save_state(stats.get_save_state())
	check(loaded.spent == 40 and loaded.sold == 3 and int(loaded.awards.get("thousand", 0)) == 5, "saved")
	check(loaded.get_record("best_profit") == 300 and is_equal_approx(loaded.play_seconds, 125.0), "records and time")
	loaded.apply_save_state({"awards": {"bogus": 2}, "bales": {"bales_gold": 4}, "records": {"x": {"value": 1}}})
	check(loaded.awards.is_empty() and loaded.bales.is_empty() and loaded.records.is_empty(), "bad data dropped")
	# Every award and stat is translated.
	for award_id: String in YardStats.AWARDS:
		for key: String in ["award.%s.name" % award_id, "award.%s.condition" % award_id]:
			check(tr(key) != key, "translated: " + key)
	for key: String in ["stats.title", "stats.page.awards", "ui.award.earned", "ui.hud.book", "stats.record.value",
			"scrappy.award.1"]:
		check(tr(key) != key, "translated: " + key)


func test_book_and_awards_in_the_yard() -> void:
	var scene: Node = await _new_game()
	var data: Dictionary = scene.get_stats()
	for award_id: String in YardStats.AWARDS:
		check(data.has(str(YardStats.AWARDS[award_id][0])), "the snapshot knows " + award_id)
	for key: String in YardStats.BALE_KEYS.values():
		check(data.has(key), "the snapshot knows " + key)
	# Money in: earned, the biggest booking, an award.
	_credit(scene, 1500)
	scene._check_awards()
	check(scene.stats.has_award("thousand"), "the first thousand")
	check_eq(scene.stats.get_record("biggest_booking"), 1500, "biggest booking")
	check(scene.get_wallet().debit(200, "stats-test-spend", "test") == Wallet.Result.OK, "spent")
	check_eq(scene.stats.spent, 200, "spending counted")
	# A day closes: records.
	scene._note_sold(4)
	var report: Dictionary = scene._close_day(scene.clock.day)
	check_eq(scene.stats.get_record("best_sold"), 4, "most pieces sold in a day")
	check_eq(int(report["sold"]), 4, "the day report still counts")
	# The book.
	scene.open_stats_book()
	check(scene.stats_panel.visible, "the book is open")
	check(scene.stats_panel.get_page_text().contains(tr("stats.earned")), "business page")
	scene.stats_panel.turn(4)
	check(scene.stats_panel.get_page_text().contains(tr("award.thousand.name")), "awards page")
	scene.stats_panel.close()
	check(not scene.stats_panel.visible, "closed")
	# Save and continue.
	scene.stats.add_play_time(90.0)
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check(scene.stats.has_award("thousand") and scene.stats.spent == 200, "kept")
	check(scene.stats.play_seconds >= 90.0, "play time kept")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
