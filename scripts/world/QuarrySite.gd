class_name QuarrySite
extends Node3D
## The gravel pit as a place to walk (docs/quarry.md, Phase 6 T7). Far from
## the yard in the same scene: a sunken floor of gravel with high terraced
## walls at the back and a low bank toward the camera, the road in from the
## south, a pond, the old weighing hut, five heaps with scrap, three old
## machines to take apart, Kalle (once the pit outpost is bought) and the
## pickup to drive home. Built once, on the first trip. The scene listens to
## the signals and does the rest (items, clock, books).

signal heap_searched(heap: String, items: PackedStringArray, at: Vector3)
signal part_taken(machine: String, part: String, items: PackedStringArray, at: Vector3)
signal kalle_asked
signal home_requested

## Far south of the valley; nothing of the yard is in view from here.
const ORIGIN := Vector3(0.0, 0.0, 320.0)
## The pit floor (local), used to find what lies in the pit.
const FLOOR := Rect2(-18.0, -18.0, 36.0, 36.0)
## The camera looks in from the south-west, so the high walls stand in the
## north and east and the low banks (and the road) in the south and west.
const ARRIVE_AT := Vector3(-4.2, 0.0, 11.6)
const PICKUP_AT := Vector3(-4.2, 0.0, 15.0)
const HUT_AT := Vector3(12.5, 0.0, -13.0)
const KALLE_AT := Vector3(10.4, 0.0, -10.6)
const POND_AT := Vector3(12.0, 0.0, 12.0)
const HEAP_MODEL := "res://assets/models/quarry_heap.glb"
const HUT_MODEL := "res://assets/models/quarry_hut.glb"
const KALLE_MODEL := "res://assets/models/kalle_model.glb"
const PICKUP_MODEL := "res://assets/models/pickup_truck.glb"
const SAND_MATERIAL := "res://assets/materials/ground_sand.tres"
const MEADOW_MATERIAL := "res://assets/materials/ground_outer.tres"
const PATH_MATERIAL := "res://assets/materials/ground_path.tres"
const WATER_MATERIAL := "res://assets/materials/water.tres"
const NOISE := "res://assets/environment/noise_detail.png"
const NATURE := "res://assets/nature/meshes/"
const TERRACE_LOW := 2.4
const TERRACE_HIGH := 5.2

var quarry: Quarry
var player: Node3D
## -> int (today)
var day_provider: Callable
## -> bool: Kalle is there (the pit outpost is bought).
var kalle_present: Callable
## -> int: parts in Kalle's stock.
var kalle_stock: Callable

var heaps: Dictionary = {}
var machines: Dictionary = {}
var kalle: QuarrySpot
var pickup: QuarrySpot
var _machine_models: Dictionary = {}
var _heap_models: Dictionary = {}
var _cliff: StandardMaterial3D
var _floor_material: ShaderMaterial


func _ready() -> void:
	position = ORIGIN
	_build_ground()
	_build_dressing()
	_build_hut()
	_build_heaps()
	_build_machines()
	_build_kalle()
	_build_pickup()
	refresh()


## Day used for the heaps.
func _today() -> int:
	return int(day_provider.call()) if day_provider.is_valid() else 1


## World position of a local spot in the pit.
func at(local: Vector3) -> Vector3:
	return ORIGIN + local


## Whether a world position lies in the pit (floor and banks).
static func contains(world: Vector3) -> bool:
	var local: Vector3 = world - ORIGIN
	return Rect2(-40.0, -40.0, 80.0, 80.0).has_point(Vector2(local.x, local.z))


## Heaps, machine parts and Kalle up to date.
func refresh() -> void:
	sync_weather()
	var day: int = _today()
	for heap: String in _heap_models:
		var scrap: Node3D = (_heap_models[heap] as Node3D).get_node_or_null("Scrap") as Node3D
		if scrap != null:
			scrap.visible = quarry.heap_has_scrap(heap, day)
	for machine: String in _machine_models:
		var model: Node3D = _machine_models[machine]
		var removed: PackedStringArray = quarry.removed_groups(machine)
		for part: Array in Quarry.MACHINES[machine]["parts"]:
			var node: Node3D = model.get_node_or_null(str(part[0])) as Node3D
			if node != null:
				node.visible = not removed.has(str(part[0]))
	if kalle != null:
		var present: bool = kalle_present.is_valid() and bool(kalle_present.call())
		kalle.visible = present
		kalle.collision_layer = (4 | 1) if present else 0


# --- Ground --------------------------------------------------------------------------

