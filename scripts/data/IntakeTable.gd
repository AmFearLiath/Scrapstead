class_name IntakeTable
extends Resource
## Offers at the scrap intake (docs/scrap-intake.md): how often somebody comes,
## how long they wait, the haggling rule and who sells what.
##
## Seller: {"id": String, "name": String key, "notes": [String key],
##          "items": PackedStringArray (pool), "min": int, "max": int,
##          "price_min": float, "price_max": float, "level": int (optional,
##          first business level the seller comes at)} - prices as share of the
##          direct sale value.

@export var first_delay_seconds: float = 30.0
@export var interval_seconds: float = 100.0
## Seconds between sellers per business level (index = level); a growing
## business draws more sellers (docs/scrap-intake.md). Empty = interval_seconds.
@export var level_intervals: PackedFloat32Array = []
## How long a seller waits before leaving.
@export var wait_seconds: float = 240.0
## Price cut when haggling works (0.15 = 15 % off).
@export var haggle_discount: float = 0.15
## Chance at the cheapest price share; rises with the asked share.
@export var haggle_base_chance: float = 0.3
@export var sellers: Array[Dictionary] = []


func get_interval(level: int) -> float:
	if level_intervals.is_empty():
		return interval_seconds
	return level_intervals[clampi(level, 0, level_intervals.size() - 1)]


## Sellers that come at this business level.
func get_sellers_for(level: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for seller: Dictionary in sellers:
		if int(seller.get("level", 0)) <= level:
			result.append(seller)
	return result


func get_seller(seller_id: String) -> Dictionary:
	for seller: Dictionary in sellers:
		if str(seller.get("id", "")) == seller_id:
			return seller
	return {}


func validate(catalog: ItemCatalog) -> PackedStringArray:
	var problems: PackedStringArray = []
	if sellers.is_empty():
		problems.append("no sellers")
	for seller: Dictionary in sellers:
		var id: String = str(seller.get("id", ""))
		if id.is_empty() or str(seller.get("name", "")).is_empty():
			problems.append("seller without id or name")
		if (seller.get("notes", []) as Array).is_empty():
			problems.append("%s: no notes" % id)
		var pool: PackedStringArray = seller.get("items", PackedStringArray())
		if pool.is_empty():
			problems.append("%s: no items" % id)
		for item_id: String in pool:
			if catalog != null and catalog.get_definition(item_id) == null:
				problems.append("%s: unknown item %s" % [id, item_id])
		if int(seller.get("min", 0)) < 1 or int(seller.get("max", 0)) < int(seller.get("min", 0)):
			problems.append("%s: bad item count" % id)
		if float(seller.get("price_min", 0.0)) <= 0.0 or float(seller.get("price_max", 0.0)) < float(seller.get("price_min", 0.0)):
			problems.append("%s: bad price range" % id)
	return problems
