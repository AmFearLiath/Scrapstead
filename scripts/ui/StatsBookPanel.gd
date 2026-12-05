class_name StatsBookPanel
extends Control
## Walt's ledger book (docs/stats-and-awards.md): a few pages of numbers,
## records and awards. Leafed through with the arrows (or A/D), closed with the
## button, E or Esc. Built in code, like the photo album.

signal closed

const PAPER := Color(0.957, 0.91, 0.8)
const INK := Color(0.29, 0.22, 0.16)
const FADED := Color(0.6, 0.53, 0.45)
const PAGE_SIZE := Vector2(700, 440)

## [{title, rows: [[label, value, faded]]}] - built by the scene.
var _pages: Array = []
var _page: int = 0
var _title: Label
var _rows: GridContainer
var _page_label: Label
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
	var cover := StyleBoxFlat.new()
	cover.bg_color = Color(0.25, 0.3, 0.27)
	cover.set_corner_radius_all(6)
	cover.set_content_margin_all(26)
	cover.shadow_color = Color(0, 0, 0, 0.35)
	cover.shadow_size = 10
	cover.shadow_offset = Vector2(4, 8)
	cover.border_width_left = 14
	cover.border_color = Color(0.18, 0.22, 0.2)
	sheet.add_theme_stylebox_override("panel", cover)
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.5
	sheet.anchor_bottom = 0.5
	sheet.offset_left = -400.0
	sheet.offset_right = 400.0
	sheet.offset_top = -320.0
	sheet.offset_bottom = 320.0
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(sheet)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	sheet.add_child(outer)
	var heading := Label.new()
	heading.text = tr("stats.title")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", PAPER)
	outer.add_child(heading)
	var page := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_content_margin_all(22)
	paper.set_corner_radius_all(3)
	page.add_theme_stylebox_override("panel", paper)
	page.custom_minimum_size = PAGE_SIZE
	outer.add_child(page)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 12)
	page.add_child(inner)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", INK)
	inner.add_child(_title)
	var line := ColorRect.new()
	line.color = Color(INK, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	inner.add_child(line)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 18)
	scroll.add_child(pad)
	_rows = GridContainer.new()
	_rows.name = "Rows"
	_rows.columns = 2
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("h_separation", 24)
	_rows.add_theme_constant_override("v_separation", 6)
	pad.add_child(_rows)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 18)
	outer.add_child(bar)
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
	_close.text = tr("stats.close")
	_close.pressed.connect(close)
	bar.add_child(_close)


## Opens the book on page `start` with these pages.
func open(pages: Array, start: int = 0) -> void:
	if pages.is_empty():
		return
	_pages = pages
	_page = clampi(start, 0, pages.size() - 1)
	_show_page()
	show()
	var sheet: Control = get_node("Sheet")
	sheet.pivot_offset = sheet.size * 0.5
	sheet.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(sheet, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	_close.grab_focus()


func turn(step: int) -> void:
	if _pages.is_empty():
		return
	_page = clampi(_page + step, 0, _pages.size() - 1)
	_show_page()


func get_page() -> int:
	return _page


## Title and rows of the open page (tests, screenshots).
func get_page_text() -> String:
	var lines: PackedStringArray = [_title.text]
	if not _pages.is_empty():
		for row: Array in (_pages[_page] as Dictionary).get("rows", []):
			lines.append("%s: %s" % [str(row[0]), str(row[1])])
	return "\n".join(lines)


func _show_page() -> void:
	var page: Dictionary = _pages[_page]
	_title.text = str(page.get("title", ""))
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for row: Array in page.get("rows", []):
		var faded: bool = row.size() > 2 and bool(row[2])
		var label := Label.new()
		label.text = str(row[0])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(250, 0)
		label.add_theme_color_override("font_color", FADED if faded else INK)
		label.add_theme_font_size_override("font_size", 17)
		_rows.add_child(label)
		var value := Label.new()
		value.text = str(row[1])
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.custom_minimum_size = Vector2(350, 0)
		value.add_theme_color_override("font_color", FADED if faded else INK)
		value.add_theme_font_size_override("font_size", 17)
		_rows.add_child(value)
	_page_label.text = "%d / %d" % [_page + 1, _pages.size()]


func close() -> void:
	if not visible:
		return
	hide()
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
