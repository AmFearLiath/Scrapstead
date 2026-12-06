class_name PhotoMode
extends CanvasLayer
## Photo mode (docs/photo-mode.md, Phase 6 T5). P or the camera button in the
## sidebar hides the HUD and the name tags and stops the player figure; the
## yard keeps living (or stands still with T). The camera moves freely over the
## yard and the valley (WASD or arrows, Shift for faster, or dragging with the
## right mouse button), zooms (mouse wheel, + and -), turns in 45° steps (Q, E),
## tilts (R, F) and has a second lens with perspective (L). Filters with 1–6 or
## the arrows on the bar, a vignette with V, H hides the bar. Space or Enter
## takes the picture: full size into the photo folder, small into the album.
## Esc or P ends photo mode. Pure presentation: nothing in the game changes.

signal entered
signal exited
## After a picture: the saved file ("" without a renderer).
signal photo_taken(path: String)

const FILTERS: PackedStringArray = ["natural", "warm", "vintage", "mono", "faded", "vivid"]
const DIR := "user://photos"
const FILTER_SHADER := "res://assets/shaders/photo_filter.gdshader"
## Metres per second at the normal zoom (14).
const PAN_SPEED := 9.0
const ZOOM_RANGE := Vector2(4.0, 26.0)
const PITCH_RANGE := Vector2(-80.0, -12.0)
const YAW_STEP := 45.0
const PITCH_STEP := 5.0
## Field of view of the second lens.
const LENS_FOV := 38.0
## The camera's focus stays over the valley.
const AREA := Rect2(-22.0, -58.0, 116.0, 76.0)
## Album pictures are cut from the middle of the screen to this aspect.
const ALBUM_ASPECT := 1.6

## Set by the scene: the yard controller and the camera rig.
var scene: Node
var camera_rig: Node3D
## Where photos go (the tests use a folder of their own).
var directory: String = DIR

var active: bool = false
var filter: int = 0
var vignette: bool = false
var frozen: bool = false
var lens: bool = false
var _focus: Node3D
var _yaw: float = -45.0
var _pitch: float = -35.0
var _view_tween: Tween
var _saved_zoom: float = 14.0
var _saved_follow: Node3D
var _saved_rig_mode: Node.ProcessMode = Node.PROCESS_MODE_INHERIT
## Node -> visible before photo mode (HUD layers, name tags, markers).
var _saved_visible: Dictionary = {}
var _busy: bool = false
var _drag: bool = false
var _filter_layer: CanvasLayer
var _filter_rect: ColorRect
var _filter_material: ShaderMaterial
var _ui: Control
var _bar: PanelContainer
var _hint: Label
var _filter_label: Label
var _vignette_button: Button
var _time_button: Button
var _lens_button: Button
var _flash: ColorRect
var _toast: PanelContainer
var _toast_label: Label
var _toast_picture: TextureRect
var _toast_tween: Tween


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_focus = Node3D.new()
	_focus.name = "PhotoFocus"
	add_child(_focus)
	_build_filter()
	_build_ui()
	visible = false
	_filter_layer.visible = false


# --- Entering and leaving -------------------------------------------------------

func can_enter() -> bool:
	if active or scene == null or camera_rig == null:
		return false
	return not scene.has_method("can_open_photo_mode") or scene.can_open_photo_mode()


func enter() -> bool:
	if not can_enter():
		return false
	active = true
	if scene.has_method("_open_modal"):
		scene._open_modal()
	_saved_follow = camera_rig.get("_follow_target") as Node3D
	_saved_zoom = float(camera_rig.call("get_target_zoom"))
	_saved_rig_mode = camera_rig.process_mode
	camera_rig.process_mode = Node.PROCESS_MODE_ALWAYS
	var view: Vector3 = camera_rig.call("get_view")
	_yaw = view.x
	_pitch = view.y
	lens = false
	_focus.global_position = camera_rig.global_position
	camera_rig.call("set_follow_target", _focus)
	camera_rig.call("set_zoom_range", ZOOM_RANGE)
	_hide_overlays()
	visible = true
	_bar.visible = true
	_hint.visible = true
	_toast.visible = false
	_filter_layer.visible = true
	_apply_filter()
	_refresh_bar()
	entered.emit()
	return true


