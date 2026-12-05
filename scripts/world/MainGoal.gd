class_name MainGoal
extends RefCounted
## The main goal (docs/main-goal.md, Phase 5 Etappe 3): after business level 5
## the district puts out a week-long tender. Rail, truck, the valley and the
## neighbours must all do their part; then the yard has reached the main
## ending. The master rating grades six categories in bronze, silver and gold.
## This is the bookkeeping; the scene counts and shows.

const LEVEL := 5
const LEVEL_FLAG := "business_level_5"
const DONE_FLAG := "main_goal_done"
const DAYS := 7
## Days until a missed tender is put out again.
const RETRY_DAYS := 3
const REWARD := 10000
## Part -> target. "places" counts the distinct places visited.
const PARTS: Dictionary = {"rail_bales": 30, "truck_orders": 3, "places": 4, "orders": 8}
const PART_ORDER: PackedStringArray = ["rail_bales", "truck_orders", "places", "orders"]
## Category -> [snapshot key, bronze, silver, gold].
const CATEGORIES: Dictionary = {
	"economy": ["earned", 80000, 200000, 400000],
	"recycling": ["bales", 500, 1200, 2500],
	"automation": ["machines", 8, 14, 20],
	"infrastructure": ["infrastructure", 6, 10, 14],
	"staff": ["people", 4, 6, 7],
	"discoveries": ["discoveries", 10, 16, 22],
}
const CATEGORY_ORDER: PackedStringArray = ["economy", "recycling", "automation", "infrastructure", "staff",
	"discoveries"]
const MEDALS: PackedStringArray = ["", "bronze", "silver", "gold"]

signal tender_started
signal tender_missed
signal goal_reached

## Day the tender started (0 = none running).
var start_day: int = 0
## Day a new tender may start (after a missed one; 0 = at once).
var next_day: int = 0
var done: bool = false
var done_day: int = 0
var tenders: int = 0
## Best overall master rating shown so far (0-3).
var medal: int = 0
## Part -> progress (places: the ids visited).
var progress: Dictionary = {}
var places: PackedStringArray = []


func is_running() -> bool:
	return start_day > 0 and not done


## Whether a tender may start today (level reached, none running, not done).
func may_start(day: int, has_level: bool) -> bool:
	return has_level and not done and start_day == 0 and day >= next_day


func start(day: int) -> void:
	start_day = day
	tenders += 1
	progress = {}
	places = PackedStringArray()
	tender_started.emit()


func get_end_day() -> int:
	return start_day + DAYS - 1 if start_day > 0 else 0


func get_days_left(day: int) -> int:
	return maxi(0, get_end_day() - day + 1) if is_running() else 0


func get_progress(part: String) -> int:
	if part == "places":
		return places.size()
	return int(progress.get(part, 0))


func is_part_done(part: String) -> bool:
	return get_progress(part) >= int(PARTS.get(part, 0))


## Counts something that happened while the tender runs. Returns true when
## this completed the whole tender.
func note(part: String, amount: int = 1, place: String = "") -> bool:
	if not is_running() or not PARTS.has(part):
		return false
	if part == "places":
		if place.is_empty() or places.has(place):
			return false
		places.append(place)
	else:
		progress[part] = int(progress.get(part, 0)) + maxi(amount, 0)
	return _check_done()


func _check_done() -> bool:
	for part: String in PART_ORDER:
		if not is_part_done(part):
			return false
	done = true
	goal_reached.emit()
	return true


## Morning: a tender past its last day ends; returns true if it was missed.
func check_day(day: int) -> bool:
	if not is_running() or day <= get_end_day():
		return false
	start_day = 0
	next_day = day + RETRY_DAYS
	progress = {}
	places = PackedStringArray()
	tender_missed.emit()
	return true


func set_done_day(day: int) -> void:
	if done and done_day == 0:
		done_day = day


## Medal index of a category (0 none, 1 bronze, 2 silver, 3 gold).
static func category_medal(category: String, snapshot: Dictionary) -> int:
	var rule: Array = CATEGORIES.get(category, [])
	if rule.is_empty():
		return 0
	var value: int = int(snapshot.get(str(rule[0]), 0))
	var medal: int = 0
	for index: int in range(1, 4):
		if value >= int(rule[index]):
			medal = index
	return medal


## The overall rating: bronze for the main goal, silver/gold when every
## category reaches it as well.
func overall_medal(snapshot: Dictionary) -> int:
	if not done:
		return 0
	var lowest: int = 3
	for category: String in CATEGORY_ORDER:
		lowest = mini(lowest, category_medal(category, snapshot))
	return maxi(1, lowest)


func get_save_state() -> Dictionary:
	return {"start_day": start_day, "next_day": next_day, "done": done, "done_day": done_day, "tenders": tenders,
		"medal": medal, "progress": progress.duplicate(), "places": Array(places)}


func apply_save_state(state: Dictionary) -> void:
	start_day = maxi(0, int(state.get("start_day", 0)))
	next_day = maxi(0, int(state.get("next_day", 0)))
	done = bool(state.get("done", false))
	done_day = maxi(0, int(state.get("done_day", 0)))
	tenders = maxi(0, int(state.get("tenders", 0)))
	medal = clampi(int(state.get("medal", 0)), 0, 3)
	progress = {}
	var saved: Variant = state.get("progress", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for part: Variant in saved:
			if PARTS.has(str(part)) and str(part) != "places":
				progress[str(part)] = maxi(0, int(saved[part]))
	places = PackedStringArray()
	for place: Variant in state.get("places", []):
		if Region.PLACES.has(str(place)) and not places.has(str(place)):
			places.append(str(place))