func _build_ground() -> void:
	_cliff = StandardMaterial3D.new()
	_cliff.albedo_color = Color(0.64, 0.56, 0.46)
	_cliff.albedo_texture = load(NOISE) as Texture2D
	_cliff.uv1_triplanar = true
	_cliff.uv1_scale = Vector3(0.18, 0.18, 0.18)
	_cliff.roughness = 1.0
	var sand: Material = _pit_floor_material()
	var meadow: Material = load(MEADOW_MATERIAL) as Material
	# The pit floor, a little larger than the walkable part.
	_slab("Floor", Vector3(0.0, -0.05, 0.0), Vector3(44.0, 0.1, 44.0), sand, true)
	# High terraces at the back (north and east), the plateau beyond.
	_slab("TerraceNorthLow", Vector3(6.0, TERRACE_LOW / 2.0, -20.5), Vector3(60.0, TERRACE_LOW, 5.0), _cliff, true)
	_slab("TerraceNorthHigh", Vector3(6.0, TERRACE_HIGH / 2.0, -29.0), Vector3(60.0, TERRACE_HIGH, 12.0), _cliff,
		true)
	_slab("TerraceEastLow", Vector3(20.5, TERRACE_LOW / 2.0, 2.0), Vector3(5.0, TERRACE_LOW, 46.0), _cliff, true)
	_slab("TerraceEastHigh", Vector3(29.0, TERRACE_HIGH / 2.0, 0.0), Vector3(12.0, TERRACE_HIGH, 60.0), _cliff,
		true)
	_slab("PlateauNorth", Vector3(10.0, TERRACE_HIGH - 0.05, -60.0), Vector3(110.0, 0.1, 50.0), meadow, false)
	_slab("PlateauEast", Vector3(60.0, TERRACE_HIGH - 0.05, 10.0), Vector3(50.0, 0.1, 110.0), meadow, false)
	# Low banks toward the camera (west and south) with the road gap.
	_slab("BankWest", Vector3(-20.0, 0.4, 0.0), Vector3(4.0, 0.8, 40.0), _cliff, true)
	_slab("BankSouthEast", Vector3(8.5, 0.4, 20.0), Vector3(23.0, 0.8, 4.0), _cliff, true)
	_slab("BankSouthWest", Vector3(-14.5, 0.4, 20.0), Vector3(11.0, 0.8, 4.0), _cliff, true)
	_slab("Outside", Vector3(-30.0, -0.06, 40.0), Vector3(100.0, 0.1, 60.0), meadow, false)
	_slab("Road", Vector3(-5.0, -0.02, 34.0), Vector3(6.0, 0.1, 40.0), load(PATH_MATERIAL) as Material, false)
	# Walls that keep the player in the pit (the road out is the pickup).
	for wall: Array in [[Vector3(0.0, 1.5, 22.6), Vector3(50.0, 3.0, 1.0)], [Vector3(-22.6, 1.5, 0.0),
			Vector3(1.0, 3.0, 50.0)]]:
		var body := StaticBody3D.new()
		body.name = "Edge"
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = wall[1]
		shape.shape = box
		body.add_child(shape)
		body.position = wall[0]
		add_child(body)
	# The pond in the south-east corner.
	var water := MeshInstance3D.new()
	water.name = "Pond"
	var disc := CylinderMesh.new()
	disc.top_radius = 3.4
	disc.bottom_radius = 3.4
	disc.height = 0.04
	disc.radial_segments = 32
	water.mesh = disc
	water.material_override = load(WATER_MATERIAL) as Material
	water.position = POND_AT + Vector3(0.0, 0.03, 0.0)
	add_child(water)
	var pond_body := StaticBody3D.new()
	pond_body.name = "PondEdge"
	pond_body.collision_layer = 1
	pond_body.collision_mask = 0
	var pond_shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 3.0
	cylinder.height = 1.0
	pond_shape.shape = cylinder
	pond_body.add_child(pond_shape)
	pond_body.position = POND_AT + Vector3(0.0, 0.5, 0.0)
	add_child(pond_body)


## The yard's sand shader, its masks moved so the pit floor reads like the
## yard (gravel, trodden paths) instead of meadow. Weather reaches it through
## sync_weather().
func _pit_floor_material() -> Material:
	var source: ShaderMaterial = load(SAND_MATERIAL) as ShaderMaterial
	if source == null:
		return null
	_floor_material = source.duplicate() as ShaderMaterial
	# Pit (-24..24, -24..24) onto the yard plot (0..48, -36..12).
	var shift := Vector2(ORIGIN.x - 24.0, ORIGIN.z + 12.0)
	var world_rect: Vector4 = source.get_shader_parameter("world_rect") if source.get_shader_parameter("world_rect") \
		!= null else Vector4(-30.0, -66.0, 140.0, 96.0)
	_floor_material.set_shader_parameter("world_rect", Vector4(world_rect.x + shift.x, world_rect.y + shift.y,
		world_rect.z, world_rect.w))
	_floor_material.set_shader_parameter("yard_rect", Vector4(ORIGIN.x - 24.0, ORIGIN.z - 24.0, 48.0, 48.0))
	_floor_material.set_shader_parameter("rail_z", -1000.0)
	sync_weather()
	return _floor_material


