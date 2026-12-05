extends Control
## Unobtrusive feedback ("what happened"): small, half-transparent lines that
## stack up in the lower right corner and fade out on their own. At most a few
## are shown; the oldest makes room for a new one.

const DISPLAY_SECONDS: float = 2.6
## Longer texts (e.g. a neighbor's delivery note) stay readable a little longer.
const SECONDS_PER_CHARACTER: float = 0.045
const MAX_DISPLAY_SECONDS: float = 7.0
const MAX_LINES: int = 4
const FONT_SIZE: int = 15
const BACKGROUND := Color(0.13, 0.1, 0.08, 0.72)
const TEXT_POSITIVE := Color(0.95, 0.91, 0.83)
const TEXT_NEGATIVE := Color(1.0, 0.7, 0.55)

## The last message (tests, screenshots).
@onready var _label: Label = %Message
@onready var _stack: VBoxContainer = $Stack


## How long a message stays fully visible.
static func display_seconds_for(text: String) -> float:
	return clampf(1.2 + text.length() * SECONDS_PER_CHARACTER, DISPLAY_SECONDS, MAX_DISPLAY_SECONDS)


## Shows an already localized message. `positive` colours the text.
func show_message(text: String, positive: bool = true) -> void:
	if text.is_empty():
		return
	_label.text = text
	# The same line twice in a row only refreshes the newest entry.
	var children: Array[Node] = _stack.get_children()
	if not children.is_empty():
		var last: Control = children[children.size() - 1] as Control
		if last.get_meta("text", "") == text and not last.is_queued_for_deletion():
			_fade(last, text)
			return
	while _stack.get_child_count() >= MAX_LINES:
		var oldest: Node = _stack.get_child(0)
		_stack.remove_child(oldest)
		oldest.queue_free()
	var entry := PanelContainer.new()
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.size_flags_horizontal = Control.SIZE_SHRINK_END
	entry.set_meta("text", text)
	var style := StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(6)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 6.0
	entry.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(minf(400.0, 40.0 + text.length() * 7.5), 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", TEXT_POSITIVE if positive else TEXT_NEGATIVE)
	entry.add_child(label)
	_stack.add_child(entry)
	_fade(entry, text)


func _fade(entry: Control, text: String) -> void:
	if entry.has_meta("tween"):
		var old: Tween = entry.get_meta("tween")
		if old != null and old.is_valid():
			old.kill()
	entry.modulate.a = 0.0
	var tween: Tween = entry.create_tween()
	tween.tween_property(entry, "modulate:a", 1.0, 0.15)
	tween.tween_interval(display_seconds_for(text))
	tween.tween_property(entry, "modulate:a", 0.0, 0.5)
	tween.tween_callback(entry.queue_free)
	entry.set_meta("tween", tween)


## Number of lines on screen (tests).
func get_line_count() -> int:
	var count: int = 0
	for child: Node in _stack.get_children():
		if not child.is_queued_for_deletion():
			count += 1
	return count
