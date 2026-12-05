class_name Outposts
extends RefCounted
## Outposts in the valley (docs/outposts.md, Phase 6 T2): small sites the
## player buys on Walt's map, each with a clear job and three levels. A
## caretaker runs it; it earns a little every evening (sold on the spot, net,
## never a loss) and gathers a stock of good parts that a trip to its place
## brings home. From level 3 the caretaker drives the stock over every other
## morning. This is the bookkeeping; the scene pays, delivers and draws.

## id -> {place, name_key, keeper_key, business_level, price,
## levels [{income, per_day, capacity, upgrade, delivers}], cargo [[item, weight]]}
## `upgrade` is the price to reach that level (level 1 costs `price`).
const OUTPOSTS: Dictionary = {
	"collection": {"place": "town", "name_key": "outpost.collection", "keeper_key": "outpost.collection.keeper",
		"business_level": 2, "price": 800,
		"levels": [{"income": 40, "per_day": 3, "capacity": 12, "upgrade": 800, "delivers": false},
			{"income": 80, "per_day": 4, "capacity": 16, "upgrade": 600, "delivers": false},
			{"income": 130, "per_day": 6, "capacity": 24, "upgrade": 1200, "delivers": true}],
		"cargo": [["device_broken_radio", 3], ["device_broken_toaster", 2], ["scrap_wire_coil", 3],
			["scrap_copper_pipe", 2], ["find_brass_figurine", 1]]},
	"workshop": {"place": "industry", "name_key": "outpost.workshop", "keeper_key": "outpost.workshop.keeper",
		"business_level": 3, "price": 1200,
		"levels": [{"income": 60, "per_day": 2, "capacity": 10, "upgrade": 1200, "delivers": false},
			{"income": 110, "per_day": 3, "capacity": 14, "upgrade": 900, "delivers": false},
			{"income": 170, "per_day": 4, "capacity": 20, "upgrade": 1600, "delivers": true}],
		"cargo": [["mat_electronic_parts", 4], ["mat_copper_wire", 3], ["mat_bright_copper", 2]]},
	"pit": {"place": "quarry", "name_key": "outpost.pit", "keeper_key": "outpost.pit.keeper",
		"business_level": 4, "price": 1800,
		"levels": [{"income": 80, "per_day": 2, "capacity": 8, "upgrade": 1800, "delivers": false},
			{"income": 140, "per_day": 3, "capacity": 12, "upgrade": 1300, "delivers": false},
			{"income": 220, "per_day": 4, "capacity": 16, "upgrade": 2200, "delivers": true}],
		"cargo": [["bulk_metal_beam", 3], ["mat_shredded_steel", 3], ["sealed_crate", 1]]},
}
const MAX_LEVEL := 3
## Map overlay pieces are named after the place (assets/ui/map/overlays/).
const OVERLAY_PREFIX := "outpost_"

## id -> level (missing = not bought)
var levels: Dictionary = {}
## id -> Array of item ids waiting to be picked up
var stock: Dictionary = {}
## id -> credits earned so far (statistics)
var earned: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## The outpost at a place on the map ("" if there is none).
static func at_place(place: String) -> String:
	for id: String in OUTPOSTS:
		if str(OUTPOSTS[id]["place"]) == place:
			return id
	return ""


static func get_name_key(id: String) -> String:
	return str(OUTPOSTS.get(id, {}).get("name_key", ""))


func is_owned(id: String) -> bool:
	return get_level(id) > 0


func get_level(id: String) -> int:
	return int(levels.get(id, 0))


func owned_count() -> int:
	return levels.size()


## The numbers of the current level ({} if not bought).
func get_stats(id: String) -> Dictionary:
	var level: int = get_level(id)
	if level <= 0 or not OUTPOSTS.has(id):
		return {}
	return OUTPOSTS[id]["levels"][level - 1]


## The numbers of the next level ({} at the top).
func get_next_stats(id: String) -> Dictionary:
	var level: int = get_level(id)
	if not OUTPOSTS.has(id) or level >= MAX_LEVEL:
		return {}
	return OUTPOSTS[id]["levels"][level]


## Price of buying (level 0) or the next upgrade; 0 at the top.
func next_price(id: String) -> int:
	var next: Dictionary = get_next_stats(id)
	return int(next.get("upgrade", 0))


