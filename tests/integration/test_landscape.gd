extends TestSuite
## The valley around the yard (docs/graphics.md): the generated scenery
## (tools/make_scenery.py), its terrain masks, the old railway bed the rail
## siding builds on, and the sun's path of DayLighting.

const SCENERY: String = "res://scenes/world/OutsideScenery.tscn"
const CONTROLLER: String = "res://scripts/world/OldYardTestController.gd"
const EXTRA: String = "res://assets/environment/terrain_extra.png"
const RAIL_HALF: float = 1.7
const RAIL_END_X: float = 34.0


func _rail_z() -> float:
	return float((load(CONTROLLER) as GDScript).get_script_constant_map()["RAIL_Z"])


func test_scenery_structure() -> void:
	var scenery: Node3D = (load(SCENERY) as PackedScene).instantiate()
	tree.root.add_child(scenery)
	check(scenery is Landscape, "the scenery grows its plants itself")
	for path: String in ["Terrain", "Water", "RailBridge", "Props", "RailBed", "Trees", "Bushes", "Rocks"]:
		check(scenery.get_node_or_null(path) != null, "has " + path)
	check((scenery.get_node("Trees") as Node3D).get_child_count() > 60, "a forest")
	check_eq((scenery as Landscape).get_instance_count(), 0, "nothing grown without a display")
	scenery.queue_free()


func test_trees_never_stand_between_camera_and_yard() -> void:
	var scenery: Node3D = (load(SCENERY) as PackedScene).instantiate()
	for child: Node in scenery.get_node("Trees").get_children():
		var position: Vector3 = (child as Node3D).position
		check(position.z < -36.0 or position.x > 72.0, "tree north or east of the yard: %s" % position)
	scenery.free()


func test_railway_bed_is_free_for_the_siding() -> void:
	var rail_z: float = _rail_z()
	var scenery: Node3D = (load(SCENERY) as PackedScene).instantiate()
	for group: String in ["Props", "Trees", "Bushes", "Rocks"]:
		for child: Node in scenery.get_node(group).get_children():
			var position: Vector3 = (child as Node3D).position
			if position.x < RAIL_END_X:
				check(absf(position.z - rail_z) > RAIL_HALF + 0.8, "%s clear of the bed: %s" % [child.name, position])
	var junk: Array[Node] = scenery.get_node("RailBed").get_children()
	check(junk.size() >= 3, "junk lies on the bed until the siding comes")
	for child: Node in junk:
		check(absf((child as Node3D).position.z - rail_z) < 1.0, "%s lies on the bed" % child.name)
	var bridge: Node3D = scenery.get_node("RailBridge")
	check_near(bridge.position.z, rail_z, 0.01, "the bridge carries the bed")
	scenery.free()
	# The masks mark the bed (alpha) so no grass grows through the sleepers.
	var extra: Image = (load(EXTRA) as Texture2D).get_image()
	extra.convert(Image.FORMAT_RGBA8)
	var rect := Rect2(-30.0, -66.0, 140.0, 96.0)
	var sample := func(x: float, z: float) -> Color:
		return extra.get_pixel(int((x - rect.position.x) / rect.size.x * extra.get_width()),
			int((z - rect.position.y) / rect.size.y * extra.get_height()))
	for x: float in [-20.0, 2.0, 10.0, 25.0]:
		var bed: Color = sample.call(x, rail_z)
		check(bed.a < 0.75, "gravel bed at x %.0f (alpha %.2f)" % [x, bed.a])
		check_near(bed.r * 6.0 - 1.0, 0.0, 0.05, "the bed is level at x %.0f" % x)
	check_near((sample.call(20.0, -20.0) as Color).a, 1.0, 0.01, "no bed in the yard")
	check_near((sample.call(60.0, rail_z) as Color).a, 1.0, 0.01, "the bed ends at the buffer stop")


func test_sun_path() -> void:
	check_near(DayLighting.sun_arc(6.0 * 60.0), -1.0, 0.001, "sunrise")
	check_near(DayLighting.sun_arc(14.0 * 60.0), 0.0, 0.001, "noon of the yard")
	check_near(DayLighting.sun_arc(20.0 * 60.0), 1.0, 0.001, "sunset")
	check_near(DayLighting.sun_arc(23.5 * 60.0), 1.0, 0.001, "stays set at night")
	check_near(DayLighting.sun_arc(2.0 * 60.0), -1.0, 0.001, "before sunrise")
	check(DayLighting.sun_arc(10.0 * 60.0) < 0.0 and DayLighting.sun_arc(17.0 * 60.0) > 0.0, "morning and evening")