## Copies the weather of the yard's sand (wet, snow, leaves) to the pit floor.
func sync_weather() -> void:
	var source: ShaderMaterial = load(SAND_MATERIAL) as ShaderMaterial
	if source == null or _floor_material == null:
		return
	for parameter: String in ["wetness", "snow", "leaves", "raining", "season", "sky_tint", "brightness"]:
		var value: Variant = source.get_shader_parameter(parameter)
		if value != null:
			_floor_material.set_shader_parameter(parameter, value)


func _slab(slab_name: String, center: Vector3, size: Vector3, material: Material, collide: bool) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = slab_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = center
	add_child(mesh)
	if not collide:
		return
	var body := StaticBody3D.new()
	body.name = slab_name + "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var shape_box := BoxShape3D.new()
	shape_box.size = size
	shape.shape = shape_box
	body.add_child(shape)
	body.position = center
	add_child(body)


# --- Rocks, trees, scrap lying about ------------------------------------------------

func _build_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301
	# Boulders along the foot of each terrace hide the hard edges.
	var faces: Array = [[Vector3(-20.0, 0.0, -18.2), Vector3(1, 0, 0), 40.0, 0.0],
		[Vector3(-20.0, TERRACE_LOW, -23.2), Vector3(1, 0, 0), 44.0, TERRACE_LOW],
		[Vector3(18.2, 0.0, -18.0), Vector3(0, 0, 1), 40.0, 0.0],
		[Vector3(23.2, TERRACE_LOW, -23.0), Vector3(0, 0, 1), 46.0, TERRACE_LOW]]
	for face: Array in faces:
		var start: Vector3 = face[0]
		var along: Vector3 = face[1]
		var step: float = 0.0
		while step < float(face[2]):
			var mesh: String = ["rock_a", "rock_b", "rock_c"][rng.randi_range(0, 2)]
			var size: float = rng.randf_range(1.6, 2.8)
			_nature(mesh, start + along * step + Vector3(rng.randf_range(-0.4, 0.4), -0.2, rng.randf_range(-0.4, 0.4)),
				rng.randf() * TAU, Vector3(size, rng.randf_range(0.8, 1.2) * size, size))
			step += rng.randf_range(2.2, 3.6)
	# Loose stones and pebbles on the floor.
	for index: int in 40:
		var spot := Vector3(rng.randf_range(-17.0, 17.0), 0.0, rng.randf_range(-17.0, 17.0))
		_nature(["pebble_a", "pebble_c", "pebble_e", "stones_round", "stones_wide"][index % 5], spot, rng.randf() * TAU,
			Vector3.ONE * rng.randf_range(0.8, 1.6))
	# Pines and dead trees on the plateau, reeds by the pond.
	for index: int in 26:
		var on_north: bool = index % 2 == 0
		var spot := Vector3(rng.randf_range(-30.0, 40.0), TERRACE_HIGH, rng.randf_range(-48.0, -38.0)) if on_north \
			else Vector3(rng.randf_range(38.0, 48.0), TERRACE_HIGH, rng.randf_range(-36.0, 34.0))
		_nature(["pine_a", "pine_b", "pine_c", "pine_d", "dead_a", "dead_b"][rng.randi_range(0, 5)], spot,
			rng.randf() * TAU, Vector3.ONE * rng.randf_range(1.6, 2.4))
	for index: int in 9:
		var spot := Vector3(rng.randf_range(-16.0, 32.0), TERRACE_HIGH, rng.randf_range(-34.0, -31.0)) if index < 5 \
			else Vector3(rng.randf_range(31.0, 33.0), TERRACE_HIGH, rng.randf_range(-20.0, 24.0))
		_nature(["bush", "grass_tall", "fern"][index % 3], spot, rng.randf() * TAU, Vector3.ONE * 1.4)
	for index: int in 10:
		var angle: float = index * TAU / 10.0
		_nature(["grass_tall", "grass_wispy_a", "plant_a"][index % 3],
			POND_AT + Vector3(cos(angle) * 3.6, 0.0, sin(angle) * 3.6), angle, Vector3.ONE * 1.2)
	# Outside the bank: meadow with a few trees and the road.
	for index: int in 14:
		var spot := Vector3(rng.randf_range(-60.0, -24.0), 0.0, rng.randf_range(-20.0, 60.0)) if index % 2 == 0 \
			else Vector3(rng.randf_range(0.0, 30.0), 0.0, rng.randf_range(24.0, 50.0))
		_nature(["tree_a", "tree_b", "pine_c", "bush", "dead_c"][index % 5], spot, rng.randf() * TAU,
			Vector3.ONE * rng.randf_range(1.2, 2.0))
	# Old things of the gravel works lying about.
	for entry: Array in [["res://assets/models/tyre_stack.glb", Vector3(-15.5, 0.0, -13.5), 0.4],
			["res://assets/models/barrel_group.glb", Vector3(15.5, 0.0, -4.0), 1.2],
			["res://assets/models/girder.glb", Vector3(-1.5, 0.0, -14.5), 0.2],
			["res://assets/models/pallet_stack.glb", Vector3(8.2, 0.0, -14.4), 0.0],
			["res://assets/models/engine_block.glb", Vector3(-14.5, 0.0, -2.5), 2.0]]:
		_model(str(entry[0]), entry[1], float(entry[2]))


