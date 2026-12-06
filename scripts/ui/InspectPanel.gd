extends Control
## Modal panel that displays a prepared inspection text. Pure presentation:
## closing is reported, nothing else. Long texts (the cabinet's list) scroll
## instead of leaving the screen.

signal closed

## Tallest the text gets before it scrolls (the panel then still fits 900 px).
const MAX_BODY_HEIGHT := 540.0

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _scroll: ScrollContainer = %Scroll
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	hide()
	_close_button.pressed.connect(close)


## Shows an already localized title and text.
func open(title: String, body: String) -> void:
	_title.text = title
	_body.text = body
	_scroll.custom_minimum_size.y = _body_height(body)
	_scroll.scroll_vertical = 0
	show()
	_close_button.grab_focus()


## Height of the wrapped text at the panel's width, at most MAX_BODY_HEIGHT.
func _body_height(text: String) -> float:
	var font: Font = _body.get_theme_font(&"font")
	var font_size: int = _body.get_theme_font_size(&"font_size")
	var panel: PanelContainer = $PanelContainer
	var style: StyleBox = panel.get_theme_stylebox(&"panel")
	var width: float = maxf(size.x - (style.get_minimum_size().x if style != null else 0.0), 100.0)
	var measured: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	var lines: float = roundf(measured.y / maxf(font.get_height(font_size), 1.0))
	var height: float = measured.y + lines * _body.get_theme_constant(&"line_spacing") + 4.0
	return clampf(height, 0.0, MAX_BODY_HEIGHT)


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (event.is_action_pressed("interact") or event.is_action_pressed("pause_menu")
			or event.is_action_pressed("inspect_target")):
		get_viewport().set_input_as_handled()
		close()
