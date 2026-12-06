extends Control
## Always-visible compact HUD: credits and clock (top left), the icon sidebar
## with Walt's list, letter, folder, album, book, business, build and menu
## (left edge) and the carry basket (top right).
## Pure presentation; updates through signals of Wallet and CarryInventory.

signal tasks_requested
signal letter_requested
## The business sheet (docs/business-levels.md).
signal business_requested
## Walt's papers (docs/walts-legacy.md).
signal folder_requested
## Scrappy's photo album (docs/photo-album.md).
signal album_requested
## Walt's ledger book (docs/stats-and-awards.md).
signal book_requested
## Sidebar: build mode and the pause menu.
signal build_requested
## Photo mode (docs/photo-mode.md).
signal photo_requested
signal menu_requested

const ICONS := "res://assets/ui/icons/%s.svg"
const SIDEBAR_BG := Color(0.17, 0.13, 0.1, 0.86)
const SIDEBAR_HOVER := Color(0.32, 0.22, 0.14, 0.95)
const SIDEBAR_PRESSED := Color(0.78, 0.4, 0.18, 1.0)

@onready var _credits_value: Label = %CreditsValue
@onready var _credits_delta: Label = %CreditsDelta
@onready var _tasks_button: Button = %TasksButton
@onready var _letter_button: Button = %LetterButton
@onready var _business_button: Button = %BusinessButton
@onready var _folder_button: Button = %FolderButton
@onready var _carry_value: Label = %CarryValue
@onready var _carry_slots: HBoxContainer = %CarrySlots
@onready var _carry_list: VBoxContainer = %CarryList
@onready var _drop_hint: Label = %DropHint
@onready var _equipment: Label = %Equipment

var _wallet: Wallet
var _inventory: CarryInventory
var _upgrades: UpgradeProgress
var _displayed_credits: int = 0
var _delta_tween: Tween
var _count_tween: Tween
var _business_pulse: Tween
var _clock_label: Label
var _report: PanelContainer
var _report_title: Label
var _report_body: Label
var _report_line: Label
var _report_tween: Tween
var _album_button: Button
var _photo_button: Button
var _book_button: Button
var _build_button: Button
var _menu_button: Button
## Button -> [tooltip key, key action or ""].
var _tooltips: Dictionary = {}

## Seconds the day report stays before it fades by itself.
const REPORT_SECONDS := 45.0
const PAPER := Color(0.957, 0.91, 0.8)
const INK := Color(0.29, 0.22, 0.16)


func _ready() -> void:
	_credits_delta.modulate.a = 0.0
	_tasks_button.pressed.connect(func() -> void: tasks_requested.emit())
	_letter_button.pressed.connect(func() -> void: letter_requested.emit())
	_business_button.pressed.connect(func() -> void: business_requested.emit())
	_folder_button.pressed.connect(func() -> void: folder_requested.emit())
	_build_clock()
	_build_report()
	_build_album_button()
	_build_book_button()
	_build_sidebar_extras()
	_style_sidebar()


# --- The yard's day (docs/day-rhythm.md) ---------------------------------------------

func _build_clock() -> void:
	var panel := PanelContainer.new()
	panel.name = "ClockPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(244, 14)
	panel.custom_minimum_size = Vector2(190, 52)
	_clock_label = Label.new()
	_clock_label.name = "ClockValue"
	_clock_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_clock_label.add_theme_font_size_override("font_size", 17)
	_clock_label.add_theme_color_override("font_color", Color(0.976, 0.941, 0.871))
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_clock_label)
	add_child(panel)


## "Mi · Tag 4 · 14:30"; a cooler colour at night.
func set_clock(text: String, night: bool) -> void:
	if _clock_label == null:
		return
	_clock_label.text = text
	_clock_label.add_theme_color_override("font_color", Color(0.72, 0.8, 1.0) if night else Color(0.976, 0.941, 0.871))


func get_clock_text() -> String:
	return _clock_label.text if _clock_label != null else ""


