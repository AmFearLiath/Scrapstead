class_name YardOrders
extends Node
## Scene-local manager for neighbor orders (F1, docs/quest-mission-event-system.md):
## tracks offered, active, completed and expired orders, partial delivery
## progress, play-time deadlines and optional save state ("orders").

signal order_offered(order_id: String)
signal order_accepted(order_id: String)
signal order_progressed(order_id: String, delivered: Dictionary)
signal order_completed(order_id: String, reward: int)
signal order_expired(order_id: String)
signal orders_changed

@export var table: OrderTable
@export var item_catalog: ItemCatalog

## Office container (docs/yard-buildings.md): more orders at once, new
## offers sooner. Set by the scene.
var extra_slots: int = 0
## Big orders (docs/freight-truck.md) have slots of their own.
const FREIGHT_SLOTS := 2
var offer_factor: float = 1.0

var _story: StoryState
var _upgrades: UpgradeProgress
var _placed: PlacedObjects
var _offered: Array[String] = []
var _active: Array[Dictionary] = []
var _completed: Dictionary = {}
var _cooldowns: Dictionary = {}
var _offer_timer: float = 0.0


func setup(story: StoryState, upgrades: UpgradeProgress, placed: PlacedObjects = null) -> void:
	_story = story
	_upgrades = upgrades
	_placed = placed
	if table != null:
		for problem: String in table.validate(item_catalog):
			push_error("YardOrders: " + problem)
		if _offer_timer <= 0.0:
			_offer_timer = table.offer_interval_seconds * offer_factor
		refresh_offers()


func _process(delta: float) -> void:
	advance(delta)


## Advances play-time deadlines, cooldowns and offer replenishment (also used by tests).
func advance(seconds: float) -> void:
	if seconds <= 0.0 or table == null:
		return
	var changed: bool = false
	var expired_cooldowns: Array[String] = []
	for order_id: String in _cooldowns:
		var cd: float = float(_cooldowns[order_id]) - seconds
		if cd <= 0.0:
			expired_cooldowns.append(order_id)
		else:
			_cooldowns[order_id] = cd
	for order_id: String in expired_cooldowns:
		_cooldowns.erase(order_id)

	var remaining_active: Array[Dictionary] = []
	for entry: Dictionary in _active:
		var rem: float = float(entry.get("remaining_seconds", -1.0))
		if rem >= 0.0:
			rem -= seconds
			entry["remaining_seconds"] = rem
			if rem <= 0.0:
				var order_id: String = str(entry["id"])
				_start_cooldown(order_id)
				order_expired.emit(order_id)
				changed = true
				continue
		remaining_active.append(entry)
	_active = remaining_active

	_offer_timer -= seconds
	if _offer_timer <= 0.0:
		_offer_timer = table.offer_interval_seconds * offer_factor
		if refresh_offers():
			changed = true
	if changed:
		orders_changed.emit()


## Fills free offer slots with unlocked, eligible orders. Returns true if any were added.
func refresh_offers() -> bool:
	if table == null:
		return false
	var added: bool = false
	for definition: OrderDefinition in table.orders:
		if definition == null or not _is_eligible_for_offer(definition):
			continue
		if _count_offered(definition.freight) >= (FREIGHT_SLOTS if definition.freight else table.max_offered):
			continue
		_offered.append(definition.id)
		order_offered.emit(definition.id)
		added = true
	if added:
		orders_changed.emit()
	return added


## Accepts an offered order. Returns false if not offered or active limit reached.
func accept_order(order_id: String) -> bool:
	if table == null or not _offered.has(order_id):
		return false
	var definition: OrderDefinition = table.get_definition(order_id)
	if definition == null:
		return false
	if not can_accept_kind(definition.freight):
		return false
	_offered.erase(order_id)
	var delivered: Dictionary = {}
	for item_id: String in definition.get_target_counts():
		delivered[item_id] = 0
	var limit: float = definition.time_limit_minutes * 60.0 if definition.time_limit_minutes > 0.0 else -1.0
	_active.append({
		"id": order_id,
		"delivered": delivered,
		"remaining_seconds": limit,
	})
	order_accepted.emit(order_id)
	orders_changed.emit()
	return true


