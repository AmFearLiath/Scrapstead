extends Control
## Staff panel (P3a): who the helper is, what he costs, what he does right
## now and what he has earned so far. Hire, pause/resume and dismiss are
## executed by YardWorker; the panel only shows the results.

signal action_result(result: Dictionary)
signal closed

@onready var _title: Label = %Title
@onready var _role: Label = %Role
@onready var _description: Label = %Description
@onready var _terms: Label = %Terms
@onready var _status: Label = %Status
@onready var _stats: Label = %Stats
@onready var _primary_button: Button = %PrimaryButton
@onready var _dismiss_button: Button = %DismissButton
@onready var _close_button: Button = %CloseButton
@onready var _dismantle_toggle: CheckButton = %DismantleToggle
@onready var _search_stashes_toggle: CheckButton = %SearchStashesToggle
@onready var _strip_wrecks_toggle: CheckButton = %StripWrecksToggle

var _worker: YardWorker
var _confirm_dismiss: bool = false


func _ready() -> void:
	hide()
	_close_button.pressed.connect(close)
	_primary_button.pressed.connect(_on_primary_pressed)
	_dismiss_button.pressed.connect(_on_dismiss_pressed)
	_dismantle_toggle.toggled.connect(_on_dismantle_toggled)
	_search_stashes_toggle.toggled.connect(_on_search_stashes_toggled)
	_strip_wrecks_toggle.toggled.connect(_on_strip_wrecks_toggled)


func open(worker: YardWorker) -> void:
	_worker = worker
	_confirm_dismiss = false
	if not _worker.status_changed.is_connected(_on_status_changed):
		_worker.status_changed.connect(_on_status_changed)
	_rebuild()
	show()
	_primary_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	if _worker != null and _worker.status_changed.is_connected(_on_status_changed):
		_worker.status_changed.disconnect(_on_status_changed)
	_worker = null
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close()


func _rebuild() -> void:
	var profile: EmployeeProfile = _worker.profile
	var hired: bool = _worker.is_hired()
	_title.text = _worker.get_display_name()
	_role.text = tr(profile.role_key)
	_description.text = tr(profile.description_key)
	_terms.text = tr("ui.staff.terms").format({"fee": profile.hire_fee, "wage": profile.wage_per_item,
		"capacity": _worker.get_carry_capacity()})
	_status.visible = hired
	_dismantle_toggle.visible = hired and _worker.can_dismantle()
	_dismantle_toggle.set_pressed_no_signal(_worker.is_dismantling_devices())
	_search_stashes_toggle.visible = hired and _worker.can_search_stashes()
	_search_stashes_toggle.set_pressed_no_signal(_worker.is_searching_stashes())
	_strip_wrecks_toggle.visible = hired and _worker.can_strip_wrecks()
	_strip_wrecks_toggle.set_pressed_no_signal(_worker.is_stripping_wrecks())
	_stats.visible = hired
	_dismiss_button.visible = hired
	if hired:
		var status_text: String = tr("ui.staff.status_line").format({"status": tr("ui.staff.status." + _worker.get_status())})
		if not _worker.get_missing_tool().is_empty():
			status_text += "  ·  " + tr("ui.staff.missing_tool").format({
				"tool": tr(_tool_name_key(_worker.get_missing_tool())),
			})
		elif not _worker.get_tool().is_empty():
			status_text += "  ·  " + tr("ui.staff.using_tool").format({
				"tool": tr(_tool_name_key(_worker.get_tool())),
			})
		_status.text = status_text
		var stats: Dictionary = _worker.get_stats()
		_stats.text = tr("ui.staff.stats").format({"trips": stats["trips"], "items": stats["items"],
			"revenue": stats["revenue"], "wages": stats["wages"], "net": stats["revenue"] - stats["wages"],
			"dismantled": stats["dismantled"]})
		_primary_button.text = tr("ui.staff.resume" if _worker.is_paused() else "ui.staff.pause")
		_dismiss_button.text = tr("ui.staff.dismiss_confirm" if _confirm_dismiss else "ui.staff.dismiss")
	else:
		_primary_button.text = tr("ui.staff.hire").format({"fee": profile.hire_fee})
	_primary_button.disabled = false


func _on_primary_pressed() -> void:
	if _worker == null:
		return
	_confirm_dismiss = false
	var result: Dictionary = _worker.toggle_pause() if _worker.is_hired() else _worker.hire()
	action_result.emit(result)
	if _worker != null:
		_rebuild()


func _on_dismiss_pressed() -> void:
	if _worker == null or not _worker.is_hired():
		return
	if not _confirm_dismiss:
		_confirm_dismiss = true
		_rebuild()
		return
	action_result.emit(_worker.dismiss())
	close()


func _on_dismantle_toggled(pressed: bool) -> void:
	if _worker == null or pressed == _worker.is_dismantling_devices():
		return
	action_result.emit(_worker.toggle_dismantling())


func _on_search_stashes_toggled(pressed: bool) -> void:
	if _worker == null or pressed == _worker.is_searching_stashes():
		return
	action_result.emit(_worker.toggle_search_stashes())


func _on_strip_wrecks_toggled(pressed: bool) -> void:
	if _worker == null or pressed == _worker.is_stripping_wrecks():
		return
	action_result.emit(_worker.toggle_strip_wrecks())


func _on_status_changed(_status_name: String) -> void:
	if visible and _worker != null:
		_rebuild()


func _tool_name_key(tool: String) -> String:
	if tool == YardWorker.TOOL_CART:
		return "upgrade.upgrade_handcart.name"
	return UpgradeProgress.tool_name_key(tool)