func _build_report() -> void:
	_report = PanelContainer.new()
	_report.name = "DayReport"
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(18)
	paper.shadow_color = Color(0, 0, 0, 0.25)
	paper.shadow_size = 6
	_report.add_theme_stylebox_override("panel", paper)
	_report.anchor_left = 1.0
	_report.anchor_right = 1.0
	_report.offset_left = -356.0
	_report.offset_right = -16.0
	_report.offset_top = 104.0
	_report.rotation = 0.012
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	_report_title = Label.new()
	_report_title.add_theme_font_size_override("font_size", 22)
	_report_title.add_theme_color_override("font_color", INK)
	_report_body = Label.new()
	_report_body.add_theme_font_size_override("font_size", 17)
	_report_body.add_theme_color_override("font_color", INK)
	_report_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_line = Label.new()
	_report_line.add_theme_font_size_override("font_size", 16)
	_report_line.add_theme_color_override("font_color", Color(0.62, 0.33, 0.16))
	_report_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close := Button.new()
	close.text = "ui.day_report.close"
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.pressed.connect(hide_day_report)
	for child: Control in [_report_title, _report_body, _report_line, close]:
		rows.add_child(child)
	_report.add_child(rows)
	_report.hide()
	add_child(_report)


## The day report card (does not block anything; fades by itself).
## `report` from DayLedger.close_day(); `line` = Scrappy's comment (localized).
func show_day_report(report: Dictionary, weekday: String, line: String) -> void:
	_report_title.text = tr("ui.day_report.title").format({"day": int(report.get("day", 1)), "weekday": weekday})
	var rows: PackedStringArray = []
	if bool(report.get("quiet", false)):
		rows.append(tr("ui.day_report.quiet"))
	else:
		rows.append(tr("ui.day_report.income").format({"credits": _group_digits(int(report.get("income", 0)))}))
		rows.append(tr("ui.day_report.spent").format({"credits": _group_digits(int(report.get("spent", 0)))}))
		rows.append(tr("ui.day_report.profit").format({"credits": _group_digits(int(report.get("profit", 0)))}))
		if int(report.get("sold", 0)) > 0:
			rows.append(tr("ui.day_report.sold").format({"count": int(report.get("sold", 0))}))
		if int(report.get("bales", 0)) > 0:
			rows.append(tr("ui.day_report.bales").format({"count": int(report.get("bales", 0))}))
		if not str(report.get("best_source", "")).is_empty():
			rows.append(tr("ui.day_report.best").format({"source": tr(str(report["best_source"])),
				"credits": _group_digits(int(report.get("best_amount", 0)))}))
		if bool(report.get("record", false)):
			rows.append(tr("ui.day_report.record"))
	_report_body.text = "\n".join(rows)
	_report_line.text = line
	_report_line.visible = not line.is_empty()
	if _report_tween != null:
		_report_tween.kill()
	_report.modulate.a = 0.0
	_report.show()
	_report_tween = create_tween()
	_report_tween.tween_property(_report, "modulate:a", 1.0, 0.4)
	_report_tween.tween_interval(REPORT_SECONDS)
	_report_tween.tween_property(_report, "modulate:a", 0.0, 1.0)
	_report_tween.tween_callback(_report.hide)


func hide_day_report() -> void:
	if _report_tween != null:
		_report_tween.kill()
	_report.hide()


func is_day_report_visible() -> bool:
	return _report != null and _report.visible


func get_day_report_text() -> String:
	return _report_title.text + "\n" + _report_body.text if _report != null else ""


func _build_album_button() -> void:
	_album_button = _folder_button.duplicate(0) as Button
	_album_button.name = "AlbumButton"
	_album_button.unique_name_in_owner = false
	_album_button.icon = load(ICONS % "album")
	_album_button.visible = false
	_folder_button.get_parent().add_child(_album_button)
	_folder_button.get_parent().move_child(_album_button, _folder_button.get_index() + 1)
	_album_button.pressed.connect(func() -> void: album_requested.emit())


## Walt's ledger book: always there, right after the album button.
func _build_book_button() -> void:
	var book := _folder_button.duplicate(0) as Button
	book.name = "BookButton"
	book.unique_name_in_owner = false
	book.icon = load(ICONS % "book")
	book.visible = true
	_folder_button.get_parent().add_child(book)
	_folder_button.get_parent().move_child(book, _album_button.get_index() + 1)
	book.pressed.connect(func() -> void: book_requested.emit())
	_book_button = book


