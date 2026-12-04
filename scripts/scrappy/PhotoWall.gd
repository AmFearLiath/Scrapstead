class_name PhotoWall
extends Interactable
## The polaroid board at Scrappy's charging station (docs/photo-album.md):
## his photos are pinned to it; E opens the album. Built by ScrappyCharger.

signal album_requested

var count: int = 0


func is_interaction_available() -> bool:
	return visible and count > 0


func get_selection_priority() -> int:
	return -1


func get_prompt_detail(_context: InteractionContext) -> String:
	return tr("album.wall_detail").format({"count": count})


func interact(_context: InteractionContext) -> Dictionary:
	album_requested.emit()
	return make_result(true, "")
