class_name SaveSlotsPanel
extends PanelContainer
## Save slots of the main menu (Phase 6, T6; docs/settings-and-saves.md):
## three places, each with day, season, money, business level and when it was
## saved. Load a game, start a new one in a place (asks before replacing a
## game) or delete one (asks first). Shows only what MainMenuController hands
## over and forwards the choices as signals.

signal load_requested(slot: int)
signal new_requested(slot: int)
signal delete_requested(slot: int)
signal closed

const TITLE_COLOUR := Color(0.878, 0.663, 0.231)
const SOFT_COLOUR := Color(0.86, 0.8, 0.7)
const WARN_COLOUR := Color(0.95, 0.62, 0.45)

## "load" (from the save game button) or "new" (choosing a place for a new game).
var mode: String = "load"
var _slots: Array = []
var _pending: Dictionary = {}
var _title: Label
var _hint: Label
var _rows: VBoxContainer
var _confirm: VBoxContainer
var _confirm_label: Label
var _confirm_yes: Button
var _confirm_no: Button
var _back: Button


func _init() -> void:
	name = "SaveSlotsPanel"
	visible = false
	_build()


func open(slots: Array, open_mode: String = "load") -> void:
	mode = open_mode
	show_slots(slots)
	visible = true
	_focus_first()


func close() -> void:
	if not visible:
		return
	_pending = {}
	visible = false
	closed.emit()


## Esc: leaves the question first, then the list.
func cancel() -> void:
	if not _pending.is_empty():
		_cancel_confirm()
	else:
		close()


func is_confirming() -> bool:
	return not _pending.is_empty()


func show_slots(slots: Array) -> void:
	_slots = slots.duplicate(true)
	_pending = {}
	_confirm.visible = false
	_title.text = tr("ui.slots.title_new" if mode == "new" else "ui.slots.title")
	_hint.text = tr("ui.slots.hint_new" if mode == "new" else "ui.slots.hint")
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for info: Dictionary in _slots:
		_rows.add_child(_make_row(info))
	if visible:
		_focus_first()


## Start a new game in a place; a used place asks first.
func request_new(slot: int) -> void:
	if str(_info(slot).get("state", "empty")) == "empty":
		new_requested.emit(slot)
		return
	_ask("new", slot)


func request_delete(slot: int) -> void:
	if str(_info(slot).get("state", "empty")) == "empty":
		return
	_ask("delete", slot)


## Answers the open question with yes.
func confirm() -> void:
	if _pending.is_empty():
		return
	var action: String = _pending["action"]
	var slot: int = _pending["slot"]
	_cancel_confirm()
	if action == "new":
		new_requested.emit(slot)
	else:
		delete_requested.emit(slot)


## "Game 2" (places count from 1 for players).
func slot_name(slot: int) -> String:
	return tr("ui.slots.name").format({"number": slot + 1})


## One line about a slot: day, season, money, level and when it was saved.
func describe(info: Dictionary) -> String:
	match str(info.get("state", "empty")):
		"empty":
			return tr("ui.slots.empty")
		"broken":
			return tr("ui.slots.broken")
	var summary: Dictionary = info.get("summary", {})
	var parts: PackedStringArray = []
	if summary.has("day"):
		parts.append(tr("ui.slots.day").format({"day": int(summary["day"])}))
	if summary.has("season"):
		parts.append(tr("weather.season.%s" % str(summary["season"])))
	if summary.has("credits"):
		parts.append(tr("ui.hud.credits_value").format({"credits": NumberFormat.integer(int(summary["credits"]))}))
	if summary.has("level"):
		parts.append(tr("ui.slots.level").format({"level": int(summary["level"])}))
	if summary.has("saved_at") and float(summary["saved_at"]) > 0.0:
		parts.append(_saved_text(float(summary["saved_at"])))
	return " · ".join(parts)


