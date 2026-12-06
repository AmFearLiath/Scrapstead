class_name YardStats
extends RefCounted
## Walt's ledger book (docs/stats-and-awards.md, Phase 5 Etappe 2): the few
## numbers nobody else counts (spending, pieces sold, bales per material, play
## time, the best days, the biggest booking) and the awards. Everything else
## comes from the systems that already count it; the scene merges both into
## one snapshot (`get_stats()`), the awards are checked against it.

## Award id -> [stat key in the snapshot, threshold]. Order = order in the book.
const AWARDS: Dictionary = {
	"first_sale": ["sold", 1],
	"thousand": ["earned", 1000],
	"fifty_thousand": ["earned", 50000],
	"bales_100": ["bales", 100],
	"bales_1000": ["bales", 1000],
	"copper_50": ["bales_copper", 50],
	"dismantled_50": ["dismantled", 50],
	"searches_100": ["searches", 100],
	"orders_25": ["orders", 25],
	"orders_100": ["orders", 100],
	"lucky_day": ["best_profit", 2000],
	"full_crew": ["staff", 4],
	"walt_machine": ["walt_machine", 1],
	"memories": ["photos", 15],
	"neighbors": ["stories", 3],
	"trips_10": ["trips", 10],
	"projects": ["projects", 4],
	"wagons_10": ["wagons", 10],
	"collector": ["cabinet_sets", 1],
	"curator": ["cabinet_sets", 4],
	"scrappy_corner": ["corner", 7],
	"days_100": ["day", 100],
	"network": ["main_goal", 1],
	"master": ["master_gold", 1],
	"quarry_cleared": ["quarry_parts", 13],
	"weekly_4": ["weekly_done", 4],
}
## Bale item id -> stat key.
const BALE_KEYS: Dictionary = {"bale_steel": "bales_steel", "bale_copper": "bales_copper",
	"bale_wood": "bales_wood", "bale_aluminium": "bales_aluminium", "bale_car": "bales_car"}
## Records: key -> [value, day].
const RECORDS: PackedStringArray = ["best_profit", "best_income", "best_sold", "best_bales", "biggest_booking"]

signal award_earned(award_id: String)

var spent: int = 0
var sold: int = 0
var play_seconds: float = 0.0
## Bale stat key -> count.
var bales: Dictionary = {}
## Record key -> {"value": int, "day": int}.
var records: Dictionary = {}
## Award id -> day it was earned.
var awards: Dictionary = {}


func note_booking(delta: int, day: int) -> void:
	if delta < 0:
		spent -= delta
	elif delta > 0:
		_record("biggest_booking", delta, day)


func note_sold(count: int) -> void:
	sold += maxi(count, 0)


func note_bale(item_id: String) -> void:
	var key: String = str(BALE_KEYS.get(item_id, ""))
	if not key.is_empty():
		bales[key] = int(bales.get(key, 0)) + 1


func add_play_time(seconds: float) -> void:
	play_seconds += maxf(seconds, 0.0)


## The day report from the ledger (DayLedger.close_day) feeds the records.
func close_day(report: Dictionary) -> void:
	var day: int = int(report.get("day", 0))
	_record("best_profit", int(report.get("profit", 0)), day)
	_record("best_income", int(report.get("income", 0)), day)
	_record("best_sold", int(report.get("sold", 0)), day)
	_record("best_bales", int(report.get("bales", 0)), day)


func _record(key: String, value: int, day: int) -> void:
	if value <= 0:
		return
	var entry: Dictionary = records.get(key, {})
	if value > int(entry.get("value", 0)):
		records[key] = {"value": value, "day": day}


func get_record(key: String) -> int:
	return int((records.get(key, {}) as Dictionary).get("value", 0))


func get_record_day(key: String) -> int:
	return int((records.get(key, {}) as Dictionary).get("day", 0))


## Adds this model's own numbers to a snapshot.
func fill(snapshot: Dictionary) -> void:
	snapshot["spent"] = spent
	snapshot["sold"] = sold
	snapshot["play_minutes"] = int(play_seconds / 60.0)
	for key: String in BALE_KEYS.values():
		snapshot[key] = int(bales.get(key, 0))
	for key: String in RECORDS:
		snapshot[key] = get_record(key)


## Awards the snapshot now earns; returns the new ones.
func check_awards(snapshot: Dictionary, day: int) -> PackedStringArray:
	var earned: PackedStringArray = []
	for award_id: String in AWARDS:
		if awards.has(award_id):
			continue
		var rule: Array = AWARDS[award_id]
		if int(snapshot.get(str(rule[0]), 0)) >= int(rule[1]):
			awards[award_id] = day
			earned.append(award_id)
			award_earned.emit(award_id)
	return earned


func has_award(award_id: String) -> bool:
	return awards.has(award_id)


func get_save_state() -> Dictionary:
	return {"spent": spent, "sold": sold, "play_seconds": play_seconds, "bales": bales.duplicate(),
		"records": records.duplicate(true), "awards": awards.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	spent = maxi(0, int(state.get("spent", 0)))
	sold = maxi(0, int(state.get("sold", 0)))
	play_seconds = maxf(0.0, float(state.get("play_seconds", 0.0)))
	bales = {}
	var saved_bales: Variant = state.get("bales", {})
	if typeof(saved_bales) == TYPE_DICTIONARY:
		for key: Variant in saved_bales:
			if BALE_KEYS.values().has(str(key)):
				bales[str(key)] = maxi(0, int(saved_bales[key]))
	records = {}
	var saved_records: Variant = state.get("records", {})
	if typeof(saved_records) == TYPE_DICTIONARY:
		for key: Variant in saved_records:
			var entry: Variant = saved_records[key]
			if RECORDS.has(str(key)) and typeof(entry) == TYPE_DICTIONARY:
				records[str(key)] = {"value": maxi(0, int(entry.get("value", 0))), "day": maxi(0, int(entry.get("day", 0)))}
	awards = {}
	var saved_awards: Variant = state.get("awards", {})
	if typeof(saved_awards) == TYPE_DICTIONARY:
		for award_id: Variant in saved_awards:
			if AWARDS.has(str(award_id)):
				awards[str(award_id)] = maxi(0, int(saved_awards[award_id]))
