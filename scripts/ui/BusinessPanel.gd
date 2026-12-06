extends Control
## The business sheet (docs/business-levels.md): current name and level, the
## goals for the next level with progress, what it brings, and the button to
## re-register the business. Presentation only; YardBusiness does the work.
## Beside it a small chalkboard with today's scrap prices and their last days
## (Phase 6, T6), read from MarketPrices.current.

signal closed
signal level_up_requested

const INK := Color(0.24, 0.18, 0.14, 1.0)
const DONE_INK := Color(0.24, 0.18, 0.14, 0.45)
const TICK := Color(0.6, 0.29, 0.13, 1.0)
const CHALK := Color(0.95, 0.93, 0.86, 1.0)
const CHALK_SOFT := Color(0.86, 0.89, 0.8, 0.72)
const CHALK_UP := Color(0.66, 0.88, 0.56, 1.0)
const CHALK_DOWN := Color(0.98, 0.64, 0.48, 1.0)
const ARROWS: Dictionary = {1: "↑", 0: "→", -1: "↓"}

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
@onready var _price_card: Control = %PriceCard
@onready var _price_rows: VBoxContainer = %PriceRows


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
	_refresh_prices()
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


## Today's prices per group with arrow and the curve of the last days.
func _refresh_prices() -> void:
	for child: Node in _price_rows.get_children():
		_price_rows.remove_child(child)
		child.queue_free()
	var market: MarketPrices = MarketPrices.current
	_price_card.visible = market != null
	if market == null:
		return
	_price_rows.add_child(_chalk_label("PricesTitle", tr("ui.business.prices"), 22, CHALK))
	_price_rows.add_child(_chalk_label("PricesHint", tr("ui.business.prices_hint"), 14, CHALK_SOFT))
	for group: String in MarketPrices.GROUPS:
		var row := HBoxContainer.new()
		row.name = "Price_" + group
		row.add_theme_constant_override("separation", 10)
		var trend: int = market.get_trend(group)
		var colour: Color = CHALK_UP if trend > 0 else (CHALK_DOWN if trend < 0 else CHALK)
		var name_label: Label = _chalk_label("Name", tr("market.group." + group), 17, CHALK)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(name_label)
		var curve := PriceCurve.new()
		curve.name = "Curve"
		curve.values = market.get_history(group)
		curve.colour = colour
		curve.custom_minimum_size = Vector2(86, 26)
		curve.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(curve)
		var percent: Label = _chalk_label("Percent", "%d %%" % market.get_percent(group), 17, colour)
		percent.custom_minimum_size = Vector2(58, 0)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		percent.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(percent)
		var arrow: Label = _chalk_label("Arrow", str(ARROWS[trend]), 17, colour)
		arrow.custom_minimum_size = Vector2(16, 0)
		arrow.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(arrow)
		_price_rows.add_child(row)
	var flea: float = 1.0
	for factor: Variant in market.category_bonus.values():
		flea = maxf(flea, float(factor))
	if flea > 1.0:
		_price_rows.add_child(_chalk_label("Flea", tr("ui.business.prices_flea").format(
			{"percent": roundi((flea - 1.0) * 100.0)}), 15, CHALK_UP))
	var boosted: PackedStringArray = []
	for group: String in MarketPrices.GROUPS:
		if float(market.bonus.get(group, 1.0)) > 1.0:
			boosted.append(tr("market.group." + group))
	if not boosted.is_empty():
		_price_rows.add_child(_chalk_label("Bonus", tr("ui.business.prices_bonus").format(
			{"groups": ", ".join(boosted)}), 15, CHALK_UP))
	_price_rows.add_child(_chalk_label("PricesFooter", tr("ui.business.prices_footer"), 13, CHALK_SOFT))


func _chalk_label(node_name: String, text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	return label


## A chalk line of the last days' prices (80 % at the bottom, 130 % at the
## top), with a dot on today. A dashed line marks 100 %.
class PriceCurve:
	extends Control

	var values: Array = []
	var colour: Color = Color.WHITE

	func _draw() -> void:
		var rule_y: float = _y_of(1.0)
		var x: float = 0.0
		while x < size.x:
			draw_line(Vector2(x, rule_y), Vector2(minf(x + 4.0, size.x), rule_y), Color(1, 1, 1, 0.22), 1.0)
			x += 8.0
		if values.is_empty():
			return
		var points := PackedVector2Array()
		var step: float = size.x / float(maxi(MarketPrices.HISTORY_DAYS - 1, 1))
		var start: float = size.x - step * float(values.size() - 1)
		for index: int in values.size():
			points.append(Vector2(start + step * index, _y_of(float(values[index]))))
		if points.size() > 1:
			draw_polyline(points, colour, 2.0, true)
		draw_circle(points[points.size() - 1], 3.2, colour)

	func _y_of(factor: float) -> float:
		var t: float = inverse_lerp(MarketPrices.MIN_FACTOR, MarketPrices.MAX_FACTOR, factor)
		return lerpf(size.y - 2.0, 2.0, clampf(t, 0.0, 1.0))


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
