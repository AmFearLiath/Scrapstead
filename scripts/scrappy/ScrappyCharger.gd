class_name ScrappyCharger
extends Node3D
## Scrappy's charging station (docs/scrappy-life.md): when his battery runs
## low he drives onto the pad by himself. Purely comfort - without it he only
## recharges slowly while the player stands still.

## Lamp that glows while he charges (optional).
@export var lamp: OmniLight3D


func _ready() -> void:
	set_corner(0, PackedStringArray(), null)


func get_pad_position() -> Vector3:
	return global_position


func set_charging(charging: bool) -> void:
	if lamp != null:
		lamp.visible = charging


## Scrappy's corner (docs/scrappy-work.md, Etappe 2): the stages he has built
## show, the gifts stand on the shelf.
func set_corner(stage: int, gifts: PackedStringArray, catalog: ItemCatalog) -> void:
	var corner: Node3D = get_node_or_null("Corner") as Node3D
	if corner == null:
		return
	for index: int in range(1, 8):
		var group: Node3D = corner.get_node_or_null("Stage%d" % index) as Node3D
		if group != null:
			group.visible = index <= stage
	var shelf: Node3D = corner.get_node_or_null("Gifts") as Node3D
	if shelf == null:
		shelf = Node3D.new()
		shelf.name = "Gifts"
		corner.add_child(shelf)
	for child: Node in shelf.get_children():
		shelf.remove_child(child)
		child.queue_free()
	if stage < 2 or catalog == null:
		return
	for index: int in gifts.size():
		var definition: ItemDefinition = catalog.get_definition(gifts[index])
		if definition == null or definition.model == null:
			continue
		var piece: Node3D = definition.model.instantiate()
		shelf.add_child(piece)
		piece.position = Vector3(-0.45 + (index % 3) * 0.45, 0.38 + int(index / 3) * 0.3, -0.62)
		piece.scale = Vector3.ONE * 0.7
