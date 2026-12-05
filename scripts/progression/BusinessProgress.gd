class_name BusinessProgress
extends RefCounted
## The business level and its lifetime counters (docs/business-levels.md).
## The scene feeds the counters (income, bales, completed orders) and answers
## state conditions through `state_checker`; levelling up is the player's act
## and costs a fee from the wallet.

signal changed
signal level_changed(level: int)

const FLAG_PREFIX: String = "business_level_"

var levels: BusinessLevels
## Callable(condition: String) -> bool for flag:/owns:/placed:/hired: goals.
var state_checker: Callable

var _level: int = 0
var _counters: Dictionary = {"earned": 0, "bales": 0, "orders": 0, "intake": 0, "searches": 0, "dismantled": 0}
## Highest level whose "ready" hint was already shown (shown once per level).
var _hinted: int = 0


func _init(level_table: BusinessLevels = null) -> void:
	levels = level_table


func get_level() -> int:
	return _level


func get_counter(counter: String) -> int:
	return int(_counters.get(counter, 0))


func add(counter: String, amount: int = 1) -> void:
	if amount <= 0 or not _counters.has(counter):
		return
	_counters[counter] = int(_counters[counter]) + amount
	changed.emit()


func is_max_level() -> bool:
	return levels == null or _level >= levels.get_max_level()


## The level the player works towards (empty at the highest level).
func get_next() -> Dictionary:
	return {} if is_max_level() else levels.get_level(_level + 1)


func get_name_key(level: int = -1) -> String:
	if levels == null:
		return ""
	return str(levels.get_level(_level if level < 0 else level).get("name", ""))


## [{"goal": Dictionary, "done": bool, "current": int, "target": int}]; counters
## carry their numbers, state goals report 0/1.
func get_goal_states() -> Array:
	var states: Array = []
	for goal: Dictionary in get_next().get("goals", []):
		var condition: String = str(goal.get("condition", ""))
		var kind: String = condition.get_slice(":", 0)
		var value: String = condition.get_slice(":", 1)
		var state: Dictionary = {"goal": goal}
		if kind in BusinessLevels.COUNTERS:
			state["target"] = int(value)
			state["current"] = mini(get_counter(kind), int(value))
			state["done"] = get_counter(kind) >= int(value)
		else:
			state["done"] = state_checker.is_valid() and bool(state_checker.call(condition))
			state["target"] = 1
			state["current"] = 1 if state["done"] else 0
		states.append(state)
	return states


func goals_met() -> bool:
	if is_max_level():
		return false
	for state: Dictionary in get_goal_states():
		if not state["done"]:
			return false
	return true


func get_fee() -> int:
	return int(get_next().get("fee", 0))


## True once per level when the goals are met for the first time (for a hint).
func take_ready_hint() -> bool:
	if not goals_met() or _hinted > _level:
		return false
	_hinted = _level + 1
	return true


## Pays the fee and moves up. {"success": bool, "message_key": String, "level": int}
## `force` (developer tools): skips the goals and the fee.
func level_up(wallet: Wallet, story: StoryState, force: bool = false) -> Dictionary:
	if is_max_level():
		return {"success": false, "message_key": "ui.business.max_level", "level": _level}
	if not goals_met() and not force:
		return {"success": false, "message_key": "ui.business.goals_open", "level": _level}
	var fee: int = 0 if force else get_fee()
	if fee > 0:
		var result: Wallet.Result = wallet.debit(fee, wallet.next_transaction_id("business"), "ui.ledger.business_fee")
		if result != Wallet.Result.OK:
			return {"success": false, "message_key": "ui.business.too_expensive", "level": _level}
	_level += 1
	_hinted = maxi(_hinted, _level)
	if story != null:
		story.set_flag(FLAG_PREFIX + str(_level))
	level_changed.emit(_level)
	changed.emit()
	return {"success": true, "message_key": "ui.business.levelled_up", "level": _level}


func get_save_state() -> Dictionary:
	var state: Dictionary = {"level": _level, "hinted": _hinted}
	for counter: String in BusinessLevels.COUNTERS:
		state[counter] = get_counter(counter)
	return state


## `fallback_earned`: start value for "earned" in saves made before this block
## (the balance is the best guess there is).
func apply_save_state(state: Dictionary, story: StoryState = null, fallback_earned: int = 0) -> void:
	var top: int = levels.get_max_level() if levels != null else 0
	_level = clampi(int(state.get("level", 0)), 0, top)
	for counter: String in BusinessLevels.COUNTERS:
		_counters[counter] = maxi(int(state.get(counter, fallback_earned if counter == "earned" else 0)), 0)
	_hinted = clampi(int(state.get("hinted", _level)), _level, top)
	# The flags follow the level (also repairs a save edited by hand).
	if story != null:
		for level: int in range(1, _level + 1):
			story.set_flag(FLAG_PREFIX + str(level))
