class_name YardExpansion
extends Node3D
## A piece of land next to the yard that can be bought (docs/yard-expansion.md).
## Before the purchase it lies behind the old fence: visible, overgrown, out of
## reach. Owning the ware `ware_id` opens it: the old fence and its barrier go,
## the new fence around the bigger plot appears, the ground turns into yard
## sand and the build area grows. The scene controller adopts the content
## (fixtures, stashes) into build mode and rebuilds navigation.
##
## No save data of its own: owning the ware is the state. Apply it before the
## placed objects of a save are restored, so objects on the new land fit.

signal opened

## Catalog ware that is the purchase of the land.
@export var ware_id: String = "yard_expansion_east"
## Buildable area (world X/Z) of the whole yard once the land is owned.
@export var buildable_area: Rect2 = Rect2(0.5, -35.5, 71.0, 35.0)
## Land area (world X/Z) of this expansion, for the ground.
@export var land_area: Rect2 = Rect2(48.0, -36.0, 24.0, 36.0)
## The yard before the purchase (world X/Z): grass grows in along its fence.
@export var plot_area: Rect2 = Rect2(0.0, -36.0, 48.0, 36.0)
## Nodes of the old boundary that disappear (paths below the scene root).
@export var old_boundary: PackedStringArray = ["LevelGeometry/Boundaries/FenceEast",
	"LevelGeometry/Boundaries/BarrierEast"]
## Ground materials before and after the purchase.
@export var wild_ground: Material
@export var yard_ground: Material
## Fixtures on the land (children of Content), adopted into build mode once owned.
@export var content: Node3D

const FENCE_TALL: Array[String] = ["res://assets/models/fence_tall_a.glb", "res://assets/models/fence_tall_a.glb",
	"res://assets/models/fence_tall_b.glb", "res://assets/models/fence_tall_c.glb"]
const FENCE_LOW: Array[String] = ["res://assets/models/fence_low_a.glb", "res://assets/models/fence_low_b.glb",
	"res://assets/models/fence_low_a.glb", "res://assets/models/fence_low_c.glb"]
const PANEL := 4.0

var _owned: bool = false
var _fences: Node3D
var _ground: MeshInstance3D


func _ready() -> void:
	_build_ground()
	_fences = Node3D.new()
	_fences.name = "Fences"
	add_child(_fences)
	var x0: float = land_area.position.x
	var x1: float = land_area.end.x
	var z0: float = land_area.position.y
	var z1: float = land_area.end.y
	# Same look as the yard: tall fence north and east, low fence south.
	_fence_run(Vector3(x0, 0, z0), Vector3(x1, 0, z0), true, PI)
	_fence_run(Vector3(x1, 0, z1), Vector3(x1, 0, z0), true, PI * 0.5)
	_fence_run(Vector3(x0, 0, z1), Vector3(x1, 0, z1), false, PI)
	_barrier(Vector3((x0 + x1) * 0.5, 1.5, z0 - 0.35), Vector3(land_area.size.x + 1.0, 3, 0.5))
	_barrier(Vector3((x0 + x1) * 0.5, 1.5, z1 + 0.35), Vector3(land_area.size.x + 1.0, 3, 0.5))
	_barrier(Vector3(x1 + 0.35, 1.5, (z0 + z1) * 0.5), Vector3(0.5, 3, land_area.size.y + 2.0))
	for corner: Vector3 in [Vector3(x1, 1.05, z0), Vector3(x1, 0.5, z1)]:
		var post := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.14, corner.y * 2.0, 0.14)
		post.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.36, 0.26, 0.18)
		material.roughness = 0.9
		post.material_override = material
		_fences.add_child(post)
		post.position = corner
	_apply_visuals()


func is_owned() -> bool:
	return _owned


## Opens the land (owned = true) or keeps it closed. Safe to call repeatedly.
func apply(owned: bool) -> void:
	if owned == _owned:
		return
	_owned = owned
	_apply_visuals()
	if owned:
		opened.emit()


## Fixtures on the land: [node path below the scene root, name key].
func get_fixtures() -> Array[Node3D]:
	var fixtures: Array[Node3D] = []
	if content != null:
		for child: Node in content.get_children():
			if child is Node3D and child.find_child("Collision", false, false) != null:
				fixtures.append(child)
	return fixtures


func _apply_visuals() -> void:
	_fences.visible = _owned
	for body: Node in _fences.find_children("*", "CollisionShape3D", true, false):
		(body as CollisionShape3D).disabled = not _owned
	var root: Node = get_parent()
	for path: String in old_boundary:
		var node: Node3D = root.get_node_or_null(path) as Node3D
		if node == null:
			continue
		node.visible = not _owned
		for shape: Node in node.find_children("*", "CollisionShape3D", true, false):
			(shape as CollisionShape3D).disabled = _owned
	if _ground != null:
		_ground.material_override = yard_ground if _owned else wild_ground
	# The yard ground shows grass along the fence of the current yard.
	var area: Rect2 = plot_area.merge(land_area) if _owned else plot_area
	if yard_ground is ShaderMaterial:
		(yard_ground as ShaderMaterial).set_shader_parameter("yard_rect",
			Vector4(area.position.x, area.position.y, area.size.x, area.size.y))


func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_mask = 0
	# Position before entering the tree: the physics server only picks up a
	# later move with the next physics step, and the first navigation scan of
	# the yard runs before that (it would see the ground block at the origin).
	body.position = Vector3(land_area.get_center().x, -0.15, land_area.get_center().y)
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(land_area.size.x, 0.3, land_area.size.y)
	shape.shape = box
	body.add_child(shape)
	_ground = MeshInstance3D.new()
	_ground.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = box.size
	_ground.mesh = mesh
	body.add_child(_ground)


## Fence panels (4 m models), scaled to fit the run, variants mixed.
func _fence_run(from: Vector3, to: Vector3, tall: bool, yaw: float) -> void:
	var length: float = from.distance_to(to)
	var count: int = maxi(1, roundi(length / PANEL))
	var panel_length: float = length / count
	var direction: Vector3 = (to - from).normalized()
	var variants: Array[String] = FENCE_TALL if tall else FENCE_LOW
	for index: int in count:
		var scene: PackedScene = load(variants[(index * 5 + int(from.x)) % variants.size()])
		var panel: Node3D = scene.instantiate()
		_fences.add_child(panel)
		panel.position = from + direction * (panel_length * (index + 0.5))
		panel.rotation.y = yaw
		panel.scale = Vector3(panel_length / PANEL, 1.0, 1.0)


func _barrier(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.position = center
	_fences.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
