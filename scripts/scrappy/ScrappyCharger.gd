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


## Scrappy's photos (docs/photo-album.md): up to 12 polaroids on a cork board
## beside the pad. No photos, no board.
func set_photos(textures: Array) -> PhotoWall:
	var wall: PhotoWall = get_node_or_null("PhotoWall") as PhotoWall
	if wall == null:
		wall = _build_photo_wall()
	wall.count = textures.size()
	wall.visible = not textures.is_empty()
	wall.collision_layer = 4 if wall.visible else 0
	var pins: Node3D = wall.get_node("Pins")
	for child: Node in pins.get_children():
		pins.remove_child(child)
		child.queue_free()
	for index: int in mini(textures.size(), 12):
		var polaroid := Node3D.new()
		polaroid.position = Vector3(-0.27 + (index % 4) * 0.18, 1.3 - int(index / 4) * 0.18, 0.025)
		polaroid.rotation.z = deg_to_rad([-6.0, 4.0, -2.0, 7.0, 3.0, -5.0][index % 6])
		pins.add_child(polaroid)
		var card := MeshInstance3D.new()
		var card_mesh := BoxMesh.new()
		card_mesh.size = Vector3(0.15, 0.17, 0.006)
		card_mesh.material = _flat(Color(0.97, 0.96, 0.92))
		card.mesh = card_mesh
		polaroid.add_child(card)
		var photo := MeshInstance3D.new()
		var photo_mesh := QuadMesh.new()
		photo_mesh.size = Vector2(0.13, 0.1)
		var material := _flat(Color(0.25, 0.24, 0.22))
		var texture: Texture2D = textures[index] as Texture2D
		if texture != null:
			material.albedo_color = Color.WHITE
			material.albedo_texture = texture
		photo_mesh.material = material
		photo.mesh = photo_mesh
		photo.position = Vector3(0, 0.017, 0.0035)
		polaroid.add_child(photo)
	return wall


func _build_photo_wall() -> PhotoWall:
	var wall := PhotoWall.new()
	wall.name = "PhotoWall"
	wall.object_id = "scrappy_photo_wall_%d" % get_instance_id()
	wall.name_key = "album.wall_name"
	wall.action_key = "ui.action.album"
	wall.highlight_radius = 0.5
	wall.position = Vector3(1.2, 0.0, 0.5)
	wall.rotation.y = deg_to_rad(-45.0)
	wall.collision_layer = 4
	wall.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.6, 1.2)
	shape.shape = box
	shape.position = Vector3(0, 0.8, 0.3)
	wall.add_child(shape)
	var point := Marker3D.new()
	point.name = "InteractionPoint"
	point.position = Vector3(0, 0, 0.7)
	wall.add_child(point)
	var post := MeshInstance3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.06, 1.25, 0.06)
	post_mesh.material = _flat(Color(0.38, 0.26, 0.16))
	post.mesh = post_mesh
	post.position = Vector3(0, 0.62, -0.04)
	wall.add_child(post)
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(0.8, 0.6, 0.04)
	board_mesh.material = _flat(Color(0.72, 0.55, 0.36))
	board.mesh = board_mesh
	board.position = Vector3(0, 1.13, 0)
	wall.add_child(board)
	var pins := Node3D.new()
	pins.name = "Pins"
	wall.add_child(pins)
	add_child(wall)
	return wall


static func _flat(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	return material
