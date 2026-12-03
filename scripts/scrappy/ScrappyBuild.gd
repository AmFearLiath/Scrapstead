class_name ScrappyBuild
extends Node
## Scrappy's modules (docs/scrappy-modules.md): which parts he has found, which
## are fitted, the model put together from them and what they do. The player
## changes what Scrappy can do, never who he is.
##
## Fitted parts only change the model and four numbers (speed, cargo, finder
## radius, magnet); his behaviour stays in ScrappyController.

signal outfit_changed
signal part_found(part: ScrappyPart)

@export var catalog: ScrappyParts
## Node the assembled model goes under (VisualRoot).
@export var model_parent: Node3D

var _owned: PackedStringArray = []
## Slot -> part id ("" = empty).
var _equipped: Dictionary = {}
var _model: Node3D


func _ready() -> void:
	reset_to_start()


## Walt's emergency chassis: the start outfit and nothing else.
func reset_to_start() -> void:
	_owned = PackedStringArray()
	_equipped = {}
	if catalog == null:
		return
	for part: ScrappyPart in catalog.parts:
		if part.unlock == "start":
			_owned.append(part.id)
	for slot: String in ScrappyParts.SLOTS:
		_equipped[slot] = str(catalog.start_outfit.get(slot, ""))


func get_owned() -> PackedStringArray:
	return _owned


func owns(part_id: String) -> bool:
	return _owned.has(part_id)


func get_equipped(slot: String) -> ScrappyPart:
	return catalog.get_part(str(_equipped.get(slot, ""))) if catalog != null else null


## Parts he has that fit this slot, in catalog order.
func get_options(slot: String) -> Array[ScrappyPart]:
	var options: Array[ScrappyPart] = []
	if catalog == null:
		return options
	for part: ScrappyPart in catalog.parts:
		if part.fits(slot) and owns(part.id):
			options.append(part)
	return options


## Marks a part as found. Returns true when it is new.
func add_part(part_id: String) -> bool:
	var part: ScrappyPart = catalog.get_part(part_id) if catalog != null else null
	if part == null or owns(part_id):
		return false
	_owned.append(part_id)
	part_found.emit(part)
	return true


## Fits a part into a slot ("" empties it). `stored` = pieces in his cargo now
## (a smaller body must not lose them). {"success", "message_key", "message_args"}.
func equip(slot: String, part_id: String, stored: int = 0) -> Dictionary:
	if not ScrappyParts.SLOTS.has(slot):
		return Interactable.make_result(false, "scrappy.build.unknown_slot")
	if part_id.is_empty():
		if ScrappyParts.REQUIRED.has(slot):
			return Interactable.make_result(false, "scrappy.build.required")
		_equipped[slot] = ""
		_after_change()
		return Interactable.make_result(true, "scrappy.build.removed")
	var part: ScrappyPart = catalog.get_part(part_id)
	if part == null or not owns(part_id):
		return Interactable.make_result(false, "scrappy.build.not_owned")
	if not part.fits(slot):
		return Interactable.make_result(false, "scrappy.build.does_not_fit",
			{"part": tr(part.name_key), "slot": tr("scrappy.slot." + slot)})
	for other: String in _equipped:
		if other != slot and _equipped[other] == part_id and part.slot != ScrappyPart.SLOT_ARM:
			return Interactable.make_result(false, "scrappy.build.in_use")
	if part.slot == ScrappyPart.SLOT_ARM:
		for other: String in ["arm_left", "arm_right"]:
			if other != slot and _equipped.get(other, "") == part_id:
				return Interactable.make_result(false, "scrappy.build.in_use")
	if slot == "body" and part.cargo < stored:
		return Interactable.make_result(false, "scrappy.build.cargo_full", {"count": stored})
	_equipped[slot] = part_id
	_after_change()
	return Interactable.make_result(true, "scrappy.build.fitted", {"part": tr(part.name_key)})


# --- Effects ------------------------------------------------------------------------

