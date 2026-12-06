class_name DevTools
extends Control
## Developer tools (docs/dev-tools.md): F12 in debug builds opens a panel with
## shortcuts to any point of the game - money, levels, staff, wares, Walt's
## machine, the valley, the cabinet, the main goal and the clock. Each action
## is a plain method as well, so tests can call them.
## Not translated on purpose: developer use only.

signal closed

## The yard scene (OldYardTestController).
var scene: Node
var _log: Label
var _list: VBoxContainer


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.11, 0.12, 0.94)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	style.border_color = Color(0.95, 0.55, 0.2)
	style.set_border_width_all(2)
	sheet.add_theme_stylebox_override("panel", style)
	sheet.anchor_left = 1.0
	sheet.anchor_right = 1.0
	sheet.anchor_top = 0.0
	sheet.anchor_bottom = 1.0
	sheet.offset_left = -430.0
	sheet.offset_right = -12.0
	sheet.offset_top = 12.0
	sheet.offset_bottom = -12.0
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sheet)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	sheet.add_child(outer)
	var head := Label.new()
	head.text = "Developer-Tools  (F12)"
	head.add_theme_font_size_override("font_size", 20)
	head.add_theme_color_override("font_color", Color(0.95, 0.6, 0.25))
	outer.add_child(head)
	_log = Label.new()
	_log.name = "Log"
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.add_theme_font_size_override("font_size", 14)
	_log.add_theme_color_override("font_color", Color(0.75, 0.9, 0.7))
	_log.text = "Bereit."
	outer.add_child(_log)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	_build_actions()


func _build_actions() -> void:
	_section("Schnellstart")
	_row([["Alles bis Endspiel", jump_to_endgame], ["Scrappy wecken", wake_scrappy]])
	_section("Geld")
	_row([["+1 000", add_money.bind(1000)], ["+10 000", add_money.bind(10000)], ["+100 000", add_money.bind(100000)]])
	_section("Betrieb")
	_row([["Stufe +1", level_up], ["Bis Stufe 5", level_to.bind(5)]])
	_row([["+50 Ballen", add_counter.bind("bales", 50)], ["+10 Aufträge", add_counter.bind("orders", 10)],
		["+10 000 verdient", add_counter.bind("earned", 10000)]])
	_section("Waren und Bauen")
	_row([["Alle Waren kaufen", buy_all_wares], ["Je 3 Bauobjekte", grant_placeables.bind(3)]])
	_section("Personal und Nachbarn")
	_row([["Alle einstellen", hire_all], ["Nachbarn befreundet", befriend_neighbors]])
	_section("Walt, Tal und Vitrine")
	_row([["Walts Maschine fertig", finish_walt_machine], ["Alle Papiere", find_all_papers]])
	_row([["Alle Orte bekannt", reveal_places], ["Projekte fertig", finish_projects]])
	_row([["Vitrine voll", fill_cabinet], ["Standorte +1 Stufe", advance_outposts]])
	_section("Hauptziel")
	_row([["Ausschreibung starten", start_tender], ["Ausschreibung erfüllen", complete_tender]])
	_row([["Meisterwertung Gold", master_gold]])
	_section("Kiesgrube und Wochenaufgaben")
	_row([["Zur Kiesgrube", go_to_quarry], ["Heimfahren", leave_quarry]])
	_row([["Wochenaufgabe starten", start_weekly], ["Wochenaufgabe erfüllen", complete_weekly]])
	_section("Zeit")
	_row([["+1 Stunde", skip_hours.bind(1.0)], ["Nächster Morgen", next_morning], ["+7 Tage", skip_days.bind(7)]])
	_row([["Tempo 1x", set_speed.bind(1.0)], ["5x", set_speed.bind(5.0)], ["20x", set_speed.bind(20.0)]])
	_section("Wetter")
	_row([["Regen", set_weather.bind("rain")], ["Nebel", set_weather.bind("fog")], ["Schnee", set_weather.bind("snow")],
		["Klar", set_weather.bind("clear")]])
	_row([["Nächste Jahreszeit", next_season]])
	_section("Hofleben")
	_row([["Kater holen", call_cat], ["Spatzen rufen", call_sparrows]])
	_section("Spielstand")
	_row([["Speichern", save], ["Schließen", close]])


