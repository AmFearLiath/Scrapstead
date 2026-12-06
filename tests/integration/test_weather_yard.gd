extends TestSuite
## Weather on the yard (docs/weather.md): the morning rolls it, prices get the
## friendly bonus, rain/snow/fog show up, jackets go on and off, saving.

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


func test_rain_prices_and_jackets() -> void:
	var scene: Node = await _new_game()
	check_eq(scene.weather.kind, "clear", "a new game starts clear")
	var juri: YardWorker = scene.get_worker()
	check(not WeatherFx.is_dressed(juri), "no jacket on a spring day")
	scene.clock.set_time(9.0, 10)
	scene.weather.force("rain", 10)
	scene._apply_week_event()
	check_near(scene.market.category_bonus.get("device", 1.0), YardWeather.RAIN_BONUS, 0.001, "devices fetch more in the rain")
	check_near(scene.market.get_factor("collectibles") / float(scene.market.today["collectibles"]),
		YardWeather.SEASON_BONUS, 0.001, "summer favours collectibles")
	scene._apply_week_event()
	check_near(scene.market.category_bonus.get("device", 1.0), YardWeather.RAIN_BONUS, 0.001, "not counted twice")
	scene.clock.set_time(scene.weather.start / 60.0 + 0.5, 10)
	scene._update_weather(0.5, true)
	check(scene.is_raining(), "it rains on the yard")
	check(WeatherFx.is_dressed(juri), "Juri wears the rain jacket")
	check(WeatherFx.is_dressed(scene.player), "and so does the player")
	check(juri.get_node("VisualRoot/PlaceholderModel/Torso/ArmL").find_child("RainJacketSleeveL", false, false) != null,
		"sleeves on the arms")
	scene.clock.set_time(scene.weather.end / 60.0 + 0.5, 10)
	scene._update_weather(0.5, true)
	check(not scene.is_raining(), "dry again")
	check(not WeatherFx.is_dressed(juri), "jacket off again")
	# Fog in the morning, snow in winter, leaves in autumn.
	scene.clock.set_time(7.0, 16)
	scene.weather.force("fog", 16)
	scene._update_weather(0.5, true)
	check(scene.day_lighting.fog > 0.5, "fog over the yard: %s" % scene.day_lighting.fog)
	check(scene.get_ground_cover() == "autumn", "leaves on the ground in autumn: " + scene.get_ground_cover())
	scene.clock.set_time(12.0, 23)
	scene.weather.force("snow", 23)
	scene._update_weather(0.5, true)
	check(scene.is_snowing(), "snowing")
	check(not scene.is_raining(), "snow is not rain")
	check_eq(scene.get_ground_cover(), "winter", "snow on the ground")
	check(WeatherFx.is_dressed(juri), "jackets all winter")
	scene.save_game()
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(scene.weather.kind, "snow", "the weather is saved")
	check_eq(scene.weather.day, 23, "with its day")


func test_morning_rolls_the_weather() -> void:
	var scene: Node = await _new_game()
	scene.clock.set_time(6.0, 8)
	scene._start_day_events()
	check_eq(scene.weather.day, 8, "the morning plans the day's weather")
	check(YardWeather.SEASON_DATA["summer"]["weights"].has(scene.weather.kind), "summer weather: " + scene.weather.kind)
	check(scene.get_weather_note().contains(tr("weather.season.summer")), "the notes name the season: "
		+ scene.get_weather_note())
	check_eq(scene.get_weather_season_start(), "summer", "a new season was announced today")