## Drive times body (a full barrel is heavy).
func get_speed_factor() -> float:
	var drive: ScrappyPart = get_equipped("drive")
	var body: ScrappyPart = get_equipped("body")
	return (drive.speed_factor if drive != null else 1.0) * (body.speed_factor if body != null else 1.0)


## How the ground changes his speed ("" = not at all).
func get_terrain() -> String:
	var drive: ScrappyPart = get_equipped("drive")
	return drive.terrain if drive != null else ""


## Factor on his speed at a spot: `on_path` = gravel path there.
func get_ground_factor(on_path: bool) -> float:
	match get_terrain():
		"wheels":
			return 1.15 if on_path else 0.85
		"legs":
			return 1.0
		"hover":
			return 1.0
	return 1.0


func has_assist() -> bool:
	return _any_fitted(func(part: ScrappyPart) -> bool: return part.assist)


func has_dig() -> bool:
	return _any_fitted(func(part: ScrappyPart) -> bool: return part.dig)


func has_mail() -> bool:
	return _any_fitted(func(part: ScrappyPart) -> bool: return part.mail)


## Extra battery drain of all fitted parts.
func get_energy_load() -> float:
	var total: float = 0.0
	for slot: String in ScrappyParts.SLOTS:
		var part: ScrappyPart = get_equipped(slot)
		if part != null:
			total += part.energy_use
	return total


func _any_fitted(test: Callable) -> bool:
	for slot: String in ScrappyParts.SLOTS:
		var part: ScrappyPart = get_equipped(slot)
		if part != null and bool(test.call(part)):
			return true
	return false


func get_cargo() -> int:
	var body: ScrappyPart = get_equipped("body")
	return body.cargo if body != null else 0


func get_finder_radius() -> float:
	var antenna: ScrappyPart = get_equipped("antenna")
	return antenna.finder_radius if antenna != null else 0.0


func has_magnet() -> bool:
	for slot: String in ["arm_left", "arm_right"]:
		var arm: ScrappyPart = get_equipped(slot)
		if arm != null and arm.magnet:
			return true
	return false


## Where carried pieces are shown (Scrappy's own space).
func get_cargo_socket() -> Vector3:
	var drive: ScrappyPart = get_equipped("drive")
	var body: ScrappyPart = get_equipped("body")
	return Vector3(0, drive.body_height if drive != null else 0.0, 0) + (body.cargo_socket if body != null else Vector3.ZERO)


## Height of the speech anchor above the ground.
func get_top_height() -> float:
	var drive: ScrappyPart = get_equipped("drive")
	var body: ScrappyPart = get_equipped("body")
	return (drive.body_height if drive != null else 0.0) + (body.head_socket.y if body != null else 0.36) + 0.6


# --- Model --------------------------------------------------------------------------

