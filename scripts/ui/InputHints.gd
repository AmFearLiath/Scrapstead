class_name InputHints
extends RefCounted
## Display names of input bindings, read from the Input Map so hints stay
## correct if bindings change.


## Name of the first keyboard key bound to an action, e.g. "E".
static func key_name(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			if key_event.physical_keycode == KEY_NONE:
				return OS.get_keycode_string(key_event.keycode)
			# Physical keys by the letter printed on this keyboard (Z on QWERTZ is Y on QWERTY).
			return KeyBindings.key_label(key_event.physical_keycode)
	return "?"