## A neighbour's story chapter (docs/neighbors.md): the request is accepted
## right in the conversation, beyond the usual limit. False if unknown,
## already active or done.
func add_story_order(order_id: String) -> bool:
	if table == null or table.get_definition(order_id) == null or is_active(order_id):
		return false
	if int(_completed.get(order_id, 0)) > 0:
		return false
	_offered.erase(order_id)
	var delivered: Dictionary = {}
	for item_id: String in table.get_definition(order_id).get_target_counts():
		delivered[item_id] = 0
	_active.append({"id": order_id, "delivered": delivered, "remaining_seconds": -1.0})
	order_accepted.emit(order_id)
	orders_changed.emit()
	return true


func is_active(order_id: String) -> bool:
	return not _find_active(order_id).is_empty()


func get_max_active() -> int:
	return (table.max_active if table != null else 0) + extra_slots


## Accepted orders of one kind (neighbour orders or big orders).
func count_active(freight: bool) -> int:
	var count: int = 0
	for entry: Dictionary in _active:
		var definition: OrderDefinition = table.get_definition(str(entry["id"])) if table != null else null
		if definition != null and definition.freight == freight:
			count += 1
	return count


## Whether another order of this kind can be accepted now.
func can_accept_kind(freight: bool) -> bool:
	return count_active(freight) < (FREIGHT_SLOTS if freight else get_max_active())


func _count_offered(freight: bool) -> int:
	var count: int = 0
	for order_id: String in _offered:
		var definition: OrderDefinition = table.get_definition(order_id)
		if definition != null and definition.freight == freight:
			count += 1
	return count


func get_offered_orders() -> Array[OrderDefinition]:
	var result: Array[OrderDefinition] = []
	if table == null:
		return result
	for order_id: String in _offered:
		var definition: OrderDefinition = table.get_definition(order_id)
		if definition != null:
			result.append(definition)
	return result


## Returns active order views: [{"definition", "delivered", "remaining_seconds", "targets"}].
func get_active_orders() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if table == null:
		return result
	for entry: Dictionary in _active:
		var definition: OrderDefinition = table.get_definition(str(entry["id"]))
		if definition == null:
			continue
		result.append({
			"definition": definition,
			"delivered": (entry["delivered"] as Dictionary).duplicate(),
			"remaining_seconds": float(entry.get("remaining_seconds", -1.0)),
			"targets": definition.get_target_counts(),
		})
	return result


func get_completion_count(order_id: String) -> int:
	return int(_completed.get(order_id, 0))


## True if any active order still needs `item_id`.
func needs_item(item_id: String) -> bool:
	if table == null or item_id.is_empty():
		return false
	for active_entry: Dictionary in _active:
		var definition: OrderDefinition = table.get_definition(str(active_entry["id"]))
		if definition == null or definition.freight:
			continue
		var targets: Dictionary = definition.get_target_counts()
		if int(targets.get(item_id, 0)) > int((active_entry.get("delivered", {}) as Dictionary).get(item_id, 0)):
			return true
	return false


## How many of this item active big orders still need.
func freight_need(item_id: String) -> int:
	var need: int = 0
	for entry: Dictionary in _freight_entries():
		var definition: OrderDefinition = table.get_definition(str(entry["id"]))
		var delivered: Dictionary = entry["delivered"]
		need += maxi(int(definition.get_target_counts().get(item_id, 0)) - int(delivered.get(item_id, 0)), 0)
	return need


## Whether these items (at most `limit` of them used) finish an active big order.
func freight_completable(item_ids: Array, limit: int = 999) -> bool:
	for entry: Dictionary in _freight_entries():
		var definition: OrderDefinition = table.get_definition(str(entry["id"]))
		var delivered: Dictionary = entry["delivered"]
		var missing: int = 0
		var fits: bool = true
		var targets: Dictionary = definition.get_target_counts()
		for item_id: String in targets:
			var rest: int = int(targets[item_id]) - int(delivered.get(item_id, 0))
			if rest <= 0:
				continue
			missing += rest
			if item_ids.count(item_id) < rest:
				fits = false
				break
		if fits and missing > 0 and missing <= limit:
			return true
	return false


