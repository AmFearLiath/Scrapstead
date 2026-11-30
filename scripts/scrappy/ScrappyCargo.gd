class_name ScrappyCargo
extends PlacedStorage
## What Scrappy carries for the player (docs/scrappy-modules.md): a body with
## room (crate, fridge) holds a few pieces. Press E at him with a full basket
## to load him, with an empty one to take everything back. No machine supply.

## Shows the stored pieces (set by the scene; optional).
signal contents_changed


func _ready() -> void:
	super()
	capacity = 0


## Offered only when it makes sense, so talking to him keeps working.
func is_interaction_available() -> bool:
	if capacity <= 0 or context == null or context.inventory == null:
		return false
	return not context.inventory.is_empty() or not get_stored_ids().is_empty()


func get_selection_priority() -> int:
	return -1


func get_display_name() -> String:
	return tr("scrappy.name")


func get_prompt_detail(_context: InteractionContext) -> String:
	var names: PackedStringArray = []
	for object_id_value: String in get_stored_ids():
		var item: ScrapItem = objects.get(object_id_value) as ScrapItem
		if item != null:
			names.append(item.get_display_name())
	return tr("scrappy.cargo.detail").format({"used": get_stored_ids().size(), "capacity": capacity,
		"contents": ", ".join(names) if not names.is_empty() else tr("ui.storage.empty")})


func interact(interaction_context: InteractionContext) -> Dictionary:
	var result: Dictionary = super(interaction_context)
	contents_changed.emit()
	return result


func store_items(items: Array) -> Array[ScrapItem]:
	var stored: Array[ScrapItem] = super(items)
	contents_changed.emit()
	return stored


## No machines get anything from Scrappy.
func _process(_delta: float) -> void:
	pass
