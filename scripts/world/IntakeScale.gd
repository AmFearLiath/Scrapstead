class_name IntakeScale
extends Interactable
## The scale at the scrap intake (docs/scrap-intake.md): shows the waiting
## offer in the intake panel, or tells when the next seller is due.

@export var intake: ScrapIntake


func is_interaction_available() -> bool:
	return intake != null and intake.is_installed() and not object_id.is_empty()


func get_action_key() -> String:
	return "ui.action.intake_offer" if intake.has_offer() else "ui.action.intake_wait"


func get_prompt_detail(_context: InteractionContext) -> String:
	if intake.has_offer():
		var offer: Dictionary = intake.get_offer()
		return tr("ui.intake.detail").format({"seller": tr(str(offer["name"])), "count": (offer["items"] as Array).size(),
			"price": offer["price"]})
	return tr("ui.intake.detail_wait").format({"seconds": int(ceil(intake.get_seconds_until_next()))})


func get_inspection(_context: InteractionContext) -> Dictionary:
	return {"title": tr("machine.scrap_intake.name"), "body": tr("machine.scrap_intake.description")}


func interact(_context: InteractionContext) -> Dictionary:
	if not intake.has_offer():
		return make_result(false, "ui.intake.no_offer_yet",
			{"seconds": int(ceil(intake.get_seconds_until_next()))})
	var result: Dictionary = make_result(true)
	result["panel"] = "intake"
	result["panel_data"] = {"intake": intake}
	return result
