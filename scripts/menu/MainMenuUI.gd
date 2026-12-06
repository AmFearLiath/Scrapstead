extends CanvasLayer
## Presentation of the main menu. Forwards button presses as signals and shows
## the state provided by MainMenuController. It checks neither save games nor
## progress itself (docs/p0-implementation-readiness.md, section 3.3).

signal new_game_requested
signal continue_requested
signal quit_requested
signal setting_changed(key: String, value: Variant)
## Save slots (Phase 6, T6; docs/settings-and-saves.md).
signal slots_requested
signal slot_load_requested(slot: int)
signal slot_new_requested(slot: int)
signal slot_delete_requested(slot: int)

const LOCALE_OPTIONS: PackedStringArray = ["de", "en"]
const WINDOW_MODE_OPTIONS: PackedStringArray = ["windowed", "fullscreen"]
const QUALITY_OPTIONS: PackedStringArray = ["low", "medium", "high"]

@onready var _menu_panel: VBoxContainer = %MenuPanel
@onready var _new_game_button: Button = %NewGameButton
@onready var _continue_button: Button = %ContinueButton
@onready var _slots_button: Button = %SlotsButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _settings_panel: PanelContainer = %SettingsPanel
@onready var _language_option: OptionButton = %LanguageOption
@onready var _window_mode_option: OptionButton = %WindowModeOption
@onready var _quality_option: OptionButton = %QualityOption
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _settings_back_button: Button = %SettingsBackButton
@onready var _status_message: Label = %StatusMessage
@onready var _fade: ColorRect = %Fade
## Overall volume and key list (Phase 6, T6; docs/settings-and-saves.md).
var _master_slider: HSlider
var _keys_panel: KeyBindingsPanel
var _slots_panel: SaveSlotsPanel


func _ready() -> void:
	_new_game_button.pressed.connect(func() -> void: new_game_requested.emit())
	_continue_button.pressed.connect(func() -> void: continue_requested.emit())
	_quit_button.pressed.connect(func() -> void: quit_requested.emit())
	_settings_button.pressed.connect(_open_settings)
	_settings_back_button.pressed.connect(_close_settings)
	_language_option.item_selected.connect(
		func(index: int) -> void: setting_changed.emit("locale", LOCALE_OPTIONS[index]))
	_window_mode_option.item_selected.connect(
		func(index: int) -> void: setting_changed.emit("window_mode", WINDOW_MODE_OPTIONS[index]))
	_quality_option.item_selected.connect(
		func(index: int) -> void: setting_changed.emit("graphics_quality", QUALITY_OPTIONS[index]))
	_music_slider.value_changed.connect(func(value: float) -> void: setting_changed.emit("music_volume", value))
	_sfx_slider.value_changed.connect(func(value: float) -> void: setting_changed.emit("sfx_volume", value))
	var shared: Dictionary = KeyBindingsPanel.add_shared_rows(_settings_panel.get_node("Content/Grid") as GridContainer,
		self, 6, func(key: String, value: Variant) -> void: setting_changed.emit(key, value))
	_master_slider = shared["master"]
	_keys_panel = shared["keys_panel"]
	_settings_panel.hide()
	_build_slots_panel()
	_slots_button.pressed.connect(func() -> void: slots_requested.emit())
	_status_message.text = ""
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if _slots_panel.visible and event.is_action_pressed("ui_cancel"):
		_slots_panel.cancel()
		get_viewport().set_input_as_handled()
	elif _settings_panel.visible and event.is_action_pressed("ui_cancel"):
		_close_settings()
		get_viewport().set_input_as_handled()


## Shows the save slots; "new" when choosing a place for a new game.
func open_slots(slots: Array, mode: String = "load") -> void:
	_menu_panel.hide()
	_settings_panel.hide()
	_slots_panel.open(slots, mode)


## Refreshes the open slot list (after deleting).
func show_slots(slots: Array) -> void:
	_slots_panel.show_slots(slots)


func get_slots_panel() -> SaveSlotsPanel:
	return _slots_panel


## Enables or disables "Continue" according to the save check.
func set_continue_available(available: bool) -> void:
	_continue_button.disabled = not available
	_continue_button.tooltip_text = "" if available else "ui.menu.continue_unavailable"
	_focus_default()


## Shows a localized status or error message; an empty key clears it.
func show_status(message_key: String) -> void:
	_status_message.text = message_key


## Reflects the current setting values in the settings panel.
func show_settings(locale: String, window_mode: String, music_volume: float, sfx_volume: float,
		quality: String = "high", master_volume: float = 1.0, bindings: Dictionary = {}) -> void:
	_language_option.select(maxi(0, LOCALE_OPTIONS.find(locale)))
	_window_mode_option.select(maxi(0, WINDOW_MODE_OPTIONS.find(window_mode)))
	_quality_option.select(maxi(0, QUALITY_OPTIONS.find(quality)))
	_music_slider.set_value_no_signal(music_volume)
	_sfx_slider.set_value_no_signal(sfx_volume)
	_master_slider.set_value_no_signal(master_volume)
	_keys_panel.show_bindings(bindings)


## The key list of the settings (tests use it).
func get_keys_panel() -> KeyBindingsPanel:
	return _keys_panel


## Locks the menu and fades to black; awaitable.
func fade_out() -> void:
	_set_buttons_disabled(true)
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.35)
	await tween.finished


## Reverts fade_out after a failed start.
func fade_in(continue_available: bool) -> void:
	_set_buttons_disabled(false)
	set_continue_available(continue_available)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.3)


func _open_settings() -> void:
	_menu_panel.hide()
	_settings_panel.show()
	_language_option.grab_focus()


func _close_settings() -> void:
	_keys_panel.close()
	_settings_panel.hide()
	_menu_panel.show()
	_settings_button.grab_focus()


func _set_buttons_disabled(disabled: bool) -> void:
	for button: Button in [_new_game_button, _continue_button, _slots_button, _settings_button, _quit_button]:
		button.disabled = disabled


func _build_slots_panel() -> void:
	_slots_panel = SaveSlotsPanel.new()
	_slots_panel.position = Vector2(110.0, 300.0)
	_slots_panel.custom_minimum_size = Vector2(780.0, 0.0)
	var root: Control = _settings_panel.get_parent()
	root.add_child(_slots_panel)
	# Below the fade so leaving the menu covers it too.
	root.move_child(_slots_panel, _settings_panel.get_index() + 1)
	_slots_panel.load_requested.connect(func(slot: int) -> void: slot_load_requested.emit(slot))
	_slots_panel.new_requested.connect(func(slot: int) -> void: slot_new_requested.emit(slot))
	_slots_panel.delete_requested.connect(func(slot: int) -> void: slot_delete_requested.emit(slot))
	_slots_panel.closed.connect(_close_slots)


func _close_slots() -> void:
	_menu_panel.show()
	_slots_button.grab_focus()


func _focus_default() -> void:
	if not _settings_panel.visible and not _slots_panel.visible:
		(_new_game_button if _continue_button.disabled else _continue_button).grab_focus()
