extends TestSuite
## Yard decoration (docs/yard-decoration.md): new decorations and fences in the
## build catalog, lanterns that light up in the evening, perches for the
## sparrows and the paint tool for the containers.

const YARD: String = "res://scenes/world/OldYardTest.tscn"
const NEW: PackedStringArray = ["decor_bunting", "decor_birdhouse", "decor_sunflowers", "decor_scrap_robot",
	"decor_spool_table", "decor_lantern", "paths_fence_picket", "paths_fence_tin", "paths_fence_gate"]

var _session: Node
var _credits: int = 0


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game(level: int = 0) -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene.clock.speed = 0.0
	if level > 0:
		unlock_business_level(scene, level)
	return scene


## Buys and places a piece on the nearest free spot around `near`; its uid.
func _place_near(scene: Node, placeable_id: String, near: Vector2i) -> String:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
	for distance: int in range(0, 40):
		for dx: int in range(-distance, distance + 1):
			for dy: int in range(-distance, distance + 1):
				var anchor := near + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != distance or not placed.check_placement(definition, anchor, 0)["ok"]:
					continue
				_credits += 1
				scene.get_wallet().credit(placed.get_price(definition), "decoration-test-%d" % _credits, "test")
				return str(placed.place(placeable_id, anchor, 0).get("uid", ""))
	return ""


func _has_point(points: Array, point: Vector3) -> bool:
	for candidate: Vector3 in points:
		if candidate.distance_to(point) < 0.01:
			return true
	return false


func test_new_pieces_in_the_catalog() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	for placeable_id: String in NEW:
		var definition: PlaceableDefinition = placed.catalog.get_definition(placeable_id)
		if not check(definition != null, "%s is in the catalog" % placeable_id):
			continue
		check(definition.category in ["decor", "paths"], "%s: decoration or fence" % placeable_id)
		check(definition.price > 0, "%s has a price" % placeable_id)
		check(tr(definition.name_key) != definition.name_key and tr(definition.description_key) != definition.description_key,
			"%s has its texts" % placeable_id)
		check(ResourceLoader.exists("res://assets/ui/thumbs/%s.png" % placeable_id), "%s has a catalog picture" % placeable_id)
		var node: Node = definition.scene.instantiate()
		check(node.get_node_or_null("Model") != null and node.get_node("Model").get_child_count() > 0,
			"%s has its model" % placeable_id)
		node.free()
		var uid: String = _place_near(scene, placeable_id, Vector2i(50, -34))
		check(not uid.is_empty(), "%s can be placed" % placeable_id)
		var bodies: Array[Node] = placed.get_node_for(uid).find_children("*", "CollisionObject3D", true, false) \
			if not uid.is_empty() else []
		check_eq(not bodies.is_empty(), definition.solid, "%s: solid or walkable as defined" % placeable_id)
		if not uid.is_empty():
			placed.remove(uid)


func test_perches_and_lanterns() -> void:
	var scene: Node = await _new_game()
	var placed: PlacedObjects = scene.get_placed()
	var house_uid: String = _place_near(scene, "decor_birdhouse", Vector2i(50, -34))
	var fence_uid: String = _place_near(scene, "paths_fence_tin", Vector2i(50, -44))
	var lantern_uid: String = _place_near(scene, "decor_lantern", Vector2i(60, -34))
	check(not house_uid.is_empty() and not fence_uid.is_empty() and not lantern_uid.is_empty(), "all three placed")
	await wait_physics_frames(2)
	scene._refresh_perches()
	var house: Vector3 = placed.get_node_for(house_uid).global_position + Vector3(0.0, 1.95, 0.0)
	check(_has_point(scene.birds.perches, house), "sparrows sit on the bird house")
	var fence: Node3D = placed.get_node_for(fence_uid)
	check(_has_point(scene.birds.perches, fence.global_transform * Vector3(0.66, 1.68, 0.0)), "and on the tin fence")
	# A bought lantern lights up in the evening like the six along the paths.
	var lantern: Node3D = placed.get_node_for(lantern_uid)
	scene.clock.set_time(12.0, 2)
	scene._update_life(1.0, true)
	check(lantern.has_node("GlowingGlass") and lantern.has_node("Light"), "the lantern gets its light")
	check(scene.get_lanterns().has(lantern), "and counts as a lantern")
	check(not (lantern.get_node("Light") as OmniLight3D).visible, "dark at noon")
	scene.clock.set_time(23.0, 2)
	scene._update_life(1.0, true)
	check((lantern.get_node("Light") as OmniLight3D).visible, "alight at night")
	check_eq(scene.get_lanterns().size(), 7, "six along the paths and the bought one")
	# Back to storage: the light goes with it, nothing breaks.
	check(placed.remove(lantern_uid)["ok"], "the lantern goes back to storage")
	await wait_process_frames(2)
	scene._update_life(1.0, true)
	check_eq(scene.get_lanterns().size(), 6, "six lanterns again")


func test_paint_tool() -> void:
	var scene: Node = await _new_game(2)
	var placed: PlacedObjects = scene.get_placed()
	var uid: String = _place_near(scene, "break_container", Vector2i(50, -50))
	var gnome_uid: String = _place_near(scene, "decor_gnome", Vector2i(30, -60))
	if not check(not uid.is_empty() and not gnome_uid.is_empty(), "a break container and a gnome in the yard"):
		return
	var node: Node3D = placed.get_node_for(uid)
	scene.enter_build_mode()
	var build: BuildMode = scene.build_mode
	build.set_tool(BuildMode.TOOL_PAINT)
	build.aim_at(node.global_position)
	check_eq(build.get_hover_uid(), uid, "the cursor is on the container")
	check(build.confirm()["ok"], "a click paints it")
	check_eq(placed.get_paint(uid), 1, "in the first colour")
	check_eq(PaintJob.shown_coat(node), 1, "and it shows")
	build.confirm()
	check_eq(placed.get_paint(uid), 2, "the next click, the next colour")
	check(build.undo()["ok"], "painting can be undone")
	check_eq(placed.get_paint(uid), 1, "back to the first colour")
	build.undo()
	check_eq(placed.get_paint(uid), 0, "and as delivered")
	check_eq(PaintJob.shown_coat(node), 0, "without paint")
	check(build.redo()["ok"], "redo paints again")
	check_eq(placed.get_paint(uid), 1, "first colour again")
	build.aim_at(placed.get_node_for(gnome_uid).global_position)
	var gnome: Dictionary = build.confirm()
	check(not gnome["ok"], "a gnome cannot be painted")
	check_eq(str(gnome["message_key"]), "build.paint.cannot", "and the toast says so")
	scene.exit_build_mode()
	# The coat survives saving and continuing.
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	placed = scene.get_placed()
	check_eq(placed.get_paint(uid), 1, "the coat is saved")
	check_eq(PaintJob.shown_coat(placed.get_node_for(uid)), 1, "and shows after loading")
	# Back to storage takes the paint off.
	check(placed.remove(uid)["ok"], "the container goes to storage")
	check_eq(placed.get_paint(uid), 0, "without its coat")
