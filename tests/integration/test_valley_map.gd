extends TestSuite
## Walt's valley map as a picture (docs/region.md, Talkarte): layout, zoom and
## layers, the two new places and how they become known.

const YARD: String = "res://scenes/world/OldYardTest.tscn"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene.clock.speed = 0.0
	return scene


func test_layout_matches_the_places() -> void:
	check(ValleyLayout.map_size().x > 1000.0, "map picture size read: %s" % ValleyLayout.map_size())
	check(load(ValleyLayout.MAP_TEXTURE) is Texture2D, "the map picture exists")
	for id: String in Region.PLACES:
		var point: Vector2 = ValleyLayout.place(id)
		check(point.x > 0.0 and point.x < 1.0 and point.y > 0.0 and point.y < 1.0, "%s on the map: %s" % [id, point])
		var route: PackedVector2Array = ValleyLayout.route(id)
		check(route.size() >= 3, "%s has a real road (%d points)" % [id, route.size()])
		check(route[0].distance_to(ValleyLayout.yard()) < 0.001, "%s: the road starts at the yard" % id)
		check(route[route.size() - 1].distance_to(point) < 0.001, "%s: the road ends at the place" % id)
		for entry: Array in Region.PLACES[id]["cargo"]:
			check(ResourceLoader.exists("res://data/items/%s.tres" % entry[0]), "%s brings a real item: %s" % [id, entry[0]])
	check(ValleyLayout.along(ValleyLayout.route("town"), 0.0).distance_to(ValleyLayout.yard()) < 0.001, "trip starts at the yard")
	check(ValleyLayout.along(ValleyLayout.route("town"), 1.0).distance_to(ValleyLayout.place("town")) < 0.001,
		"and reaches the town")
	for place: String in RegionProjects.PROJECTS:
		var name: String = "project_" + place
		check(ValleyLayout.overlay_rect(name).size.x > 10.0 and ValleyLayout.overlay_texture(name) != null,
			"finished project drawn on the map: " + name)
	for outpost: String in ["town", "industry", "quarry"]:
		for level: int in [1, 2, 3]:
			var name: String = "outpost_%s_%d" % [outpost, level]
			check(ValleyLayout.overlay_texture(name) != null, "outpost picture: " + name)
	check_eq(Region.tip_of("lotte"), "greenbelt", "Lotte tells about the green belt")
	check(not Region.new().is_known("quarry") and not Region.new().is_known("greenbelt"), "both new places start unknown")


func test_zoom_layers_and_the_quarry() -> void:
	var scene: Node = await _new_game()
	unlock_business_level(scene, 2)
	scene.get_wallet().credit(2000, "valley-test", "test")
	check_eq(scene.get_upgrades().purchase("pickup_truck", scene.get_wallet()), UpgradeProgress.PurchaseResult.OK, "pickup bought")
	check(not scene.region.is_known("quarry"), "no gravel pit before level 3")
	scene._story.set_flag(Region.QUARRY_TIP)
	check(scene._check_quarry_tip(), "level 3: the gravel pit shows up")
	check(scene.region.is_known("quarry"), "and stays known")
	check(not scene._check_quarry_tip(), "only once")
	scene.open_region_map()
	var panel: RegionMapPanel = scene.region_panel
	await wait_process_frames(2)
	check(panel.visible, "map open")
	check_eq(panel.get_zoom(), 1.0, "starts with the whole valley")
	var before: Vector2 = panel.place_point("quarry")
	panel.zoom_by(2.0, panel.place_point("quarry"))
	check_near(panel.get_zoom(), 2.0, 0.001, "zoomed in")
	check(panel.place_point("quarry").distance_to(before) < 1.0, "the point under the mouse stays put")
	check(panel.place_point("town").distance_to(panel.place_point("farm")) > 400.0, "places spread out when zoomed")
	panel.zoom_by(100.0)
	check_near(panel.get_zoom(), RegionMapPanel.ZOOM_MAX, 0.001, "zoom has a limit")
	panel.zoom_by(0.001)
	check_near(panel.get_zoom(), 1.0, 0.001, "and back to the whole valley")
	check(panel.place_point("town").x > 0.0 and panel.place_point("town").x < RegionMapPanel.MAP_SIZE.x, "town inside the window")
	panel.select_place("quarry")
	check(panel.get_text().contains(tr("region.quarry")), "the gravel pit can be chosen: " + panel.get_text())
	check(panel.get_project_text().contains(tr("ui.project.none")), "no community project there")
	scene.projects.stage["town"] = RegionProjects.stage_count("town")
	check(panel.get_shown_overlays().has("project_town"), "finished project shown on the map")
	panel.set_layer("projects", false)
	check(not panel.get_shown_overlays().has("project_town"), "projects layer can be hidden")
	panel.set_layer("projects", true)
	check(panel.is_layer_shown("routes"), "roads shown by default")
	panel.close()
