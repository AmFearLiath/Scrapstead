class_name ScrapIntake
extends Node3D
## The scrap intake with its scale (docs/scrap-intake.md). Now and then a
## seller puts a load on the scale and names a price; the player buys, haggles
## once or declines. Bought goods go to the drop-off pallet, where the workers
## and the processing chain take over. Counts play time only.

signal offer_arrived(offer: Dictionary)
signal offer_left(offer: Dictionary)
signal offer_bought(offer: Dictionary)

@export var table: IntakeTable
@export var item_catalog: ItemCatalog
## Material groups for the "pressed" estimate.
@export var press_profile: PressProfile
@export var goods: Node3D
@export var offer_sign: Node3D

var rng := RandomNumberGenerator.new()
## Callable() -> int: the current business level (set by the scene); more
## sellers, more often, as the business grows.
var level_provider: Callable

var _wallet: Wallet
var _deliveries: ScrapDeliveries
var _timer: float = 0.0
var _counter: int = 0
## {"seller", "note", "items": Array[String], "price", "value", "haggled", "remaining"} or empty.
var _offer: Dictionary = {}
var _installed: bool = false
## Keeps two intakes from getting the very same sellers.
var _salt: String = ""


func _ready() -> void:
	if table != null:
		_timer = table.first_delay_seconds
	_update_visuals()


func setup(wallet: Wallet, deliveries: ScrapDeliveries, uid: String = "") -> void:
	_wallet = wallet
	_deliveries = deliveries
	_installed = true
	if not uid.is_empty():
		_salt = uid + "-"
		for node: Node in find_children("*", "Interactable", true, false):
			(node as Interactable).object_id += "_" + uid


func is_installed() -> bool:
	return _installed and table != null


func has_offer() -> bool:
	return not _offer.is_empty()


func get_offer() -> Dictionary:
	return _offer.duplicate(true)


func get_level() -> int:
	return int(level_provider.call()) if level_provider.is_valid() else 0


func get_seconds_until_next() -> float:
	return maxf(_timer, 0.0)


func _process(delta: float) -> void:
	if not is_installed():
		return
	if has_offer():
		_offer["remaining"] = float(_offer["remaining"]) - delta
		if float(_offer["remaining"]) <= 0.0:
			var left: Dictionary = _offer
			_clear_offer()
			offer_left.emit(left)
		return
	_timer -= delta
	if _timer <= 0.0:
		make_offer()


## A seller arrives now (also used by tests and the screenshot tour).
## Seller id -> factor on the price (neighbours who know you well, docs/neighbors.md).
var price_factor: Callable


func make_offer(seller_id: String = "") -> Dictionary:
	if table == null or table.sellers.is_empty():
		return {}
	_counter += 1
	rng.seed = hash("intake-%s%d" % [_salt, _counter])
	var pool_sellers: Array[Dictionary] = table.get_sellers_for(get_level())
	if pool_sellers.is_empty():
		pool_sellers = table.sellers
	var seller: Dictionary = table.get_seller(seller_id) if not seller_id.is_empty() \
		else pool_sellers[rng.randi_range(0, pool_sellers.size() - 1)]
	var pool: PackedStringArray = seller["items"]
	var items: Array = []
	for index: int in rng.randi_range(int(seller["min"]), int(seller["max"])):
		items.append(pool[rng.randi_range(0, pool.size() - 1)])
	items.sort()
	var value: int = _direct_value(items)
	var share: float = rng.randf_range(float(seller["price_min"]), float(seller["price_max"]))
	if price_factor.is_valid():
		share *= float(price_factor.call(str(seller["id"])))
	var notes: Array = seller["notes"]
	_offer = {"seller": str(seller["id"]), "name": str(seller["name"]),
		"note": str(notes[rng.randi_range(0, notes.size() - 1)]), "items": items, "value": value,
		"price": maxi(int(round(value * share)), 1), "haggled": false, "remaining": table.wait_seconds}
	_update_visuals()
	offer_arrived.emit(get_offer())
	return get_offer()


## [{"item": ItemDefinition, "count": int}] in a stable order.
func get_offer_lines() -> Array:
	var counts: Dictionary = {}
	for item_id: String in _offer.get("items", []):
		counts[item_id] = int(counts.get(item_id, 0)) + 1
	var lines: Array = []
	for item_id: String in counts:
		lines.append({"item": item_catalog.get_definition(item_id), "count": counts[item_id]})
	return lines


func get_direct_value() -> int:
	return int(_offer.get("value", 0))


