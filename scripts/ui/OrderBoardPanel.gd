extends Control
## Neighbor order board panel (F2): displays active and offered neighbor
## orders, progress, deadlines and an Accept button. Modeled after TaskListPanel.

signal closed

const INK := Color(0.24, 0.18, 0.14, 1.0)
const MUTED_INK := Color(0.24, 0.18, 0.14, 0.65)
const ACCENT := Color(0.6, 0.29, 0.13, 1.0)

@onready var _rows: VBoxContainer = %OrderRows
@onready var _footer: Label = %Footer
@onready var _close_button: Button = %CloseButton
@onready var _sheet: Control = $Sheet

var _orders: YardOrders
var _catalog: ItemCatalog


func _ready() -> void:
	hide()
	_close_button.pressed.connect(close)


func open(orders: YardOrders, item_catalog: ItemCatalog) -> void:
	_orders = orders
	_catalog = item_catalog
	if _orders != null and not _orders.orders_changed.is_connected(_refresh):
		_orders.orders_changed.connect(_refresh)
	_refresh()
	show()
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.rotation = 0.01
	_sheet.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(_sheet, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	if _orders != null and _orders.orders_changed.is_connected(_refresh):
		_orders.orders_changed.disconnect(_refresh)
	_orders = null
	_catalog = null
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	for child: Node in _rows.get_children():
		child.queue_free()
	if _orders == null or _orders.table == null:
		return
	var active: Array[Dictionary] = []
	var freight_active: Array[Dictionary] = []
	for entry: Dictionary in _orders.get_active_orders():
		if (entry["definition"] as OrderDefinition).freight:
			freight_active.append(entry)
		else:
			active.append(entry)
	var offered: Array[OrderDefinition] = []
	var freight_offered: Array[OrderDefinition] = []
	for definition: OrderDefinition in _orders.get_offered_orders():
		if definition.freight:
			freight_offered.append(definition)
		else:
			offered.append(definition)

	_add_section_header(tr("ui.orders.section.active"))
	if active.is_empty():
		_add_empty_note(tr("ui.orders.none_active"))
	else:
		for entry: Dictionary in active:
			_rows.add_child(_make_active_row(entry))

	_add_section_header(tr("ui.orders.section.offered"))
	if offered.is_empty():
		_add_empty_note(tr("ui.orders.none_offered"))
	else:
		for definition: OrderDefinition in offered:
			_rows.add_child(_make_offered_row(definition, _orders.can_accept_kind(false)))

	# Big orders from the industrial estate (docs/freight-truck.md).
	if not freight_active.is_empty() or not freight_offered.is_empty():
		_add_section_header(tr("ui.orders.section.freight"))
		_add_empty_note(tr("ui.orders.freight_note"))
		for entry: Dictionary in freight_active:
			_rows.add_child(_make_active_row(entry))
		for definition: OrderDefinition in freight_offered:
			_rows.add_child(_make_offered_row(definition, _orders.can_accept_kind(true)))

	_footer.text = tr("ui.orders.active_count").format({
		"active": active.size(),
		"max": _orders.get_max_active(),
	})
	if not freight_active.is_empty() or not freight_offered.is_empty():
		_footer.text += "  •  " + tr("ui.orders.freight_count").format({"active": freight_active.size(),
			"max": YardOrders.FREIGHT_SLOTS})


func _add_section_header(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", ACCENT)
	_rows.add_child(label)


func _add_empty_note(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", MUTED_INK)
	_rows.add_child(label)


func _make_active_row(entry: Dictionary) -> Control:
	var def: OrderDefinition = entry["definition"]
	var delivered: Dictionary = entry["delivered"]
	var targets: Dictionary = entry["targets"]
	var rem_sec: float = float(entry["remaining_seconds"])

	var card := _make_card("Active_" + def.id)
	var col := card.get_child(0) as VBoxContainer
	col.add_child(_make_header(def))
	col.add_child(_make_description(def))
	var parts: PackedStringArray = []
	for item_id: String in targets:
		parts.append("%s: %d / %d" % [_item_name(item_id), int(delivered.get(item_id, 0)), int(targets[item_id])])
	var status := Label.new()
	status.text = "%s  •  +%d Cr  •  %s" % [", ".join(parts), def.reward_credits, _format_time(rem_sec)]
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", ACCENT)
	col.add_child(status)
	return card


func _make_offered_row(def: OrderDefinition, can_accept: bool) -> Control:
	var card := _make_card("Offered_" + def.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var col: Node = card.get_child(0)
	card.remove_child(col)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)

	(col as VBoxContainer).add_child(_make_header(def))
	(col as VBoxContainer).add_child(_make_description(def))
	var targets: Dictionary = def.get_target_counts()
	var parts: PackedStringArray = []
	for item_id: String in targets:
		parts.append("%d× %s" % [int(targets[item_id]), _item_name(item_id)])
	var time_sec: float = def.time_limit_minutes * 60.0 if def.time_limit_minutes > 0.0 else -1.0
	var info := Label.new()
	info.text = "%s  •  +%d Cr  •  %s" % [", ".join(parts), def.reward_credits, _format_time(time_sec)]
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", ACCENT)
	(col as VBoxContainer).add_child(info)

	var accept_btn := Button.new()
	accept_btn.name = "Accept_" + def.id
	accept_btn.text = tr("ui.orders.accept")
	accept_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accept_btn.disabled = not can_accept
	accept_btn.pressed.connect(func() -> void:
		if _orders != null:
			_orders.accept_order(def.id)
	)
	row.add_child(accept_btn)
	card.add_child(row)
	return card


func _make_card(card_name: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = card_name
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.91, 0.85, 0.72, 1.0)
	style.border_color = Color(0.76, 0.68, 0.54, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	return card


func _make_header(def: OrderDefinition) -> Label:
	var label := Label.new()
	label.text = "%s — %s" % [tr(def.title_key), tr(def.client_key)]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", INK)
	return label


func _make_description(def: OrderDefinition) -> Label:
	var label := Label.new()
	label.text = tr(def.description_key) if not def.description_key.is_empty() else ""
	label.visible = not def.description_key.is_empty()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", MUTED_INK)
	return label


func _item_name(item_id: String) -> String:
	if _catalog != null:
		var def: ItemDefinition = _catalog.get_definition(item_id)
		if def != null:
			return tr(def.name_key)
	return item_id


func _format_time(seconds: float) -> String:
	if seconds < 0.0:
		return tr("ui.orders.no_deadline")
	var mins: int = maxi(ceili(seconds / 60.0), 1)
	return tr("ui.orders.time_left").format({"minutes": mins})
