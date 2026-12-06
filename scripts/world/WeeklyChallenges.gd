class_name WeeklyChallenges
extends RefCounted
## After the main goal (docs/weekly-challenges.md, Phase 6 T7) the district
## puts out one task a week: press bales, earn money, deliver orders, go out
## into the valley. Progress is measured against the statistics book: the
## count at the start of the week is the baseline. Each finished week makes
## the next one a little bigger. Missing one costs nothing; the next week
## brings a new task. This is the bookkeeping; the scene counts and shows.

const DAYS := 7
## How far the tasks grow (number of weeks done that still raise the target).
const MAX_TIER := 6
## id -> {stat, base, step, cap, reward, needs}. `needs` names something the
## yard must have for the task to be offered ("" = always); `cap` is the
## largest target. Balance T8 (docs/balance-report.md), estimated from the
## level targets, not played: between level 4 and 5 a yard earns roughly
## 20 000 Cr, presses about 100 bales and finishes 6-8 orders a week. A
## first task asks for less than that, a capped one for a busy week.
const TASKS: Dictionary = {
	"bales": {"stat": "bales", "base": 60, "step": 10, "cap": 120, "reward": 2500, "needs": ""},
	"earned": {"stat": "earned", "base": 12000, "step": 1500, "cap": 21000, "reward": 3000, "needs": ""},
	"orders": {"stat": "orders", "base": 6, "step": 1, "cap": 10, "reward": 2500, "needs": ""},
	"intake": {"stat": "intake", "base": 15, "step": 3, "cap": 30, "reward": 2000, "needs": ""},
	"dismantled": {"stat": "dismantled", "base": 30, "step": 5, "cap": 60, "reward": 2000, "needs": ""},
	"searches": {"stat": "searches", "base": 20, "step": 4, "cap": 40, "reward": 1800, "needs": ""},
	"trips": {"stat": "trips", "base": 4, "step": 1, "cap": 7, "reward": 2000, "needs": "pickup"},
	"rail_bales": {"stat": "rail_bales", "base": 30, "step": 5, "cap": 55, "reward": 2500, "needs": "rail"},
	"quarry": {"stat": "quarry_visits", "base": 2, "step": 1, "cap": 3, "reward": 1800, "needs": "quarry"},
}
const TASK_ORDER: PackedStringArray = ["bales", "earned", "orders", "intake", "dismantled", "searches", "trips",
	"rail_bales", "quarry"]
## Extra credits per tier on top of the task's reward.
const REWARD_STEP := 300

signal started(task: String)
signal finished(task: String, reward: int)

## Current task ("" = none).
var task: String = ""
var start_day: int = 0
## Statistics value when the week began.
var baseline: int = 0
var target: int = 0
var reward: int = 0
## Whether this week's task is done (the week still runs to its end).
var done: bool = false
var done_count: int = 0
var missed_count: int = 0
var last_task: String = ""
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func set_seed(value: int) -> void:
	_rng.seed = value


func is_running() -> bool:
	return not task.is_empty()


func get_end_day() -> int:
	return start_day + DAYS - 1 if is_running() else 0


func get_days_left(day: int) -> int:
	return maxi(0, get_end_day() - day + 1) if is_running() else 0


static func tier_for(count: int) -> int:
	return mini(count, MAX_TIER)


static func target_for(task_id: String, count: int) -> int:
	var data: Dictionary = TASKS.get(task_id, {})
	var target: int = int(data.get("base", 0)) + int(data.get("step", 0)) * tier_for(count)
	return mini(target, int(data.get("cap", target)))


static func reward_for(task_id: String, count: int) -> int:
	return int(TASKS.get(task_id, {}).get("reward", 0)) + REWARD_STEP * tier_for(count)


## Tasks the yard can do: `has` = {"pickup": bool, "rail": bool, "quarry": bool}.
static func offered(has: Dictionary) -> PackedStringArray:
	var ids := PackedStringArray()
	for task_id: String in TASK_ORDER:
		var needs: String = str(TASKS[task_id]["needs"])
		if needs.is_empty() or bool(has.get(needs, false)):
			ids.append(task_id)
	return ids


## Morning: an ended week makes room; a new week starts once the main goal
## is reached. `stats` is the statistics snapshot. Returns "started",
## "missed+started", "" (nothing new).
func morning(day: int, goal_done: bool, has: Dictionary, stats: Dictionary) -> String:
	var outcome: String = ""
	if is_running() and day > get_end_day():
		if not done:
			missed_count += 1
			outcome = "missed+"
		last_task = task
		task = ""
	if not is_running() and goal_done:
		start(day, offered(has), stats)
		return outcome + "started"
	return ""


func start(day: int, choices: PackedStringArray, stats: Dictionary) -> void:
	var pool := PackedStringArray()
	for task_id: String in choices:
		if task_id != last_task:
			pool.append(task_id)
	if pool.is_empty():
		pool = choices
	if pool.is_empty():
		return
	task = pool[_rng.randi_range(0, pool.size() - 1)]
	start_day = day
	baseline = int(stats.get(str(TASKS[task]["stat"]), 0))
	target = target_for(task, done_count)
	reward = reward_for(task, done_count)
	done = false
	started.emit(task)


func get_progress(stats: Dictionary) -> int:
	if not is_running():
		return 0
	return clampi(int(stats.get(str(TASKS[task]["stat"]), 0)) - baseline, 0, target)


## Checks the statistics; returns true the moment the task is done.
func check(stats: Dictionary) -> bool:
	if not is_running() or done or get_progress(stats) < target:
		return false
	done = true
	done_count += 1
	finished.emit(task, reward)
	return true


func get_save_state() -> Dictionary:
	return {"task": task, "start_day": start_day, "baseline": baseline, "target": target, "reward": reward,
		"done": done, "done_count": done_count, "missed_count": missed_count, "last_task": last_task}


func apply_save_state(state: Dictionary) -> void:
	var saved_task: String = str(state.get("task", ""))
	task = saved_task if TASKS.has(saved_task) else ""
	start_day = maxi(0, int(state.get("start_day", 0)))
	baseline = maxi(0, int(state.get("baseline", 0)))
	target = maxi(0, int(state.get("target", 0)))
	reward = maxi(0, int(state.get("reward", 0)))
	if is_running() and target <= 0:
		target = target_for(task, int(state.get("done_count", 0)))
	done = bool(state.get("done", false))
	done_count = maxi(0, int(state.get("done_count", 0)))
	missed_count = maxi(0, int(state.get("missed_count", 0)))
	var saved_last: String = str(state.get("last_task", ""))
	last_task = saved_last if TASKS.has(saved_last) else ""
