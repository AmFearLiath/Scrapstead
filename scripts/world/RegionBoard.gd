class_name RegionBoard
extends Interactable
## Walt's map of the valley at the gate (docs/region.md): opens the region map
## where the player sends someone out with the pickup.

## -> String: one line about the pickup right now (set by the scene).
var status_provider: Callable


func is_interaction_available() -> bool:
	return visible


func get_action_key() -> String:
	return "ui.action.region_map"


func get_prompt_detail(_context: InteractionContext) -> String:
	return str(status_provider.call()) if status_provider.is_valid() else ""


func interact(_context: InteractionContext) -> Dictionary:
	var result: Dictionary = make_result(true, "")
	result["panel"] = "region"
	return result
