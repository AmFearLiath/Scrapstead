class_name YardSign
extends Node3D
## The yard's name sign at the gate (docs/business-levels.md): one model per
## business level, the name drawn on the board as a Label3D.

## Board face per level: [front z, width for the text, font size, text colour].
const LAYOUT: Array = [
	[0.05, 1.5, 46, Color(0.22, 0.14, 0.08)],
	[0.07, 1.9, 52, Color(0.2, 0.13, 0.08)],
	[0.06, 1.9, 60, Color(0.55, 0.24, 0.1)],
	[0.08, 2.3, 64, Color(0.95, 0.75, 0.3)],
	[0.08, 2.8, 68, Color(0.95, 0.75, 0.3)],
	[0.08, 3.1, 70, Color(0.95, 0.75, 0.3)],
]
const BOARD_HEIGHT: float = 1.7

@export var models: Array[PackedScene] = []

var _level: int = -1
var _model: Node3D
@onready var _label: Label3D = $Label


func get_level() -> int:
	return _level


func set_level(level: int, name_key: String) -> void:
	level = clampi(level, 0, maxi(models.size() - 1, 0))
	_label.text = name_key
	var layout: Array = LAYOUT[mini(level, LAYOUT.size() - 1)]
	_label.position = Vector3(0, BOARD_HEIGHT, float(layout[0]))
	_label.width = float(layout[1]) / _label.pixel_size
	_label.font_size = int(layout[2])
	_label.modulate = layout[3]
	_label.line_spacing = -6.0
	if level == _level:
		return
	_level = level
	if _model != null:
		_model.queue_free()
		_model = null
	if level < models.size() and models[level] != null:
		_model = models[level].instantiate() as Node3D
		add_child(_model)
		move_child(_model, 0)