func _nature(mesh_name: String, spot: Vector3, yaw: float, scale_value: Vector3) -> void:
	var mesh: Mesh = load(NATURE + mesh_name + ".res") as Mesh
	if mesh == null:
		return
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = spot
	instance.rotation.y = yaw
	instance.scale = scale_value
	add_child(instance)


func _model(path: String, spot: Vector3, yaw: float) -> Node3D:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return null
	var model: Node3D = scene.instantiate() as Node3D
	model.position = spot
	model.rotation.y = yaw
	add_child(model)
	return model


func _solid(body_name: String, spot: Vector3, yaw: float, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, size.y / 2.0, 0.0)
	body.add_child(shape)
	body.position = spot
	body.rotation.y = yaw
	add_child(body)
	return body


# --- The hut and Kalle ------------------------------------------------------------------

func _build_hut() -> void:
	_model(HUT_MODEL, HUT_AT, 0.0)
	_solid("HutBody", HUT_AT, 0.0, Vector3(3.4, 2.6, 2.6))
	var sign := Label3D.new()
	sign.name = "HutSign"
	sign.text = tr("quarry.sign")
	sign.font_size = 64
	sign.pixel_size = 0.004
	sign.modulate = Color(0.24, 0.18, 0.14)
	sign.outline_size = 0
	sign.position = HUT_AT + Vector3(0.0, 2.15, 1.29)
	add_child(sign)


func _build_kalle() -> void:
	kalle = _spot("QuarryKalle", "quarry_kalle", "quarry.kalle.name", KALLE_AT, Vector3(0.7, 1.8, 0.7))
	kalle.rotation.y = -0.5
	var scene: PackedScene = load(KALLE_MODEL) as PackedScene
	if scene != null:
		kalle.add_child(scene.instantiate())
	kalle.action = func() -> String: return "ui.action.talk"
	kalle.detail = func(_context: InteractionContext) -> String:
		var stock: int = int(kalle_stock.call()) if kalle_stock.is_valid() else 0
		return tr("ui.quarry.kalle_stock").format({"count": stock}) if stock > 0 else tr("ui.quarry.kalle_none")
	kalle.act = func(_context: InteractionContext) -> Dictionary:
		kalle_asked.emit()
		return Interactable.make_result(true, "")
	kalle.inspect = func() -> String: return tr("quarry.kalle.description")


# --- Heaps -------------------------------------------------------------------------------

func _build_heaps() -> void:
	for heap: String in Quarry.HEAP_ORDER:
		var spot: Vector3 = Quarry.HEAPS[heap][0]
		var body: QuarrySpot = _spot("QuarryHeap_" + heap, "quarry_" + heap, "quarry.heap.name", spot,
			Vector3(2.2, 0.9, 2.0))
		body.rotation.y = float(Quarry.HEAPS[heap][1])
		body.highlight_radius = 1.4
		var scene: PackedScene = load(HEAP_MODEL) as PackedScene
		if scene != null:
			var model: Node3D = scene.instantiate() as Node3D
			body.add_child(model)
			_heap_models[heap] = model
		body.reach_half = Vector3(1.0, 0.0, 0.9)
		body.action = func() -> String: return "ui.action.search"
		body.hold = func() -> float: return Quarry.HEAP_SECONDS
		body.detail = func(_context: InteractionContext) -> String:
			if quarry.heap_has_scrap(heap, _today()):
				return tr("ui.quarry.heap_full")
			return tr("ui.quarry.heap_empty").format({"days": maxi(1, quarry.get_heap_ready_day(heap) - _today())})
		body.requirements = func(_context: InteractionContext) -> Dictionary:
			if not quarry.heap_has_scrap(heap, _today()):
				return {"ok": false, "message_key": "ui.quarry.heap_searched",
					"message_args": {"days": maxi(1, quarry.get_heap_ready_day(heap) - _today())}}
			return {"ok": true, "message_key": "", "message_args": {}}
		body.act = func(_context: InteractionContext) -> Dictionary:
			var items: PackedStringArray = quarry.search_heap(heap, _today())
			refresh()
			heap_searched.emit(heap, items, at(spot + Vector3(0.0, 0.0, 1.6)))
			return Interactable.make_result(true, "ui.quarry.heap_found", {"count": items.size()})
		body.inspect = func() -> String: return tr("quarry.heap.description")
		heaps[heap] = body


