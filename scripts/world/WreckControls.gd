class_name WreckControls
extends Interactable
## The wreck on a wreck bay (docs/car-wrecks.md): hold E to take the next part
## off; once it is stripped, the body goes to a car press in reach or - with
## none nearby - back onto the tow truck for a few credits.

@export var bay: WreckBay


func is_interaction_available() -> bool:
	return bay != null and bay.is_installed() and bay.has_wreck() and not object_id.is_empty()


## Usable from both long sides: the middle of the car counts.
func get_interaction_point() -> Vector3:
	return global_position


func get_action_key() -> String:
	if bay.has_body():
		return "ui.action.wait" if bay.has_press_in_reach() else "ui.action.tow_body"
	return "ui.action.take_part"


func get_hold_duration() -> float:
	return bay.table.part_seconds if bay.has_wreck() and not bay.has_body() else 0.0


func get_prompt_detail(_context: InteractionContext) -> String:
	if bay.has_body():
		if bay.has_press_in_reach():
			return tr("ui.wreck.body_press")
		return tr("ui.wreck.body_tow").format({"credits": bay.table.body_tow_credits})
	var next_id: String = bay.get_parts_left()[0]
	return tr("ui.wreck.detail").format({"left": bay.get_parts_left().size(),
		"next": tr("item.%s.name" % next_id)})


func get_inspection(_context: InteractionContext) -> Dictionary:
	return {"title": tr("yard.wreck"), "body": tr("ui.wreck.rules").format({
		"seconds": NumberFormat.decimal(bay.table.part_seconds, 0), "credits": bay.table.body_tow_credits})}


func check_requirements(_context: InteractionContext) -> Dictionary:
	if bay.has_body():
		if bay.has_press_in_reach():
			return {"ok": false, "message_key": "ui.wreck.body_press", "message_args": {}}
		return {"ok": true, "message_key": "", "message_args": {}}
	if bay.get_free_mat_slots() <= 0:
		return {"ok": false, "message_key": "ui.wreck.mat_full", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"], requirements["message_args"])
	if bay.has_body():
		var credits: int = bay.tow_body()
		interaction_state_changed.emit(self)
		return make_result(true, "ui.wreck.towed", {"credits": credits})
	var item: ScrapItem = bay.take_part()
	interaction_state_changed.emit(self)
	if item == null:
		return make_result(false, "ui.wreck.mat_full")
	return make_result(true, "ui.wreck.part_off", {"part": item.get_display_name(),
		"left": bay.get_parts_left().size()})
