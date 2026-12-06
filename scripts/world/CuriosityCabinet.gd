class_name CuriosityCabinet
extends Interactable
## Walt's curiosity cabinet at the shed (docs/curiosities.md): E puts every
## rare find from the basket on its shelf, R shows the collections.
## Phase 6 (T6): missing finds stand as dark outlines on their shelf, and R
## names each missing find, where it turns up and whether that source is open.

## Shelf heights (cabinet space) bottom to top, one per collection.
const SHELF_Y: Array[float] = [0.16, 0.6, 1.04, 1.48]
const SLOT_X: Array[float] = [-0.4, 0.0, 0.4]
const PIECE_SCALE := 1.2
## Outline of a missing find: dark, see-through, unlit.
const GHOST_COLOUR := Color(0.13, 0.1, 0.08, 0.5)

## Emitted with the finds just put in the cabinet.
signal displayed(item_ids: PackedStringArray)

var curiosities: Curiosities
var catalog: ItemCatalog
## Object ID -> ScrapItem of the scene; set by the scene.
var objects: Dictionary = {}
## Source -> "" when it can bring finds now, else the key of what it still
## needs (set by the scene; unset means every source is open).
var source_lock: Callable
## Rare finds lying in the yard or in the basket right now (set by the scene).
var present_provider: Callable
var _pieces: Node3D
var _ghosts: Node3D
static var _ghost_material: StandardMaterial3D


func is_interaction_available() -> bool:
	return visible and curiosities != null


func get_action_key() -> String:
	return "ui.action.cabinet_display"


func get_prompt_detail(context: InteractionContext) -> String:
	var line: String = tr("ui.cabinet.detail").format({"count": curiosities.displayed.size(),
		"total": Curiosities.SOURCES.size(), "sets": curiosities.get_done_sets().size()})
	if _basket_finds(context).is_empty():
		line += "\n" + tr("ui.cabinet.bring")
	return line


func get_inspection(_context: InteractionContext) -> Dictionary:
	var lines: PackedStringArray = []
	var present: PackedStringArray = present_provider.call() if present_provider.is_valid() else []
	var missing: int = 0
	for set_id: String in Curiosities.SET_ORDER:
		var done: bool = curiosities.is_set_done(set_id)
		lines.append(("✓ " if done else "") + tr("cabinet.set.%s" % set_id) + " – " \
			+ tr("cabinet.bonus.%s" % set_id) + ("" if done else " " + tr("ui.cabinet.bonus_open")))
		var shown: PackedStringArray = []
		var open: PackedStringArray = []
		for item_id: String in Curiosities.SETS[set_id]:
			if curiosities.displayed.has(item_id):
				shown.append(tr("item.%s.name" % item_id))
			else:
				missing += 1
				open.append("   ◦ " + get_missing_line(item_id, present))
		if not shown.is_empty():
			lines.append("   • " + ", ".join(shown))
		lines.append_array(open)
	var head: String = tr("ui.cabinet.rules")
	if missing > 0:
		head += "\n" + tr("ui.cabinet.missing_count").format({"count": missing})
	return {"title": tr("yard.curiosity_cabinet"), "body": head + "\n\n" + "\n".join(lines)}


## "Name – missing: where it turns up" plus what that source still needs, or
## that the find already lies in the yard or basket.
func get_missing_line(item_id: String, present: PackedStringArray = []) -> String:
	var source: String = Curiosities.get_source(item_id)
	var line: String = tr("ui.cabinet.missing_line").format({"item": tr("item.%s.name" % item_id),
		"where": tr("cabinet.where.%s" % source)})
	if present.has(item_id):
		return line + " " + tr("ui.cabinet.lying_here")
	var lock: String = str(source_lock.call(source)) if source_lock.is_valid() else ""
	if not lock.is_empty():
		line += " " + tr("ui.cabinet.locked").format({"need": tr(lock)})
	return line


func check_requirements(context: InteractionContext) -> Dictionary:
	if _basket_finds(context).is_empty():
		return {"ok": false, "message_key": "ui.cabinet.nothing", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	var requirements: Dictionary = check_requirements(context)
	if not requirements["ok"]:
		return make_result(false, requirements["message_key"], requirements["message_args"])
	var placed: PackedStringArray = []
	for item: ScrapItem in _basket_finds(context):
		if not context.inventory.remove(item.object_id):
			continue
		if curiosities.display(item.get_item_id()):
			item.set_state(ScrapItem.State.SOLD)
			placed.append(item.get_item_id())
	refresh()
	interaction_state_changed.emit(self)
	if placed.is_empty():
		return make_result(false, "ui.cabinet.nothing")
	displayed.emit(placed)
	var names: PackedStringArray = []
	for item_id: String in placed:
		names.append(tr("item.%s.name" % item_id))
	return make_result(true, "ui.cabinet.displayed", {"items": ", ".join(names)})


## Finds in the basket the cabinet still misses (one of each).
func _basket_finds(context: InteractionContext) -> Array[ScrapItem]:
	var finds: Array[ScrapItem] = []
	if context == null or context.inventory == null or curiosities == null:
		return finds
	var seen: PackedStringArray = []
	for entry: Dictionary in context.inventory.get_entries():
		var item_id: String = str(entry["item_id"])
		if not Curiosities.is_curiosity(item_id) or curiosities.displayed.has(item_id) or seen.has(item_id):
			continue
		var item: ScrapItem = objects.get(entry["object_id"]) as ScrapItem
		if item != null:
			finds.append(item)
			seen.append(item_id)
	return finds


## The finds on their shelves.
func refresh() -> void:
	if _pieces == null:
		_pieces = Node3D.new()
		_pieces.name = "Pieces"
		add_child(_pieces)
	if _ghosts == null:
		_ghosts = Node3D.new()
		_ghosts.name = "Ghosts"
		add_child(_ghosts)
	for holder: Node3D in [_pieces, _ghosts]:
		for child: Node in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	if curiosities == null or catalog == null:
		return
	for shelf: int in Curiosities.SET_ORDER.size():
		var finds: Array = Curiosities.SETS[Curiosities.SET_ORDER[shelf]]
		for slot: int in finds.size():
			var item_id: String = str(finds[slot])
			var definition: ItemDefinition = catalog.get_definition(item_id)
			if definition == null or definition.model == null:
				continue
			var shown: bool = curiosities.displayed.has(item_id)
			var piece: Node3D = definition.model.instantiate() as Node3D
			piece.name = item_id
			(_pieces if shown else _ghosts).add_child(piece)
			piece.position = Vector3(SLOT_X[slot], SHELF_Y[shelf], 0.02)
			piece.rotation.y = deg_to_rad(-12.0 + slot * 12.0)
			piece.scale = Vector3.ONE * PIECE_SCALE
			if not shown:
				_make_ghost(piece)


## Turns a model into the dark outline of a missing find.
static func _make_ghost(piece: Node) -> void:
	if _ghost_material == null:
		_ghost_material = StandardMaterial3D.new()
		_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_material.albedo_color = GHOST_COLOUR
	var mesh: MeshInstance3D = piece as MeshInstance3D
	if mesh != null:
		mesh.material_override = _ghost_material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in piece.get_children():
		_make_ghost(child)