## `rail`: the freight wagon (docs/region.md, Etappe 3) also serves rail orders;
## the company truck leaves them alone.
## The company truck is back (docs/freight-truck.md): its load goes to active
## big orders first (oldest first, partial deliveries count). Returns
## {"consumed": item ids used, "remaining": item ids left over, "credits",
## "completed": order ids, "progressed": order ids}.
func deliver_freight(item_ids: Array, wallet: Wallet, rail: bool = false) -> Dictionary:
	var remaining: Array[String] = []
	for item_id: Variant in item_ids:
		remaining.append(str(item_id))
	var consumed: Array[String] = []
	var credits: int = 0
	var completed: Array[String] = []
	var progressed: Array[String] = []
	for entry: Dictionary in _freight_entries():
		var order_id: String = str(entry["id"])
		var definition: OrderDefinition = table.get_definition(order_id)
		if not rail and RailSiding.is_rail_order(definition):
			continue
		var targets: Dictionary = definition.get_target_counts()
		var delivered: Dictionary = entry["delivered"]
		var took: bool = false
		for item_id: String in targets:
			while int(delivered.get(item_id, 0)) < int(targets[item_id]) and remaining.has(item_id):
				remaining.erase(item_id)
				consumed.append(item_id)
				delivered[item_id] = int(delivered.get(item_id, 0)) + 1
				took = true
		if not took:
			continue
		var done: bool = true
		for item_id: String in targets:
			if int(delivered.get(item_id, 0)) < int(targets[item_id]):
				done = false
		if done:
			credits += definition.reward_credits
			if wallet != null:
				wallet.credit(definition.reward_credits, wallet.next_transaction_id("order"), "ui.ledger.freight")
			_completed[order_id] = int(_completed.get(order_id, 0)) + 1
			_remove_active(order_id)
			_start_cooldown(order_id)
			completed.append(order_id)
			order_completed.emit(order_id, definition.reward_credits)
		else:
			progressed.append(order_id)
			order_progressed.emit(order_id, delivered.duplicate())
	if not consumed.is_empty():
		orders_changed.emit()
	return {"consumed": consumed, "remaining": remaining, "credits": credits, "completed": completed,
		"progressed": progressed}


func _freight_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if table == null:
		return entries
	for entry: Dictionary in _active:
		var definition: OrderDefinition = table.get_definition(str(entry["id"]))
		if definition != null and definition.freight:
			entries.append(entry)
	return entries


## Delivers matching ScrapItems (e.g. carried by an employee) to active orders.
func deliver_items(items: Array[ScrapItem], wallet: Wallet) -> Dictionary:
	var consumed: Array[ScrapItem] = []
	var remaining: Array[ScrapItem] = []
	var order_credits: int = 0
	var completed_ids: Array[String] = []
	if table == null or _active.is_empty():
		remaining.assign(items)
		return {"consumed_items": consumed, "remaining_items": remaining, "order_credits": 0, "completed_orders": completed_ids}
	var claimed: Dictionary = {}
	var progressed: bool = false
	for active_entry: Dictionary in _active.duplicate():
		var order_id: String = str(active_entry["id"])
		var definition: OrderDefinition = table.get_definition(order_id)
		if definition == null or definition.freight:
			continue
		var targets: Dictionary = definition.get_target_counts()
		var delivered: Dictionary = active_entry["delivered"]
		var took_any: bool = false
		for item: ScrapItem in items:
			if not is_instance_valid(item) or claimed.has(item):
				continue
			var item_id: String = item.get_item_id()
			var target_count: int = int(targets.get(item_id, 0))
			if target_count > int(delivered.get(item_id, 0)):
				claimed[item] = true
				consumed.append(item)
				delivered[item_id] = int(delivered.get(item_id, 0)) + 1
				took_any = true
		if took_any:
			progressed = true
			var completes: bool = true
			for item_id: String in targets:
				if int(delivered.get(item_id, 0)) < int(targets[item_id]):
					completes = false
					break
			if completes:
				var reward: int = definition.reward_credits
				order_credits += reward
				if wallet != null and reward > 0:
					wallet.credit(reward, wallet.next_transaction_id("order"), "ui.ledger.order")
				_completed[order_id] = int(_completed.get(order_id, 0)) + 1
				_remove_active(order_id)
				_start_cooldown(order_id)
				completed_ids.append(order_id)
				order_completed.emit(order_id, reward)
			else:
				order_progressed.emit(order_id, delivered.duplicate())
	for item: ScrapItem in items:
		if not claimed.has(item):
			remaining.append(item)
	if progressed:
		orders_changed.emit()
	return {"consumed_items": consumed, "remaining_items": remaining, "order_credits": order_credits,
		"completed_orders": completed_ids}


