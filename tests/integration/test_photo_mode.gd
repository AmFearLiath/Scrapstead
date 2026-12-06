extends TestSuite
## Photo mode (docs/photo-mode.md): a free camera with filters, pictures go
## into the photo folder and the album, the game is untouched afterwards.

const YARD: String = "res://scenes/world/OldYardTest.tscn"
const PHOTOS: String = "user://test_photos"
const ALBUM: String = "user://test_album_own"

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.intro_enabled = false
	tree.root.get_node("SaveService").delete_save()
	_clear(PHOTOS)
	_clear(ALBUM)


func after_each() -> void:
	tree.paused = false
	tree.root.get_node("SaveService").delete_save()
	_clear(PHOTOS)
	_clear(ALBUM)


func _clear(directory: String) -> void:
	var folder: DirAccess = DirAccess.open(directory)
	if folder == null:
		return
	for file: String in folder.get_files():
		folder.remove(file)


func _new_game() -> Node:
	_session.start_new_game()
	var scene: Node = await wait_for_scene(YARD)
	await wait_physics_frames(3)
	scene.get_deliveries()._timer = 100000.0
	scene.clock.speed = 0.0
	return scene


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func test_free_camera_and_back() -> void:
	var scene: Node = await _new_game()
	var photo: PhotoMode = scene.photo_mode
	var rig: Node3D = scene.camera_rig
	var hud: CanvasLayer = scene.get_node("HUD") as CanvasLayer
	var anchor: Node3D = scene.player.get_node("CameraAnchor")
	check(photo != null, "the yard has a photo mode")
	check(scene.can_open_photo_mode(), "it can be opened while playing")
	check_eq(rig.get_view(), Vector3(-45.0, -35.0, 0.0), "the usual view")
	# P opens it.
	photo._unhandled_input(_key(KEY_P))
	check(photo.active, "P opens photo mode")
	check(not hud.visible, "the HUD is hidden")
	check(scene._modal_open, "the figure stands still")
	check(not scene.can_open_photo_mode(), "not twice")
	# Turning, tilting, the second lens.
	photo.turn(1)
	photo.tilt(2)
	await tree.create_timer(0.45).timeout
	check_near(rig.get_view().x, 0.0, 0.01, "turned by 45 degrees")
	check_near(rig.get_view().y, -45.0, 0.01, "tilted by 10 degrees")
	photo.set_lens(true)
	var camera: Camera3D = rig.get_camera()
	check_eq(camera.projection, Camera3D.PROJECTION_PERSPECTIVE, "the second lens has perspective")
	check_near(camera.fov, PhotoMode.LENS_FOV, 0.01, "with its field of view")
	var away: float = camera.size / (2.0 * tan(deg_to_rad(PhotoMode.LENS_FOV) * 0.5))
	check_near(camera.position.length(), away, 0.05, "as far away as the yard is high on screen")
	photo.tilt(-20)
	check_near(photo.get_view().y, PhotoMode.PITCH_RANGE.y, 0.01, "tilting stops at the flat end")
	# Zoom and moving over the valley.
	photo.zoom_by(-30.0)
	check_near(rig.get_target_zoom(), PhotoMode.ZOOM_RANGE.x, 0.01, "zooms closer than in the game")
	var start: Vector3 = photo.get_focus()
	photo.pan(Vector2(3.0, 0.0))
	check(photo.get_focus().distance_to(start) > 2.9, "the camera moves")
	photo.pan(Vector2(1000.0, 1000.0))
	check(PhotoMode.AREA.grow(0.01).has_point(Vector2(photo.get_focus().x, photo.get_focus().z)),
		"but stays over the valley")
	var behind: float = rig.global_position.distance_to(photo.get_focus())
	await wait_physics_frames(3)
	check(rig.global_position.distance_to(photo.get_focus()) < behind, "the rig follows the focus")
	# Filters, vignette, time.
	photo.set_filter(7)
	check_eq(photo.filter, 1, "filters go round")
	check(photo._filter_rect.visible, "a filter recolours the picture")
	photo.set_filter(0)
	check(not photo._filter_rect.visible, "natural without a vignette needs no pass")
	photo.set_vignette(true)
	check(photo._filter_rect.visible, "the vignette does")
	photo.set_frozen(true)
	check(tree.paused, "T stops the time")
	# Esc ends it: everything as before.
	photo._unhandled_input(_key(KEY_ESCAPE))
	check(not photo.active, "Esc ends photo mode")
	check(not tree.paused, "the time runs again")
	check(hud.visible, "the HUD is back")
	check(not scene._modal_open, "the figure can move again")
	check_eq(rig.get_view(), Vector3(-45.0, -35.0, 0.0), "the usual view again")
	check_eq(camera.projection, Camera3D.PROJECTION_ORTHOGONAL, "and the usual lens")
	check_near(rig.get_target_zoom(), 14.0, 0.01, "and the zoom from before")
	check(rig.get("_follow_target") == anchor, "the camera follows the figure again")
	# The camera button in the sidebar opens it too, build mode does not allow it.
	scene.economy_hud.photo_requested.emit()
	check(photo.active, "the sidebar button opens photo mode")
	photo.exit()
	scene.enter_build_mode()
	check(not scene.can_open_photo_mode(), "not in build mode")
	check(not scene.open_photo_mode(), "so nothing happens")
	scene.exit_build_mode()


