class_name RailSiding
extends RefCounted
## The yard's own rail siding (docs/region.md, Etappe 3): bought like Krull's
## land once the station forecourt is done and the yard is at level 4. Every
## second morning a freight wagon stands at the ramp behind the north fence.
## It brings a big load of scrap and leaves at 18:00 with the bales on the
## ramp: rail freight orders first, the rest at a wholesale price.
## This is the bookkeeping; the scene builds track, ramp and wagon.

const WARE := "rail_siding"
## Set by the scene once the station project is done and the yard has level 4;
## the siding's ware in the catalogue needs it.
const OFFER_FLAG := "rail_siding_offered"
const NEEDS_PROJECT := "railway"
const NEEDS_LEVEL_FLAG := "business_level_4"
## The wagon leaves at 18:00 (game minutes after midnight).
const LEAVE_MINUTE := 18.0 * 60.0
## Price factor for bales that no rail order takes.
const PRICE_FACTOR := 1.25
## Bales the ramp (and the wagon) take.
const CAPACITY := 16
## What the wagon brings: [item id, weight]; count [min, max].
const CARGO: Array = [["bulk_metal_beam", 3], ["scrap_copper_pipe", 3], ["scrap_rusted_bolt", 4],
	["scrap_wire_coil", 3], ["scrap_alu_rim", 2], ["car_battery", 1], ["sealed_crate", 1]]
const CARGO_COUNT: Array = [10, 13]
## Orders only the wagon fulfils (the company truck leaves them alone).
const ORDER_UNLOCK := "owns:rail_siding"

## Day the siding was bought (0 = not yet).
var start_day: int = 0
var wagon_here: bool = false
## Day the wagon came last (0 = never).
var wagon_day: int = 0
var wagons: int = 0
var bales_sent: int = 0
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## Whether the siding may be offered: station project done and level 4.
static func may_offer(has_flag: Callable) -> bool:
	return bool(has_flag.call(RegionProjects.get_flag(NEEDS_PROJECT))) and bool(has_flag.call(NEEDS_LEVEL_FLAG))


static func is_rail_order(definition: OrderDefinition) -> bool:
	return definition != null and definition.unlock_conditions.has(ORDER_UNLOCK)


func is_built() -> bool:
	return start_day > 0


## The siding was bought today: the first wagon comes tomorrow morning.
func build(day: int) -> void:
	if start_day == 0:
		start_day = maxi(day, 1)


## Whether a wagon comes this morning: the day after building, then every second day.
func is_wagon_day(day: int) -> bool:
	return is_built() and day > start_day and (day - start_day - 1) % 2 == 0


## The next day a wagon comes (from `day` on).
func get_next_wagon_day(day: int) -> int:
	if not is_built():
		return 0
	var next: int = maxi(day, start_day + 1)
	while not is_wagon_day(next):
		next += 1
	return next


## Morning: the wagon arrives if it is its day; returns its load ([] if none).
func arrive(day: int) -> Array:
	if not is_wagon_day(day) or wagon_day == day:
		return []
	wagon_here = true
	wagon_day = day
	wagons += 1
	return roll_cargo()


## Whether the wagon should leave now (18:00, or a day passed while it stood).
func should_leave(day: int, minute: float) -> bool:
	return wagon_here and (day != wagon_day or minute >= LEAVE_MINUTE)


## The wagon leaves with these bales: rail freight orders first, the rest is
## sold (the cabinet's rail collection raises the price). Returns
## {bales, orders, order_credits, sold, sale}.
func depart(bales: Array, orders: YardOrders, wallet: Wallet, catalog: ItemCatalog,
		price_factor: float = PRICE_FACTOR) -> Dictionary:
	wagon_here = false
	var rest: Array = bales.duplicate()
	var result: Dictionary = {"bales": bales.size(), "orders": [], "order_credits": 0, "sold": 0, "sale": 0}
	if orders != null and not rest.is_empty():
		var delivered: Dictionary = orders.deliver_freight(rest, wallet, true)
		rest = delivered["remaining"]
		result["orders"] = delivered["completed"]
		result["order_credits"] = delivered["credits"]
	var sale: int = 0
	for item_id: Variant in rest:
		var definition: ItemDefinition = catalog.get_definition(str(item_id)) if catalog != null else null
		if definition != null:
			sale += roundi(MarketPrices.price_of(definition) * price_factor)
	if wallet != null and sale > 0:
		wallet.credit(sale, wallet.next_transaction_id("rail"), "ui.ledger.rail_sale")
	result["sold"] = rest.size()
	result["sale"] = sale
	bales_sent += bales.size()
	return result


func roll_cargo() -> Array:
	var total: int = 0
	for entry: Array in CARGO:
		total += int(entry[1])
	var cargo: Array = []
	for _index: int in _rng.randi_range(int(CARGO_COUNT[0]), int(CARGO_COUNT[1])):
		var pick: int = _rng.randi_range(1, total)
		for entry: Array in CARGO:
			pick -= int(entry[1])
			if pick <= 0:
				cargo.append(str(entry[0]))
				break
	return cargo


func get_save_state() -> Dictionary:
	return {"start_day": start_day, "wagon_here": wagon_here, "wagon_day": wagon_day, "wagons": wagons,
		"bales_sent": bales_sent}


func apply_save_state(state: Dictionary) -> void:
	start_day = maxi(0, int(state.get("start_day", 0)))
	wagon_day = maxi(0, int(state.get("wagon_day", 0)))
	wagon_here = bool(state.get("wagon_here", false)) and start_day > 0 and wagon_day > 0
	wagons = maxi(0, int(state.get("wagons", 0)))
	bales_sent = maxi(0, int(state.get("bales_sent", 0)))
