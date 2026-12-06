class_name YardWeather
extends RefCounted
## Weather and seasons on the yard (docs/weather.md, Phase 6 T3). A season lasts
## one game week (spring, summer, autumn, winter, then spring again); every
## morning the day's weather is rolled from the season: clear, rain, fog or (in
## winter) snow. Weather is mood first. Its effects are small and only ever
## friendly: the season favours one price group a little, and on rainy days
## people clear out their cellars, so old devices fetch a bit more. Nothing
## breaks, nobody works slower. The thunderstorm stays a week event
## (WeekEvents); on a storm day the weather is otherwise clear.
## This is the bookkeeping; the scene draws rain, fog, snow and leaves.

const SEASONS: PackedStringArray = ["spring", "summer", "autumn", "winter"]
const SEASON_DAYS := 7
const KINDS: PackedStringArray = ["clear", "rain", "fog", "snow"]
## season -> {weights {kind: weight}, group (price group it favours)}
const SEASON_DATA: Dictionary = {
	"spring": {"weights": {"clear": 5, "rain": 3, "fog": 2}, "group": "aluminium"},
	"summer": {"weights": {"clear": 8, "rain": 2}, "group": "collectibles"},
	"autumn": {"weights": {"clear": 4, "rain": 3, "fog": 3}, "group": "steel"},
	"winter": {"weights": {"clear": 4, "snow": 4, "fog": 2}, "group": "electronics"},
}
## The season's favourite price group.
const SEASON_BONUS := 1.08
## Rainy days: old devices fetch more (cellars get cleared out).
const RAIN_CATEGORY := "device"
const RAIN_BONUS := 1.1
## Rain and snow fall for a stretch of the day (game minutes).
const SHOWER_EARLIEST := 8.0 * 60.0
const SHOWER_LATEST := 15.0 * 60.0
const SHOWER_MIN := 150.0
const SHOWER_MAX := 330.0
## Fog lies over the yard in the morning and lifts by itself.
const FOG_UNTIL := 10.5 * 60.0
const FOG_FADE := 60.0

var day: int = 0
var kind: String = "clear"
var start: float = -1.0
var end: float = -1.0
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## The season of a game day (day 1 is the first day of spring).
static func season_of(on_day: int) -> String:
	return SEASONS[(maxi(on_day, 1) - 1) / SEASON_DAYS % SEASONS.size()]


## True on the first day of a season (not on day 1).
static func is_season_start(on_day: int) -> bool:
	return on_day > 1 and (on_day - 1) % SEASON_DAYS == 0


func get_season() -> String:
	return season_of(day)


## Rolls the weather of a new day. `storm` = a thunderstorm is due today.
func plan_day(on_day: int, storm: bool = false) -> String:
	day = on_day
	kind = "clear"
	start = -1.0
	end = -1.0
	if on_day <= 1 or storm:
		return kind
	var weights: Dictionary = SEASON_DATA[season_of(on_day)]["weights"]
	var total: int = 0
	for key: String in weights:
		total += int(weights[key])
	var pick: int = _rng.randi_range(1, total)
	for key: String in weights:
		pick -= int(weights[key])
		if pick <= 0:
			kind = key
			break
	_set_times()
	return kind


## Sets the weather by hand (tests, the developer tools).
func force(new_kind: String, on_day: int = -1) -> void:
	if on_day > 0:
		day = on_day
	kind = new_kind if KINDS.has(new_kind) else "clear"
	_set_times()
	if kind in ["rain", "snow"]:
		start = SHOWER_EARLIEST
		end = SHOWER_EARLIEST + SHOWER_MAX


func _set_times() -> void:
	start = -1.0
	end = -1.0
	match kind:
		"rain", "snow":
			start = _rng.randf_range(SHOWER_EARLIEST, SHOWER_LATEST)
			end = start + _rng.randf_range(SHOWER_MIN, SHOWER_MAX)
		"fog":
			start = 0.0
			end = FOG_UNTIL


## Rain or snow falling right now.
func is_falling(minute: float) -> bool:
	return kind in ["rain", "snow"] and minute >= start and minute < end


func is_raining(minute: float) -> bool:
	return kind == "rain" and is_falling(minute)


func is_snowing(minute: float) -> bool:
	return kind == "snow" and is_falling(minute)


## Fog thickness 0..1 (thick at dawn, gone after FOG_UNTIL).
func get_fog(minute: float) -> float:
	if kind != "fog":
		return 0.0
	return clampf((end - minute) / FOG_FADE, 0.0, 1.0)


## How wet or grey the sky is right now (0..1), for the light.
func get_overcast(minute: float) -> float:
	if is_falling(minute):
		return 0.72 if kind == "rain" else 0.5
	return get_fog(minute) * 0.35


## People wear their rain jackets: while it rains or snows, and all winter.
func wants_jackets(minute: float) -> bool:
	return is_falling(minute) or get_season() == "winter"


## The friendly price effects of today: {groups: {group: factor}, categories: {category: factor}}.
func get_price_bonus() -> Dictionary:
	var groups: Dictionary = {}
	var categories: Dictionary = {}
	if day > 1:
		groups[str(SEASON_DATA[get_season()]["group"])] = SEASON_BONUS
	if kind == "rain":
		categories[RAIN_CATEGORY] = RAIN_BONUS
	return {"groups": groups, "categories": categories}


func get_save_state() -> Dictionary:
	return {"day": day, "kind": kind, "start": start, "end": end}


func apply_save_state(state: Dictionary) -> void:
	day = maxi(0, int(state.get("day", 0)))
	kind = str(state.get("kind", "clear"))
	if not KINDS.has(kind):
		kind = "clear"
	start = float(state.get("start", -1.0))
	end = float(state.get("end", -1.0))
	if kind == "clear":
		start = -1.0
		end = -1.0