func get_stock(id: String) -> Array:
	return stock.get(id, [])


## Why the next step (buy or upgrade) can not happen ("" = it can).
func check_next(id: String, business_level: int, place_known: bool) -> String:
	if not OUTPOSTS.has(id):
		return "ui.outpost.none"
	if get_level(id) >= MAX_LEVEL:
		return "ui.outpost.max"
	if business_level < int(OUTPOSTS[id]["business_level"]):
		return "ui.outpost.needs_level"
	if not place_known:
		return "ui.region.unknown_place"
	return ""


## Buys or upgrades (the scene has paid already).
func advance(id: String) -> bool:
	if not OUTPOSTS.has(id) or get_level(id) >= MAX_LEVEL:
		return false
	levels[id] = get_level(id) + 1
	if not stock.has(id):
		stock[id] = []
	return true


## The morning: every outpost gathers parts up to its capacity. Returns
## id -> number of new parts.
func morning() -> Dictionary:
	var gathered: Dictionary = {}
	for id: String in levels:
		var stats: Dictionary = get_stats(id)
		var pile: Array = stock.get(id, [])
		var room: int = int(stats["capacity"]) - pile.size()
		var count: int = mini(int(stats["per_day"]), maxi(room, 0))
		for _index: int in count:
			pile.append(_roll(id))
		stock[id] = pile
		gathered[id] = count
	return gathered


## The evening: id -> credits earned on the spot today.
func evening() -> Dictionary:
	var income: Dictionary = {}
	for id: String in levels:
		var amount: int = int(get_stats(id)["income"])
		income[id] = amount
		earned[id] = int(earned.get(id, 0)) + amount
	return income


## Takes the stock of the outposts at `place` (a trip arrived there).
func collect(place: String) -> PackedStringArray:
	var items: PackedStringArray = []
	var id: String = at_place(place)
	if id.is_empty() or not is_owned(id):
		return items
	for item_id: Variant in stock.get(id, []):
		items.append(str(item_id))
	stock[id] = []
	return items


## Outposts whose caretaker brings the stock over this morning (level 3,
## every other day, only with something to bring).
func deliveries_due(day: int) -> PackedStringArray:
	var due: PackedStringArray = []
	if day % 2 != 0:
		return due
	for id: String in levels:
		if bool(get_stats(id).get("delivers", false)) and not get_stock(id).is_empty():
			due.append(id)
	return due


## Overlay pieces for the map, one per bought outpost.
func overlay_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for id: String in levels:
		names.append("%s%s_%d" % [OVERLAY_PREFIX, OUTPOSTS[id]["place"], get_level(id)])
	return names


func _roll(id: String) -> String:
	var table: Array = OUTPOSTS[id]["cargo"]
	var total: int = 0
	for entry: Array in table:
		total += int(entry[1])
	var pick: int = _rng.randi_range(1, total)
	for entry: Array in table:
		pick -= int(entry[1])
		if pick <= 0:
			return str(entry[0])
	return str(table[0][0])


func get_save_state() -> Dictionary:
	return {"levels": levels.duplicate(), "stock": stock.duplicate(true), "earned": earned.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	levels = {}
	stock = {}
	earned = {}
	var saved_levels: Variant = state.get("levels", {})
	if typeof(saved_levels) == TYPE_DICTIONARY:
		for id: Variant in saved_levels:
			if OUTPOSTS.has(str(id)):
				var level: int = clampi(int(saved_levels[id]), 0, MAX_LEVEL)
				if level > 0:
					levels[str(id)] = level
	var saved_stock: Variant = state.get("stock", {})
	if typeof(saved_stock) == TYPE_DICTIONARY:
		for id: Variant in saved_stock:
			if not levels.has(str(id)) or typeof(saved_stock[id]) != TYPE_ARRAY:
				continue
			var pile: Array = []
			for item_id: Variant in saved_stock[id]:
				pile.append(str(item_id))
			stock[str(id)] = pile.slice(0, int(get_stats(str(id))["capacity"]))
	for id: String in levels:
		if not stock.has(id):
			stock[id] = []
	var saved_earned: Variant = state.get("earned", {})
	if typeof(saved_earned) == TYPE_DICTIONARY:
		for id: Variant in saved_earned:
			if OUTPOSTS.has(str(id)):
				earned[str(id)] = maxi(0, int(saved_earned[id]))
