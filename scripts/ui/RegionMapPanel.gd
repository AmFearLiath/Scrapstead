class_name RegionMapPanel
extends Control
## Walt's map of the valley (docs/region.md): the yard, the places the staff
## can drive to with the pickup, what each place usually brings and who goes.
## Built in code, like the photo album.

signal closed
signal send_requested(place: String, driver: String)
signal project_requested(place: String)

const PAPER := Color(0.957, 0.91, 0.8)
const PAPER_DARK := Color(0.88, 0.82, 0.68)
const INK := Color(0.29, 0.22, 0.16)
const FADED := Color(0.55, 0.47, 0.38)
const GOOD := Color(0.29, 0.45, 0.2)
const ACCENT := Color(0.6, 0.29, 0.13)
const RIVER := Color(0.45, 0.62, 0.68)
const ROAD := Color(0.72, 0.6, 0.42)
const MAP_SIZE := Vector2(600, 400)
const PIN_COLOURS: Dictionary = {"town": Color(0.88, 0.66, 0.23), "farm": Color(0.36, 0.54, 0.31),
	"industry": Color(0.37, 0.49, 0.55), "railway": Color(0.36, 0.27, 0.38)}

var _region: Region
var _projects: RegionProjects
## -> bool: an order id was delivered (project stages).
var order_done: Callable
## order id -> "4× Copper wire, ..." (set by the scene).
var order_text: Callable
var _project_title: Label
var _project_stage: Label
var _project_needs: Label
var _project_button: Button
var _day: int = 1
var _catalog: ItemCatalog
## [{id, name, ok}] of the staff.
var _drivers: Array = []
var _place: String = ""
var _driver: String = ""
var _map: Control
var _pins: Dictionary = {}
var _title: Label
var _description: Label
var _cargo: Label
var _duration: Label
var _status: Label
var _driver_row: HFlowContainer
var _driver_hint: Label
var _send: Button
var _trip: Label
var _close: Button


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.05, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	var board := StyleBoxFlat.new()
	board.bg_color = Color(0.42, 0.3, 0.2)
	board.set_corner_radius_all(6)
	board.set_content_margin_all(24)
	board.shadow_color = Color(0, 0, 0, 0.35)
	board.shadow_size = 10
	board.shadow_offset = Vector2(4, 8)
	sheet.add_theme_stylebox_override("panel", board)
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.5
	sheet.anchor_bottom = 0.5
	sheet.offset_left = -560.0
	sheet.offset_right = 560.0
	sheet.offset_top = -380.0
	sheet.offset_bottom = 380.0
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(sheet)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	sheet.add_child(rows)
	var heading := Label.new()
	heading.name = "Heading"
	heading.text = tr("ui.region.title")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", PAPER)
	rows.add_child(heading)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	rows.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	_map = Control.new()
	_map.name = "Map"
	_map.custom_minimum_size = MAP_SIZE
	_map.draw.connect(_draw_map)
	left.add_child(_map)
	var project_panel := PanelContainer.new()
	project_panel.name = "Project"
	var project_paper := StyleBoxFlat.new()
	project_paper.bg_color = PAPER_DARK
	project_paper.set_corner_radius_all(4)
	project_paper.set_content_margin_all(12)
	project_panel.add_theme_stylebox_override("panel", project_paper)
	left.add_child(project_panel)
	var project_rows := VBoxContainer.new()
	project_rows.add_theme_constant_override("separation", 4)
	project_panel.add_child(project_rows)
	_project_title = _label(project_rows, 19, INK)
	_project_stage = _label(project_rows, 16, INK)
	_project_stage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_project_stage.custom_minimum_size = Vector2(MAP_SIZE.x - 24, 0)
	_project_needs = _label(project_rows, 16, FADED)
	_project_needs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_project_needs.custom_minimum_size = Vector2(MAP_SIZE.x - 24, 0)
	_project_button = Button.new()
	_project_button.name = "ProjectButton"
	_project_button.focus_mode = Control.FOCUS_NONE
	_project_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_project_button.pressed.connect(func() -> void:
		if not _project_button.disabled:
			project_requested.emit(_place))
	project_rows.add_child(_project_button)
	for id: String in Region.PLACES:
		var pin := Button.new()
		pin.name = "Pin_" + id
		pin.focus_mode = Control.FOCUS_NONE
		pin.add_theme_font_size_override("font_size", 17)
		pin.pressed.connect(select_place.bind(id))
		_map.add_child(pin)
		_pins[id] = pin
	var side_panel := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(4)
	paper.set_content_margin_all(18)
	side_panel.add_theme_stylebox_override("panel", paper)
	side_panel.custom_minimum_size = Vector2(430, 0)
	columns.add_child(side_panel)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side_panel.add_child(side)
	_title = _label(side, 26, INK)
	_description = _label(side, 17, INK)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size = Vector2(390, 0)
	_cargo = _label(side, 17, FADED)
	_cargo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cargo.custom_minimum_size = Vector2(390, 0)
	_duration = _label(side, 17, FADED)
	_status = _label(side, 18, GOOD)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	_driver_hint = _label(side, 17, INK)
	_driver_hint.text = tr("ui.region.who")
	_driver_row = HFlowContainer.new()
	_driver_row.add_theme_constant_override("h_separation", 8)
	side.add_child(_driver_row)
	_send = Button.new()
	_send.name = "Send"
	_send.add_theme_font_size_override("font_size", 20)
	_send.pressed.connect(_on_send)
	side.add_child(_send)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 18)
	rows.add_child(bar)
	_trip = _label(bar, 18, PAPER)
	_trip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close = Button.new()
	_close.text = tr("ui.region.close")
	_close.pressed.connect(close)
	bar.add_child(_close)