func exit() -> void:
	if not active:
		return
	if frozen:
		set_frozen(false)
	active = false
	_drag = false
	if _view_tween != null:
		_view_tween.kill()
	camera_rig.call("set_zoom_range", Vector2.ZERO)
	camera_rig.call("reset_view")
	camera_rig.call("set_target_zoom", _saved_zoom)
	camera_rig.process_mode = _saved_rig_mode
	if is_instance_valid(_saved_follow):
		camera_rig.call("set_follow_target", _saved_follow)
	_restore_overlays()
	visible = false
	_filter_layer.visible = false
	if scene.has_method("_close_modal"):
		scene._close_modal()
	exited.emit()


## HUD layers (not the post processing below the game), name tags over
## people, markers over things: hidden while photo mode lasts.
func _hide_overlays() -> void:
	_saved_visible.clear()
	for node: Node in scene.find_children("*", "CanvasLayer", true, false):
		var canvas: CanvasLayer = node as CanvasLayer
		if canvas == self or canvas == _filter_layer or canvas.layer < 0 or is_ancestor_of(canvas):
			continue
		_saved_visible[canvas] = canvas.visible
		canvas.visible = false
	for node: Node in scene.find_children("*", "Label3D", true, false):
		var label: Label3D = node as Label3D
		if label.billboard != BaseMaterial3D.BILLBOARD_DISABLED or label.no_depth_test:
			_saved_visible[label] = label.visible
			label.visible = false
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var material: BaseMaterial3D = mesh.material_override as BaseMaterial3D
		if material != null and material.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED:
			_saved_visible[mesh] = mesh.visible
			mesh.visible = false


func _restore_overlays() -> void:
	for node: Variant in _saved_visible:
		if is_instance_valid(node):
			(node as Node).set("visible", _saved_visible[node])
	_saved_visible.clear()


## Everything stands still (the tree pauses; photo mode and the camera go on).
func set_frozen(value: bool) -> void:
	if value == frozen:
		return
	frozen = value
	if is_inside_tree():
		get_tree().paused = value
	_refresh_bar()


# --- Camera -------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not active:
		return
	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y -= 1.0
	if input == Vector2.ZERO:
		return
	var fast: float = 2.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
	pan(input.normalized() * PAN_SPEED * fast * _zoom_factor() * delta)


## Moves the focus by `step` metres: x to the right of the view, y away from
## the viewer.
func pan(step: Vector2) -> void:
	var yaw: float = deg_to_rad(_yaw)
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var target: Vector3 = _focus.global_position + right * step.x + forward * step.y
	target.x = clampf(target.x, AREA.position.x, AREA.end.x)
	target.z = clampf(target.z, AREA.position.y, AREA.end.y)
	_focus.global_position = target


func get_focus() -> Vector3:
	return _focus.global_position


func _zoom_factor() -> float:
	return clampf(float(camera_rig.call("get_target_zoom")) / 14.0, 0.35, 2.0)


func zoom_by(steps: float) -> void:
	camera_rig.call("set_target_zoom", float(camera_rig.call("get_target_zoom")) + steps)


## Turns the view by 45° steps (smoothly).
func turn(steps: int) -> void:
	_set_view(_yaw + YAW_STEP * steps, _pitch)


## Tilts the view: positive is steeper (more from above).
func tilt(steps: int) -> void:
	_set_view(_yaw, clampf(_pitch - PITCH_STEP * steps, PITCH_RANGE.x, PITCH_RANGE.y))


func set_lens(perspective: bool) -> void:
	lens = perspective
	camera_rig.call("set_view", _yaw, _pitch, LENS_FOV if lens else 0.0)
	_refresh_bar()


func get_view() -> Vector2:
	return Vector2(_yaw, _pitch)


func _set_view(yaw: float, pitch: float) -> void:
	var from := Vector2(_yaw, _pitch)
	_yaw = yaw
	_pitch = pitch
	if _view_tween != null:
		_view_tween.kill()
	_view_tween = create_tween()
	_view_tween.tween_method(_show_view, from, Vector2(yaw, pitch), 0.3).set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT)


func _show_view(value: Vector2) -> void:
	camera_rig.call("set_view", value.x, value.y, LENS_FOV if lens else 0.0)