## Build mode and the menu sit at the end of the sidebar, a little apart.
func _build_sidebar_extras() -> void:
	var bar: Container = _folder_button.get_parent()
	var gap := Control.new()
	gap.name = "Gap"
	gap.custom_minimum_size = Vector2(0, 10)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(gap)
	_photo_button = _folder_button.duplicate(0) as Button
	_photo_button.name = "PhotoButton"
	_photo_button.unique_name_in_owner = false
	_photo_button.icon = load(ICONS % "photo")
	_photo_button.visible = true
	bar.add_child(_photo_button)
	_photo_button.pressed.connect(func() -> void: photo_requested.emit())
	_build_button = _folder_button.duplicate(0) as Button
	_build_button.name = "BuildButton"
	_build_button.unique_name_in_owner = false
	_build_button.icon = load(ICONS % "build")
	_build_button.visible = true
	bar.add_child(_build_button)
	_build_button.pressed.connect(func() -> void: build_requested.emit())
	_menu_button = _folder_button.duplicate(0) as Button
	_menu_button.name = "MenuButton"
	_menu_button.unique_name_in_owner = false
	_menu_button.icon = load(ICONS % "menu")
	_menu_button.visible = true
	bar.add_child(_menu_button)
	_menu_button.pressed.connect(func() -> void: menu_requested.emit())
	_tooltips = {_tasks_button: ["ui.hud.walts_list", ""], _letter_button: ["ui.hud.walts_letter", ""],
		_folder_button: ["ui.hud.walts_folder", ""], _album_button: ["ui.hud.album", ""],
		_book_button: ["ui.hud.book", ""], _business_button: ["ui.hud.business", ""],
		_photo_button: ["ui.hud.photo", "#P"], _build_button: ["ui.hud.build", "build_mode"],
		_menu_button: ["ui.hud.menu", "pause_menu"]}
	_refresh_tooltips()


## Hidden in build mode, where the build menu takes the left edge.
func set_sidebar_visible(shown: bool) -> void:
	_folder_button.get_parent().visible = shown


## Icon buttons: a dark rounded tile, orange when pressed, a tooltip with the name.
func _style_sidebar() -> void:
	for button: Button in _tooltips:
		button.text = ""
		button.custom_minimum_size = Vector2(56, 56)
		button.add_theme_constant_override("icon_max_width", 32)
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = {"hover": SIDEBAR_HOVER, "pressed": SIDEBAR_PRESSED}.get(state, SIDEBAR_BG)
			if state == "focus":
				style.draw_center = false
			style.set_corner_radius_all(10)
			style.set_content_margin_all(10)
			style.border_color = Color(0.95, 0.75, 0.45, 0.35)
			style.set_border_width_all(1)
			button.add_theme_stylebox_override(state, style)


func _refresh_tooltips() -> void:
	for button: Button in _tooltips:
		var entry: Array = _tooltips[button]
		var text: String = tr(str(entry[0]))
		if button == _business_button and _business_pulse != null:
			text = tr("ui.hud.business_ready")
		var key: String = str(entry[1])
		if key.begins_with("#"):
			text += "  [%s]" % key.substr(1)
		elif not key.is_empty():
			text += "  [%s]" % InputHints.key_name(StringName(key))
		button.tooltip_text = text


## Shows the album button once Scrappy has taken his first photo.
func set_album_visible(shown: bool) -> void:
	if _album_button != null:
		_album_button.visible = shown


func is_album_visible() -> bool:
	return _album_button != null and _album_button.visible


## Shows "Walt's folder" once the first of his papers is found.
func set_folder_visible(shown: bool) -> void:
	_folder_button.visible = shown


