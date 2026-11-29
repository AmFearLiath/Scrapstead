extends Control
## The business sheet (docs/business-levels.md): current name and level, the
## goals for the next level with progress, what it brings, and the button to
## re-register the business. Presentation only; YardBusiness does the work.

signal closed
signal level_up_requested

const INK := Color(0.24, 0.18, 0.14, 1.0)
const DONE_INK := Color(0.24, 0.18, 0.14, 0.45)
const TICK := Color(0.6, 0.29, 0.13, 1.0)

var _progress: BusinessProgress

@onready var _title: Label = %BusinessName
@onready var _subtitle: Label = %LevelLine
@onready var _next_title: Label = %NextTitle
@onready var _goal_rows: VBoxContainer = %GoalRows
@onready var _unlock_title: Label = %UnlockTitle
@onready var _unlock_rows: VBoxContainer = %UnlockRows
@onready var _level_up_button: Button = %LevelUpButton
@onready var _close_button: Button = %CloseButton
@onready var _sheet: Control = $Sheet


func _ready() -> void:
	hide()
	_close_button.pressed.connect(close)
	_level_up_button.pressed.connect(func() -> void: level_up_requested.emit())


func open(progress: BusinessProgress) -> void:
	_progress = progress
	refresh()
	show()
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.rotation = -0.015
	_sheet.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(_sheet, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	if _level_up_button.disabled:
		_close_button.grab_focus()
	else:
		_level_up_button.grab_focus()


func refresh() -> void:
	if _progress == null:
		return
	var level: int = _progress.get_level()
	var top: int = _progress.levels.get_max_level() if _progress.levels != null else 0
	_title.text = tr(_progress.get_name_key())
	_subtitle.text = tr("ui.business.level_line").format({"level": level, "max": top,
		"earned": NumberFormat.integer(_progress.get_counter("earned"))})
	for child: Node in _goal_rows.get_children():
		child.queue_free()
	for child: Node in _unlock_rows.get_children():
		child.queue_free()
	if _progress.is_max_level():
		_next_title.text = tr("ui.business.max_level")
		_unlock_title.hide()
		_level_up_button.hide()
		return
	var next: Dictionary = _progress.get_next()
	_next_title.text = tr("ui.business.next").format({"name": tr(str(next.get("name", "")))})
	for state: Dictionary in _progress.get_goal_states():
		_goal_rows.add_child(_make_goal_row(state))
	_unlock_title.show()
	for key: Variant in next.get("unlocks", []):
		var line := Label.new()
		line.text = "•  " + tr(str(key))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 16)
		line.add_theme_color_override("font_color", INK)
		_unlock_rows.add_child(line)
	var ready: bool = _progress.goals_met()
	_level_up_button.show()
	_level_up_button.disabled = not ready
	_level_up_button.text = tr("ui.business.level_up").format({"fee": _progress.get_fee()}) if ready \
		else tr("ui.business.level_up_locked")


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close()


func _make_goal_row(state: Dictionary) -> Control:
	var done: bool = state["done"]
	var goal: Dictionary = state["goal"]
	var row := HBoxContainer.new()
	row.name = "Goal"
	row.add_theme_constant_override("separation", 12)
	var box := Panel.new()
	box.name = "Done" if done else "Open"
	box.custom_minimum_size = Vector2(20, 20)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = TICK if done else Color(0, 0, 0, 0)
	style.border_color = TICK
	style.set_border_width_all(3)
	style.set_corner_radius_all(3)
	box.add_theme_stylebox_override("panel", style)
	if done:
		var tick := Line2D.new()
		tick.points = PackedVector2Array([Vector2(4.5, 10), Vector2(8.5, 14.5), Vector2(16, 5)])
		tick.width = 3.2
		tick.default_color = Color(0.98, 0.95, 0.88)
		tick.joint_mode = Line2D.LINE_JOINT_ROUND
		tick.begin_cap_mode = Line2D.LINE_CAP_ROUND
		tick.end_cap_mode = Line2D.LINE_CAP_ROUND
		box.add_child(tick)
	row.add_child(box)
	var title := Label.new()
	title.text = tr(str(goal.get("title", ""))).format({"target": NumberFormat.integer(int(state["target"]))})
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", DONE_INK if done else INK)
	row.add_child(title)
	if int(state["target"]) > 1:
		var count := Label.new()
		count.text = "%s / %s" % [NumberFormat.integer(int(state["current"])), NumberFormat.integer(int(state["target"]))]
		count.add_theme_font_size_override("font_size", 16)
		count.add_theme_color_override("font_color", Color(TICK, 0.5 if done else 0.9))
		row.add_child(count)
	return row
