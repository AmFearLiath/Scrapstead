class_name LightBeam
extends MeshInstance3D
## The visible cone of a spot light at night (docs/graphics.md). Add it as a
## child of a SpotLight3D: it builds a cone along the light, reaching
## `length` metres (or the spot range), and fades in with the night of the
## scene's DayLighting. Without a DayLighting (main menu) it stays dark.

const MATERIAL := "res://assets/materials/light_beam.tres"

## Length of the visible cone; 0 = the light's range.
@export var length: float = 0.0
## Share of the spot angle the bright core of the cone covers.
@export var core: float = 0.7

var _light: SpotLight3D
var _day_lighting: DayLighting


func _ready() -> void:
	_light = get_parent() as SpotLight3D
	if _light == null:
		return
	var reach: float = length if length > 0.0 else _light.spot_range
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = reach * tan(deg_to_rad(_light.spot_angle * core))
	cone.height = reach
	cone.radial_segments = 20
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	mesh = cone
	material_override = load(MATERIAL)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -reach * 0.5))
	set_instance_shader_parameter("beam_length", reach)
	set_instance_shader_parameter("intensity", 0.0)


func _process(_delta: float) -> void:
	if _light == null:
		return
	if _day_lighting == null or not is_instance_valid(_day_lighting):
		_day_lighting = get_tree().get_first_node_in_group(DayLighting.GROUP) as DayLighting
	var night: float = _day_lighting.get_night() if _day_lighting != null else 0.0
	visible = _light.is_visible_in_tree() and night > 0.01
	if visible:
		set_instance_shader_parameter("intensity", smoothstep(0.2, 0.9, night))