func _saved_text(unix_time: float) -> String:
	var bias_minutes: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var local: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix_time) + bias_minutes * 60)
	return tr("ui.slots.saved").format({"day": "%02d" % int(local["day"]), "month": "%02d" % int(local["month"]),
		"time": "%02d:%02d" % [int(local["hour"]), int(local["minute"])]})


func _info(slot: int) -> Dictionary:
	for info: Dictionary in _slots:
		if int(info.get("slot", -1)) == slot:
			return info
	return {}


func _ask(action: String, slot: int) -> void:
	_pending = {"action": action, "slot": slot}
	var key: String = "ui.slots.confirm_new" if action == "new" else "ui.slots.confirm_delete"
	_confirm_label.text = tr(key).format({"name": slot_name(slot), "detail": describe(_info(slot))})
	_confirm_yes.text = tr("ui.slots.yes_new" if action == "new" else "ui.slots.yes_delete")
	_confirm.visible = true
	_grab.call_deferred(_confirm_no)


func _cancel_confirm() -> void:
	_pending = {}
	_confirm.visible = false
	_focus_first()


func _focus_first() -> void:
	for row: Node in _rows.get_children():
		if row.is_queued_for_deletion():
			continue
		for button: Node in row.find_children("*", "Button", true, false):
			if button is Button and (button as Button).visible and not (button as Button).disabled:
				_grab.call_deferred(button)
				return
	_grab.call_deferred(_back)


## Focus once the frame is through; rows rebuilt meanwhile are skipped.
func _grab(button: Button) -> void:
	if is_instance_valid(button) and button.is_visible_in_tree() and not button.is_queued_for_deletion():
		button.grab_focus()


func _make_row(info: Dictionary) -> Control:
	var slot: int = int(info.get("slot", 0))
	var state: String = str(info.get("state", "empty"))
	var row := HBoxContainer.new()
	row.name = "Slot%d" % slot
	row.add_theme_constant_override("separation", 10)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	var title := Label.new()
	title.name = "Name"
	title.text = slot_name(slot)
	title.add_theme_font_size_override("font_size", 21)
	text.add_child(title)
	var detail := Label.new()
	detail.name = "Detail"
	detail.text = describe(info)
	detail.add_theme_font_size_override("font_size", 15)
	detail.add_theme_color_override("font_color", WARN_COLOUR if state == "broken" else SOFT_COLOUR)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(detail)
	var load_button := _button("LoadButton", "ui.slots.load", func() -> void: load_requested.emit(slot))
	load_button.visible = mode == "load"
	load_button.disabled = state != "ok"
	row.add_child(load_button)
	row.add_child(_button("NewButton", "ui.slots.new", request_new.bind(slot)))
	var delete_button := _button("DeleteButton", "ui.slots.delete", request_delete.bind(slot))
	delete_button.disabled = state == "empty"
	row.add_child(delete_button)
	return row


func _button(button_name: String, key: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = key
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	return button


func _build() -> void:
	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 12)
	add_child(content)
	_title = Label.new()
	_title.name = "Title"
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", TITLE_COLOUR)
	content.add_child(_title)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", SOFT_COLOUR)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_hint)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.add_theme_constant_override("separation", 14)
	content.add_child(_rows)
	_confirm = VBoxContainer.new()
	_confirm.name = "Confirm"
	_confirm.visible = false
	_confirm.add_theme_constant_override("separation", 8)
	content.add_child(_confirm)
	_confirm_label = Label.new()
	_confirm_label.name = "Question"
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_label.add_theme_color_override("font_color", WARN_COLOUR)
	_confirm.add_child(_confirm_label)
	var answers := HBoxContainer.new()
	answers.name = "Answers"
	answers.add_theme_constant_override("separation", 12)
	_confirm.add_child(answers)
	_confirm_yes = _button("YesButton", "ui.slots.yes_new", confirm)
	answers.add_child(_confirm_yes)
	_confirm_no = _button("NoButton", "ui.slots.no", _cancel_confirm)
	answers.add_child(_confirm_no)
	_back = _button("BackButton", "ui.settings.back", close)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(_back)
