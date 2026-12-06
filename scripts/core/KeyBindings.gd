class_name KeyBindings
extends RefCounted
## Keys the player can change (Phase 6, T6; docs/settings-and-saves.md).
##
## A change moves the action's first keyboard key and its Shift variant
## (R and Shift+R for turning move together); further keys such as the arrow
## keys stay. "Inspect" and "turn while building" share one key by design and
## change together. The settings file keeps {action: physical keycode} for the
## changed actions, GameSession applies them at start. Hints read the Input
## Map, so they follow at once.

## Rebindable actions in the order of the key list.
const ACTIONS: PackedStringArray = ["move_up", "move_left", "move_down", "move_right", "interact",
	"inspect_target", "drop_item", "build_mode"]
## Actions that always carry the key of a listed action.
const FOLLOWERS: Dictionary = {"inspect_target": ["build_rotate"]}
## Keys the game reads directly or that only modify others: menu, notes (N),
## photo mode (P), paint tool (F), developer tools (F12), Shift/Ctrl/Alt.
const RESERVED: Array[int] = [KEY_ESCAPE, KEY_N, KEY_P, KEY_F, KEY_F12, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META,
	KEY_CAPSLOCK]
## Shortcuts that go by the printed letter: Ctrl+Z is the key labelled Z on
## every keyboard (the project stores them by position, which puts undo on
## the Y key of a German keyboard).
const LETTER_SHORTCUTS: PackedStringArray = ["build_undo", "build_redo"]
const MOVE_ACTIONS: PackedStringArray = ["move_up", "move_left", "move_down", "move_right"]

## Action -> physical keycode as the project defines it (taken before any change).
static var _defaults: Dictionary = {}


## Remembers the project's own keys and lets the letter shortcuts follow the
## keyboard layout; later calls change nothing.
static func prepare() -> void:
	if not _defaults.is_empty():
		return
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			_defaults[action] = get_key(action)
	for action: String in LETTER_SHORTCUTS:
		if not InputMap.has_action(action):
			continue
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		InputMap.action_erase_events(action)
		for event: InputEvent in events:
			var key := event as InputEventKey
			var kept: InputEvent = event
			if key != null and key.keycode == KEY_NONE and key.physical_keycode != KEY_NONE:
				var letter := key.duplicate() as InputEventKey
				letter.keycode = key.physical_keycode
				letter.physical_keycode = KEY_NONE
				kept = letter
			InputMap.action_add_event(action, kept)


static func get_default(action: String) -> int:
	prepare()
	return int(_defaults.get(action, KEY_NONE))


## Physical keycode of the action's first keyboard key (KEY_NONE if it has none).
static func get_key(action: String) -> int:
	if not InputMap.has_action(action):
		return KEY_NONE
	for event: InputEvent in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key != null:
			return _code(key)
	return KEY_NONE


## Name of a key as printed on this keyboard, e.g. "E", "Z" or "Space".
static func key_label(keycode: int) -> String:
	if keycode == KEY_NONE:
		return "?"
	var label: int = keycode
	if DisplayServer.get_name() != "headless":
		var printed: int = DisplayServer.keyboard_get_label_from_physical(keycode as Key)
		if printed != KEY_NONE:
			label = printed
	return OS.get_keycode_string(label as Key)


## The walking keys for hints: "WASD", or "I/J/K/L" style once a name is longer.
static func move_label() -> String:
	var names: PackedStringArray = []
	for action: String in MOVE_ACTIONS:
		names.append(key_label(get_key(action)))
	for key_name: String in names:
		if key_name.length() > 1:
			return "/".join(names)
	return "".join(names)


## Only known actions with usable keys, every key once in the whole list
## (unchanged actions keep theirs); anything else is dropped.
static func sanitize(raw: Variant) -> Dictionary:
	var result: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return result
	for action: String in ACTIONS:
		if not raw.has(action) or typeof(raw[action]) not in [TYPE_INT, TYPE_FLOAT]:
			continue
		var keycode: int = int(raw[action])
		if keycode > 0 and keycode != get_default(action) and not is_blocked(keycode):
			result[action] = keycode
	# A change that lands on a key another action still uses is dropped.
	var clean: bool = false
	while not clean:
		clean = true
		var owners: Dictionary = {}
		for action: String in ACTIONS:
			var keycode: int = int(result.get(action, get_default(action)))
			if owners.has(keycode):
				var culprit: String = action if result.has(action) else str(owners[keycode])
				if result.has(culprit):
					result.erase(culprit)
					clean = false
					break
			owners[keycode] = action
	return result


