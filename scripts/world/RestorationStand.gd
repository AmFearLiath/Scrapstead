class_name RestorationStand
extends Interactable
## Walt's restoration stand next to the workbench (Phase 6, T6;
## docs/restoration.md): E puts a worn find from the basket on it, holding E
## does the next step with materials from the basket (and money for paint or
## bulbs), and a finished piece asks whether to keep it for the yard or sell
## it to a collector. R lists the pieces, where they turn up and what each
## step needs.

## Where the pieces stand (stand space): big ones on the deck, the radio on
## the side table.
const DECK_AT := Vector3(-0.45, 0.16, 0.0)
const TABLE_AT := Vector3(1.1, 0.825, -0.02)
const MODEL_PATH := "res://assets/models/%s.glb"
## The finished look of each piece on the stand.
const CLEAN_MODELS: Dictionary = {"tube_radio": "clean_tube_radio", "moped": "decor_moped",
	"jukebox": "decor_jukebox"}

## A worn find went on the stand.
signal piece_placed(piece: String)
## A step was done; `finished` when it was the last one.
signal step_done(piece: String, finished: bool)

var restorations: Restorations
## Object ID -> ScrapItem of the scene; set by the scene.
var objects: Dictionary = {}
## Source -> "" when it can bring a piece now, else the key of what it still
## needs (shared with the cabinet).
var source_lock: Callable
## "" when worn finds can turn up at all, else the key of what comes first.
var gate: Callable
## Pieces lying in the yard, basket or storage right now.
var present_provider: Callable
## Today's factor of the collectibles group (1.0 without a market).
var price_factor: Callable
var _mount: Node3D
var _last_context: InteractionContext


## The scene binds the shared context so prompt and hold time are right
## before the first interaction.
func bind_context(context: InteractionContext) -> void:
	_last_context = context


func is_interaction_available() -> bool:
	return visible and restorations != null


func get_action_key() -> String:
	if restorations.is_finished():
		return "ui.action.restore_finish"
	if restorations.has_piece():
		return "ui.action.restore_step"
	return "ui.action.restore_put"


func get_hold_duration() -> float:
	if restorations == null or not restorations.has_piece() or restorations.is_finished():
		return 0.0
	return Restorations.STEP_SECONDS


func get_prompt_detail(context: InteractionContext) -> String:
	_last_context = context
	var piece: String = restorations.stand_piece
	if restorations.is_finished():
		return tr("ui.restore.detail_finished").format({"piece": piece_name(piece), "value": get_value(piece)})
	if restorations.has_piece():
		var step: Dictionary = restorations.get_step()
		return tr("ui.restore.detail_step").format({"number": restorations.stand_step + 1,
			"total": Restorations.steps_of(piece).size(), "step": tr(str(step["key"])),
			"needs": needs_text(step, context)})
	var found: ScrapItem = _basket_piece(context)
	if found != null:
		return tr("ui.restore.detail_put").format({"piece": piece_name(Restorations.piece_of_item(found.get_item_id()))})
	return tr("ui.restore.detail_empty")


func get_inspection(context: InteractionContext) -> Dictionary:
	var lines: PackedStringArray = [tr("ui.restore.rules")]
	var waiting: String = str(gate.call()) if gate.is_valid() else ""
	if not waiting.is_empty():
		lines.append(tr("ui.restore.gate").format({"need": tr(waiting)}))
	var present: PackedStringArray = present_provider.call() if present_provider.is_valid() else []
	for piece: String in Restorations.PIECE_ORDER:
		lines.append("")
		lines.append(get_piece_line(piece, present))
		if restorations.is_done(piece):
			continue
		var steps: Array = Restorations.steps_of(piece)
		for index: int in steps.size():
			var step: Dictionary = steps[index]
			var mark: String = "✓" if piece == restorations.stand_piece and index < restorations.stand_step \
				else "%d." % (index + 1)
			lines.append("     %s %s – %s" % [mark, tr(str(step["key"])), needs_text(step, context, false)])
	return {"title": get_display_name(), "body": "\n".join(lines)}