## Previews which carried items would go toward active orders (priority over regular sale).
## `skip`: order IDs the player chose not to serve now (sell panel).
func preview_delivery(inventory: CarryInventory, catalog: ItemCatalog, skip: Dictionary = {}) -> Dictionary:
	var consumed_ids: Array[String] = []
	var claimed: Dictionary = {}
	var consumed_by_order: Array[Dictionary] = []
	var order_credits: int = 0
	if table != null and inventory != null:
		var entries: Array = inventory.get_entries()
		for active_entry: Dictionary in _active:
			var order_id: String = str(active_entry["id"])
			var definition: OrderDefinition = table.get_definition(order_id)
			if definition == null or definition.freight or skip.has(order_id):
				continue
			var targets: Dictionary = definition.get_target_counts()
			var already: Dictionary = active_entry.get("delivered", {})
			var needed: Dictionary = {}
			for item_id: String in targets:
				var rem: int = int(targets[item_id]) - int(already.get(item_id, 0))
				if rem > 0:
					needed[item_id] = rem
			if needed.is_empty():
				continue
			var taken_counts: Dictionary = {}
			var taken_ids: Array[String] = []
			for inv_entry: Dictionary in entries:
				var obj_id: String = str(inv_entry["object_id"])
				if claimed.has(obj_id):
					continue
				var item_id: String = str(inv_entry["item_id"])
				if int(needed.get(item_id, 0)) > 0:
					claimed[obj_id] = true
					taken_ids.append(obj_id)
					consumed_ids.append(obj_id)
					needed[item_id] = int(needed[item_id]) - 1
					taken_counts[item_id] = int(taken_counts.get(item_id, 0)) + 1
			if not taken_ids.is_empty():
				var completes: bool = true
				for item_id: String in needed:
					if int(needed[item_id]) > 0:
						completes = false
						break
				var reward: int = definition.reward_credits if completes else 0
				order_credits += reward
				consumed_by_order.append({
					"order_id": order_id,
					"client_key": definition.client_key,
					"title_key": definition.title_key,
					"items": taken_counts,
					"object_ids": taken_ids,
					"completes": completes,
					"reward": reward,
				})
	var remaining_ids: Array[String] = []
	if inventory != null:
		for inv_entry: Dictionary in inventory.get_entries():
			var obj_id: String = str(inv_entry["object_id"])
			if claimed.has(obj_id):
				continue
			if catalog == null or catalog.get_definition(str(inv_entry["item_id"])) != null:
				remaining_ids.append(obj_id)
	return {
		"consumed_object_ids": consumed_ids,
		"consumed_by_order": consumed_by_order,
		"order_credits": order_credits,
		"remaining_object_ids": remaining_ids,
	}


## Delivers matching carried items to active orders, pays completed rewards and updates state.
func deliver_from_inventory(inventory: CarryInventory, catalog: ItemCatalog, wallet: Wallet,
		skip: Dictionary = {}) -> Dictionary:
	var preview: Dictionary = preview_delivery(inventory, catalog, skip)
	var consumed_ids: Array = preview["consumed_object_ids"]
	if consumed_ids.is_empty():
		return preview
	for obj_id: String in consumed_ids:
		inventory.remove(obj_id)
	var completed_ids: Array[String] = []
	var progressed_ids: Array[String] = []
	for order_summary: Dictionary in preview["consumed_by_order"]:
		var order_id: String = str(order_summary["order_id"])
		var active_entry: Dictionary = _find_active(order_id)
		if active_entry.is_empty():
			continue
		var delivered: Dictionary = active_entry["delivered"]
		for item_id: String in order_summary["items"]:
			delivered[item_id] = int(delivered.get(item_id, 0)) + int(order_summary["items"][item_id])
		if order_summary["completes"]:
			var reward: int = int(order_summary["reward"])
			if wallet != null and reward > 0:
				wallet.credit(reward, wallet.next_transaction_id("order"), "ui.ledger.order")
			_completed[order_id] = int(_completed.get(order_id, 0)) + 1
			_remove_active(order_id)
			_start_cooldown(order_id)
			completed_ids.append(order_id)
			order_completed.emit(order_id, reward)
		else:
			progressed_ids.append(order_id)
			order_progressed.emit(order_id, delivered.duplicate())
	orders_changed.emit()
	preview["completed_orders"] = completed_ids
	preview["progressed_orders"] = progressed_ids
	return preview


