extends Control
## Rebuilding Scrappy at the workbench (docs/scrappy-modules.md): one row per
## slot with the parts he has found for it. Only fitting parts are offered;
## the change shows on Scrappy right away. Built in code, paper look like the
## intake sheet.

signal closed
## {"success", "message_key", "message_args"} for the toast.
signal action_result(result: Dictionary)

const INK := Color(0.24, 0.18, 0.14, 1.0)
const SOFT := Color(0.24, 0.18, 0.14, 0.7)
const ACCENT := Color(0.6, 0.29, 0.13, 1.0)

var _scrappy: Node
var _pickers: Dictionary = {}
var _detail: Label
var _sheet: PanelContainer
var _close_button: Button
var _focus_slot: String = "drive"
## Eigeninitiative (docs/scrappy-life.md): off, little, normal, a lot.
var _initiative: OptionButton


func _ready() -> void:
	hide()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.05, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_sheet = PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.957, 0.91, 0.8)
	paper.border_width_bottom = 5
	paper.border_color = Color(0.8, 0.72, 0.57)
	paper.set_corner_radius_all(4)
	paper.set_content_margin_all(30)
	paper.shadow_color = Color(0, 0, 0, 0.35)
	paper.shadow_size = 10
	paper.shadow_offset = Vector2(4, 8)
	_sheet.add_theme_stylebox_override("panel", paper)
	_sheet.custom_minimum_size = Vector2(640, 0)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	center.add_child(_sheet)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	_sheet.add_child(rows)
	rows.add_child(_label("scrappy.build.kicker", 15, SOFT))
	rows.add_child(_label("scrappy.build.title", 30, ACCENT))
	var intro: Label = _label("scrappy.build.intro", 16, SOFT)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(580, 0)
	rows.add_child(intro)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	rows.add_child(grid)
	for slot: String in ScrappyParts.SLOTS:
		var name_label: Label = _label("scrappy.slot." + slot, 18, INK)
		name_label.custom_minimum_size = Vector2(170, 0)
		grid.add_child(name_label)
		var picker := OptionButton.new()
		picker.name = "Picker_" + slot
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.custom_minimum_size = Vector2(360, 0)
		picker.item_selected.connect(_on_picked.bind(slot))
		picker.focus_entered.connect(func() -> void:
			_focus_slot = slot
			_update_detail())
		grid.add_child(picker)
		_pickers[slot] = picker
	var initiative_label: Label = _label("scrappy.build.initiative", 18, INK)
	grid.add_child(initiative_label)
	_initiative = OptionButton.new()
	_initiative.name = "Initiative"
	_initiative.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for level: int in 4:
		_initiative.add_item("scrappy.initiative.%d" % level)
	_initiative.item_selected.connect(_on_initiative)
	grid.add_child(_initiative)
	_detail = _label("", 16, INK)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(580, 64)
	rows.add_child(_detail)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	rows.add_child(buttons)
	_close_button = Button.new()
	_close_button.text = "ui.panel.close"
	_close_button.custom_minimum_size = Vector2(150, 0)
	_close_button.pressed.connect(close)
	buttons.add_child(_close_button)