## Rough value as bales (share of the bale price per piece); devices and
## crates count at their direct value.
func get_pressed_value() -> int:
	var total: float = 0.0
	for item_id: String in _offer.get("items", []):
		total += _pressed_piece_value(item_id)
	return int(round(total))


## {"success", "message_key", "message_args"}
func accept() -> Dictionary:
	if not has_offer():
		return Interactable.make_result(false, "ui.intake.no_offer")
	var items: Array = _offer["items"]
	if _deliveries == null or _deliveries.get_free_slot_count() < items.size():
		return Interactable.make_result(false, "ui.intake.pallet_full", {"count": items.size()})
	var price: int = int(_offer["price"])
	if _wallet == null or not _wallet.can_afford(price):
		return Interactable.make_result(false, "ui.intake.too_expensive", {"price": price})
	if _wallet.debit(price, _wallet.next_transaction_id("intake"), "ui.ledger.intake") != Wallet.Result.OK:
		return Interactable.make_result(false, "ui.intake.too_expensive", {"price": price})
	var bought: Dictionary = _offer
	_deliveries.deliver_items(PackedStringArray(items), {"sender": bought["name"], "note": bought["note"],
		"bought": true})
	_clear_offer()
	offer_bought.emit(bought)
	return Interactable.make_result(true, "ui.intake.bought", {"count": items.size(), "price": price})


## One try per offer. `roll` in [0, 1) for tests; random otherwise.
func haggle(roll: float = -1.0) -> Dictionary:
	if not has_offer():
		return Interactable.make_result(false, "ui.intake.no_offer")
	if bool(_offer["haggled"]):
		return Interactable.make_result(false, "ui.intake.haggle_done")
	_offer["haggled"] = true
	if roll < 0.0:
		roll = randf()
	if roll < get_haggle_chance():
		_offer["price"] = maxi(int(round(int(_offer["price"]) * (1.0 - table.haggle_discount))), 1)
		return Interactable.make_result(true, "ui.intake.haggle_ok", {"price": _offer["price"]})
	return Interactable.make_result(false, "ui.intake.haggle_fail", {"price": _offer["price"]})


## Greedy sellers give in more easily.
func get_haggle_chance() -> float:
	var value: int = maxi(get_direct_value(), 1)
	var share: float = float(_offer.get("price", 0)) / float(value)
	return clampf(table.haggle_base_chance + (share - 0.55) * 1.2, 0.2, 0.85)


## The player sends the seller away (no offer_left: that is for timeouts).
func decline() -> void:
	if not has_offer():
		return
	_clear_offer()


func get_placed_state() -> Dictionary:
	var state: Dictionary = {"timer": snappedf(_timer, 0.01), "counter": _counter}
	if has_offer():
		var offer: Dictionary = _offer.duplicate(true)
		offer["remaining"] = snappedf(float(offer["remaining"]), 0.01)
		state["offer"] = offer
	return state


func apply_placed_state(state: Dictionary) -> void:
	_timer = maxf(float(state.get("timer", _timer)), 0.0)
	_counter = maxi(int(state.get("counter", 0)), 0)
	_offer = {}
	var offer: Variant = state.get("offer")
	if typeof(offer) == TYPE_DICTIONARY and _is_valid_offer(offer):
		_offer = (offer as Dictionary).duplicate(true)
	_update_visuals()


func _is_valid_offer(offer: Dictionary) -> bool:
	if typeof(offer.get("items")) != TYPE_ARRAY or (offer["items"] as Array).is_empty():
		return false
	for item_id: Variant in offer["items"]:
		if item_catalog == null or item_catalog.get_definition(str(item_id)) == null:
			return false
	return int(offer.get("price", 0)) > 0 and not str(offer.get("name", "")).is_empty()


func _clear_offer() -> void:
	_offer = {}
	if table != null:
		_timer = table.get_interval(get_level())
	_update_visuals()


func _update_visuals() -> void:
	if goods != null:
		goods.visible = has_offer()
	if offer_sign != null:
		offer_sign.visible = has_offer()


func _direct_value(items: Array) -> int:
	var total: int = 0
	for item_id: String in items:
		var definition: ItemDefinition = item_catalog.get_definition(item_id)
		total += definition.sell_value if definition != null else 0
	return total


func _pressed_piece_value(item_id: String) -> float:
	if press_profile != null:
		for group: MaterialGroup in press_profile.groups:
			if group.items.has(item_id):
				var bale: ItemDefinition = item_catalog.get_definition(group.bale_item)
				return float(bale.sell_value) / float(group.pieces_per_bale)
	var definition: ItemDefinition = item_catalog.get_definition(item_id)
	return float(definition.sell_value) if definition != null else 0.0