func _section(title: String) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	_list.add_child(label)


func _row(buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_list.add_child(row)
	for entry: Array in buttons:
		var button := Button.new()
		button.text = str(entry[0])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 14)
		var action: Callable = entry[1]
		button.pressed.connect(func() -> void: _run(str(entry[0]), action))
		row.add_child(button)


func _run(title: String, action: Callable) -> void:
	var result: Variant = await action.call()
	var text: String = str(result) if result != null and str(result) != "" else "ok"
	_log.text = "%s: %s" % [title, text]
	print("DevTools: ", _log.text)


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	show()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F12:
		get_viewport().set_input_as_handled()
		toggle()


# --- Actions ---------------------------------------------------------------------

func add_money(amount: int) -> String:
	var wallet: Wallet = scene.get_wallet()
	wallet.credit(amount, wallet.next_transaction_id("dev"), "ui.ledger.dev")
	return "%d Cr" % wallet.get_balance()


func wake_scrappy() -> String:
	if scene._story.has_flag(StoryDirector.FLAG_RESTORED):
		return "ist schon wach"
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	scene._on_scrappy_restored()
	return "Scrappy ist wach"


func add_counter(counter: String, amount: int) -> String:
	scene.business.progress.add(counter, amount)
	return "%s = %d" % [counter, scene.business.progress.get_counter(counter)]


func level_up() -> String:
	var result: Dictionary = scene.business.level_up(true)
	buy_all_wares(false)
	return "Stufe %d" % int(result.get("level", 0))


func level_to(level: int) -> String:
	while scene.business.progress.get_level() < level and not scene.business.progress.is_max_level():
		if not scene.business.level_up(true).get("success", false):
			break
		buy_all_wares(false)
	return "Stufe %d" % scene.business.progress.get_level()


## Buys every ware that is open now (repeats: some need others first).
func buy_all_wares(pay: bool = true) -> String:
	var upgrades: UpgradeProgress = scene.get_upgrades()
	var wallet: Wallet = scene.get_wallet()
	var bought: PackedStringArray = []
	for round_index: int in 4:
		var any: bool = false
		for definition: UpgradeDefinition in upgrades.get_catalog().upgrades:
			if upgrades.is_owned(definition.id) or not upgrades.flag_met(definition):
				continue
			if not pay or not wallet.can_afford(definition.price):
				wallet.credit(definition.price, wallet.next_transaction_id("dev"), "ui.ledger.dev")
			if upgrades.purchase(definition.id, wallet) == UpgradeProgress.PurchaseResult.OK:
				bought.append(definition.id)
				any = true
		if not any:
			break
	return "gekauft: %s" % (", ".join(bought) if not bought.is_empty() else "nichts Neues")


func grant_placeables(count: int) -> String:
	for definition: PlaceableDefinition in scene.placed.catalog.placeables:
		if definition.unlock_ware.is_empty():
			scene.placed.grant(definition.id, count)
	return "%d je Objekt im Lager" % count


func hire_all() -> String:
	var wallet: Wallet = scene.get_wallet()
	var names: PackedStringArray = []
	for member: YardWorker in scene.get_staff():
		if member.is_hired():
			continue
		if member.get_presence() == YardWorker.Presence.ABSENT:
			member.arrive()
		wallet.credit(member.profile.hire_fee, wallet.next_transaction_id("dev"), "ui.ledger.dev")
		if member.hire().get("success", false):
			names.append(member.get_display_name())
	return "eingestellt: %s" % (", ".join(names) if not names.is_empty() else "niemand Neues")


func befriend_neighbors() -> String:
	for id: String in Neighbors.PEOPLE:
		var missing: int = Neighbors.LEVEL_POINTS[Neighbors.LEVEL_POINTS.size() - 1] - scene.neighbors.get_points(id)
		if missing > 0:
			scene.neighbors.add_points(id, missing)
	return "alle befreundet"


func find_all_papers() -> String:
	var legacy: WaltLegacy = scene._legacy
	legacy.discover()
	while legacy.docs.size() < WaltLegacy.DOCS.size():
		if legacy.add_doc().is_empty():
			break
	return "%d Papiere" % legacy.docs.size()


