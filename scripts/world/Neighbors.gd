class_name Neighbors
extends RefCounted
## The neighbours (docs/neighbors.md): Benno from the garage, Mrs Pohl and
## Lotte (9) come by now and then, look around and chat. How well you know
## each of them grows quietly - there is no meter, only how they behave.
## This is the bookkeeping: acquaintance, the day's visits, save state.

## id -> {name_key, model, partner, after}: `partner` is whom they like to
## talk to on the yard (staff profile id, "scrappy" or "counter"), `after`
## the earliest hour they come (Lotte has school).
const PEOPLE: Dictionary = {
	"krull": {"name_key": "neighbor.krull", "model": "res://assets/models/benno_model.glb", "partner": "juri",
		"after": 9.0, "speed": 1.6},
	"pohl": {"name_key": "neighbor.pohl", "model": "res://assets/models/pohl_model.glb", "partner": "counter",
		"after": 9.0, "speed": 1.3},
	"lotte": {"name_key": "neighbor.lotte", "model": "res://assets/models/lotte_model.glb", "partner": "scrappy",
		"after": 13.5, "speed": 2.2},
}
## Acquaintance levels: stranger, known, familiar, friend.
const LEVEL_POINTS: Array[int] = [0, 3, 8, 15]
const LEVEL_KEYS: PackedStringArray = ["stranger", "known", "familiar", "friend"]
## Points for a chat (once per visit) and a finished order of theirs.
const CHAT_POINTS := 1
const ORDER_POINTS := 3
## Familiarity at work (Etappe 3), by level: tips on their orders, Mrs
## Pohl's price factor for her cellar finds at the intake.
const ORDER_TIP: Array[float] = [0.0, 0.0, 0.1, 0.2]
const POHL_PRICE: Array[float] = [1.0, 1.0, 0.85, 0.75]
## From this level their deliveries hold something extra and Lotte brings
## Scrappy presents.
const FAMILIAR := 2
## Yard events they talk about, and for how many days.
const NEWS: PackedStringArray = ["record", "walt_machine", "storm", "flea", "machine", "project"]
const NEWS_DAYS := 3
## Visits happen between these hours.
const LAST_HOUR := 17.5

## id -> int
var points: Dictionary = {}
## Today's visits: [{id, minute, done}].
var visits: Array = []
## id -> true once they had a chat with the player this visit.
var chatted: Dictionary = {}
## id -> number of visits so far.
var visit_count: Dictionary = {}
## Their stories in chapters (Etappe 2).
var stories := NeighborStories.new()
## Broken devices waiting in Benno's repair box (item ids).
var repairs: Array[String] = []
## Yard news: event -> day it happened; "id:event" -> true once they spoke of it.
var news: Dictionary = {}
var told_news: Dictionary = {}
## Day of Lotte's last present for Scrappy.
var gift_day: int = 0
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	for id: String in PEOPLE:
		points[id] = 0
		visit_count[id] = 0


static func get_name_key(id: String) -> String:
	return str(PEOPLE.get(id, {}).get("name_key", "neighbor.anonymous"))


func get_points(id: String) -> int:
	return int(points.get(id, 0))


## 0 stranger, 1 known, 2 familiar, 3 friend.
func get_level(id: String) -> int:
	var level: int = 0
	for index: int in LEVEL_POINTS.size():
		if get_points(id) >= LEVEL_POINTS[index]:
			level = index
	return level


func get_order_tip(id: String) -> float:
	return ORDER_TIP[get_level(id)] if PEOPLE.has(id) else 0.0


## Something happened on the yard; the neighbours will mention it.
func add_news(event: String, day: int) -> void:
	if not NEWS.has(event):
		return
	news[event] = day
	for id: String in PEOPLE:
		told_news.erase("%s:%s" % [id, event])


## The newest yard news `id` has not talked about yet ("" if none); marks it told.
func take_news(id: String, day: int) -> String:
	var best: String = ""
	for event: String in news:
		if day - int(news[event]) > NEWS_DAYS or told_news.has("%s:%s" % [id, event]):
			continue
		if best.is_empty() or int(news[event]) > int(news[best]):
			best = event
	if not best.is_empty():
		told_news["%s:%s" % [id, best]] = true
	return best


## Adds acquaintance; returns true when a new level is reached.
func add_points(id: String, amount: int) -> bool:
	if not PEOPLE.has(id) or amount <= 0:
		return false
	var before: int = get_level(id)
	points[id] = get_points(id) + amount
	return get_level(id) > before


## Neighbour id from an order's client key ("neighbor.krull" -> "krull").
static func id_from_client(client_key: String) -> String:
	var id: String = client_key.trim_prefix("neighbor.")
	return id if PEOPLE.has(id) else ""