func test_pictures_go_to_folder_and_album() -> void:
	var scene: Node = await _new_game()
	var photo: PhotoMode = scene.photo_mode
	photo.directory = PHOTOS
	scene.album.directory = ALBUM
	var image := Image.create(1280, 720, false, Image.FORMAT_RGB8)
	image.fill(Color(0.8, 0.6, 0.3))
	var first: String = photo.save_image(image)
	var second: String = photo.save_image(image)
	check(first.begins_with(PHOTOS) and first.ends_with(".png"), "saved in the photo folder: %s" % first)
	check(FileAccess.file_exists(first), "the file is there")
	check(second != first and FileAccess.file_exists(second), "a second picture does not overwrite the first")
	check_eq(photo.save_image(null), "", "nothing to save without a picture")
	var cut: Image = PhotoMode.album_cut(image)
	check_eq(Vector2i(cut.get_width(), cut.get_height()), PhotoAlbum.SIZE, "the album copy has the album size")
	check(not scene.economy_hud.is_album_visible(), "no album before the first picture")
	check(scene.add_own_photo(cut), "the copy goes into the album")
	var entry: Dictionary = scene.album.entries.back()
	check_eq(str(entry["moment"]), "own_1", "as an own picture")
	check(FileAccess.file_exists(str(entry["file"])), "with its file")
	check_eq(PhotoAlbum.get_caption_key("own_1"), "album.caption.own", "and the caption for own pictures")
	check(scene.economy_hud.is_album_visible(), "the album button shows up")
	check(not scene.add_own_photo(null), "an empty picture is not glued in")
	# Headless there is no screen to take: nothing is saved, nothing breaks.
	check(scene.open_photo_mode(), "photo mode opens")
	var path: String = await photo.take_photo()
	check_eq(path, "", "no picture without a renderer")
	check_eq(scene.album.size(), 1, "and nothing new in the album")
	photo.exit()
	# The album keeps own pictures through saving and loading.
	var loaded := PhotoAlbum.new()
	loaded.directory = ALBUM
	loaded.apply_save_state(scene.album.get_save_state())
	check(loaded.has("own_1"), "own pictures are saved with the album")


func test_album_keeps_the_newest_own_pictures() -> void:
	var album := PhotoAlbum.new()
	album.directory = ALBUM
	var image := Image.create(16, 10, false, Image.FORMAT_RGB8)
	check(not album.add("first_sale", 1, image).is_empty(), "Scrappy's moments still work")
	for index: int in PhotoAlbum.OWN_MAX + 2:
		album.add_own(2, image)
	var own: Array = album.entries.filter(func(entry: Dictionary) -> bool:
		return PhotoAlbum.is_own(str(entry["moment"])))
	check_eq(own.size(), PhotoAlbum.OWN_MAX, "at most %d own pictures" % PhotoAlbum.OWN_MAX)
	check_eq(str(own[0]["moment"]), "own_3", "the oldest left")
	check(album.has("first_sale"), "Scrappy's pictures stay")
	check_eq(album.clear_orphans(), 2, "their files go at the next clean-up")
	check(not PhotoAlbum.is_own("own_x") and not PhotoAlbum.is_known("own_"), "only numbered own pictures")
