class_name ScrappyCharger
extends Node3D
## Scrappy's charging station (docs/scrappy-life.md): when his battery runs
## low he drives onto the pad by himself. Purely comfort - without it he only
## recharges slowly while the player stands still.

## Lamp that glows while he charges (optional).
@export var lamp: OmniLight3D


func get_pad_position() -> Vector3:
	return global_position


func set_charging(charging: bool) -> void:
	if lamp != null:
		lamp.visible = charging