## Plans the visits of a day: one or two neighbours, never the same twice,
## between their first hour and the late afternoon. `from_minute` skips times
## already passed (a game loaded at noon). Who has a chapter to tell or a
## thank-you to say usually comes first; `guests` come for sure (Lotte on
## flea market days).
func plan_day(day: int, from_minute: float = 0.0, guests: Array = []) -> Array:
	visits = []
	chatted = {}
	if day <= 1:
		return visits
	var ids: Array = PEOPLE.keys()
	_shuffle(ids)
	var eager: Array = []
	for id: String in ids:
		if stories.wants_visit(id, day, get_level(id)) and _rng.randf() < 0.75:
			eager.append(id)
	for id: String in eager + guests:
		if PEOPLE.has(id):
			ids.erase(id)
			ids.push_front(id)
	var count: int = 2 if _rng.randf() < 0.45 else 1
	count = maxi(count, mini(guests.size(), 2))
	var used_minutes: Array[float] = []
	for id: String in ids.slice(0, count):
		var start: float = float(PEOPLE[id]["after"]) * 60.0
		var minute: float = _rng.randf_range(start, LAST_HOUR * 60.0 - 60.0)
		for other: float in used_minutes:
			if absf(other - minute) < 90.0:
				minute = minf(other + 120.0, LAST_HOUR * 60.0 - 30.0)
		if minute < from_minute:
			continue
		used_minutes.append(minute)
		visits.append({"id": id, "minute": minute, "done": false})
	visits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["minute"]) < float(b["minute"]))
	return visits


## The next visit that is due at `minute`, {} if none.
func due_visit(minute: float) -> Dictionary:
	for visit: Dictionary in visits:
		if not bool(visit["done"]) and minute >= float(visit["minute"]):
			return visit
	return {}


## Adds a visit right now (tests, the debug overlay, story chapters).
func force_visit(id: String, minute: float) -> Dictionary:
	var visit: Dictionary = {"id": id, "minute": minute, "done": false}
	visits.insert(0, visit)
	return visit


func start_visit(visit: Dictionary) -> void:
	visit["done"] = true
	var id: String = str(visit["id"])
	visit_count[id] = int(visit_count.get(id, 0)) + 1
	chatted.erase(id)


## A chat with the player; counts once per visit. Returns true on a level up.
func chat(id: String) -> bool:
	if chatted.has(id):
		return false
	chatted[id] = true
	return add_points(id, CHAT_POINTS)


func _shuffle(values: Array) -> void:
	for index: int in range(values.size() - 1, 0, -1):
		var other: int = _rng.randi_range(0, index)
		var swap: Variant = values[index]
		values[index] = values[other]
		values[other] = swap


func randi_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


func get_save_state() -> Dictionary:
	return {"points": points.duplicate(), "visits": visits.duplicate(true), "visit_count": visit_count.duplicate(),
		"stories": stories.get_save_state(), "repairs": repairs.duplicate(),
		"news": news.duplicate(), "told_news": told_news.keys(), "gift_day": gift_day}


func apply_save_state(state: Dictionary) -> void:
	var saved_points: Variant = state.get("points", {})
	var saved_counts: Variant = state.get("visit_count", {})
	for id: String in PEOPLE:
		points[id] = maxi(0, int(saved_points.get(id, 0))) if typeof(saved_points) == TYPE_DICTIONARY else 0
		visit_count[id] = maxi(0, int(saved_counts.get(id, 0))) if typeof(saved_counts) == TYPE_DICTIONARY else 0
	visits = []
	var saved_visits: Variant = state.get("visits", [])
	if typeof(saved_visits) == TYPE_ARRAY:
		for entry: Variant in saved_visits:
			if typeof(entry) == TYPE_DICTIONARY and PEOPLE.has(str(entry.get("id", ""))):
				# A visit under way when saving is over after loading.
				visits.append({"id": str(entry["id"]), "minute": clampf(float(entry.get("minute", 0.0)), 0.0, 1440.0),
					"done": bool(entry.get("done", false))})
	chatted = {}
	var saved_stories: Variant = state.get("stories", {})
	stories.apply_save_state(saved_stories if typeof(saved_stories) == TYPE_DICTIONARY else {})
	repairs.clear()
	news = {}
	var saved_news: Variant = state.get("news", {})
	if typeof(saved_news) == TYPE_DICTIONARY:
		for event: Variant in saved_news:
			if NEWS.has(str(event)):
				news[str(event)] = int(saved_news[event])
	told_news = {}
	var saved_told: Variant = state.get("told_news", [])
	if typeof(saved_told) == TYPE_ARRAY:
		for key: Variant in saved_told:
			told_news[str(key)] = true
	gift_day = maxi(0, int(state.get("gift_day", 0)))
	var saved_repairs: Variant = state.get("repairs", [])
	if typeof(saved_repairs) == TYPE_ARRAY:
		for item_id: Variant in saved_repairs:
			if typeof(item_id) == TYPE_STRING and not str(item_id).is_empty():
				repairs.append(str(item_id))
