class_name YardClock
extends RefCounted
## The yard's day (docs/day-rhythm.md): 6:00 to 22:00 runs about 18 minutes,
## the night (22:00 to 6:00) is cut short to about 2 minutes. Days count from
## 1, the week starts on Monday. Nothing ever stops at night - the clock only
## drives the light, Scrappy's routine and the day report.

## "evening" {day} at 22:00 (the day report), "morning" {day} at 6:00 (a new day).
signal clock_event(event: String, data: Dictionary)

const DAY_START := 6.0 * 60.0
const DAY_END := 22.0 * 60.0
## Real seconds for the day part (6-22) and the night part (22-6).
const DAY_SECONDS := 1080.0
const NIGHT_SECONDS := 120.0
const START_MINUTE := 8.0 * 60.0
const WEEKDAYS: PackedStringArray = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]

var day: int = 1
## Minute of the day, 0..1440.
var minute: float = START_MINUTE
## Speeds the clock up (tests, the debug overlay); 1 = normal.
var speed: float = 1.0


func get_weekday() -> String:
	return WEEKDAYS[(day - 1) % 7]


func get_hour() -> int:
	return int(minute / 60.0) % 24


func is_night() -> bool:
	return minute >= DAY_END or minute < DAY_START


## Game minutes per real second right now.
func get_rate() -> float:
	if is_night():
		return (1440.0 - (DAY_END - DAY_START)) / NIGHT_SECONDS
	return (DAY_END - DAY_START) / DAY_SECONDS


## 1 = full daylight, 0 = deep night; soft dawn (5-7) and dusk (19-22:30).
func get_daylight() -> float:
	var hour: float = minute / 60.0
	if hour < 5.0 or hour >= 22.5:
		return 0.0
	if hour < 7.0:
		return smoothstep(5.0, 7.0, hour)
	if hour < 19.0:
		return 1.0
	return 1.0 - smoothstep(19.0, 22.5, hour)


## 0 at noon, 1 at sunrise/sunset: how low and warm the sun is.
func get_sun_low() -> float:
	var hour: float = clampf(minute / 60.0, 6.0, 22.0)
	return clampf(absf(hour - 14.0) / 8.0, 0.0, 1.0)


## "Mi · Tag 4 · 14:30" style text (localized weekday).
func get_label() -> String:
	return TranslationServer.translate("day.label").format({"weekday": TranslationServer.translate(
		"day.weekday." + get_weekday()), "day": day, "time": "%02d:%02d" % [get_hour(), int(minute) % 60]})


func advance(delta: float) -> void:
	var left: float = delta * speed
	# Step in small pieces so the 22:00 and 6:00 edges are never skipped.
	while left > 0.0:
		var step: float = minf(left, 1.0)
		left -= step
		var before: float = minute
		minute += step * get_rate()
		if before < DAY_END and minute >= DAY_END:
			clock_event.emit("evening", {"day": day})
		if minute >= 1440.0:
			minute -= 1440.0
		if before < DAY_START and minute >= DAY_START and minute < DAY_END:
			day += 1
			clock_event.emit("morning", {"day": day})


## Lets `minutes` of game time pass at once (a drive); evening and morning
## are still announced if they fall into it.
func skip(minutes: float) -> void:
	var left: float = maxf(minutes, 0.0)
	var saved_speed: float = speed
	speed = 1.0
	while left > 0.0:
		var step: float = minf(left, 10.0)
		left -= step
		advance(step / get_rate())
	speed = saved_speed


## Jumps to a time (tests, captures); emits nothing.
func set_time(hour: float, on_day: int = -1) -> void:
	minute = clampf(hour * 60.0, 0.0, 1439.9)
	if on_day > 0:
		day = on_day


func get_save_state() -> Dictionary:
	return {"day": day, "minute": snappedf(minute, 0.1)}


func apply_save_state(state: Dictionary) -> void:
	day = maxi(1, int(state.get("day", 1)))
	minute = clampf(float(state.get("minute", START_MINUTE)), 0.0, 1439.9)