func _label(parent: Control, size_value: int, colour: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_color_override("font_color", colour)
	parent.add_child(label)
	return label


## `drivers`: [{id, name, ok}] - who could drive right now.
func open(region: Region, day: int, catalog: ItemCatalog, drivers: Array, projects: RegionProjects = null) -> void:
	_region = region
	_projects = projects
	_day = day
	_catalog = catalog
	_drivers = drivers
	if _place.is_empty() or not _region.is_known(_place):
		_place = "town"
	if _region.has_trip():
		_place = _region.get_trip_place()
	refresh()
	show()
	var sheet: Control = get_node("Sheet")
	sheet.pivot_offset = sheet.size * 0.5
	sheet.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(sheet, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	_send.grab_focus()


func update_drivers(drivers: Array) -> void:
	_drivers = drivers
	refresh()


func select_place(id: String) -> void:
	if _region == null or not Region.PLACES.has(id):
		return
	_place = id
	refresh()


func select_driver(id: String) -> void:
	_driver = id
	refresh()


func get_place() -> String:
	return _place


func get_driver() -> String:
	return _driver


## Everything shown on the side (tests, screenshots).
func get_text() -> String:
	return "\n".join([_title.text, _description.text, _cargo.text, _duration.text, _status.text, _trip.text])


func get_project_text() -> String:
	return "\n".join([_project_title.text, _project_stage.text, _project_needs.text, _project_button.text])


func is_project_enabled() -> bool:
	return _project_button.visible and not _project_button.disabled


func is_send_enabled() -> bool:
	return not _send.disabled


func refresh() -> void:
	if _region == null:
		return
	var known: bool = _region.is_known(_place)
	var place: Dictionary = Region.PLACES[_place]
	for id: String in _pins:
		var pin: Button = _pins[id]
		var is_known: bool = _region.is_known(id)
		pin.text = tr(Region.get_name_key(id)) if is_known else "?"
		pin.tooltip_text = "" if is_known else tr("ui.region.unknown_hint")
		pin.modulate = Color.WHITE if is_known else Color(1, 1, 1, 0.75)
		pin.add_theme_color_override("font_color", INK if id != _place else ACCENT)
		var style := StyleBoxFlat.new()
		style.bg_color = (PIN_COLOURS.get(id, PAPER_DARK) as Color).lerp(PAPER, 0.55) if is_known else PAPER_DARK
		style.border_color = ACCENT if id == _place else INK
		style.set_border_width_all(3 if id == _place else 1)
		style.set_corner_radius_all(14)
		style.set_content_margin_all(6)
		style.content_margin_left = 12
		style.content_margin_right = 12
		pin.add_theme_stylebox_override("normal", style)
		pin.add_theme_stylebox_override("hover", style)
		pin.add_theme_stylebox_override("pressed", style)
		pin.reset_size()
		var map_point: Vector2 = (place_point(id))
		pin.position = map_point - pin.size * 0.5 + Vector2(0, -26)
	_map.queue_redraw()
	if not known:
		_title.text = tr("ui.region.unknown_title")
		_description.text = tr("ui.region.unknown_hint")
		_cargo.text = ""
		_duration.text = ""
		_status.text = ""
	else:
		_title.text = tr(Region.get_name_key(_place))
		var done: bool = _projects != null and _projects.is_done(_place)
		_description.text = tr("region.%s.description%s" % [_place, "_done" if done else ""])
		_cargo.text = tr("ui.region.brings").format({"items": _cargo_names(_place)})
		_duration.text = tr("ui.region.duration").format({"minutes": roundi(float(place["minutes"]))})
		if _region.is_ready(_place, _day):
			_status.text = tr("ui.region.ready")
			_status.add_theme_color_override("font_color", GOOD)
		else:
			_status.text = tr("ui.region.cleared_until").format({"day": _region.get_ready_day(_place)})
			_status.add_theme_color_override("font_color", ACCENT)
	# Who drives.
	for child: Node in _driver_row.get_children():
		_driver_row.remove_child(child)
		child.queue_free()
	var free: Array = []
	for entry: Dictionary in _drivers:
		if bool(entry["ok"]):
			free.append(str(entry["id"]))
	if not free.has(_driver):
		_driver = str(free[0]) if not free.is_empty() else ""
	for entry: Dictionary in _drivers:
		var button := Button.new()
		button.name = "Driver_" + str(entry["id"])
		button.text = str(entry["name"])
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = not bool(entry["ok"])
		button.button_pressed = str(entry["id"]) == _driver
		button.pressed.connect(select_driver.bind(str(entry["id"])))
		_driver_row.add_child(button)
	_driver_hint.text = tr("ui.region.who") if not _drivers.is_empty() else tr("ui.region.nobody")
	_refresh_project(known)
	var reason: String = _region.check_trip(_place, _day)
	_send.disabled = not reason.is_empty() or _driver.is_empty()
	_send.text = tr("ui.region.send").format({"place": tr("region.%s.to" % _place)}) if known \
		else tr("ui.region.send_unknown")
	if _region.has_trip():
		var driver_name: String = _region.get_trip_driver()
		for entry: Dictionary in _drivers:
			if str(entry["id"]) == driver_name:
				driver_name = str(entry["name"])
		var key: String = "ui.region.trip_away" if _region.is_away() else "ui.region.trip_boarding"
		_trip.text = tr(key).format({"name": driver_name, "place": tr("region.%s.to" % _region.get_trip_place()),
			"minutes": maxi(10, roundi(_region.get_minutes_left() / 10.0) * 10)})
	else:
		_trip.text = tr("ui.region.no_trip")


func _refresh_project(known: bool) -> void:
	_project_title.text = tr("ui.project.heading")
	_project_button.visible = false
	_project_needs.text = ""
	if _projects == null or not known:
		_project_stage.text = ""
		return
	_project_title.text = "%s: %s" % [tr("ui.project.heading"), tr("project.%s.title" % _place)]
	if _projects.is_done(_place):
		_project_stage.text = tr("ui.project.done")
		return
	var total: int = RegionProjects.stage_count(_place)
	var number: int = _projects.get_stage(_place) + 1
	var entry: Dictionary = _projects.current(_place)
	_project_stage.text = tr("ui.project.stage").format({"n": number, "total": total,
		"title": tr("project.%s.%d" % [_place, number])})
	var needs: PackedStringArray = []
	var order_id: String = str(entry["order"])
	if not order_id.is_empty():
		var items: String = str(order_text.call(order_id)) if order_text.is_valid() else order_id
		var delivered: bool = order_done.is_valid() and bool(order_done.call(order_id))
		needs.append(("✓ " if delivered else "") + tr("ui.project.needs_order").format({"items": items}))
	if int(entry["trips"]) > 0:
		needs.append(tr("ui.project.needs_trips").format({"done": _projects.get_trips(_place),
			"total": int(entry["trips"])}))
	if _projects.is_active(_place):
		needs.append(tr("ui.project.running"))
	else:
		needs.insert(0, tr("ui.project.needs_credits").format({"credits": int(entry["credits"])}))
		_project_button.visible = true
		_project_button.disabled = false
		_project_button.text = tr("ui.project.start").format({"credits": int(entry["credits"])})
	_project_needs.text = "\n".join(needs)


## A place's spot on the map (local to the map control).
func place_point(id: String) -> Vector2:
	var at: Vector2 = Region.PLACES.get(id, {}).get("map", Vector2(0.5, 0.5))
	return at * MAP_SIZE


func _cargo_names(id: String) -> String:
	var entries: Array = (Region.PLACES[id]["cargo"] as Array).duplicate()
	entries.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	var names: PackedStringArray = []
	for entry: Array in entries.slice(0, 3):
		var definition: ItemDefinition = _catalog.get_definition(str(entry[0])) if _catalog != null else null
		names.append(tr(definition.name_key) if definition != null else str(entry[0]))
	return ", ".join(names)


func _on_send() -> void:
	if not _send.disabled:
		send_requested.emit(_place, _driver)


## The hand-drawn valley: paper, river, woods, roads from the yard.
func _draw_map() -> void:
	var size_value: Vector2 = MAP_SIZE
	_map.draw_rect(Rect2(Vector2.ZERO, size_value), PAPER)
	_map.draw_rect(Rect2(Vector2(6, 6), size_value - Vector2(12, 12)), PAPER_DARK, false, 2.0)
	var river := PackedVector2Array([Vector2(0, 0.36), Vector2(0.22, 0.42), Vector2(0.45, 0.36), Vector2(0.62, 0.52),
		Vector2(0.84, 0.5), Vector2(1.0, 0.6)])
	for index: int in river.size():
		river[index] *= size_value
	_map.draw_polyline(river, RIVER, 7.0, true)
	for wood: Vector2 in [Vector2(0.1, 0.15), Vector2(0.14, 0.2), Vector2(0.08, 0.24), Vector2(0.88, 0.82),
			Vector2(0.92, 0.76), Vector2(0.84, 0.88), Vector2(0.4, 0.88), Vector2(0.45, 0.92)]:
		_map.draw_circle(wood * size_value, 13.0, Color(0.48, 0.6, 0.38, 0.8))
	var yard: Vector2 = Region.YARD_ON_MAP * size_value
	for id: String in Region.PLACES:
		var target: Vector2 = place_point(id)
		var known: bool = _region != null and _region.is_known(id)
		_map.draw_dashed_line(yard, target, ROAD if known else Color(ROAD, 0.4), 4.0, 12.0)
		_map.draw_circle(target, 9.0, PIN_COLOURS.get(id, INK) if known else FADED)
		_map.draw_circle(target, 9.0, INK, false, 2.0)
		if _projects != null and _projects.is_done(id):
			_map.draw_circle(target, 15.0, Color(0.85, 0.66, 0.23), false, 3.0)
	if _region != null and _region.is_away():
		var place_at: Vector2 = place_point(_region.get_trip_place())
		var total: float = float(_region.trip.get("total", 1.0))
		var gone: float = 1.0 - _region.get_minutes_left() / maxf(total, 1.0)
		# Out and back: the pickup is furthest away halfway through.
		var along: float = 1.0 - absf(gone * 2.0 - 1.0)
		_map.draw_circle(yard.lerp(place_at, along), 7.0, Color(0.72, 0.25, 0.17))
	_map.draw_rect(Rect2(yard - Vector2(13, 13), Vector2(26, 26)), Color(0.72, 0.25, 0.17))
	_map.draw_string(get_theme_default_font(), yard + Vector2(-30, 34), tr("ui.region.yard"),
		HORIZONTAL_ALIGNMENT_CENTER, 60, 16, INK)


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()
