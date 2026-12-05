class_name RailRamp
extends BalePallet
## Loading ramp of the rail siding (docs/region.md, Etappe 3): a bale pallet
## built in code beside the north fence. The player and the staff put bales on
## it; the freight wagon takes them all when it leaves at 18:00.

const RAMP_PREFIX := "rail_ramp"
const COLUMNS := 6
const ROWS := 2
const LAYERS := 2
const STEP := Vector3(0.75, 0.62, 1.0)
const BASE_Y := 0.36

## The player's basket (for the prompt). Set by the scene.
var basket: CarryInventory


func _init() -> void:
	capacity = RailSiding.CAPACITY
	var slots := Node3D.new()
	slots.name = "Slots"
	add_child(slots)
	for index: int in COLUMNS * ROWS * LAYERS:
		var marker := Marker3D.new()
		var layer: int = index / (COLUMNS * ROWS)
		var cell: int = index % (COLUMNS * ROWS)
		marker.position = Vector3((cell % COLUMNS - (COLUMNS - 1) * 0.5) * STEP.x, BASE_Y + layer * STEP.y,
			(cell / COLUMNS - (ROWS - 1) * 0.5) * STEP.z)
		slots.add_child(marker)


func get_bale_count() -> int:
	return get_output_items().size()


## The bale ids on the ramp (for the wagon).
func get_bale_ids() -> Array:
	var ids: Array = []
	for item: ScrapItem in get_output_items():
		ids.append(item.get_item_id())
	return ids


## The wagon takes every bale on the ramp; returns their item ids.
func load_wagon() -> Array:
	var ids: Array = []
	for item: ScrapItem in get_output_items():
		ids.append(item.get_item_id())
		item.set_state(ScrapItem.State.PROCESSED)
		item.queue_free()
	return ids


## The player puts every bale from the basket on the ramp.
func feed_from_inventory(inventory: CarryInventory) -> int:
	var fed: int = 0
	for entry: Dictionary in inventory.get_entries():
		var item: ScrapItem = _objects.get(entry["object_id"]) as ScrapItem
		if item == null or not can_accept(item.get_item_id()):
			continue
		if not inventory.remove(item.object_id):
			continue
		accept_item(item)
		fed += 1
	return fed