# --- The old machines --------------------------------------------------------------------

func _build_machines() -> void:
	for machine: String in Quarry.MACHINE_ORDER:
		var data: Dictionary = Quarry.MACHINES[machine]
		var size: Vector3 = data["size"]
		var spot: Vector3 = data["at"]
		var body: QuarrySpot = _spot("QuarryMachine_" + machine, "quarry_" + machine, "quarry.%s.name" % machine,
			spot, size)
		body.rotation.y = float(data["yaw"])
		body.highlight_radius = 1.0
		var scene: PackedScene = load(str(data["model"])) as PackedScene
		if scene != null:
			var model: Node3D = scene.instantiate() as Node3D
			body.add_child(model)
			_machine_models[machine] = model
		body.reach_half = Vector3(size.x / 2.0 + 0.2, 0.0, size.z / 2.0 + 0.2)
		body.action = func() -> String: return "ui.action.quarry_take"
		body.available = func() -> bool: return not quarry.is_stripped(machine)
		body.hold = func() -> float: return Quarry.PART_SECONDS
		body.detail = func(_context: InteractionContext) -> String:
			return tr("ui.quarry.part_detail").format({"part": tr("quarry.part." + quarry.next_part(machine).to_lower()),
				"left": Quarry.part_count(machine) - quarry.get_parts_taken(machine)})
		body.act = func(_context: InteractionContext) -> Dictionary:
			var part: String = quarry.next_part(machine)
			var items: PackedStringArray = quarry.take_part(machine)
			refresh()
			var drop: Vector3 = body.get_interaction_point()
			part_taken.emit(machine, part, items, drop)
			var key: String = "ui.quarry.stripped" if quarry.is_stripped(machine) else "ui.quarry.part_taken"
			return Interactable.make_result(true, key, {"part": tr("quarry.part." + part.to_lower()),
				"name": tr("quarry.%s.name" % machine), "count": items.size()})
		body.inspect = func() -> String:
			return tr("quarry.%s.description" % machine) + "\n\n" + (tr("ui.quarry.stripped_note") \
				if quarry.is_stripped(machine) else tr("ui.quarry.parts_left").format(
				{"count": Quarry.part_count(machine) - quarry.get_parts_taken(machine)}))
		machines[machine] = body


# --- The pickup home ----------------------------------------------------------------------

func _build_pickup() -> void:
	pickup = _spot("QuarryPickup", "quarry_pickup", "ui.quarry.pickup", PICKUP_AT, Vector3(1.9, 1.6, 4.6))
	var scene: PackedScene = load(PICKUP_MODEL) as PackedScene
	if scene != null:
		pickup.add_child(scene.instantiate())
	pickup.rotation.y = PI
	pickup.highlight_radius = 1.2
	pickup.reach_half = Vector3(1.2, 0.0, 2.5)
	pickup.action = func() -> String: return "ui.action.quarry_home"
	pickup.hold = func() -> float: return 0.6
	pickup.detail = func(_context: InteractionContext) -> String: return tr("ui.quarry.home_detail")
	pickup.act = func(_context: InteractionContext) -> Dictionary:
		home_requested.emit()
		return Interactable.make_result(true, "")
	pickup.inspect = func() -> String: return tr("ui.quarry.pickup_description")


func _spot(node_name: String, id: String, name_key: String, spot: Vector3, size: Vector3) -> QuarrySpot:
	var body := QuarrySpot.new()
	body.name = node_name
	body.object_id = id
	body.name_key = name_key
	body.description_key = "-"
	body.collision_layer = 4 | 1
	body.collision_mask = 0
	body.player = player
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, size.y / 2.0, 0.0)
	body.add_child(shape)
	body.position = spot
	add_child(body)
	return body
