extends TestSuite
## Weather and seasons bookkeeping (docs/weather.md): seasons by week, the
## daily roll, rain/snow/fog times, friendly price bonuses, jackets, save state.


func test_seasons_follow_the_weeks() -> void:
	check_eq(YardWeather.season_of(1), "spring", "the game starts in spring")
	check_eq(YardWeather.season_of(7), "spring", "a season lasts a week")
	check_eq(YardWeather.season_of(8), "summer", "then summer")
	check_eq(YardWeather.season_of(15), "autumn", "autumn")
	check_eq(YardWeather.season_of(22), "winter", "winter")
	check_eq(YardWeather.season_of(29), "spring", "and spring again")
	check(YardWeather.is_season_start(8) and YardWeather.is_season_start(22), "a new season begins")
	check(not YardWeather.is_season_start(1) and not YardWeather.is_season_start(9), "not on other days")


func test_daily_weather() -> void:
	var weather := YardWeather.new(3)
	check_eq(weather.plan_day(1), "clear", "the first day is always clear")
	check_eq(weather.plan_day(5, true), "clear", "a storm day has no other weather")
	var seen: Dictionary = {}
	for day: int in range(2, 200):
		var kind: String = weather.plan_day(day)
		seen[kind] = true
		var season: String = YardWeather.season_of(day)
		check(YardWeather.SEASON_DATA[season]["weights"].has(kind), "%s fits %s (day %d)" % [kind, season, day])
		if kind == "snow":
			check_eq(season, "winter", "snow only in winter")
		if kind in ["rain", "snow"]:
			check(weather.start >= YardWeather.SHOWER_EARLIEST and weather.end > weather.start, "a shower has a time")
			check(weather.end <= 22.0 * 60.0, "and ends before night: %s" % weather.end)
	for kind: String in YardWeather.KINDS:
		check(seen.has(kind), "every kind happens: " + kind)


func test_times_effects_and_save() -> void:
	var weather := YardWeather.new(1)
	weather.force("rain", 10)
	check(not weather.is_raining(7.0 * 60.0), "dry before the shower")
	check(weather.is_raining(weather.start + 1.0), "raining")
	check(not weather.is_snowing(weather.start + 1.0), "rain is not snow")
	check(not weather.is_raining(weather.end + 1.0), "dry again")
	check(weather.wants_jackets(weather.start + 1.0), "jackets in the rain")
	check(not weather.wants_jackets(weather.end + 1.0), "no jackets after the rain in summer")
	check(weather.get_overcast(weather.start + 1.0) > 0.3, "grey sky while it rains")
	var bonus: Dictionary = weather.get_price_bonus()
	check_eq(bonus["groups"], {"collectibles": YardWeather.SEASON_BONUS}, "summer favours collectibles")
	check_eq(bonus["categories"], {"device": YardWeather.RAIN_BONUS}, "rain favours old devices")
	for group: String in bonus["groups"]:
		check(float(bonus["groups"][group]) > 1.0, "only bonuses, never a loss")
	weather.force("fog", 16)
	check_near(weather.get_fog(6.0 * 60.0), 1.0, 0.001, "thick fog at dawn")
	check(weather.get_fog(10.0 * 60.0) > 0.0 and weather.get_fog(10.0 * 60.0) < 1.0, "lifting")
	check_eq(weather.get_fog(11.0 * 60.0), 0.0, "gone before noon")
	check(weather.get_price_bonus()["categories"].is_empty(), "fog changes no prices")
	weather.force("clear", 23)
	check(weather.wants_jackets(12.0 * 60.0), "jackets all winter")
	check_eq(YardWeather.new(1).get_price_bonus()["groups"], {}, "no bonus before the first day")
	weather.force("snow", 23)
	var copy := YardWeather.new(2)
	copy.apply_save_state(weather.get_save_state())
	check_eq(copy.kind, "snow", "kind saved")
	check_eq(copy.day, 23, "day saved")
	check(copy.is_snowing(copy.start + 1.0), "times saved")
	copy.apply_save_state({"kind": "hail", "start": 5.0})
	check_eq(copy.kind, "clear", "unknown weather becomes clear")
	check_eq(copy.start, -1.0, "clear has no times")