func finish_walt_machine() -> String:
	var legacy: WaltLegacy = scene._legacy
	legacy.discover()
	var guard: int = 0
	while not legacy.is_running() and guard < 20:
		guard += 1
		while legacy.docs.size() < legacy.docs_needed():
			if legacy.add_doc().is_empty():
				break
		legacy.delivered = legacy.get_stage().get("items", {}).duplicate()
		legacy.finish_stage()
	return "läuft" if legacy.is_running() else "nicht fertig geworden"


func reveal_places() -> String:
	for id: String in Region.PLACES:
		scene.region.reveal(id)
	return "%d Orte" % scene.region.known.size()


## Into the gravel pit right away (quarry known; the pickup must be bought).
func go_to_quarry() -> String:
	if not scene.owns_pickup():
		return "erst den Pritschenwagen kaufen"
	scene.region.reveal("quarry")
	if scene.quarry.inside:
		return "schon in der Grube"
	if scene.clock.minute / 60.0 >= Quarry.LAST_DEPARTURE_HOUR:
		scene.clock.set_time(9.0)
	var result: Dictionary = scene.drive_to_quarry()
	return "in der Kiesgrube" if result.get("success", false) else tr(str(result.get("message_key", "")))


func leave_quarry() -> String:
	if not scene.quarry.inside:
		return "nicht in der Grube"
	scene.drive_home_from_quarry()
	return "zurück auf dem Hof"


## A weekly task now (the main goal counts as reached for it).
func start_weekly() -> String:
	if not scene.main_goal.done:
		complete_tender()
		if scene.letter_panel.visible:
			scene.letter_panel.close()
	if scene.weekly.is_running() and not scene.weekly.done:
		return scene.get_weekly_task_text()
	scene.weekly.task = ""
	scene._weekly_morning()
	return scene.get_weekly_task_text()


func complete_weekly() -> String:
	if not scene.weekly.is_running() or scene.weekly.done:
		start_weekly()
	scene.weekly.baseline -= scene.weekly.target
	scene._check_weekly()
	return "erledigt (%d)" % scene.weekly.done_count


func finish_projects() -> String:
	reveal_places()
	for place: String in RegionProjects.PROJECTS:
		if scene.projects.is_done(place):
			continue
		scene.projects.stage[place] = RegionProjects.stage_count(place)
		scene.projects.active.erase(place)
		scene._project_finished(place)
	return "alle vier fertig"


## Every outpost one level up (free; places become known).
func advance_outposts() -> String:
	reveal_places()
	for id: String in Outposts.OUTPOSTS:
		scene.outposts.advance(id)
	return ", ".join(Outposts.OUTPOSTS.keys().map(func(id: String) -> String:
		return "%s %d" % [id, scene.outposts.get_level(id)]))


func fill_cabinet() -> String:
	for item_id: String in Curiosities.SOURCES:
		scene.curiosities.display(item_id)
	scene.cabinet.refresh()
	scene._apply_cabinet_bonuses()
	return "%d Stücke" % scene.curiosities.displayed.size()


func start_tender() -> String:
	if scene.business.progress.get_level() < MainGoal.LEVEL:
		level_to(MainGoal.LEVEL)
	scene.main_goal.next_day = 0
	scene._main_goal_morning()
	return "läuft bis Tag %d" % scene.main_goal.get_end_day() if scene.main_goal.is_running() else "nicht gestartet"


func complete_tender() -> String:
	if not scene.main_goal.is_running():
		start_tender()
	if scene.letter_panel.visible:
		scene.letter_panel.close()
	for part: String in MainGoal.PART_ORDER:
		if part == "places":
			for place: String in Region.PLACES:
				scene._goal_note("places", 1, place)
		else:
			scene._goal_note(part, int(MainGoal.PARTS[part]))
	return "Hauptziel erreicht" if scene.main_goal.done else "noch offen"