# --- Filters ------------------------------------------------------------------------

func set_filter(index: int) -> void:
	filter = posmod(index, FILTERS.size())
	_apply_filter()
	_refresh_bar()


func set_vignette(value: bool) -> void:
	vignette = value
	_apply_filter()
	_refresh_bar()


func _apply_filter() -> void:
	_filter_material.set_shader_parameter("look", filter)
	_filter_material.set_shader_parameter("vignette", 1.0 if vignette else 0.0)
	# "Natural" without a vignette needs no extra pass.
	_filter_rect.visible = filter != 0 or vignette


# --- Taking the picture ---------------------------------------------------------------

## Takes the picture: hides the bar for a frame, saves the screen in full size
## and glues a copy into the album. Returns the file ("" without a renderer).
func take_photo() -> String:
	if not active or _busy:
		return ""
	_busy = true
	var bar_shown: bool = _bar.visible
	_ui.visible = false
	var image: Image = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
	_ui.visible = true
	_bar.visible = bar_shown
	_hint.visible = bar_shown
	var path: String = save_image(image)
	var in_album: bool = false
	if scene != null and scene.has_method("add_own_photo"):
		in_album = scene.add_own_photo(album_cut(image))
	if scene != null and scene.has_method("_sound"):
		scene._sound("shutter", -4.0)
	_show_taken(image, path, in_album)
	_busy = false
	photo_taken.emit(path)
	return path


## Saves a picture as PNG in the photo folder; the path, "" on failure.
func save_image(image: Image) -> String:
	if image == null or image.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(directory)
	var now: Dictionary = Time.get_datetime_dict_from_system()
	var base: String = "scrapstead_%04d-%02d-%02d_%02d-%02d-%02d" % [now["year"], now["month"], now["day"],
		now["hour"], now["minute"], now["second"]]
	var path: String = directory.path_join(base + ".png")
	var number: int = 2
	while FileAccess.file_exists(path):
		path = directory.path_join("%s_%d.png" % [base, number])
		number += 1
	return path if image.save_png(path) == OK else ""


## The album's copy: cut from the middle to ALBUM_ASPECT, at PhotoAlbum.SIZE.
static func album_cut(image: Image) -> Image:
	if image == null or image.is_empty():
		return null
	var width: int = image.get_width()
	var height: int = image.get_height()
	var cut := Rect2i(0, 0, width, height)
	if float(width) / height > ALBUM_ASPECT:
		cut.size.x = int(round(height * ALBUM_ASPECT))
		cut.position.x = (width - cut.size.x) / 2
	else:
		cut.size.y = int(round(width / ALBUM_ASPECT))
		cut.position.y = (height - cut.size.y) / 2
	var copy: Image = image.get_region(cut)
	copy.resize(PhotoAlbum.SIZE.x, PhotoAlbum.SIZE.y, Image.INTERPOLATE_LANCZOS)
	return copy


func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(directory)
	OS.shell_open(ProjectSettings.globalize_path(directory))


func _show_taken(image: Image, path: String, in_album: bool) -> void:
	_flash.color.a = 0.85
	var flash: Tween = create_tween()
	flash.tween_property(_flash, "color:a", 0.0, 0.35)
	if path.is_empty():
		_toast_label.text = tr("photo.not_saved")
	else:
		_toast_label.text = tr("photo.saved_album") if in_album else tr("photo.saved")
	_toast_picture.texture = ImageTexture.create_from_image(album_cut(image)) if image != null and not image.is_empty() \
		else null
	_toast_picture.visible = _toast_picture.texture != null
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