## Lights up the business button while the next level can be registered.
func set_business_ready(ready: bool) -> void:
	if _business_pulse != null:
		_business_pulse.kill()
		_business_pulse = null
	_business_button.modulate = Color.WHITE
	if ready:
		_business_pulse = create_tween().set_loops()
		_business_pulse.tween_property(_business_button, "modulate", Color(1.6, 1.2, 0.6), 0.6)
		_business_pulse.tween_property(_business_button, "modulate", Color.WHITE, 0.6)
	_refresh_tooltips()


## Connects the display sources.
func setup(wallet: Wallet, inventory: CarryInventory, upgrades: UpgradeProgress) -> void:
	_wallet = wallet
	_inventory = inventory
	_upgrades = upgrades
	_upgrades.upgrade_purchased.connect(func(_definition: UpgradeDefinition) -> void: _refresh_inventory())
	_wallet.balance_changed.connect(_on_balance_changed)
	_inventory.changed.connect(_refresh_inventory)
	_displayed_credits = _wallet.get_balance()
	_credits_value.text = _format_credits(_displayed_credits)
	_refresh_inventory()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_tooltips()
		if _inventory != null:
			_refresh_inventory()


func _on_balance_changed(balance: int, delta: int, _reason_key: String) -> void:
	_credits_delta.text = ("+%d" % delta) if delta > 0 else str(delta)
	_credits_delta.add_theme_color_override("font_color",
		Color(0.7, 0.9, 0.5) if delta > 0 else Color(1.0, 0.62, 0.45))
	if _delta_tween != null:
		_delta_tween.kill()
	_credits_delta.modulate.a = 1.0
	_delta_tween = create_tween()
	_delta_tween.tween_interval(1.4)
	_delta_tween.tween_property(_credits_delta, "modulate:a", 0.0, 0.6)
	if _count_tween != null:
		_count_tween.kill()
	_count_tween = create_tween()
	_count_tween.tween_method(_set_displayed_credits, _displayed_credits, balance, 0.6)


## Centre of the credits display in this control's space: coins fly there.
func get_credits_anchor() -> Vector2:
	return _credits_value.get_global_rect().get_center() - get_global_rect().position


func _set_displayed_credits(value: int) -> void:
	_displayed_credits = value
	_credits_value.text = _format_credits(value)


func _refresh_inventory() -> void:
	var used: int = _inventory.get_used_slots()
	var capacity: int = _inventory.get_capacity()
	_carry_value.text = tr("ui.hud.carry_value").format({"used": used, "capacity": capacity})
	for child: Node in _carry_slots.get_children():
		child.queue_free()
	for index: int in capacity:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 16)
		pip.color = Color(0.878, 0.663, 0.231) if index < used else Color(0.949, 0.902, 0.812, 0.18)
		_carry_slots.add_child(pip)
	for child: Node in _carry_list.get_children():
		child.queue_free()
	for group: Dictionary in _inventory.get_grouped():
		var definition: ItemDefinition = group["definition"]
		var line := Label.new()
		line.add_theme_font_size_override("font_size", 17)
		line.text = tr("ui.hud.carry_line").format({"name": tr(definition.name_key), "count": group["count"],
			"value": MarketPrices.price_of(definition) * int(group["count"])})
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_carry_list.add_child(line)
	_drop_hint.text = tr("ui.hud.drop_hint").format({"key": InputHints.key_name(&"drop_item")})
	_drop_hint.visible = not _inventory.is_empty()
	var tools: PackedStringArray = []
	for definition: UpgradeDefinition in _upgrades.get_catalog().upgrades:
		if not definition.grants_tool.is_empty() and _upgrades.is_owned(definition.id):
			tools.append(tr(UpgradeProgress.tool_name_key(definition.grants_tool)))
	_equipment.text = tr("ui.hud.equipment").format({"tools": ", ".join(tools)})
	_equipment.visible = not tools.is_empty()


func _format_credits(value: int) -> String:
	return tr("ui.hud.credits_value").format({"credits": _group_digits(value)})


## Locale-neutral digit grouping with a thin space.
func _group_digits(value: int) -> String:
	var text: String = str(absi(value))
	var grouped: String = ""
	while text.length() > 3:
		grouped = " " + text.substr(text.length() - 3) + grouped
		text = text.substr(0, text.length() - 3)
	return ("-" if value < 0 else "") + text + grouped