func get_save_state() -> Dictionary:
	var active_saved: Array = []
	for entry: Dictionary in _active:
		active_saved.append({
			"id": str(entry["id"]),
			"delivered": (entry["delivered"] as Dictionary).duplicate(),
			"remaining_seconds": snappedf(float(entry.get("remaining_seconds", -1.0)), 0.01),
		})
	var cooldowns_saved: Dictionary = {}
	for order_id: String in _cooldowns:
		cooldowns_saved[order_id] = snappedf(float(_cooldowns[order_id]), 0.01)
	return {
		"offered": _offered.duplicate(),
		"active": active_saved,
		"completed": _completed.duplicate(),
		"cooldowns": cooldowns_saved,
		"offer_timer": snappedf(_offer_timer, 0.01),
	}


func apply_save_state(saved: Dictionary) -> void:
	_offered.clear()
	_active.clear()
	_completed.clear()
	_cooldowns.clear()
	if saved.is_empty():
		return
	for order_id: Variant in saved.get("offered", []):
		if typeof(order_id) == TYPE_STRING and (table == null or table.get_definition(order_id) != null):
			_offered.append(order_id)
	for entry: Variant in saved.get("active", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var order_id: String = str(entry.get("id", ""))
		if order_id.is_empty() or (table != null and table.get_definition(order_id) == null):
			continue
		var delivered: Dictionary = {}
		var raw_delivered: Variant = entry.get("delivered", {})
		if typeof(raw_delivered) == TYPE_DICTIONARY:
			for item_id: Variant in raw_delivered:
				if typeof(item_id) == TYPE_STRING:
					delivered[item_id] = maxi(int(raw_delivered[item_id]), 0)
		_active.append({
			"id": order_id,
			"delivered": delivered,
			"remaining_seconds": float(entry.get("remaining_seconds", -1.0)),
		})
	var raw_completed: Variant = saved.get("completed", {})
	if typeof(raw_completed) == TYPE_DICTIONARY:
		for order_id: Variant in raw_completed:
			if typeof(order_id) == TYPE_STRING:
				_completed[order_id] = maxi(int(raw_completed[order_id]), 0)
	var raw_cooldowns: Variant = saved.get("cooldowns", {})
	if typeof(raw_cooldowns) == TYPE_DICTIONARY:
		for order_id: Variant in raw_cooldowns:
			if typeof(order_id) == TYPE_STRING and float(raw_cooldowns[order_id]) > 0.0:
				_cooldowns[order_id] = float(raw_cooldowns[order_id])
	_offer_timer = maxf(float(saved.get("offer_timer", 0.0)), 0.0)


func _is_eligible_for_offer(definition: OrderDefinition) -> bool:
	if definition.id.is_empty() or _offered.has(definition.id) or not _find_active(definition.id).is_empty():
		return false
	if _cooldowns.has(definition.id):
		return false
	if not definition.repeatable and int(_completed.get(definition.id, 0)) > 0:
		return false
	return definition.is_unlocked(_story, _upgrades, _placed)


func _start_cooldown(order_id: String) -> void:
	if table == null:
		return
	var definition: OrderDefinition = table.get_definition(order_id)
	if definition != null and definition.repeatable and definition.cooldown_minutes > 0.0:
		_cooldowns[order_id] = definition.cooldown_minutes * 60.0


func _find_active(order_id: String) -> Dictionary:
	for entry: Dictionary in _active:
		if str(entry["id"]) == order_id:
			return entry
	return {}


func _remove_active(order_id: String) -> void:
	for index: int in _active.size():
		if str(_active[index]["id"]) == order_id:
			_active.remove_at(index)
			return