## Gold numbers in every category (counters, machines, staff, finds).
func master_gold() -> String:
	if not scene.main_goal.done:
		complete_tender()
		if scene.letter_panel.visible:
			scene.letter_panel.close()
	var progress: BusinessProgress = scene.business.progress
	progress.add("earned", maxi(0, 400000 - progress.get_counter("earned")))
	progress.add("bales", maxi(0, 2500 - progress.get_counter("bales")))
	hire_all()
	befriend_neighbors()
	fill_cabinet()
	find_all_papers()
	reveal_places()
	var snapshot: Dictionary = scene.get_stats()
	scene._check_master(snapshot, false)
	var missing: PackedStringArray = []
	for category: String in MainGoal.CATEGORY_ORDER:
		if MainGoal.category_medal(category, snapshot) < 3:
			missing.append(category)
	if missing.is_empty():
		return "Gold"
	return "noch kein Gold in: %s (Maschinen/Gebäude selbst bauen)" % ", ".join(missing)


func skip_hours(hours: float) -> String:
	return _run_clock(scene.clock.day, scene.clock.minute + hours * 60.0)


func next_morning() -> String:
	return _run_clock(scene.clock.day + 1, YardClock.DAY_START + 1.0)


func skip_days(days: int) -> String:
	for index: int in days:
		next_morning()
	return scene.clock.get_label()


## Lets the clock run (with its evening/morning events) up to day/minute.
func _run_clock(day: int, minute: float) -> String:
	var clock: YardClock = scene.clock
	var speed: float = clock.speed
	clock.speed = 1.0
	var guard: int = 0
	while (clock.day < day or (clock.day == day and clock.minute < minute)) and guard < 20000:
		clock.advance(1.0)
		guard += 1
	clock.speed = speed
	scene._refresh_clock_hud()
	return clock.get_label()


## Today's weather by hand (docs/weather.md): rain and snow start now and fall
## for four hours, fog lies for two hours and then lifts. Price bonuses of the
## weather apply at once (and stay until the next morning).
func set_weather(kind: String) -> String:
	var weather: YardWeather = scene.weather
	var now: float = scene.clock.minute
	weather.force(kind, scene.clock.day)
	if kind in ["rain", "snow"]:
		weather.start = now
		weather.end = now + 240.0
	elif kind == "fog":
		weather.start = 0.0
		weather.end = maxf(YardWeather.FOG_UNTIL, now + 120.0)
	scene._apply_week_event()
	scene._update_weather(0.0, true)
	if scene.story_director != null:
		scene.story_director.refresh_notes()
	return "%s (%s)" % [weather.kind, YardWeather.season_of(scene.clock.day)]


## Lets the days run up to the first morning of the next season.
func next_season() -> String:
	var season: String = YardWeather.season_of(scene.clock.day)
	var guard: int = 0
	while YardWeather.season_of(scene.clock.day) == season and guard <= YardWeather.SEASON_DAYS:
		next_morning()
		guard += 1
	return "%s, Tag %d" % [YardWeather.season_of(scene.clock.day), scene.clock.day]


## Rusty sits down next to the player (also before his first day).
func call_cat() -> String:
	var cat: YardCat = scene.cat
	if cat == null:
		return "kein Kater"
	cat.visible = true
	cat.global_position = scene.player.global_position + Vector3(1.2, 0.0, 1.2)
	cat._path.clear()
	cat._enter(YardCat.State.SIT)
	return "Rost ist da"


## A flock lands a few steps from the player (at night and in the rain they
## fly off again at once).
func call_sparrows() -> String:
	var birds: YardBirds = scene.birds
	if birds == null:
		return "keine Spatzen"
	var count: int = birds.call_flock(scene.player.global_position + Vector3(3.5, 0.0, -1.5))
	return "%d Spatzen" % count if birds.allowed else "%d Spatzen (fliegen gleich wieder)" % count


func set_speed(speed: float) -> String:
	scene.clock.speed = speed
	return "Uhr %sx" % str(speed)


func save() -> String:
	return "gespeichert" if scene.save_game() else "Speichern fehlgeschlagen"


## Everything that does not need building by hand: level 5, all wares, staff,
## neighbours, Walt's machine, the valley, the cabinet.
func jump_to_endgame() -> String:
	add_money(50000)
	wake_scrappy()
	level_to(MainGoal.LEVEL - 1)
	finish_walt_machine()
	finish_projects()
	buy_all_wares(false)
	hire_all()
	befriend_neighbors()
	fill_cabinet()
	find_all_papers()
	level_to(MainGoal.LEVEL)
	return "Stufe %d, Tag %d" % [scene.business.progress.get_level(), scene.clock.day]
