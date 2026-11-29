extends Control
## Sales counter panel: overview of carried items, the resulting revenue and a
## confirmation. Every line (an order to hand in, a kind of piece to sell) has
## a tick box; what the player leaves out stays in the basket. Rules and
## booking stay in SellStation; the panel only displays the quote and forwards
## the confirmation once.

## Emitted when the panel closes; `result` is empty when cancelled.
signal closed(result: Dictionary)

@onready var _lines: GridContainer = %Lines
@onready var _total_value: Label = %TotalValue
@onready var _confirm_button: Button = %ConfirmButton
@onready var _cancel_button: Button = %CancelButton

var _station: SellStation
var _quote: Dictionary = {}
## Line keys the player left out (kept across re-quotes while the panel is open).
var _excluded: Dictionary = {}


func _ready() -> void:
	hide()
	_confirm_button.pressed.connect(_on_confirm)
	_cancel_button.pressed.connect(func() -> void: _close({}))


## Shows a fresh quote of the station.
func open(station: SellStation) -> void:
	_station = station
	_excluded = {}
	_refresh()
	show()
	_confirm_button.grab_focus()


## Line keys currently left out (tests and the screenshot tour).
func get_excluded() -> Dictionary:
	return _excluded


## Ticks or unticks a line ("order:<id>" / "item:<item_id>") and re-quotes.
func set_line_selected(key: String, selected: bool) -> void:
	if selected:
		_excluded.erase(key)
	else:
		_excluded[key] = true
	_refresh()


func get_quote() -> Dictionary:
	return _quote


func _refresh() -> void:
	_quote = _station.create_quote(_excluded)
	for child: Node in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	for line: Dictionary in _quote["lines"]:
		var tick := CheckBox.new()
		tick.button_pressed = bool(line["selected"])
		tick.focus_mode = Control.FOCUS_ALL
		tick.tooltip_text = tr("ui.sell.tick_tooltip")
		var key: String = str(line["key"])
		tick.toggled.connect(func(on: bool) -> void: set_line_selected.call_deferred(key, on))
		_lines.add_child(tick)
		var name_text: String = tr(line["name_key"])
		if bool(line["order"]):
			name_text = tr("ui.sell.order_line").format({"title": name_text})
		var dim: bool = not bool(line["selected"])
		_add_cell(name_text, HORIZONTAL_ALIGNMENT_LEFT, true, dim)
		var count_text: String = tr("ui.sell.line_count").format({"count": line["count"], "unit": line["unit_value"]})
		if bool(line["order"]):
			count_text = tr("ui.sell.order_count").format({"count": line["count"]})
		_add_cell(count_text, HORIZONTAL_ALIGNMENT_RIGHT, false, dim)
		var total_text: String = tr("ui.credits_amount").format({"credits": line["total"]})
		if dim:
			total_text = tr("ui.sell.kept")
		_add_cell(total_text, HORIZONTAL_ALIGNMENT_RIGHT, false, dim)
	_total_value.text = tr("ui.credits_amount").format({"credits": _quote["total"]})
	_confirm_button.text = tr("ui.sell.confirm").format({"credits": _quote["total"]})
	_confirm_button.disabled = _quote["object_ids"].is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		_close({})


func _on_confirm() -> void:
	# Guard against double clicks: the button is disabled before booking.
	if _confirm_button.disabled or _station == null:
		return
	_confirm_button.disabled = true
	_close(_station.confirm_sale(_quote))


func _close(result: Dictionary) -> void:
	if not visible:
		return
	hide()
	_quote = {}
	_excluded = {}
	_station = null
	closed.emit(result)


func _add_cell(text: String, alignment: HorizontalAlignment, expand: bool = false, dim: bool = false) -> void:
	var label := Label.new()
	label.text = text
	if dim:
		label.modulate = Color(1, 1, 1, 0.45)
	label.horizontal_alignment = alignment
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines.add_child(label)