func open(scrappy: Node) -> void:
	_scrappy = scrappy
	refresh()
	show()
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(_sheet, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	(_pickers["drive"] as OptionButton).grab_focus()


func get_picker(slot: String) -> OptionButton:
	return _pickers.get(slot) as OptionButton


func refresh() -> void:
	var build: ScrappyBuild = _scrappy.build if _scrappy != null else null
	if build == null:
		return
	for slot: String in ScrappyParts.SLOTS:
		var picker: OptionButton = _pickers[slot]
		picker.clear()
		var current: ScrappyPart = build.get_equipped(slot)
		if not ScrappyParts.REQUIRED.has(slot):
			picker.add_item(tr("scrappy.build.empty"))
			picker.set_item_metadata(0, "")
		for part: ScrappyPart in build.get_options(slot):
			picker.add_item(tr(part.name_key))
			picker.set_item_metadata(picker.item_count - 1, part.id)
		for index: int in picker.item_count:
			if str(picker.get_item_metadata(index)) == (current.id if current != null else ""):
				picker.select(index)
	if _scrappy.life != null:
		_initiative.select(_scrappy.life.initiative)
	_update_detail()


func _on_picked(index: int, slot: String) -> void:
	var picker: OptionButton = _pickers[slot]
	var part_id: String = str(picker.get_item_metadata(index))
	var stored: int = _scrappy.cargo.get_stored_ids().size() if _scrappy.cargo != null else 0
	var result: Dictionary = _scrappy.build.equip(slot, part_id, stored)
	if result["success"]:
		_scrappy.apply_outfit()
	action_result.emit(result)
	_focus_slot = slot
	refresh()


func get_initiative_picker() -> OptionButton:
	return _initiative


func _on_initiative(index: int) -> void:
	if _scrappy == null or _scrappy.life == null:
		return
	_scrappy.life.set_initiative(index)
	action_result.emit(Interactable.make_result(true, "scrappy.initiative.set",
		{"level": tr("scrappy.initiative.%d" % index)}))


func _update_detail() -> void:
	var build: ScrappyBuild = _scrappy.build if _scrappy != null else null
	if build == null:
		return
	var part: ScrappyPart = build.get_equipped(_focus_slot)
	if part == null:
		_detail.text = tr("scrappy.build.slot_empty").format({"slot": tr("scrappy.slot." + _focus_slot)})
		return
	var text: String = tr(part.name_key) + " – " + tr(part.description_key)
	var effect: String = effect_line(part)
	if not effect.is_empty():
		text += "\n" + effect
	_detail.text = text


## What a part does, in one line ("" for looks only).
static func effect_line(part: ScrappyPart) -> String:
	var parts: PackedStringArray = []
	if part.slot == ScrappyPart.SLOT_DRIVE and not is_equal_approx(part.speed_factor, 1.0):
		parts.append(TranslationServer.translate("scrappy.effect.speed").format(
			{"percent": "%+d" % roundi((part.speed_factor - 1.0) * 100.0)}))
	if part.cargo > 0:
		parts.append(TranslationServer.translate("scrappy.effect.cargo").format({"count": part.cargo}))
	if part.finder_radius > 0.0:
		parts.append(TranslationServer.translate("scrappy.effect.finder").format(
			{"m": NumberFormat.decimal(part.finder_radius, 0)}))
	if part.magnet:
		parts.append(TranslationServer.translate("scrappy.effect.magnet"))
	if part.slot == ScrappyPart.SLOT_BODY and not is_equal_approx(part.speed_factor, 1.0):
		parts.append(TranslationServer.translate("scrappy.effect.speed").format(
			{"percent": "%+d" % roundi((part.speed_factor - 1.0) * 100.0)}))
	if part.slot == ScrappyPart.SLOT_DRIVE and not part.terrain.is_empty():
		parts.append(TranslationServer.translate("scrappy.effect.terrain." + part.terrain))
	if part.assist:
		parts.append(TranslationServer.translate("scrappy.effect.assist"))
	if part.dig:
		parts.append(TranslationServer.translate("scrappy.effect.dig"))
	if part.mail:
		parts.append(TranslationServer.translate("scrappy.effect.mail"))
	if part.energy_use > 0.0:
		parts.append(TranslationServer.translate("scrappy.effect.energy"))
	if part.slot == ScrappyPart.SLOT_PAINT and part.tint != Color.WHITE:
		parts.append(TranslationServer.translate("scrappy.effect.tint"))
	if parts.is_empty():
		return TranslationServer.translate("scrappy.effect.looks")
	return " · ".join(parts)


func close() -> void:
	if not visible:
		return
	hide()
	_scrappy = null
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close()


func _label(key: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = key
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
