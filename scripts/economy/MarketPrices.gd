class_name MarketPrices
extends RefCounted
## Scrap prices of the day (docs/day-rhythm.md, Etappe 2): each morning the
## price groups (steel, copper, aluminium, electronics, collectibles) move a
## little between 80 % and 130 % of the catalogue value. Tomorrow is rolled a
## day ahead so Benno can hint at it. Events (the flea market) add a bonus on
## top for the day. Items without a group (wood, crates, papers) keep their price.
##
## Every sale asks MarketPrices.price_of(definition). The yard scene sets
## `current`; without one (menus, unit tests) the catalogue value applies.

const GROUPS: PackedStringArray = ["steel", "copper", "aluminium", "electronics", "collectibles"]
const MIN_FACTOR := 0.8
const MAX_FACTOR := 1.3
## Daily step: random swing plus a pull back towards 100 %.
const SWING := 0.09
const PULL := 0.25
## A move at least this big is worth a hint.
const HINT_STEP := 0.08
## Days kept for the price curve in the business sheet (today included).
const HISTORY_DAYS := 7

static var current: MarketPrices

## Group -> factor today / tomorrow.
var today: Dictionary = {}
var tomorrow: Dictionary = {}
## Group -> extra factor for today only (events).
var bonus: Dictionary = {}
## Item category -> extra factor for today only (the flea market).
var category_bonus: Dictionary = {}
## Group -> factor of the day before (for the arrows).
var yesterday: Dictionary = {}
## Group -> factors of the last days, oldest first, today last (business sheet).
var history: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	for group: String in GROUPS:
		today[group] = 1.0
		history[group] = [1.0]
	tomorrow = _walk(today)


## Today's selling price of one piece.
static func price_of(definition: ItemDefinition) -> int:
	if definition == null:
		return 0
	if current == null or definition.sell_value <= 0:
		return definition.sell_value
	return maxi(1, roundi(definition.sell_value * current.get_factor(definition.market_group)
		* float(current.category_bonus.get(definition.category, 1.0))))


func get_factor(group: String) -> float:
	if group.is_empty() or not today.has(group):
		return 1.0
	return float(today[group]) * float(bonus.get(group, 1.0))


## Percent for the price board, e.g. 112.
func get_percent(group: String) -> int:
	return roundi(get_factor(group) * 100.0)


## -1, 0 or 1 compared with yesterday (for the arrows).
func get_trend(group: String) -> int:
	var before: float = float(yesterday.get(group, 1.0))
	var now: float = float(today.get(group, 1.0))
	if now > before + 0.005:
		return 1
	if now < before - 0.005:
		return -1
	return 0


## A new day: tomorrow becomes today, a new tomorrow is rolled, bonuses end.
func next_day() -> void:
	yesterday = today.duplicate()
	today = tomorrow.duplicate()
	tomorrow = _walk(today)
	bonus = {}
	category_bonus = {}
	for group: String in GROUPS:
		var days: Array = history.get(group, [])
		days.append(float(today[group]))
		while days.size() > HISTORY_DAYS:
			days.pop_front()
		history[group] = days


## The factors of the last days for the price curve, oldest first, today last.
func get_history(group: String) -> Array:
	var days: Array = (history.get(group, []) as Array).duplicate()
	if days.is_empty():
		days.append(float(today.get(group, 1.0)))
	return days


func _walk(from: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for group: String in GROUPS:
		var factor: float = float(from.get(group, 1.0))
		factor += _rng.randf_range(-SWING, SWING) + (1.0 - factor) * PULL
		result[group] = snappedf(clampf(factor, MIN_FACTOR, MAX_FACTOR), 0.01)
	return result


## The group that moves most tomorrow: {group, up} or {} when nothing moves much.
func get_hint() -> Dictionary:
	var best: String = ""
	var best_step: float = 0.0
	for group: String in GROUPS:
		var step: float = float(tomorrow.get(group, 1.0)) - float(today.get(group, 1.0))
		if absf(step) > absf(best_step):
			best_step = step
			best = group
	if best.is_empty() or absf(best_step) < HINT_STEP:
		return {}
	return {"group": best, "up": best_step > 0.0}


func get_save_state() -> Dictionary:
	return {"today": today.duplicate(), "tomorrow": tomorrow.duplicate(), "yesterday": yesterday.duplicate(),
		"bonus": bonus.duplicate(), "category_bonus": category_bonus.duplicate(), "history": history.duplicate(true)}


func apply_save_state(state: Dictionary) -> void:
	today = _clean(state.get("today", {}), 1.0)
	tomorrow = _clean(state.get("tomorrow", {}), 1.0) if state.has("tomorrow") else _walk(today)
	yesterday = _clean(state.get("yesterday", {}), 1.0)
	bonus = {}
	var saved: Variant = state.get("bonus", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for group: Variant in saved:
			if str(group) in GROUPS:
				bonus[str(group)] = clampf(float(saved[group]), 1.0, 2.0)
	history = {}
	var saved_history: Variant = state.get("history", {})
	for group: String in GROUPS:
		var days: Array = []
		if typeof(saved_history) == TYPE_DICTIONARY and typeof(saved_history.get(group)) == TYPE_ARRAY:
			for value: Variant in saved_history[group]:
				if typeof(value) in [TYPE_FLOAT, TYPE_INT]:
					days.append(clampf(float(value), MIN_FACTOR, MAX_FACTOR))
		if days.is_empty():
			days.append(float(today[group]))
		while days.size() > HISTORY_DAYS:
			days.pop_front()
		history[group] = days
	category_bonus = {}
	var saved_categories: Variant = state.get("category_bonus", {})
	if typeof(saved_categories) == TYPE_DICTIONARY:
		for category: Variant in saved_categories:
			category_bonus[str(category)] = clampf(float(saved_categories[category]), 1.0, 2.0)


static func _clean(saved: Variant, fallback: float) -> Dictionary:
	var result: Dictionary = {}
	for group: String in GROUPS:
		var value: float = fallback
		if typeof(saved) == TYPE_DICTIONARY and saved.has(group):
			value = float(saved[group])
		result[group] = clampf(value, MIN_FACTOR, MAX_FACTOR)
	return result
