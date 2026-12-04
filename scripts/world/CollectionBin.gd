class_name CollectionBin
extends Node3D
## The collection bin (docs/collection-bin.md): a roll-off skip near the work.
## Player and workers throw loose pieces in instead of walking to the counter;
## every few minutes scrap dealer Becker collects it and pays the bulk price
## (sell value plus a bonus). Bales do not go in - they go to the counter or
## the loading dock. Pieces in the bin are gone from the world; the bin keeps
## their kinds.

signal contents_changed
## Becker emptied it: total paid, pieces, wages taken for the workers' pieces.
signal collected(total: int, count: int, wages: int)

## Pieces it holds.
@export var capacity: int = 24
## Bonus on the sell value when Becker collects (0.15 = +15 %).
@export var bulk_bonus: float = 0.15
## Seconds between Becker's rounds; he only comes for at least `min_pieces`.
@export var round_seconds: float = 240.0
@export var min_pieces: int = 6
## When full he comes within this many seconds.
@export var full_seconds: float = 30.0
@export var item_catalog: ItemCatalog
## Pile inside that grows with the fill level (optional).
@export var fill_node: Node3D

var _wallet: Wallet
var _items: PackedStringArray = []
## Wages owed for pieces the workers threw in (paid out of Becker's money).
var _wages_owed: int = 0
var _timer: float = 0.0


func _ready() -> void:
	if fill_node == null:
		fill_node = get_node_or_null("Model/Fill") as Node3D
	_update_fill()


func setup(wallet: Wallet) -> void:
	_wallet = wallet
	if _timer <= 0.0:
		_timer = round_seconds
	_update_fill()


func get_count() -> int:
	return _items.size()


func get_free_space() -> int:
	return maxi(capacity - _items.size(), 0)


func get_value() -> int:
	var total: int = 0
	for item_id: String in _items:
		var definition: ItemDefinition = item_catalog.get_definition(item_id) if item_catalog != null else null
		if definition != null:
			total += MarketPrices.price_of(definition)
	return total


## What Becker will pay right now (before wages).
func get_payout() -> int:
	return int(round(get_value() * (1.0 + bulk_bonus)))


func get_seconds_until_pickup() -> float:
	return maxf(_timer, 0.0)


## Whether this kind of piece may go in (no bales, nothing unknown).
func accepts(item: ScrapItem) -> bool:
	return item != null and item.definition != null and not item.definition.id.begins_with("bale_") \
		and item.definition.sell_value > 0


## Throws pieces in; returns how many went in. `wage_each` > 0 for workers.
func deposit(items: Array, wage_each: int = 0) -> int:
	var count: int = 0
	for value: Variant in items:
		var item: ScrapItem = value as ScrapItem
		if item == null or not accepts(item) or _items.size() >= capacity:
			continue
		_items.append(item.definition.id)
		_wages_owed += wage_each
		item.set_state(ScrapItem.State.PROCESSED)
		count += 1
	if count > 0:
		if _items.size() >= capacity:
			_timer = minf(_timer, full_seconds)
		_update_fill()
		contents_changed.emit()
	return count


func _process(delta: float) -> void:
	if _wallet == null:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = round_seconds
	if _items.size() >= min_pieces:
		collect()


## Becker empties the bin now. Returns {"total", "count", "wages"}.
func collect() -> Dictionary:
	var count: int = _items.size()
	if count == 0:
		return {"total": 0, "count": 0, "wages": 0}
	var payout: int = get_payout()
	var wages: int = mini(_wages_owed, payout)
	if _wallet != null and payout > 0:
		_wallet.credit(payout, _wallet.next_transaction_id("bin"), "ui.ledger.collection_bin")
		if wages > 0:
			_wallet.debit(wages, _wallet.next_transaction_id("staff_wage"), "ui.ledger.staff_wage")
	_items = PackedStringArray()
	_wages_owed = 0
	_update_fill()
	contents_changed.emit()
	collected.emit(payout, count, wages)
	return {"total": payout, "count": count, "wages": wages}


func _update_fill() -> void:
	if fill_node == null:
		return
	var level: float = float(_items.size()) / float(maxi(capacity, 1))
	fill_node.visible = level > 0.0
	fill_node.scale = Vector3(1.0, maxf(level, 0.05), 1.0)


# --- Build mode -------------------------------------------------------------------

func get_placed_state() -> Dictionary:
	return {"contents": Array(_items), "wages": _wages_owed, "timer": snappedf(_timer, 0.01)}


func apply_placed_state(state: Dictionary) -> void:
	_items = PackedStringArray()
	for item_id: Variant in state.get("contents", []):
		if item_catalog != null and item_catalog.get_definition(str(item_id)) != null and _items.size() < capacity:
			_items.append(str(item_id))
	_wages_owed = maxi(int(state.get("wages", 0)), 0)
	_timer = float(state.get("timer", round_seconds))
	_update_fill()


func get_removal_problem() -> String:
	return "build.problem.bin_not_empty" if not _items.is_empty() else ""
