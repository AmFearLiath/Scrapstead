class_name WeekEvents
extends RefCounted
## The yard's week (docs/day-rhythm.md, Etappe 2): at most one event a day,
## announced in the morning and always a chance, never a duty.
##   mon  bulky    bulky-waste day: a free pile of junk at the gate
##   wed  flea     flea market: old devices and collectibles fetch 50 % more
##   fri  trader   the travelling trader parks at the gate with three offers
##   else storm    now and then a (friendly) thunderstorm; the wind blows a
##                 few pieces of scrap into the yard. Nothing breaks.
## Day 1 of a new game stays quiet.

const BY_WEEKDAY: Dictionary = {"mon": "bulky", "wed": "flea", "fri": "trader"}
const STORM_CHANCE := 0.22
const FLEA_BONUS := 1.5
const FLEA_CATEGORIES: PackedStringArray = ["device", "collectible"]
const BULKY_PILE: PackedStringArray = ["scrap_wood_offcut", "scrap_wood_offcut", "scrap_empty_can",
	"device_broken_toaster", "scrap_alu_rim", "scrap_copper_pipe", "scrap_wire_coil", "device_broken_radio",
	"scrap_rusted_bolt", "sealed_crate"]
const BULKY_PIECES := 7
const STORM_PIECES: PackedStringArray = ["scrap_empty_can", "scrap_wood_offcut", "scrap_rusted_bolt",
	"scrap_wire_coil", "scrap_alu_rim"]
const STORM_WIND_PIECES := 4
## Storm: starts between 10:00 and 17:00, lasts 90 game minutes.
const STORM_MINUTES := 90.0
## What the trader may bring: item -> share of the catalogue value he asks.
const TRADER_STOCK: Dictionary = {"find_brass_figurine": 0.7, "sealed_crate": 1.5, "car_battery": 0.7,
	"device_broken_radio": 0.65, "mat_bright_copper": 0.7, "mat_electronic_parts": 0.75}
const TRADER_OFFERS := 3

var today: String = ""
## Trader: [{id, item_id, price, sold}].
var offers: Array = []
var storm_start: float = -1.0
var bulky_done: bool = false
var storm_done: bool = false
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## Plans a new day; returns the event ("" = none).
func plan_day(weekday: String, day: int) -> String:
	today = ""
	offers = []
	storm_start = -1.0
	bulky_done = false
	storm_done = false
	if day <= 1:
		return today
	today = str(BY_WEEKDAY.get(weekday, ""))
	if today.is_empty() and _rng.randf() < STORM_CHANCE:
		today = "storm"
		storm_start = _rng.randf_range(10.0, 17.0) * 60.0
	if today == "trader":
		_stock_trader()
	return today


## Forces an event (tests, the debug overlay).
func force(event: String) -> void:
	plan_day("", 2)
	today = event
	if event == "storm":
		storm_start = 12.0 * 60.0
	elif event == "trader":
		_stock_trader()


func _stock_trader() -> void:
	var ids: Array = TRADER_STOCK.keys()
	for index: int in range(ids.size() - 1, 0, -1):
		var other: int = _rng.randi_range(0, index)
		var swap: Variant = ids[index]
		ids[index] = ids[other]
		ids[other] = swap
	for index: int in mini(TRADER_OFFERS, ids.size()):
		offers.append({"id": "offer_%d" % index, "item_id": str(ids[index]), "price": 0, "sold": false})


## The trader brings a rare find for Walt's cabinet as an extra ware (docs/curiosities.md).
func add_curiosity_offer(item_id: String) -> void:
	if today != "trader" or item_id.is_empty():
		return
	for offer: Dictionary in offers:
		if str(offer["item_id"]) == item_id:
			return
	offers.append({"id": "offer_%d" % offers.size(), "item_id": item_id, "price": 0, "sold": false})


## Sets the prices from the catalogue (called by the scene, which has it).
func price_offers(catalog: ItemCatalog) -> void:
	for offer: Dictionary in offers:
		var definition: ItemDefinition = catalog.get_definition(str(offer["item_id"])) if catalog != null else null
		var base: int = definition.sell_value if definition != null else 10
		var factor: float = Curiosities.TRADER_FACTOR if Curiosities.is_curiosity(str(offer["item_id"])) \
			else float(TRADER_STOCK.get(str(offer["item_id"]), 1.0))
		offer["price"] = maxi(1, roundi(base * factor))


func get_offer(offer_id: String) -> Dictionary:
	for offer: Dictionary in offers:
		if str(offer["id"]) == offer_id:
			return offer
	return {}


func has_trader() -> bool:
	return today == "trader"


func is_storming(minute: float) -> bool:
	return today == "storm" and storm_start >= 0.0 and minute >= storm_start and minute < storm_start + STORM_MINUTES


## Pieces of the bulky pile (random pick, reproducible with the seed).
func roll_pile() -> PackedStringArray:
	var pile: PackedStringArray = []
	for index: int in BULKY_PIECES:
		pile.append(BULKY_PILE[_rng.randi_range(0, BULKY_PILE.size() - 1)])
	return pile


func roll_wind() -> PackedStringArray:
	var pieces: PackedStringArray = []
	for index: int in STORM_WIND_PIECES:
		pieces.append(STORM_PIECES[_rng.randi_range(0, STORM_PIECES.size() - 1)])
	return pieces


func randf_range(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


func get_save_state() -> Dictionary:
	return {"today": today, "offers": offers.duplicate(true), "storm_start": storm_start, "bulky_done": bulky_done,
		"storm_done": storm_done}


func apply_save_state(state: Dictionary) -> void:
	today = str(state.get("today", ""))
	if not today in ["", "bulky", "flea", "trader", "storm"]:
		today = ""
	offers = []
	var saved: Variant = state.get("offers", [])
	if typeof(saved) == TYPE_ARRAY:
		for entry: Variant in saved:
			if typeof(entry) == TYPE_DICTIONARY and (TRADER_STOCK.has(str(entry.get("item_id", ""))) \
					or Curiosities.is_curiosity(str(entry.get("item_id", "")))):
				offers.append({"id": str(entry.get("id", "")), "item_id": str(entry["item_id"]),
					"price": maxi(1, int(entry.get("price", 1))), "sold": bool(entry.get("sold", false))})
	storm_start = float(state.get("storm_start", -1.0))
	bulky_done = bool(state.get("bulky_done", false))
	storm_done = bool(state.get("storm_done", false))
