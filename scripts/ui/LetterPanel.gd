extends Control
## Walt's letter on a sheet of paper. Shown when a new game starts and from the
## pause menu. Closes with the button, E or Esc.
## Also shows Walt's papers (docs/walts-legacy.md): open_pages() with a title,
## text and signature per page, leafed through with the arrows (or A/D).

signal closed

@onready var _body: Label = %Body
@onready var _close_button: Button = %CloseButton
@onready var _sheet: Control = $Sheet
@onready var _salutation: Label = $Sheet/Rows/Salutation
@onready var _signature: Label = $Sheet/Rows/Signature

## [{"title", "body", "signature"}] (already localized); empty = the letter.
var _pages: Array = []
var _page: int = 0
var _pager: HBoxContainer
var _page_label: Label


func _ready() -> void:
	hide()
	_close_button.pressed.connect(close)
	_pager = HBoxContainer.new()
	_pager.alignment = BoxContainer.ALIGNMENT_CENTER
	_pager.add_theme_constant_override("separation", 18)
	var back := Button.new()
	back.text = "‹"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: turn(-1))
	_page_label = Label.new()
	_page_label.add_theme_color_override("font_color", Color(0.4, 0.3, 0.22))
	var forward := Button.new()
	forward.text = "›"
	forward.focus_mode = Control.FOCUS_NONE
	forward.pressed.connect(func() -> void: turn(1))
	_pager.add_child(back)
	_pager.add_child(_page_label)
	_pager.add_child(forward)
	_close_button.get_parent().add_child(_pager)
	_close_button.get_parent().move_child(_pager, _close_button.get_index())
	_pager.hide()


func open() -> void:
	_pages = []
	_salutation.text = tr("story.letter.salutation")
	_signature.text = tr("story.letter.signature")
	_body.text = tr("story.letter.body")
	_close_button.text = tr("story.letter.close")
	_pager.hide()
	_show_sheet()


## Walt's papers (or other letters): shows `start` (default: the last page).
func open_pages(pages: Array, start: int = -1, close_key: String = "legacy.folder_close") -> void:
	if pages.is_empty():
		return
	_pages = pages
	_page = clampi(start if start >= 0 else pages.size() - 1, 0, pages.size() - 1)
	_pager.visible = pages.size() > 1
	_close_button.text = tr(close_key)
	_show_page()
	_show_sheet()


func get_page() -> int:
	return _page


func get_page_count() -> int:
	return _pages.size()


func turn(step: int) -> void:
	if _pages.is_empty():
		return
	_page = clampi(_page + step, 0, _pages.size() - 1)
	_show_page()


func _show_page() -> void:
	var page: Dictionary = _pages[_page]
	_salutation.text = str(page.get("title", ""))
	_body.text = str(page.get("body", ""))
	_signature.text = str(page.get("signature", ""))
	_signature.visible = not _signature.text.is_empty()
	_page_label.text = "%d / %d" % [_page + 1, _pages.size()]


func _show_sheet() -> void:
	show()
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.scale = Vector2(0.9, 0.9)
	_sheet.rotation = -0.06
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_sheet, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sheet, "rotation", -0.015, 0.3)
	_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	_signature.visible = true
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()
	elif not _pages.is_empty() and event.is_action_pressed("move_left"):
		get_viewport().set_input_as_handled()
		turn(-1)
	elif not _pages.is_empty() and event.is_action_pressed("move_right"):
		get_viewport().set_input_as_handled()
		turn(1)
