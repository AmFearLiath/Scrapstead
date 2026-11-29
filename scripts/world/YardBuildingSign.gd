class_name YardBuildingSign
extends Interactable
## The door of a business building (docs/yard-buildings.md): tells what the
## building does and, for the workshop, which machines it reaches.

@export var building: YardBuilding


func is_interaction_available() -> bool:
	return building != null and not object_id.is_empty()


func get_selection_priority() -> int:
	return -1


func get_prompt_detail(_context: InteractionContext) -> String:
	return building.get_effect_line()


func interact(_context: InteractionContext) -> Dictionary:
	return make_result(true, "ui.building.effect", {"effect": building.get_effect_line()})