## One line about a piece: done, on the stand, found, or where it turns up.
func get_piece_line(piece: String, present: PackedStringArray = []) -> String:
	var name_text: String = piece_name(piece)
	if restorations.is_done(piece):
		var key: String = "ui.restore.state_kept" if restorations.done[piece] == Restorations.CHOICE_KEPT \
			else "ui.restore.state_sold"
		return "✓ " + tr(key).format({"piece": name_text})
	var value: String = tr("ui.restore.value").format({"value": get_value(piece)})
	if piece == restorations.stand_piece:
		if restorations.is_finished():
			return "• " + tr("ui.restore.state_finished").format({"piece": name_text}) + " " + value
		return "• " + tr("ui.restore.state_on_stand").format({"piece": name_text,
			"number": restorations.stand_step + 1, "total": Restorations.steps_of(piece).size()}) + " " + value
	if present.has(piece):
		return "• " + tr("ui.restore.state_found").format({"piece": name_text}) + " " + value
	var places: PackedStringArray = []
	var locks: PackedStringArray = []
	for source: String in Restorations.sources_of(piece):
		places.append(tr("cabinet.where.%s" % source))
		var lock: String = str(source_lock.call(source)) if source_lock.is_valid() else ""
		if not lock.is_empty():
			locks.append(lock)
	var line: String = "◦ " + tr("ui.cabinet.missing_line").format({"item": name_text,
		"where": (" " + tr("ui.restore.or") + " ").join(places)})
	if locks.size() == places.size() and not locks.is_empty():
		line += " " + tr("ui.cabinet.locked").format({"need": tr(locks[0])})
	return line + " " + value


## "Tube radio" (the name of the decor it becomes).
func piece_name(piece: String) -> String:
	return tr("placeable.%s.name" % Restorations.decor_of(piece))


## What the collector pays today.
func get_value(piece: String) -> int:
	var factor: float = float(price_factor.call()) if price_factor.is_valid() else 1.0
	return Restorations.value_of(piece, factor)


## "1× wood ✓, 1× copper" plus money; marks what the basket already holds
## (`marks` false: just the list).
func needs_text(step: Dictionary, context: InteractionContext, marks: bool = true) -> String:
	var parts: PackedStringArray = []
	var needs: Dictionary = step.get("needs", {})
	for kind: String in needs:
		var text: String = tr("ui.restore.need").format({"count": int(needs[kind]), "kind": tr("restore.kind.%s" % kind)})
		if marks and _basket_items_of(context, kind).size() >= int(needs[kind]):
			text += " ✓"
		parts.append(text)
	var credits: int = int(step.get("credits", 0))
	if credits > 0:
		parts.append(tr("ui.hud.credits_value").format({"credits": credits}))
	return ", ".join(parts) if not parts.is_empty() else tr("ui.restore.need_nothing")


## What is still missing for a step ("" = nothing).
func missing_text(step: Dictionary, context: InteractionContext) -> String:
	var parts: PackedStringArray = []
	var needs: Dictionary = step.get("needs", {})
	for kind: String in needs:
		var missing: int = int(needs[kind]) - _basket_items_of(context, kind).size()
		if missing > 0:
			parts.append(tr("ui.restore.need").format({"count": missing, "kind": tr("restore.kind.%s" % kind)}))
	return ", ".join(parts)


