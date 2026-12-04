class_name WaltMachineSite
extends Interactable
## The ruin of Walt's Everything-O-Matic 3000 (docs/walts-legacy.md). E works
## on the current repair stage: pull the tarpaulin, build in the pieces from
## the basket, then repair (credits). R shows the stages and Walt's papers.
## The logic lives in WaltLegacy; the scene sets `legacy`, `scrappy`,
## `wallet` and `objects`.

## The stage was finished here (the scene does sounds, lines, the last step).
signal stage_finished(stage_id: String)

const TARP_SECONDS := 2.0
const STAGE_GROUPS: Dictionary = {"Tarp": [0, 0], "Bent": [0, 1], "Braces": [2, 9], "Motor": [3, 9],
	"Sensors": [4, 9], "Guard": [5, 9]}

@export var model: Node3D

var legacy: WaltLegacy
var scrappy: Node3D
var wallet: Wallet
## Object ID -> ScrapItem of the scene (pieces in the basket).
var objects: Dictionary = {}


## Shows the groups that belong to the stages done.
func sync_visuals() -> void:
	if model == null or legacy == null:
		return
	for group_name: String in STAGE_GROUPS:
		var group: Node3D = model.find_child(group_name, true, false) as Node3D
		if group != null:
			var span: Array = STAGE_GROUPS[group_name]
			group.visible = legacy.stage >= int(span[0]) and legacy.stage <= int(span[1])
	var lamps: Node3D = model.find_child("Lamps", true, false) as Node3D
	if lamps != null:
		lamps.visible = legacy.stage >= 1
	var label: Node3D = get_node_or_null("NameLabel") as Node3D
	if label != null:
		label.visible = legacy.stage >= 1


func scrappy_near() -> bool:
	return scrappy != null and scrappy.is_active() \
		and scrappy.global_position.distance_to(global_position) < WaltLegacy.SCRAPPY_REACH + 2.0


func _credits() -> int:
	return wallet.get_balance() if wallet != null else 0


## Pieces in the basket the current stage still needs.
func _fitting(context: InteractionContext) -> Array[ScrapItem]:
	var result: Array[ScrapItem] = []
	if context == null or context.inventory == null or legacy == null:
		return result
	var wanted: Dictionary = legacy.missing_items()
	for entry: Dictionary in context.inventory.get_entries():
		var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
		if item == null:
			continue
		var item_id: String = item.get_item_id()
		if int(wanted.get(item_id, 0)) > 0:
			wanted[item_id] = int(wanted[item_id]) - 1
			result.append(item)
	return result


func is_interaction_available() -> bool:
	return visible and legacy != null and legacy.discovered and not legacy.is_running()


func get_action_key() -> String:
	if legacy.get_stage_id() == "tarp":
		return "ui.action.legacy_tarp"
	if legacy.missing_items().is_empty():
		return "ui.action.legacy_repair"
	return "ui.action.legacy_build_in"


func get_hold_duration() -> float:
	return TARP_SECONDS if legacy != null and legacy.get_stage_id() == "tarp" else 0.0


func get_prompt_detail(context: InteractionContext) -> String:
	var stage_name: String = tr("legacy.stage." + legacy.get_stage_id())
	match legacy.blocker(_credits(), scrappy_near()):
		"items":
			var fitting: int = _fitting(context).size()
			if fitting > 0:
				return tr("legacy.detail.build_in").format({"count": fitting, "stage": stage_name})
			return legacy.get_note_line(_credits(), scrappy_near())
		"":
			if legacy.get_stage_id() == "tarp":
				return tr("legacy.detail.tarp")
			return tr("legacy.detail.repair").format({"stage": stage_name,
				"credits": int(legacy.get_stage().get("credits", 0))})
	return legacy.get_note_line(_credits(), scrappy_near())


func check_requirements(context: InteractionContext) -> Dictionary:
	var why: String = legacy.blocker(_credits(), scrappy_near())
	if why == "items":
		if _fitting(context).is_empty():
			return {"ok": false, "message_key": "legacy.need.items", "message_args": {}}
		return {"ok": true, "message_key": "", "message_args": {}}
	if not why.is_empty():
		return {"ok": false, "message_key": "legacy.need." + why, "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var why: String = legacy.blocker(_credits(), scrappy_near())
	if why == "items":
		var built: int = 0
		for item: ScrapItem in _fitting(context):
			if context.inventory.remove(item.object_id) and legacy.deliver(item.get_item_id()):
				item.set_state(ScrapItem.State.PROCESSED)
				built += 1
		interaction_state_changed.emit(self)
		return make_result(built > 0, "legacy.built_in", {"count": built})
	if not why.is_empty():
		return make_result(false, "legacy.need." + why)
	var credits: int = int(legacy.get_stage().get("credits", 0))
	if credits > 0 and (wallet == null or wallet.debit(credits, wallet.next_transaction_id("legacy"),
			"legacy.reason") != Wallet.Result.OK):
		return make_result(false, "legacy.need.credits")
	var stage_id: String = legacy.get_stage_id()
	legacy.finish_stage()
	sync_visuals()
	stage_finished.emit(stage_id)
	interaction_state_changed.emit(self)
	return make_result(true, "legacy.stage_done", {"stage": tr("legacy.stage." + stage_id)})


func get_inspection(_context: InteractionContext) -> Dictionary:
	var body: String = tr("legacy.site.description")
	if legacy != null:
		body += "\n"
		for index: int in WaltLegacy.STAGES.size():
			var stage: Dictionary = WaltLegacy.STAGES[index]
			var mark: String = "✓" if index < legacy.stage else ("›" if index == legacy.stage else "·")
			var line: String = "%s %s" % [mark, tr("legacy.stage." + str(stage["id"]))]
			if int(stage["credits"]) > 0:
				line += " · %d Cr" % int(stage["credits"])
			if bool(stage["scrappy"]):
				line += " · " + tr("legacy.with_scrappy")
			body += "\n" + line
		body += "\n\n" + tr("legacy.papers_found").format({"found": legacy.docs.size(), "total": WaltLegacy.DOCS.size()})
	return {"title": tr(name_key), "body": body}
