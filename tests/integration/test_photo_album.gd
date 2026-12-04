extends TestSuite
## Scrappy's photo album (docs/photo-album.md): one photo per special moment,
## stored next to the save, pinned to his board, browsable, and saved.

const YARD: String = "res://scenes/world/OldYardTest.tscn"
const TEST_DIR: String = "user://test_album"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()


func after_each() -> void:
	tree.root.get_node("SaveService").delete_save()
	_remove_dir(TEST_DIR)


func _remove_dir(path: String) -> void:
	var folder: DirAccess = DirAccess.open(path)
	if folder == null:
		return
	for file: String in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(path)


func _new_game(awake: bool = true) -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene._story.set_flag(StoryDirector.FLAG_RESTORED)
	if awake:
		scene.scrappy.activate(scene.player.global_position + Vector3(1.0, 0, 0))
	return scene


func _place_charger(scene: Node) -> ScrappyCharger:
	var placed: PlacedObjects = scene.get_placed()
	var definition: PlaceableDefinition = placed.catalog.get_definition("scrappy_charger")
	for x: int in range(10, 50):
		if placed.check_placement(definition, Vector2i(x, -24), 0)["ok"]:
			scene.get_wallet().credit(placed.get_price(definition), "album-test", "test")
			return placed.get_node_for(placed.place("scrappy_charger", Vector2i(x, -24), 0)["uid"]) as ScrappyCharger
	return null


func test_album_keeps_one_picture_per_moment() -> void:
	var album := PhotoAlbum.new()
	album.directory = TEST_DIR
	var image := Image.create(64, 40, false, Image.FORMAT_RGB8)
	image.fill(Color(0.8, 0.5, 0.2))
	var entry: Dictionary = album.add("first_sale", 3, image)
	check_eq(int(entry["day"]), 3, "day noted")
	check(FileAccess.file_exists(str(entry["file"])), "picture stored as PNG")
	check(PhotoAlbum.load_texture(entry) != null, "picture loads again")
	check(album.add("first_sale", 4, image).is_empty(), "each moment only once")
	check(album.add("moon_landing", 4, image).is_empty(), "unknown moments are ignored")
	var blank: Dictionary = album.add("storm", 5, null)
	check_eq(str(blank["file"]), "", "no renderer: the entry stays without a picture")
	check(PhotoAlbum.load_texture(blank) == null, "and shows an empty polaroid")
	check_eq(album.size(), 2, "two photos")
	var loaded := PhotoAlbum.new()
	loaded.directory = TEST_DIR
	loaded.apply_save_state(album.get_save_state())
	check_eq(loaded.entries, album.entries, "album saved")
	loaded.apply_save_state({"entries": [{"moment": "gift", "day": 2, "file": "C:/Windows/evil.png"},
		{"moment": "gift", "day": 3, "file": ""}, {"moment": "nope"}, "junk"]})
	check_eq(loaded.size(), 1, "duplicates and junk dropped")
	check_eq(str(loaded.entries[0]["file"]), "", "foreign paths are not trusted")
	image.save_png(TEST_DIR.path_join("trader.png"))
	check_eq(album.clear_orphans(), 1, "pictures of an earlier game are removed")
	check(FileAccess.file_exists(str(entry["file"])), "the album's own picture stays")


func test_photos_need_scrappy_awake() -> void:
	var scene: Node = await _new_game(false)
	check(not scene.scrappy.is_active(), "Scrappy still asleep")
	await scene.take_photo("first_sale", scene.player.global_position, 0.0)
	check_eq(scene.album.size(), 0, "no photographer, no photo")
	check(not scene.economy_hud.is_album_visible(), "no album button yet")


func test_moment_photo_board_and_album() -> void:
	var scene: Node = await _new_game()
	var charger: ScrappyCharger = _place_charger(scene)
	check(charger != null, "charger placed")
	scene._sync_scrappy_charger()
	var wall: PhotoWall = charger.get_node("PhotoWall") as PhotoWall
	check(not wall.visible and not wall.is_interaction_available(), "no photos, no board")
	scene.clock.set_time(9.0, 4)
	await scene.take_photo("first_bale", scene.player.global_position, 0.0)
	await scene.take_photo("first_bale", scene.player.global_position, 0.0)
	await scene.take_photo("storm", scene.player.global_position, 0.0)
	check_eq(scene.album.size(), 2, "two moments, two photos")
	check_eq(int(scene.album.entries[0]["day"]), 4, "taken on day 4")
	check(scene.economy_hud.is_album_visible(), "the album button shows")
	check(wall.visible and wall.is_interaction_available(), "the board shows")
	check_eq(wall.get_node("Pins").get_child_count(), 2, "two polaroids pinned")
	wall.interact(scene._context)
	var panel: PhotoAlbumPanel = scene.album_panel
	check(panel.visible, "E at the board opens the album")
	check_eq(panel.get_page(), 1, "opens at the newest photo")
	check(panel.get_page_text().contains(tr("album.caption.storm")), "with Scrappy's caption")
	panel.turn(-1)
	check(panel.get_page_text().begins_with(tr("album.day").format({"day": 4})), "and the day")
	panel.turn(-5)
	check_eq(panel.get_page(), 0, "stops at the first page")
	panel.close()
	check(not scene._modal_open, "closing gives the game back")


func test_album_is_saved() -> void:
	var scene: Node = await _new_game()
	await scene.take_photo("trader", scene.player.global_position, 0.0)
	await scene.take_photo("gift", scene.player.global_position, 0.0)
	check(scene.save_game(), "save")
	_session.continue_game()
	await wait_process_frames(2)
	scene = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	check_eq(scene.album.size(), 2, "photos kept")
	check_eq(str(scene.album.entries[1]["moment"]), "gift", "in order")
	check(scene.economy_hud.is_album_visible(), "album button after loading")
	check(scene.get_restore_notes().is_empty(), "no repairs: %s" % ", ".join(scene.get_restore_notes()))
	for moment: String in PhotoAlbum.MOMENTS:
		var key: String = PhotoAlbum.get_caption_key(moment)
		check(tr(key) != key, "caption translated: " + moment)
	for key: String in ["album.title", "album.day", "album.new_photo", "album.wall_name", "ui.hud.album",
			"scrappy.photo.3", "ui.action.album"]:
		check(tr(key) != key, "translated: " + key)
