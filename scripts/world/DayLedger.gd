class_name DayLedger
extends RefCounted
## What happened today (docs/day-rhythm.md): income and spending from the
## wallet, grouped by reason, pieces sold and bales pressed. At 22:00 the
## scene turns it into the day report and starts the next day afresh.

var income: int = 0
var spent: int = 0
## Reason key (ui.ledger.*) -> credits earned today.
var sources: Dictionary = {}
var sold: int = 0
var bales: int = 0
## Best day so far (profit) and on which day.
var record_profit: int = 0
var record_day: int = 0
## The last report (shown again from the pause menu / tests).
var last_report: Dictionary = {}


func note_booking(delta: int, reason_key: String) -> void:
	if delta > 0:
		income += delta
		sources[reason_key] = int(sources.get(reason_key, 0)) + delta
	elif delta < 0:
		spent -= delta


func note_sold(count: int = 1) -> void:
	sold += maxi(count, 0)


func note_bale() -> void:
	bales += 1


func get_profit() -> int:
	return income - spent


## Closes the day: returns the report and starts counting afresh.
## Report: {day, income, spent, profit, sold, bales, best_source, best_amount, record, quiet}
func close_day(day: int) -> Dictionary:
	var best_source: String = ""
	var best_amount: int = 0
	for reason: String in sources:
		if int(sources[reason]) > best_amount:
			best_amount = int(sources[reason])
			best_source = reason
	var profit: int = get_profit()
	var record: bool = profit > record_profit and profit > 0 and record_day > 0
	if profit > record_profit:
		record_profit = profit
		record_day = day
	last_report = {"day": day, "income": income, "spent": spent, "profit": profit, "sold": sold, "bales": bales,
		"best_source": best_source, "best_amount": best_amount, "record": record,
		"quiet": income == 0 and spent == 0 and sold == 0 and bales == 0}
	income = 0
	spent = 0
	sources = {}
	sold = 0
	bales = 0
	return last_report.duplicate()


func get_save_state() -> Dictionary:
	return {"income": income, "spent": spent, "sources": sources.duplicate(), "sold": sold, "bales": bales,
		"record_profit": record_profit, "record_day": record_day, "last": last_report.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	income = maxi(int(state.get("income", 0)), 0)
	spent = maxi(int(state.get("spent", 0)), 0)
	sources = {}
	var saved: Variant = state.get("sources", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for reason: Variant in saved:
			sources[str(reason)] = maxi(int(saved[reason]), 0)
	sold = maxi(int(state.get("sold", 0)), 0)
	bales = maxi(int(state.get("bales", 0)), 0)
	record_profit = int(state.get("record_profit", 0))
	record_day = maxi(int(state.get("record_day", 0)), 0)
	var last: Variant = state.get("last", {})
	last_report = last if typeof(last) == TYPE_DICTIONARY else {}