## Builds the model from the fitted parts: Chassis (drive), Body with ArmL/ArmR
## and accessories, Head with Antenna - the node names ScrappyAnimator expects.
func assemble() -> Node3D:
	if model_parent == null or catalog == null:
		return null
	if _model != null:
		model_parent.remove_child(_model)
		_model.queue_free()
	_model = Node3D.new()
	_model.name = "Model"
	model_parent.add_child(_model)
	var drive: ScrappyPart = get_equipped("drive")
	var body: ScrappyPart = get_equipped("body")
	var chassis: Node3D = _instance(drive, "Chassis", _model, Vector3.ZERO)
	var body_y: float = drive.body_height if drive != null else 0.0
	var body_node: Node3D = _instance(body, "Body", _model, Vector3(0, body_y, 0))
	if body_node == null:
		body_node = Node3D.new()
		body_node.name = "Body"
		_model.add_child(body_node)
		body_node.position = Vector3(0, body_y, 0)
	var arm_socket: Vector3 = body.arm_socket if body != null else Vector3(0.17, 0.24, 0)
	_instance(get_equipped("arm_right"), "ArmR", body_node, arm_socket)
	var left: Node3D = _instance(get_equipped("arm_left"), "ArmL", body_node,
		Vector3(-arm_socket.x, arm_socket.y, arm_socket.z))
	if left != null:
		left.scale = Vector3(-1, 1, 1)
	var head_socket: Vector3 = body.head_socket if body != null else Vector3(0, 0.36, 0)
	var head: Node3D = catalog.head_model.instantiate() if catalog.head_model != null else Node3D.new()
	head.name = "Head"
	_model.add_child(head)
	head.position = Vector3(0, body_y, 0) + head_socket
	_instance(get_equipped("antenna"), "Antenna", head, catalog.antenna_socket)
	var accessory: ScrappyPart = get_equipped("accessory")
	if accessory != null:
		match accessory.mount:
			"head_top":
				_instance(accessory, "Accessory", head, catalog.head_top_socket)
			"head_front":
				_instance(accessory, "Accessory", head, catalog.head_front_socket)
			"neck":
				_instance(accessory, "Accessory", _model, head.position)
			"back":
				_instance(accessory, "Accessory", body_node, body.back_socket if body != null else Vector3.ZERO)
			_:
				_instance(accessory, "Accessory", body_node, body.front_socket if body != null else Vector3.ZERO)
	if chassis == null:
		push_warning("ScrappyBuild: no drive fitted")
	var paint: ScrappyPart = get_equipped("paint")
	if paint != null and paint.tint != Color.WHITE:
		_tint(head, paint.tint, ["Antenna", "Accessory"])
		_tint(body_node, paint.tint, ["ArmL", "ArmR", "Accessory"])
	return _model


## Multiplies a colour onto every surface below `root` (copies the materials).
func _tint(root: Node, colour: Color, skip: Array = []) -> void:
	for child: Node in root.get_children():
		if skip.has(str(child.name)):
			continue
		if child is MeshInstance3D:
			var mesh_node: MeshInstance3D = child
			for surface: int in mesh_node.get_surface_override_material_count():
				var material: Material = mesh_node.get_active_material(surface)
				if material is BaseMaterial3D:
					var copy: BaseMaterial3D = (material as BaseMaterial3D).duplicate()
					copy.albedo_color = copy.albedo_color * colour
					mesh_node.set_surface_override_material(surface, copy)
		_tint(child, colour, skip)


func get_model() -> Node3D:
	return _model


func _instance(part: ScrappyPart, node_name: String, parent: Node3D, at: Vector3) -> Node3D:
	if part == null or part.model == null:
		return null
	var node: Node3D = part.model.instantiate()
	node.name = node_name
	parent.add_child(node)
	node.position = at
	return node


func _after_change() -> void:
	assemble()
	outfit_changed.emit()


# --- Save ---------------------------------------------------------------------------

func get_save_state() -> Dictionary:
	return {"owned": Array(_owned), "equipped": _equipped.duplicate()}


## Unknown parts are dropped; a slot with an unknown or missing part falls back
## to the start outfit (drive and body are never empty).
func apply_save_state(state: Dictionary) -> PackedStringArray:
	var notes: PackedStringArray = []
	reset_to_start()
	for part_id: Variant in state.get("owned", []):
		if catalog.get_part(str(part_id)) == null:
			notes.append("scrappy part '%s' unknown, dropped" % part_id)
		elif not owns(str(part_id)):
			_owned.append(str(part_id))
	var saved: Variant = state.get("equipped", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for slot: String in ScrappyParts.SLOTS:
			if not (saved as Dictionary).has(slot):
				continue
			var part_id: String = str(saved[slot])
			var part: ScrappyPart = catalog.get_part(part_id)
			if part_id.is_empty() and not ScrappyParts.REQUIRED.has(slot):
				_equipped[slot] = ""
			elif part != null and owns(part_id) and part.fits(slot):
				_equipped[slot] = part_id
			else:
				notes.append("scrappy slot %s: '%s' not usable, start part kept" % [slot, part_id])
	return notes
