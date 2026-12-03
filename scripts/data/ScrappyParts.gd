class_name ScrappyParts
extends Resource
## All of Scrappy's modules and his first outfit (docs/scrappy-modules.md).

## Slots in display order. drive and body must never be empty.
const SLOTS: PackedStringArray = ["drive", "body", "arm_left", "arm_right", "antenna", "accessory", "paint"]
const REQUIRED: PackedStringArray = ["drive", "body", "paint"]

@export var parts: Array[ScrappyPart] = []
## Slot -> part id he wakes up with (Walt's emergency chassis).
@export var start_outfit: Dictionary = {}
## Head model and where the antenna and a hat sit on it.
@export var head_model: PackedScene
@export var antenna_socket: Vector3 = Vector3(0.12, 0.29, -0.02)
@export var head_top_socket: Vector3 = Vector3(0, 0.3, 0)
## In front of the eyes (sunglasses).
@export var head_front_socket: Vector3 = Vector3(0, 0.16, 0.17)


func get_part(part_id: String) -> ScrappyPart:
	for part: ScrappyPart in parts:
		if part != null and part.id == part_id:
			return part
	return null


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	var ids: Dictionary = {}
	for part: ScrappyPart in parts:
		if part == null or part.id.is_empty():
			problems.append("part without id")
			continue
		if ids.has(part.id):
			problems.append("duplicate part %s" % part.id)
		ids[part.id] = true
		if part.model == null and part.slot != ScrappyPart.SLOT_PAINT:
			problems.append("%s: no model" % part.id)
		var fits_any: bool = false
		for slot: String in SLOTS:
			fits_any = fits_any or part.fits(slot)
		if not fits_any:
			problems.append("%s: unknown slot %s" % [part.id, part.slot])
	for slot: String in REQUIRED:
		var part: ScrappyPart = get_part(str(start_outfit.get(slot, "")))
		if part == null or not part.fits(slot) or part.unlock != "start":
			problems.append("start outfit needs a %s" % slot)
	for slot: String in start_outfit:
		var part: ScrappyPart = get_part(str(start_outfit[slot]))
		if part == null or not part.fits(slot):
			problems.append("start outfit: %s does not fit %s" % [start_outfit[slot], slot])
	return problems