# --- Input ----------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not active:
		if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_P and can_enter():
			get_viewport().set_input_as_handled()
			enter()
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_drag = button.pressed
			get_viewport().set_input_as_handled()
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(-1.0 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
			get_viewport().set_input_as_handled()
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _drag:
			# Drag the ground along: pixels to metres at the current zoom.
			var metres: float = float(camera_rig.call("get_target_zoom")) / maxf(get_viewport().get_visible_rect().size.y, 1.0)
			pan(Vector2(-motion.relative.x, motion.relative.y / sin(deg_to_rad(-_pitch))) * metres)
			get_viewport().set_input_as_handled()
		return
	if key == null or not key.pressed:
		return
	# Zoom keys by their character (+ and - sit elsewhere on other layouts).
	if key.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		zoom_by(1.0 if key.keycode in [KEY_MINUS, KEY_KP_SUBTRACT] else -1.0)
		get_viewport().set_input_as_handled()
		return
	var handled: bool = true
	match key.physical_keycode:
		KEY_ESCAPE, KEY_P:
			if not key.echo:
				exit()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if not key.echo:
				take_photo()
		KEY_Q:
			turn(-1)
		KEY_E:
			turn(1)
		KEY_R:
			tilt(1)
		KEY_F:
			tilt(-1)
		KEY_L:
			if not key.echo:
				set_lens(not lens)
		KEY_V:
			if not key.echo:
				set_vignette(not vignette)
		KEY_T:
			if not key.echo:
				set_frozen(not frozen)
		KEY_H:
			if not key.echo:
				_bar.visible = not _bar.visible
				_hint.visible = _bar.visible
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			set_filter(int(key.physical_keycode - KEY_1))
		KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT:
			pass
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


# --- Building the layers --------------------------------------------------------------

func _build_filter() -> void:
	_filter_layer = CanvasLayer.new()
	_filter_layer.name = "PhotoFilter"
	# Above the post processing (-1), below every HUD layer.
	_filter_layer.layer = 0
	add_child(_filter_layer)
	_filter_rect = ColorRect.new()
	_filter_rect.name = "Filter"
	_filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filter_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filter_material = ShaderMaterial.new()
	_filter_material.shader = load(FILTER_SHADER) as Shader
	_filter_rect.material = _filter_material
	_filter_layer.add_child(_filter_rect)


func _build_ui() -> void:
	_ui = Control.new()
	_ui.name = "PhotoUi"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ui)
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_flash)
	var bottom := VBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -18.0
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 6)
	_ui.add_child(bottom)
	_hint = Label.new()
	_hint.text = tr("photo.hint")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82))
	_hint.add_theme_color_override("font_outline_color", Color(0.12, 0.09, 0.07))
	_hint.add_theme_constant_override("outline_size", 6)
	bottom.add_child(_hint)
	_bar = PanelContainer.new()
	_bar.name = "Bar"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.13, 0.1, 0.88)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_bar.add_theme_stylebox_override("panel", style)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_bar.add_child(row)
	row.add_child(_button("◀", func() -> void: set_filter(filter - 1)))
	_filter_label = Label.new()
	_filter_label.custom_minimum_size = Vector2(150, 0)
	_filter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_filter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_filter_label)
	row.add_child(_button("▶", func() -> void: set_filter(filter + 1)))
	row.add_child(VSeparator.new())
	_vignette_button = _button("", func() -> void: set_vignette(not vignette))
	row.add_child(_vignette_button)
	_time_button = _button("", func() -> void: set_frozen(not frozen))
	row.add_child(_time_button)
	_lens_button = _button("", func() -> void: set_lens(not lens))
	row.add_child(_lens_button)
	row.add_child(VSeparator.new())
	var shoot: Button = _button(tr("photo.shoot"), func() -> void: take_photo())
	shoot.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	row.add_child(shoot)
	row.add_child(_button(tr("photo.folder"), open_folder))
	row.add_child(_button(tr("photo.done"), exit))
	_toast = PanelContainer.new()
	_toast.name = "Taken"
	_toast.add_theme_stylebox_override("panel", style)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.offset_right = -24.0
	_toast.offset_bottom = -110.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_toast)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_toast.add_child(column)
	_toast_picture = TextureRect.new()
	_toast_picture.custom_minimum_size = Vector2(224, 140)
	_toast_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(_toast_picture)
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 15)
	column.add_child(_toast_label)
	_toast.visible = false


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(action)
	return button


func _refresh_bar() -> void:
	if _filter_label == null:
		return
	_filter_label.text = "%d · %s" % [filter + 1, tr("photo.filter." + FILTERS[filter])]
	_vignette_button.text = tr("photo.vignette_on") if vignette else tr("photo.vignette_off")
	_time_button.text = tr("photo.time_frozen") if frozen else tr("photo.time_running")
	_lens_button.text = tr("photo.lens_wide") if lens else tr("photo.lens_iso")
