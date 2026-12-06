extends TestSuite
## Key list (Phase 6, T6; docs/settings-and-saves.md): changing, swapping,
## refusing and resetting keys, what the settings file may hold, and the
## overall volume.

var _session: Node


func before_each() -> void:
	_session = tree.root.get_node("GameSession")
	_session.set_setting(_session.SETTING_BINDINGS, {})


func after_each() -> void:
	_session.set_setting(_session.SETTING_BINDINGS, {})
	_session.set_setting(_session.SETTING_MASTER_VOLUME, 1.0)
	KeyBindings.apply({})


func _key(keycode: Key, shift: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.shift_pressed = shift
	event.pressed = true
	return event


func test_project_keys_and_letter_shortcuts() -> void:
	check_eq(KeyBindings.get_key("interact"), KEY_E, "interact on E")
	check_eq(KeyBindings.get_key("inspect_target"), KEY_R, "inspect on R")
	check_eq(KeyBindings.get_key("build_rotate"), KEY_R, "turning shares R")
	check_eq(KeyBindings.move_label(), "WASD", "walking keys for hints")
	# Undo and redo go by the printed letter, so Ctrl+Z undoes on a German keyboard too.
	var undo := InputEventKey.new()
	undo.keycode = KEY_Z
	undo.ctrl_pressed = true
	undo.pressed = true
	check(undo.is_action_pressed(&"build_undo"), "Ctrl+Z (letter) undoes")
	var redo := InputEventKey.new()
	redo.keycode = KEY_Y
	redo.ctrl_pressed = true
	redo.pressed = true
	check(redo.is_action_pressed(&"build_redo") and not redo.is_action_pressed(&"build_undo"), "Ctrl+Y (letter) redoes")


func test_change_swap_refuse_and_reset() -> void:
	var bindings: Dictionary = KeyBindings.assign({}, "interact", KEY_G)
	check_eq(bindings, {"interact": KEY_G}, "free key taken")
	KeyBindings.apply(bindings)
	check_eq(KeyBindings.get_key("interact"), KEY_G, "interact moved to G")
	check_eq(InputHints.key_name(&"interact"), "G", "hints follow at once")
	check(_key(KEY_G).is_action_pressed(&"interact") and not _key(KEY_E).is_action_pressed(&"interact"),
		"G interacts, E no longer")
	check_eq(KeyBindings.get_holder("interact", KEY_Q), "drop_item", "Q belongs to dropping")
	bindings = KeyBindings.assign(bindings, "interact", KEY_Q)
	check_eq(bindings, {"interact": KEY_Q, "drop_item": KEY_G}, "keys swapped")
	check_eq(KeyBindings.get_holder("interact", KEY_N), "reserved", "N stays with the notes")
	check_eq(KeyBindings.get_holder("interact", KEY_C), "reserved", "C stays with the catalogue")
	check_eq(KeyBindings.get_holder("interact", KEY_UP), "reserved", "arrow keys stay for walking")
	check_eq(KeyBindings.get_holder("interact", KEY_ESCAPE), "reserved", "Esc stays with the menu")
	check_eq(KeyBindings.assign(bindings, "interact", KEY_N), bindings, "reserved key changes nothing")
	# Inspect and turning move together, Shift for turning back included.
	KeyBindings.apply({"inspect_target": KEY_T})
	check_eq(KeyBindings.get_key("build_rotate"), KEY_T, "turning follows inspect")
	check(_key(KEY_T, true).is_action_pressed(&"build_rotate"), "Shift+T turns back")
	check(not _key(KEY_R).is_action_pressed(&"build_rotate"), "R is free again")
	# Walking keys keep the arrows.
	KeyBindings.apply({"move_up": KEY_I})
	check_eq(KeyBindings.move_label(), "IASD", "hint shows the new key")
	check(_key(KEY_UP).is_action_pressed(&"move_up"), "arrow still walks up")
	KeyBindings.apply({})
	check_eq(KeyBindings.get_key("interact"), KEY_E, "project keys back")
	check_eq(KeyBindings.get_key("build_rotate"), KEY_R, "turning back on R")


func test_settings_file_values_are_checked() -> void:
	check_eq(KeyBindings.sanitize("nonsense"), {}, "not a dictionary")
	check_eq(KeyBindings.sanitize({"interact": KEY_E}), {}, "the project key is no change")
	check_eq(KeyBindings.sanitize({"interact": float(KEY_G), "jump": KEY_J}), {"interact": KEY_G},
		"known actions only, numbers from JSON")
	check_eq(KeyBindings.sanitize({"interact": KEY_ESCAPE}), {}, "reserved key dropped")
	check_eq(KeyBindings.sanitize({"interact": KEY_C}), {}, "build tool key dropped")
	check_eq(KeyBindings.sanitize({"interact": KEY_Q}), {}, "clash with unchanged dropping dropped")
	check_eq(KeyBindings.sanitize({"interact": KEY_Q, "drop_item": KEY_E}), {"interact": KEY_Q, "drop_item": KEY_E},
		"a swap is kept")
	check_eq(KeyBindings.sanitize({"interact": KEY_G, "drop_item": KEY_G}), {"interact": KEY_G}, "each key once")


func test_session_keeps_keys_and_overall_volume() -> void:
	check(_session.set_setting(_session.SETTING_BINDINGS, {"interact": KEY_G}), "key accepted")
	check_eq(KeyBindings.get_key("interact"), KEY_G, "applied at once")
	check(not _session.set_setting(_session.SETTING_BINDINGS, {"interact": KEY_N}), "reserved key rejected")
	var stored: Dictionary = tree.root.get_node("SaveService").load_settings()
	var keys: Variant = stored.get("bindings", {})
	check(typeof(keys) == TYPE_DICTIONARY and int(keys.get("interact", 0)) == KEY_G, "kept in the settings file")
	check(_session.set_setting(_session.SETTING_MASTER_VOLUME, 0.5), "overall volume accepted")
	var bus: int = AudioServer.get_bus_index(&"Master")
	check_near(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.5, 0.01, "master bus turned down")
	check(not _session.set_setting(_session.SETTING_MASTER_VOLUME, 2.0), "out of range rejected")


func test_key_panel_listens_and_reports() -> void:
	var panel := KeyBindingsPanel.new()
	tree.root.add_child(panel)
	var reported: Array = []
	panel.bindings_changed.connect(func(bindings: Dictionary) -> void:
		reported.append(bindings)
		KeyBindings.apply(bindings))
	panel.open({})
	check(panel.visible, "list open")
	panel.listen("interact")
	check(panel.is_listening(), "waits for a key")
	check(not panel.press_key(KEY_N), "reserved key refused")
	check(panel.is_listening(), "still waiting after a refusal")
	check(panel.press_key(KEY_G), "free key taken")
	check(not reported.is_empty() and reported.back() == {"interact": KEY_G}, "change reported")
	var button: Button = panel.get_node("Root/Center/Sheet/Rows/Keys/Key_interact")
	check_eq(button.text, "G", "button shows the key")
	panel.listen("drop_item")
	panel.press_key(KEY_G)
	check(reported.back() == {"interact": KEY_Q, "drop_item": KEY_G}, "swap reported")
	panel.listen("interact")
	check(not panel.press_key(KEY_ESCAPE) and not panel.is_listening(), "Esc stops waiting")
	panel._reset()
	check(reported.back() == {}, "project keys reported")
	check_eq(button.text, "E", "button back on E")
	panel.close()
	check(not panel.visible, "list closed")
	panel.queue_free()
