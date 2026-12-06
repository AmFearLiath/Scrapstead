class_name KeyBindingsPanel
extends CanvasLayer
## Key list of the settings (Phase 6, T6; docs/settings-and-saves.md): click a
## key, press the new one. A key another listed action holds swaps over; keys
## the game needs elsewhere are refused with a note. "Standard" restores the
## project's keys. Used by the main menu and the settings during play; both
## forward `bindings_changed` to GameSession like every other setting.

signal bindings_changed(bindings: Dictionary)
signal closed

const LAYER := 60

var _bindings: Dictionary = {}
var _listening: String = ""
var _buttons: Dictionary = {}
var _status: Label
var _reset_button: Button
var _back_button: Button


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


## Shows the list with the keys as they are now.
func open(bindings: Dictionary = {}) -> void:
	show_bindings(bindings)
	_listening = ""
	_status.text = tr("ui.keys.hint")
	visible = true
	var first: Button = _buttons.get(KeyBindings.ACTIONS[0]) as Button
	if first != null and first.is_inside_tree():
		first.grab_focus()


func close() -> void:
	if not visible:
		return
	_listening = ""
	visible = false
	closed.emit()


func is_listening() -> bool:
	return not _listening.is_empty()


## Updates the key labels (the Input Map is the truth once GameSession applied them).
func show_bindings(bindings: Dictionary) -> void:
	_bindings = bindings.duplicate()
	for action: String in KeyBindings.ACTIONS:
		var button: Button = _buttons[action]
		button.text = "…" if action == _listening else KeyBindings.key_label(KeyBindings.get_key(action))


## Waits for the next key for this action (also used by tests).
func listen(action: String) -> void:
	if not KeyBindings.ACTIONS.has(action):
		return
	_listening = action
	_status.text = tr("ui.keys.press").format({"action": tr("ui.keys.action." + action)})
	show_bindings(_bindings)


## Takes a key for the action being listened for; true if it was accepted.
func press_key(keycode: int) -> bool:
	if _listening.is_empty():
		return false
	var action: String = _listening
	if keycode == KEY_ESCAPE:
		_listening = ""
		_status.text = tr("ui.keys.hint")
		show_bindings(_bindings)
		return false
	var holder: String = KeyBindings.get_holder(action, keycode)
	if holder == "reserved":
		_status.text = tr("ui.keys.reserved").format({"key": KeyBindings.key_label(keycode)})
		return false
	_listening = ""
	var changed: Dictionary = KeyBindings.assign(_bindings, action, keycode)
	if holder.is_empty():
		_status.text = tr("ui.keys.done").format({"action": tr("ui.keys.action." + action),
			"key": KeyBindings.key_label(keycode)})
	else:
		_status.text = tr("ui.keys.swapped").format({"action": tr("ui.keys.action." + holder),
			"key": KeyBindings.key_label(KeyBindings.get_key(action))})
	_bindings = changed
	bindings_changed.emit(changed)
	show_bindings(_bindings)
	return true


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if not _listening.is_empty():
		if key != null and key.pressed and not key.echo:
			get_viewport().set_input_as_handled()
			press_key(int(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode))
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.08, 0.06, 0.04, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	sheet.custom_minimum_size = Vector2(520, 0)
	center.add_child(sheet)
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", 12)
	sheet.add_child(rows)
	var title := Label.new()
	title.name = "Title"
	title.text = "ui.keys.title"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.878, 0.663, 0.231))
	rows.add_child(title)
	var grid := GridContainer.new()
	grid.name = "Keys"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	rows.add_child(grid)
	for action: String in KeyBindings.ACTIONS:
		var label := Label.new()
		label.name = "Label_" + action
		label.text = "ui.keys.action." + action
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var button := Button.new()
		button.name = "Key_" + action
		button.custom_minimum_size = Vector2(150, 0)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.pressed.connect(listen.bind(action))
		grid.add_child(button)
		_buttons[action] = button
	_status = Label.new()
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(460, 48)
	rows.add_child(_status)
	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 12)
	rows.add_child(buttons)
	_reset_button = Button.new()
	_reset_button.name = "ResetButton"
	_reset_button.text = "ui.keys.reset"
	_reset_button.pressed.connect(_reset)
	buttons.add_child(_reset_button)
	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "ui.settings.back"
	_back_button.pressed.connect(close)
	buttons.add_child(_back_button)


func _reset() -> void:
	_listening = ""
	_bindings = {}
	_status.text = tr("ui.keys.reset_done")
	bindings_changed.emit({})
	show_bindings(_bindings)


## Adds the rows both settings screens share: overall volume and the key list.
## `on_setting(key, value)` forwards changes; returns the master slider and the
## key panel (added under `host`).
static func add_shared_rows(grid: GridContainer, host: Node, before: int, on_setting: Callable) -> Dictionary:
	var master_label := Label.new()
	master_label.name = "MasterLabel"
	master_label.text = "ui.settings.master_volume"
	var master := HSlider.new()
	master.name = "MasterSlider"
	master.min_value = 0.0
	master.max_value = 1.0
	master.step = 0.05
	master.custom_minimum_size = Vector2(200, 28)
	master.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	master.value_changed.connect(func(value: float) -> void: on_setting.call("master_volume", value))
	grid.add_child(master_label)
	grid.move_child(master_label, mini(before, grid.get_child_count() - 1))
	grid.add_child(master)
	grid.move_child(master, mini(before + 1, grid.get_child_count() - 1))
	var keys_label := Label.new()
	keys_label.name = "KeysLabel"
	keys_label.text = "ui.settings.keys"
	grid.add_child(keys_label)
	var keys_button := Button.new()
	keys_button.name = "KeysButton"
	keys_button.text = "ui.settings.keys_open"
	grid.add_child(keys_button)
	var panel := KeyBindingsPanel.new()
	panel.name = "KeyBindingsPanel"
	host.add_child(panel)
	panel.bindings_changed.connect(func(bindings: Dictionary) -> void: on_setting.call("bindings", bindings))
	keys_button.pressed.connect(func() -> void: panel.open(panel._bindings))
	return {"master": master, "keys_button": keys_button, "keys_panel": panel}
