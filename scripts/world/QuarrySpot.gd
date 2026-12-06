class_name QuarrySpot
extends Interactable
## One thing to use in the gravel pit or at the pickup (docs/quarry.md): a
## heap, an old machine, Kalle, the pickup. The site fills in the callables;
## the spot only hands the questions on.

## -> bool
var available: Callable
## -> String (localization key of the action)
var action: Callable
## (context) -> String, localized
var detail: Callable
## -> float
var hold: Callable
## (context) -> Dictionary {ok, message_key, message_args}
var requirements: Callable
## (context) -> Dictionary (Interactable.make_result)
var act: Callable
## -> String, localized body of the R text
var inspect: Callable
## Big things (the old machines): half size of the footprint in local space;
## the interaction point is then the nearest spot on it to the player.
var reach_half := Vector3.ZERO
var player: Node3D


func get_interaction_point() -> Vector3:
	if reach_half == Vector3.ZERO or player == null or not is_instance_valid(player):
		return super()
	var local: Vector3 = global_transform.affine_inverse() * player.global_position
	var clamped := Vector3(clampf(local.x, -reach_half.x, reach_half.x), 0.0,
		clampf(local.z, -reach_half.z, reach_half.z))
	return global_transform * clamped


func is_interaction_available() -> bool:
	return is_visible_in_tree() and (not available.is_valid() or bool(available.call()))


func get_action_key() -> String:
	return str(action.call()) if action.is_valid() else action_key


func get_prompt_detail(context: InteractionContext) -> String:
	return str(detail.call(context)) if detail.is_valid() else ""


func get_hold_duration() -> float:
	return float(hold.call()) if hold.is_valid() else 0.0


func check_requirements(context: InteractionContext) -> Dictionary:
	if requirements.is_valid():
		return requirements.call(context)
	return super(context)


func interact(context: InteractionContext) -> Dictionary:
	var check: Dictionary = check_requirements(context)
	if not bool(check.get("ok", false)):
		return make_result(false, str(check.get("message_key", "")), check.get("message_args", {}))
	if act.is_valid():
		return act.call(context)
	return super(context)


func get_inspection(_context: InteractionContext) -> Dictionary:
	if inspect.is_valid():
		return {"title": get_display_name(), "body": str(inspect.call())}
	return super(_context)
