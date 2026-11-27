class_name SellStation
extends Interactable
## Fixed sales counter (P1). Prepares a quote of everything the player
## carries and books a confirmed sale exactly once. Prices come from the
## ItemDefinitions (fixed values, no market simulation).
##
## Quote dictionary:
##   id          String  unique transaction ID reserved in the Wallet
##   revision    int     inventory revision the quote was made for
##   lines       Array   [{"item_id", "name_key", "count", "unit_value", "total"}]
##   object_ids  Array   world object IDs included in the sale
##   total       int     credits paid on confirmation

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
func create_quote() -> Dictionary:
	var quote: Dictionary = _calculate(_context)
	quote["id"] = _context.wallet.next_transaction_id("sale")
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
	var check: Dictionary = _calculate(_context)
	if check["total"] != quote.get("total", -1) or check["object_ids"].is_empty() \
			or check["object_ids"].size() != quote.get("object_ids", []).size():
		return make_result(false, "ui.sell.failed")
	if check["regular_total"] > 0:
		if _context.wallet.credit(check["regular_total"], quote["id"], "ui.ledger.sale") != Wallet.Result.OK:
			return make_result(false, "ui.sell.already_booked")
	if orders != null and not check["order_consumed_ids"].is_empty():
		orders.deliver_from_inventory(_context.inventory, _context.item_catalog, _context.wallet)
	for object_id: String in check["regular_object_ids"]:
		_context.inventory.remove(object_id)
	sale_completed.emit(check["object_ids"], check["total"])
	if check["total"] <= 0:
		return make_result(true, "ui.order.delivered_partial", {"count": check["object_ids"].size()})
	return make_result(true, "ui.sell.done", {"count": check["object_ids"].size(), "total": check["total"]})


func _calculate(context: InteractionContext) -> Dictionary:
	var lines: Array = []
	var order_consumed_ids: Array = []
	var order_credits: int = 0
	var remaining_set: Dictionary = {}
	var has_orders_filter: bool = false
	if orders != null:
		var delivery: Dictionary = orders.preview_delivery(context.inventory, context.item_catalog)
		order_consumed_ids = delivery["consumed_object_ids"]
		order_credits = int(delivery["order_credits"])
		if not order_consumed_ids.is_empty():
			has_orders_filter = true
			for obj_id: String in delivery["remaining_object_ids"]:
				remaining_set[obj_id] = true
			for summary: Dictionary in delivery["consumed_by_order"]:
				var count: int = (summary["object_ids"] as Array).size()
				lines.append({"item_id": summary["order_id"], "name_key": summary["title_key"],
					"count": count, "unit_value": 0, "total": int(summary["reward"])})
	var regular_object_ids: Array = []
	var grouped_counts: Dictionary = {}
	for entry: Dictionary in context.inventory.get_entries():
		var obj_id: String = str(entry["object_id"])
		if has_orders_filter and not remaining_set.has(obj_id):
			continue
		var definition: ItemDefinition = context.item_catalog.get_definition(entry["item_id"])
		if definition == null:
			continue
		regular_object_ids.append(obj_id)
		grouped_counts[definition.id] = int(grouped_counts.get(definition.id, 0)) + 1
	var regular_total: int = 0
	for item_id: String in grouped_counts:
		var definition: ItemDefinition = context.item_catalog.get_definition(item_id)
		var count: int = int(grouped_counts[item_id])
		var line_total: int = definition.sell_value * count
		lines.append({"item_id": definition.id, "name_key": definition.name_key, "count": count,
			"unit_value": definition.sell_value, "total": line_total})
		regular_total += line_total
	var all_object_ids: Array = order_consumed_ids.duplicate()
	all_object_ids.append_array(regular_object_ids)
	return {"revision": context.inventory.get_revision(), "lines": lines, "object_ids": all_object_ids,
		"order_consumed_ids": order_consumed_ids, "regular_object_ids": regular_object_ids,
		"regular_total": regular_total, "total": regular_total + order_credits}