func check_requirements(context: InteractionContext) -> Dictionary:
	if restorations.is_finished():
		return {"ok": true, "message_key": "", "message_args": {}}
	if restorations.has_piece():
		var step: Dictionary = restorations.get_step()
		var missing: String = missing_text(step, context)
		if not missing.is_empty():
			return {"ok": false, "message_key": "ui.restore.missing", "message_args": {"needs": missing}}
		var credits: int = int(step.get("credits", 0))
		if credits > 0 and (context == null or context.wallet == null or not context.wallet.can_afford(credits)):
			return {"ok": false, "message_key": "ui.restore.no_money", "message_args": {"credits": credits}}
		return {"ok": true, "message_key": "", "message_args": {}}
	if _basket_piece(context) == null:
		return {"ok": false, "message_key": "ui.restore.bring", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	_last_context = context
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"], requirements["message_args"])
	var piece: String = restorations.stand_piece
	if restorations.is_finished():
		var result: Dictionary = make_result(true)
		result["panel"] = "restore"
		result["panel_data"] = {"piece": piece, "value": get_value(piece)}
		return result
	if restorations.has_piece():
		var step: Dictionary = restorations.get_step()
		var credits: int = int(step.get("credits", 0))
		if credits > 0:
			var paid: Wallet.Result = context.wallet.debit(credits, context.wallet.next_transaction_id("restore"),
				"ui.ledger.restore_parts")
			if paid != Wallet.Result.OK:
				return make_result(false, "ui.restore.no_money", {"credits": credits})
		var needs: Dictionary = step.get("needs", {})
		for kind: String in needs:
			var items: Array[ScrapItem] = _basket_items_of(context, kind)
			for index: int in int(needs[kind]):
				var item: ScrapItem = items[index]
				if context.inventory.remove(item.object_id):
					item.set_state(ScrapItem.State.PROCESSED)
		var finished: bool = restorations.advance()
		refresh()
		interaction_state_changed.emit(self)
		step_done.emit(piece, finished)
		if finished:
			return make_result(true, "ui.restore.finished", {"piece": piece_name(piece)})
		return make_result(true, "ui.restore.step_done", {"step": tr(str(step["key"])),
			"next": tr(str(restorations.get_step()["key"]))})
	var found: ScrapItem = _basket_piece(context)
	if not context.inventory.remove(found.object_id):
		return make_result(false, "ui.interaction.unavailable")
	found.set_state(ScrapItem.State.PROCESSED)
	restorations.put_on(found.get_item_id())
	piece = restorations.stand_piece
	refresh()
	interaction_state_changed.emit(self)
	piece_placed.emit(piece)
	return make_result(true, "ui.restore.put_on", {"piece": piece_name(piece)})


## Takes the finished piece off ("kept" or "sold"); the scene grants or pays.
func take_off(choice: String) -> String:
	var piece: String = restorations.take_off(choice)
	if not piece.is_empty():
		refresh()
		interaction_state_changed.emit(self)
	return piece


## The worn find in the basket that may go on the stand, or null.
func _basket_piece(context: InteractionContext) -> ScrapItem:
	if context == null or context.inventory == null or restorations == null or restorations.has_piece():
		return null
	for entry: Dictionary in context.inventory.get_entries():
		var piece: String = Restorations.piece_of_item(str(entry["item_id"]))
		if piece.is_empty() or restorations.is_done(piece):
			continue
		var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
		if item != null:
			return item
	return null


## Basket pieces of a material kind, cheapest first.
func _basket_items_of(context: InteractionContext, kind: String) -> Array[ScrapItem]:
	var items: Array[ScrapItem] = []
	if context == null or context.inventory == null:
		return items
	for entry: Dictionary in context.inventory.get_entries():
		var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
		if item != null and item.definition != null and Restorations.kind_of(item.definition) == kind:
			items.append(item)
	items.sort_custom(func(a: ScrapItem, b: ScrapItem) -> bool:
		return MarketPrices.price_of(a.definition) < MarketPrices.price_of(b.definition))
	return items


## The piece on the stand: worn while work is left, clean when finished.
func refresh() -> void:
	if _mount == null:
		_mount = Node3D.new()
		_mount.name = "Mount"
		add_child(_mount)
	for child: Node in _mount.get_children():
		_mount.remove_child(child)
		child.queue_free()
	if restorations == null or not restorations.has_piece():
		return
	var piece: String = restorations.stand_piece
	var model_id: String = str(CLEAN_MODELS[piece]) if restorations.is_finished() else Restorations.item_of(piece)
	var scene: PackedScene = load(MODEL_PATH % model_id) as PackedScene
	if scene == null:
		return
	var model: Node3D = scene.instantiate() as Node3D
	model.name = model_id
	_mount.add_child(model)
	model.position = TABLE_AT if piece == "tube_radio" else DECK_AT


## The model standing on the stand right now ("" = none), for tests.
func get_mounted_model() -> String:
	if _mount == null or _mount.get_child_count() == 0:
		return ""
	var child: Node = _mount.get_child(_mount.get_child_count() - 1)
	return "" if child.is_queued_for_deletion() else str(child.name)
