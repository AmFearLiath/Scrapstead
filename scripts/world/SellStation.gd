class_name SellStation
extends Interactable
## Fixed sales counter (P1). Prepares a quote of everything the player
## carries and books a confirmed sale exactly once. Prices come from the
## ItemDefinitions (fixed values, no market simulation).
##
## Quote dictionary:
##   id          String  unique transaction ID reserved in the Wallet
##   revision    int     inventory revision the quote was made for
##   lines       Array   [{"key", "item_id", "name_key", "count", "unit_value", "total",
##                         "selected", "order"}] - every order the basket could serve and
##                         every kind of piece, also the ones the player left out
##   excluded    Dict    line keys ("order:<id>", "item:<item_id>") the player keeps
##   object_ids  Array   world object IDs included in the sale
##   total       int     credits paid on confirmation
##
## The player picks what to hand in (feedback 29.11.): what is left out stays
## in the basket, e.g. for a machine or a later order.

## Emitted after a booked sale with the sold world object IDs.
signal sale_completed(object_ids: Array, total: int)

## Optional scene-local order manager; matching carried items go to active orders first.
var orders: YardOrders
var _context: InteractionContext


func get_prompt_detail(context: InteractionContext) -> String:
	if context == null or context.inventory == null or context.inventory.is_empty():
		return tr("ui.sell.nothing_short")
	var quote: Dictionary = _calculate(context)
	return tr("ui.sell.detail").format({"count": quote["object_ids"].size(), "total": quote["total"]})


func check_requirements(context: InteractionContext) -> Dictionary:
	if context == null or context.inventory == null or context.inventory.is_empty():
		return {"ok": false, "message_key": "ui.sell.nothing", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	_context = context
	var result: Dictionary = make_result(true)
	result["panel"] = "sell"
	result["panel_data"] = {"station": self}
	return result


## Creates a fresh quote for the current inventory and reserves its ID.
## `excluded`: line keys the player does not want to sell or hand in now.
func create_quote(excluded: Dictionary = {}) -> Dictionary:
	var quote: Dictionary = _calculate(_context, excluded)
	quote["id"] = _context.wallet.next_transaction_id("sale")
	quote["excluded"] = excluded.duplicate()
	return quote


## Books a confirmed quote. Fails without any change if the quote is stale
## (inventory changed), was already booked, or does not add up.
func confirm_sale(quote: Dictionary) -> Dictionary:
	if _context == null or quote.is_empty():
		return make_result(false, "ui.sell.failed")
	if _context.wallet.was_booked(quote.get("id", "")):
		return make_result(false, "ui.sell.already_booked")
	if quote.get("revision", -1) != _context.inventory.get_revision():
		return make_result(false, "ui.sell.stale")
	var excluded: Dictionary = quote.get("excluded", {})
	var check: Dictionary = _calculate(_context, excluded)
	if check["total"] != quote.get("total", -1) or check["object_ids"].is_empty() \
			or check["object_ids"].size() != quote.get("object_ids", []).size():
		return make_result(false, "ui.sell.failed")
	if check["regular_total"] > 0:
		if _context.wallet.credit(check["regular_total"], quote["id"], "ui.ledger.sale") != Wallet.Result.OK:
			return make_result(false, "ui.sell.already_booked")
	if orders != null and not check["order_consumed_ids"].is_empty():
		orders.deliver_from_inventory(_context.inventory, _context.item_catalog, _context.wallet,
			_skipped_orders(excluded))
	for object_id: String in check["regular_object_ids"]:
		_context.inventory.remove(object_id)
	sale_completed.emit(check["object_ids"], check["total"])
	if check["total"] <= 0:
		return make_result(true, "ui.order.delivered_partial", {"count": check["object_ids"].size()})
	return make_result(true, "ui.sell.done", {"count": check["object_ids"].size(), "total": check["total"]})


func _calculate(context: InteractionContext, excluded: Dictionary = {}) -> Dictionary:
	var lines: Array = []
	var order_consumed_ids: Array = []
	var order_credits: int = 0
	var consumed_set: Dictionary = {}
	if orders != null:
		# Every order the basket could serve gets a line; the chosen ones are served.
		var possible: Dictionary = orders.preview_delivery(context.inventory, context.item_catalog)
		var delivery: Dictionary = orders.preview_delivery(context.inventory, context.item_catalog,
			_skipped_orders(excluded))
		order_consumed_ids = delivery["consumed_object_ids"]
		order_credits = int(delivery["order_credits"])
		for obj_id: String in order_consumed_ids:
			consumed_set[obj_id] = true
		var served: Dictionary = {}
		for summary: Dictionary in delivery["consumed_by_order"]:
			served[summary["order_id"]] = summary
		for summary: Dictionary in possible["consumed_by_order"]:
			var shown: Dictionary = served.get(summary["order_id"], summary)
			var selected: bool = served.has(summary["order_id"])
			lines.append({"key": "order:" + str(summary["order_id"]), "item_id": summary["order_id"],
				"name_key": summary["title_key"], "count": (shown["object_ids"] as Array).size(), "unit_value": 0,
				"total": int(shown["reward"]), "selected": selected, "order": true})
	var regular_object_ids: Array = []
	var grouped_ids: Dictionary = {}
	var order_of_kinds: Array = []
	for entry: Dictionary in context.inventory.get_entries():
		var obj_id: String = str(entry["object_id"])
		if consumed_set.has(obj_id):
			continue
		var definition: ItemDefinition = context.item_catalog.get_definition(entry["item_id"])
		if definition == null:
			continue
		if not grouped_ids.has(definition.id):
			grouped_ids[definition.id] = []
			order_of_kinds.append(definition.id)
		(grouped_ids[definition.id] as Array).append(obj_id)
	var regular_total: int = 0
	for item_id: String in order_of_kinds:
		var definition: ItemDefinition = context.item_catalog.get_definition(item_id)
		var ids: Array = grouped_ids[item_id]
		var selected: bool = not excluded.has("item:" + item_id)
		var unit_value: int = MarketPrices.price_of(definition)
		var line_total: int = unit_value * ids.size()
		lines.append({"key": "item:" + item_id, "item_id": definition.id, "name_key": definition.name_key,
			"count": ids.size(), "unit_value": unit_value, "total": line_total, "selected": selected,
			"order": false})
		if selected:
			regular_object_ids.append_array(ids)
			regular_total += line_total
	var all_object_ids: Array = order_consumed_ids.duplicate()
	all_object_ids.append_array(regular_object_ids)
	return {"revision": context.inventory.get_revision(), "lines": lines, "object_ids": all_object_ids,
		"order_consumed_ids": order_consumed_ids, "regular_object_ids": regular_object_ids,
		"regular_total": regular_total, "total": regular_total + order_credits}


## Order IDs of the order lines the player left out.
static func _skipped_orders(excluded: Dictionary) -> Dictionary:
	var skipped: Dictionary = {}
	for key: String in excluded:
		if key.begins_with("order:"):
			skipped[key.trim_prefix("order:")] = true
	return skipped
