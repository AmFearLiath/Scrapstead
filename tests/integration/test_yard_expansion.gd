extends TestSuite
## Krull's wasteland (docs/yard-expansion.md): land east of the yard that can
## be bought. Before: behind the old fence, out of reach, not buildable.
## After: old fence gone, new fence further out, more build area, paths and
## stashes on the new land, all of it surviving a restart.

const YARD: String = "res://scenes/world/OldYardTest.tscn"
const WARE: String = "yard_expansion_east"
const ON_LAND := Vector3(60.0, 0.0, -18.0)

var _session: Node
var _credits: int = 0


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
	return scene


func _buy(scene: Node, ware_id: String) -> void:
	var definition: UpgradeDefinition = scene.get_upgrades().get_catalog().get_definition(ware_id)
	_credits += 1
	scene.get_wallet().credit(definition.price, "expansion-test-%d" % _credits, "test")
	check(scene.get_upgrades().purchase(ware_id, scene.get_wallet()) == UpgradeProgress.PurchaseResult.OK,
		"%s bought" % ware_id)


func _gnome_fits(scene: Node, at: Vector3) -> bool:
	var placed: PlacedObjects = scene.get_placed()
	var gnome: PlaceableDefinition = placed.catalog.get_definition("decor_gnome")
	return placed.check_placement(gnome, BuildGrid.anchor_for(gnome, at, 0), 0)["ok"]


func test_ware_data_and_texts() -> void:
	var catalog: UpgradeCatalog = load("res://data/upgrades/upgrade_catalog.tres")
	var ware: UpgradeDefinition = catalog.get_definition(WARE)
	check(ware != null, "ware in the office catalog")
	check_eq(ware.requires, "yard_entrance", "needs the tidied entrance")
	check(ware.price >= 200, "a real goal to save for (%d Cr)" % ware.price)
	var table: StashTable = load("res://data/stashes/yard_stashes.tres")
	for stash_id: String in ["krulls_wreck", "krulls_heap", "tyre_tower"]:
		check(table.get_definition(stash_id) != null, "%s stash defined" % stash_id)
	var keys: PackedStringArray = [ware.name_key, ware.description_key, ware.effect_key, "upgrade.%s.bought" % WARE,
		"ui.expansion.opened", "yard.krulls_wreck", "yard.krulls_heap", "yard.tyre_tower",
		"scrappy.expansion_opened.1", "scrappy.expansion_opened.2"]
	for locale: String in ["de", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			check(tr(key) != key, "%s translated (%s)" % [key, locale])
	TranslationServer.set_locale("de")


func test_closed_before_and_open_after_the_purchase() -> void:
	var scene: Node = await _new_game()
	var expansion: YardExpansion = scene.get_node("ExpansionEast")
	var placed: PlacedObjects = scene.get_placed()
	check(not expansion.is_owned(), "land not owned at the start")
	# Regression: the land's ground block once sat at the origin during the
	# first navigation scan and cut the whole yard off.
	check(placed.navigation.is_reachable(placed.access_origin, Vector3(24, 0, -18)), "yard reachable from the gate")
	check(not placed.navigation.is_solid(BuildGrid.world_to_cell(placed.access_origin)), "gate area is free")
	check(not _gnome_fits(scene, ON_LAND), "nothing can be built on Krull's land yet")
	check(scene.get_node("LevelGeometry/Boundaries/FenceEast").visible, "old east fence stands")
	check(not placed.is_adopted("yard_krulls_wreck"), "Krull's car is not part of the yard yet")
	var area_before: float = placed.buildable_area.get_area()
	_buy(scene, "yard_entrance")
	_buy(scene, WARE)
	await wait_physics_frames(4)
	await wait_process_frames(2)
	check(expansion.is_owned(), "land is ours")
	check(placed.buildable_area.get_area() > area_before * 1.4, "build area grew by about half")
	check(not scene.get_node("LevelGeometry/Boundaries/FenceEast").visible, "old east fence gone")
	var barrier: CollisionShape3D = scene.get_node("LevelGeometry/Boundaries/BarrierEast/CollisionShape3D")
	check(barrier.disabled, "old invisible barrier gone")
	check(_gnome_fits(scene, ON_LAND), "building on the new land works")
	for uid: String in ["yard_krulls_wreck", "yard_krulls_heap", "yard_tyre_tower"]:
		check(placed.is_adopted(uid), "%s can be moved in build mode" % uid)
	check(placed.navigation.is_reachable(Vector3(24, 0, -18), ON_LAND), "the new land is reachable on foot")
	check(not placed.navigation.find_path(Vector3(40, 0, -18), ON_LAND).is_empty(), "Juri finds a path there")
	# The player can walk over and search Krull's tip.
	var player: Node3D = scene.get_node("Player")
	var heap: YardStash = scene.yard_stashes.get_body("krulls_heap")
	player.place(heap.global_position + Vector3(0, 0.1, 3.0), PI)
	await wait_physics_frames(2)
	check(heap.interact(scene._context)["success"], "Krull's tip can be searched")


func test_expansion_and_objects_on_it_survive_loading() -> void:
	var scene: Node = await _new_game()
	_buy(scene, "yard_entrance")
	_buy(scene, WARE)
	await wait_physics_frames(4)
	var placed: PlacedObjects = scene.get_placed()
	var gnome: PlaceableDefinition = placed.catalog.get_definition("decor_gnome")
	_credits += 1
	scene.get_wallet().credit(gnome.price, "expansion-test-%d" % _credits, "test")
	var result: Dictionary = placed.place("decor_gnome", BuildGrid.anchor_for(gnome, ON_LAND, 0), 0)
	check(result["ok"], "gnome placed on the new land")
	var uid: String = result["uid"]
	# Move Krull's car a little: the move must survive too.
	var car_entry: Dictionary = {}
	for entry: Dictionary in placed.get_entries():
		if entry["uid"] == "yard_krulls_wreck":
			car_entry = entry
	var moved: bool = false
	for step: Vector2i in [Vector2i(0, 4), Vector2i(4, 0), Vector2i(0, -4), Vector2i(-4, 0)]:
		if placed.move("yard_krulls_wreck", car_entry["anchor"] + step, car_entry["rot"])["ok"]:
			moved = true
			break
	check(moved, "Krull's car moved")
	var car_position: Vector3 = placed.get_node_for("yard_krulls_wreck").global_position
	var player: Node3D = scene.get_node("Player")
	check(player.place(ON_LAND + Vector3(1.5, 0.1, 1.5), 0.0), "the player may stand on the new land")
	var player_position: Vector3 = player.global_position
	check(scene.save_game(), "save succeeds")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	placed = scene.get_placed()
	check((scene.get_node("ExpansionEast") as YardExpansion).is_owned(), "land still ours after loading")
	check(placed.get_node_for(uid) != null, "gnome on the new land restored")
	check(placed.get_node_for("yard_krulls_wreck").global_position.distance_to(car_position) < 0.05,
		"Krull's car keeps its new place")
	check(scene.get_node("Player").global_position.distance_to(player_position) < 0.3,
		"the player is loaded on the new land, where the game was saved")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
