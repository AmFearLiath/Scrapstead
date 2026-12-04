class_name TraderStand
extends Interactable
## The travelling trader's van (docs/day-rhythm.md, Etappe 2): parked at the
## gate on Fridays with three offers. E opens the offers; what is bought is put
## down in front of the van. The scene sets `week`, `catalog`, `wallet` and
## `drop_item` (Callable(item_id, position) -> ScrapItem).

signal offers_requested(stand: TraderStand)

var week: WeekEvents
var catalog: ItemCatalog
var wallet: Wallet
var drop_item: Callable


func is_interaction_available() -> bool:
	return visible and week != null and week.has_trader()


func get_prompt_detail(_context: InteractionContext) -> String:
	var left: int = 0
	for offer: Dictionary in week.offers:
		if not bool(offer["sold"]):
			left += 1
	return tr("events.trader.detail").format({"count": left})


func interact(_context: InteractionContext) -> Dictionary:
	offers_requested.emit(self)
	return make_result(true, "")


## Offers for the catalog panel: [{id, name, description, price, status}].
func get_panel_offers() -> Array:
	var result: Array = []
	for offer: Dictionary in week.offers:
		var definition: ItemDefinition = catalog.get_definition(str(offer["item_id"])) if catalog != null else null
		if definition == null:
			continue
		var status: String = "buy"
		if bool(offer["sold"]):
			status = "sold"
		elif wallet != null and not wallet.can_afford(int(offer["price"])):
			status = "insufficient_funds"
		result.append({"id": offer["id"], "name": tr(definition.name_key),
			"description": tr("events.trader.offer").format({"value": definition.sell_value,
				"description": tr(definition.description_key)}),
			"price": int(offer["price"]), "status": status})
	return result


## Buys one offer: pays, puts the piece down in front of the van.
func buy(offer_id: String) -> Dictionary:
	var offer: Dictionary = week.get_offer(offer_id)
	if offer.is_empty() or bool(offer["sold"]):
		return make_result(false, "events.trader.sold_out")
	var price: int = int(offer["price"])
	if wallet == null or wallet.debit(price, wallet.next_transaction_id("trader"), "ui.ledger.trader") \
			!= Wallet.Result.OK:
		return make_result(false, "ui.catalog.status.insufficient_funds")
	offer["sold"] = true
	var spot: Vector3 = get_interaction_point() + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.4, 0.2))
	if drop_item.is_valid():
		drop_item.call(str(offer["item_id"]), spot)
	var definition: ItemDefinition = catalog.get_definition(str(offer["item_id"])) if catalog != null else null
	return make_result(true, "events.trader.bought", {"name": tr(definition.name_key) if definition != null else "",
		"price": price})
