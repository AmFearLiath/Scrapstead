class_name PhotoAlbumPanel
extends Control
## Scrappy's photo album (docs/photo-album.md): one polaroid per page with the
## day and his caption. Leafed through with the arrows (or A/D), closed with
## the button, E or Esc. Built in code, like the day report.

signal closed

const PAPER := Color(0.957, 0.91, 0.8)
const INK := Color(0.29, 0.22, 0.16)
const PHOTO_SIZE := Vector2(560, 350)

## [{moment, day, file}] of PhotoAlbum.
var _entries: Array = []
var _page: int = 0
var _photo: TextureRect
var _empty: Label
var _day: Label
var _caption: Label
var _page_label: Label
var _polaroid: PanelContainer
var _close: Button


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.05, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.42, 0.3, 0.2)
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(28)
	paper.shadow_color = Color(0, 0, 0, 0.35)
	paper.shadow_size = 10
	paper.shadow_offset = Vector2(4, 8)
	paper.border_width_left = 14
	paper.border_color = Color(0.33, 0.23, 0.15)
	sheet.add_theme_stylebox_override("panel", paper)
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.5
	sheet.anchor_bottom = 0.5
	sheet.offset_left = -340.0
	sheet.offset_right = 340.0
	sheet.offset_top = -330.0
	sheet.offset_bottom = 330.0
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(sheet)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	sheet.add_child(rows)
	var title := Label.new()
	title.text = tr("album.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", PAPER)
	rows.add_child(title)
	_polaroid = PanelContainer.new()
	var white := StyleBoxFlat.new()
	white.bg_color = Color(0.98, 0.97, 0.93)
	white.content_margin_left = 18
	white.content_margin_right = 18
	white.content_margin_top = 18
	white.content_margin_bottom = 14
	white.shadow_color = Color(0, 0, 0, 0.3)
	white.shadow_size = 6
	white.shadow_offset = Vector2(2, 4)
	_polaroid.add_theme_stylebox_override("panel", white)
	_polaroid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(_polaroid)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	_polaroid.add_child(inner)
	var frame := Control.new()
	frame.custom_minimum_size = PHOTO_SIZE
	inner.add_child(frame)
	var blank := ColorRect.new()
	blank.color = Color(0.2, 0.19, 0.18)
	blank.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(blank)
	_empty = Label.new()
	_empty.text = tr("album.no_picture")
	_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.add_theme_color_override("font_color", Color(0.75, 0.72, 0.66))
	frame.add_child(_empty)
	_photo = TextureRect.new()
	_photo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(_photo)
	_day = Label.new()
	_day.add_theme_color_override("font_color", Color(0.55, 0.45, 0.35))
	_day.add_theme_font_size_override("font_size", 16)
	inner.add_child(_day)
	_caption = Label.new()
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.custom_minimum_size = Vector2(PHOTO_SIZE.x, 0)
	_caption.add_theme_color_override("font_color", INK)
	_caption.add_theme_font_size_override("font_size", 20)
	inner.add_child(_caption)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 18)
	rows.add_child(bar)
	var back := Button.new()
	back.text = "‹"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: turn(-1))
	bar.add_child(back)
	_page_label = Label.new()
	_page_label.add_theme_color_override("font_color", PAPER)
	bar.add_child(_page_label)
	var forward := Button.new()
	forward.text = "›"
	forward.focus_mode = Control.FOCUS_NONE
	forward.pressed.connect(func() -> void: turn(1))
	bar.add_child(forward)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(40, 0)
	bar.add_child(spacer)
	_close = Button.new()
	_close.text = tr("album.close")
	_close.pressed.connect(close)
	bar.add_child(_close)


## Opens the album at `start` (default: the newest photo).
func open(entries: Array, start: int = -1) -> void:
	if entries.is_empty():
		return
	_entries = entries
	_page = clampi(start if start >= 0 else entries.size() - 1, 0, entries.size() - 1)
	_show_page()
	show()
	var sheet: Control = get_node("Sheet")
	sheet.pivot_offset = sheet.size * 0.5
	sheet.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(sheet, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	_close.grab_focus()


func turn(step: int) -> void:
	if _entries.is_empty():
		return
	_page = clampi(_page + step, 0, _entries.size() - 1)
	_show_page()


func get_page() -> int:
	return _page


## Day and caption of the open page (tests, screenshots).
func get_page_text() -> String:
	return _day.text + "\n" + _caption.text


func has_picture() -> bool:
	return _photo.texture != null


func _show_page() -> void:
	var entry: Dictionary = _entries[_page]
	_photo.texture = PhotoAlbum.load_texture(entry)
	_empty.visible = _photo.texture == null
	_day.text = tr("album.day").format({"day": int(entry["day"])})
	_caption.text = tr(PhotoAlbum.get_caption_key(str(entry["moment"])))
	_page_label.text = "%d / %d" % [_page + 1, _entries.size()]
	_polaroid.pivot_offset = _polaroid.size * 0.5
	_polaroid.rotation = deg_to_rad(-1.5 if _page % 2 == 0 else 1.2)


func close() -> void:
	if not visible:
		return
	hide()
	_photo.texture = null
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("move_left"):
		get_viewport().set_input_as_handled()
		turn(-1)
	elif event.is_action_pressed("move_right"):
		get_viewport().set_input_as_handled()
		turn(1)
