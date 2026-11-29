extends Control
## The offer at the scale (docs/scrap-intake.md): who sells what, what it is
## worth sold directly and pressed, the price - and buy, haggle or decline.

signal closed
## {"success", "message_key", "message_args"} for the toast.
signal action_result(result: Dictionary)

const INK := Color(0.24, 0.18, 0.14, 1.0)
const ACCENT := Color(0.6, 0.29, 0.13, 1.0)
const GOOD := Color(0.29, 0.45, 0.2, 1.0)

var _intake: ScrapIntake

@onready var _seller: Label = %Seller
@onready var _note: Label = %Note
@onready var _lines: VBoxContainer = %Lines
@onready var _values: Label = %Values
@onready var _price: Label = %Price
@onready var _waiting: Label = %Waiting
@onready var _buy_button: Button = %BuyButton
@onready var _haggle_button: Button = %HaggleButton
@onready var _decline_button: Button = %DeclineButton
@onready var _close_button: Button = %CloseButton
@onready var _sheet: Control = $Sheet


func _ready() -> void:
	hide()
	_close_button.pressed.connect(close)
	_buy_button.pressed.connect(_on_buy)
	_haggle_button.pressed.connect(_on_haggle)
	_decline_button.pressed.connect(_on_decline)


func open(intake: ScrapIntake) -> void:
	_intake = intake
	refresh()
	show()
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.rotation = 0.012
	_sheet.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(_sheet, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	_buy_button.grab_focus()


func refresh() -> void:
	if _intake == null or not _intake.has_offer():
		close()
		return
	var offer: Dictionary = _intake.get_offer()
	_seller.text = tr(str(offer["name"]))
	_note.text = "„%s“" % tr(str(offer["note"])) if TranslationServer.get_locale().begins_with("de") \
		else "\"%s\"" % tr(str(offer["note"]))
	for child: Node in _lines.get_children():
		child.queue_free()
	for line: Dictionary in _intake.get_offer_lines():
		var definition: ItemDefinition = line["item"]
		var label := Label.new()
		label.name = "Line"
		label.text = tr("ui.intake.line").format({"count": line["count"], "name": tr(definition.name_key),
			"value": definition.sell_value * int(line["count"])})
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", INK)
		_lines.add_child(label)
	var price: int = int(offer["price"])
	_values.text = tr("ui.intake.values").format({"direct": _intake.get_direct_value(),
		"pressed": _intake.get_pressed_value()})
	_price.text = tr("ui.intake.price").format({"price": price})
	_price.add_theme_color_override("font_color", GOOD if price < _intake.get_direct_value() else ACCENT)
	_waiting.text = tr("ui.intake.waiting").format({"minutes": maxi(int(ceil(float(offer["remaining"]) / 60.0)), 1)})
	_buy_button.text = tr("ui.intake.buy").format({"price": price})
	_haggle_button.disabled = bool(offer["haggled"])
	_haggle_button.text = tr("ui.intake.haggled") if bool(offer["haggled"]) else tr("ui.intake.haggle")


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _process(_delta: float) -> void:
	if visible and (_intake == null or not _intake.has_offer()):
		close()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close()


func _on_buy() -> void:
	var result: Dictionary = _intake.accept()
	action_result.emit(result)
	if result["success"]:
		close()


func _on_haggle() -> void:
	action_result.emit(_intake.haggle())
	refresh()


func _on_decline() -> void:
	_intake.decline()
	action_result.emit(Interactable.make_result(true, "ui.intake.declined"))
	close()