## Puts the given keys (or the project's own) on the actions.
static func apply(bindings: Dictionary) -> void:
	prepare()
	for action: String in ACTIONS:
		if not InputMap.has_action(action):
			continue
		var keycode: int = int(bindings.get(action, get_default(action)))
		if keycode == KEY_NONE:
			continue
		for target: String in _group(action):
			if InputMap.has_action(target) and get_key(target) != keycode:
				_set_first_key(target, keycode)


## True for keys the game needs elsewhere: the reserved keys, those of
## actions outside the list (build tools, debug keys) and further keys of
## listed actions (the arrow keys). First keys of listed actions are free to swap.
static func is_blocked(keycode: int) -> bool:
	if RESERVED.has(keycode):
		return true
	for other: StringName in InputMap.get_actions():
		var other_name: String = str(other)
		if other_name.begins_with("ui_") or not _uses(other_name, keycode):
			continue
		var leader: String = _leader(other_name)
		if ACTIONS.has(leader) and get_key(leader) == keycode:
			continue
		return true
	return false


## Who holds a key besides `action`: "" when free, another listed action
## (the two swap) or "reserved" when the game needs it elsewhere.
static func get_holder(action: String, keycode: int) -> String:
	if RESERVED.has(keycode):
		return "reserved"
	var own: PackedStringArray = _group(action)
	for other: StringName in InputMap.get_actions():
		var other_name: String = str(other)
		if own.has(other_name) or other_name.begins_with("ui_") or not _uses(other_name, keycode):
			continue
		var leader: String = _leader(other_name)
		# Only the first key of a listed action can swap; anything else stays put.
		if ACTIONS.has(leader) and leader != action and get_key(leader) == keycode:
			return leader
		return "reserved"
	return ""


## New bindings with `keycode` on `action`; a listed holder gets the old key.
## Unchanged bindings come back when the key is reserved.
static func assign(bindings: Dictionary, action: String, keycode: int) -> Dictionary:
	var result: Dictionary = bindings.duplicate()
	if not ACTIONS.has(action):
		return result
	var holder: String = get_holder(action, keycode)
	if holder == "reserved":
		return result
	var old_key: int = get_key(action)
	result[action] = keycode
	if not holder.is_empty():
		result[holder] = old_key
	var changed: Dictionary = {}
	for name: Variant in result:
		if int(result[name]) != get_default(str(name)):
			changed[str(name)] = int(result[name])
	return changed


## Whether an action has this key without Ctrl/Alt (those combinations do not clash).
static func _uses(action: String, keycode: int) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key != null and _code(key) == keycode and not (key.ctrl_pressed or key.alt_pressed or key.meta_pressed):
			return true
	return false


static func _group(action: String) -> PackedStringArray:
	var group: PackedStringArray = [action]
	for follower: String in FOLLOWERS.get(action, []):
		group.append(follower)
	return group


## The listed action an action follows (itself if it follows none).
static func _leader(action: String) -> String:
	for leader: String in FOLLOWERS:
		if (FOLLOWERS[leader] as Array).has(action):
			return leader
	return action


static func _code(key: InputEventKey) -> int:
	return int(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)


## Replaces the first key and its variants with other modifiers (Shift+R);
## further keys stay.
static func _set_first_key(action: String, keycode: int) -> void:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	var first: InputEventKey = null
	var placed: bool = false
	for event: InputEvent in events:
		var key := event as InputEventKey
		var replace: bool = false
		if key != null:
			if first == null:
				first = key
				replace = true
			elif _code(key) == _code(first) and key.shift_pressed != first.shift_pressed:
				replace = true
		if replace:
			var changed := InputEventKey.new()
			changed.physical_keycode = keycode as Key
			changed.shift_pressed = key.shift_pressed
			changed.ctrl_pressed = key.ctrl_pressed
			changed.alt_pressed = key.alt_pressed
			InputMap.action_add_event(action, changed)
			placed = true
		else:
			InputMap.action_add_event(action, event)
	if not placed:
		var added := InputEventKey.new()
		added.physical_keycode = keycode as Key
		InputMap.action_add_event(action, added)
