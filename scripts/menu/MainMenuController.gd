extends Node
## Controller of the main menu scene. Queries the continue state through
## GameSession, handles menu actions and keeps only local menu state
## (docs/p0-implementation-readiness.md, section 3.2).

@onready var _ui: CanvasLayer = $MenuUI

var _busy: bool = false


func _ready() -> void:
	_ui.new_game_requested.connect(_on_new_game_requested)
	_ui.continue_requested.connect(_on_continue_requested)
	_ui.quit_requested.connect(_on_quit_requested)
	_ui.setting_changed.connect(_on_setting_changed)
	_ui.slots_requested.connect(func() -> void: _ui.open_slots(GameSession.list_save_slots(), "load"))
	_ui.slot_load_requested.connect(_on_slot_load_requested)
	_ui.slot_new_requested.connect(_start_new_game)
	_ui.slot_delete_requested.connect(_on_slot_delete_requested)
	GameSession.session_error.connect(_on_session_error)
	_show_settings()
	_refresh_continue_state()


func _refresh_continue_state() -> void:
	# The button state only mirrors the check; continue_game() validates again.
	_ui.set_continue_available(GameSession.has_valid_save())


## With no game anywhere the new one starts in the first place at once;
## otherwise the player picks a place (Phase 6, T6).
func _on_new_game_requested() -> void:
	if _busy:
		return
	var slots: Array[Dictionary] = GameSession.list_save_slots()
	for info: Dictionary in slots:
		if info["state"] != "empty":
			_ui.open_slots(slots, "new")
			return
	_start_new_game(0)


func _start_new_game(slot: int) -> void:
	if _busy:
		return
	_busy = true
	await _ui.fade_out()
	if not GameSession.start_new_game(slot):
		_recover_from_failed_start()


func _on_slot_load_requested(slot: int) -> void:
	if _busy:
		return
	_busy = true
	await _ui.fade_out()
	if not GameSession.continue_game(slot):
		_recover_from_failed_start()


func _on_slot_delete_requested(slot: int) -> void:
	if _busy:
		return
	GameSession.delete_save_slot(slot)
	_ui.show_slots(GameSession.list_save_slots())
	_ui.show_status(tr("ui.slots.deleted").format({"name": _ui.get_slots_panel().slot_name(slot)}))
	_refresh_continue_state()


func _on_continue_requested() -> void:
	if _busy:
		return
	_busy = true
	await _ui.fade_out()
	if not GameSession.continue_game():
		_recover_from_failed_start()


func _recover_from_failed_start() -> void:
	_busy = false
	_ui.fade_in(GameSession.has_valid_save())


func _on_session_error(message_key: String) -> void:
	_ui.show_status(message_key)
	_refresh_continue_state()


func _on_setting_changed(key: String, value: Variant) -> void:
	if not GameSession.set_setting(key, value):
		push_warning("MainMenu: setting %s=%s was rejected." % [key, value])
	_show_settings()


func _on_quit_requested() -> void:
	if _busy:
		return
	get_tree().quit()


func _show_settings() -> void:
	_ui.show_settings(GameSession.get_setting(GameSession.SETTING_LOCALE),
		GameSession.get_setting(GameSession.SETTING_WINDOW_MODE),
		GameSession.get_setting(GameSession.SETTING_MUSIC_VOLUME),
		GameSession.get_setting(GameSession.SETTING_SFX_VOLUME),
		GameSession.get_setting(GameSession.SETTING_GRAPHICS_QUALITY),
		GameSession.get_setting(GameSession.SETTING_MASTER_VOLUME),
		GameSession.get_setting(GameSession.SETTING_BINDINGS))
	GraphicsQuality.apply(self, GameSession.get_setting(GameSession.SETTING_GRAPHICS_QUALITY))
