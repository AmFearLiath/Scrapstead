class_name RestorationPanel
extends Control
## A restored piece is finished (Phase 6, T6; docs/restoration.md): keep it
## for the yard (it goes to storage as decor) or sell it to a collector at
## today's price. "Not yet" leaves it on the stand. Pure presentation: the
## choice is reported, the scene does the rest.

signal chosen(choice: String)
signal closed

const TITLE_COLOUR := Color(0.878, 0.663, 0.231)
const SOFT_COLOUR := Color(0.86, 0.8, 0.7)

var piece: String = ""
var _title: Label
var _text: Label
var _keep: Button
var _sell: Button
var _later: Button


func _init() -> void:
	name = "RestorationPanel"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


## Shows the choice for a finished piece (`name_text` localized, `value` in credits).
func open(piece_id: String, name_text: String, value: int) -> void:
	piece = piece_id
	_title.text = tr("ui.restore.panel_title").format({"piece": name_text})
	_text.text = tr("ui.restore.panel_text").format({"piece": name_text, "value": value})
	_keep.text = tr("ui.restore.keep")
	_sell.text = tr("ui.restore.sell").format({"value": value})
	_later.text = tr("ui.restore.later")
	visible = true
	_grab.call_deferred(_keep)


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func choose(choice: String) -> void:
	if not visible:
		return
	visible = false
	chosen.emit(choice)
	closed.emit()


## Focus once the frame is through, if the panel is still open.
func _grab(button: Button) -> void:
	if is_instance_valid(button) and button.is_visible_in_tree():
		button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu") or event.is_action_pressed("inspect_target"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	sheet.custom_minimum_size = Vector2(560, 0)
	center.add_child(sheet)
	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 14)
	sheet.add_child(content)
	_title = Label.new()
	_title.name = "Title"
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", TITLE_COLOUR)
	content.add_child(_title)
	_text = Label.new()
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_color_override("font_color", SOFT_COLOUR)
	content.add_child(_text)
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.add_theme_constant_override("separation", 12)
	content.add_child(answers)
	_keep = _button("KeepButton", func() -> void: choose(Restorations.CHOICE_KEPT))
	answers.add_child(_keep)
	_sell = _button("SellButton", func() -> void: choose(Restorations.CHOICE_SOLD))
	answers.add_child(_sell)
	_later = _button("LaterButton", close)
	answers.add_child(_later)


func _button(button_name: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	return button
