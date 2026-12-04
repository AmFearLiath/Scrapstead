class_name NeighborTalk
extends Interactable
## E on a visiting neighbour (docs/neighbors.md): a chat. The scene decides
## what they say; this only reports the wish.

var visitor: NeighborVisitor


func is_interaction_available() -> bool:
	return visitor != null and visitor.visible and not visitor.is_gone()


func get_selection_priority() -> int:
	return -1


func interact(_context: InteractionContext) -> Dictionary:
	visitor.talk_requested.emit(visitor)
	return make_result(true, "")
