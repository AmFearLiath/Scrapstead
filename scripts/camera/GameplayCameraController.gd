extends Node3D
## Fixed isometric gameplay camera rig (docs/p0-gameplay-camera-controller.md).
##
## Follows an explicitly assigned anchor with frame-rate independent smoothing
## and offers a bounded, continuous mouse wheel zoom that only changes the
## orthographic size. No free rotation, no obstacle avoidance.
## Photo mode (docs/photo-mode.md) may turn and tilt the view, swap in a lens
## with perspective and widen the zoom; reset_view() brings the fixed view back.

## Yaw of the view in degrees. -45° looks towards the north-east of the plot
## (north = -Z), so the yard extends away from the south entrance.
@export var yaw_degrees: float = -45.0
## Pitch in degrees (negative = looking down).
@export var pitch_degrees: float = -35.0
## Distance of the camera from the focus point along the view axis.
@export var distance: float = 40.0
## Exponential follow smoothing rate.
@export var follow_smoothing: float = 8.0
@export var zoom_default: float = 14.0
@export var zoom_min: float = 9.0
@export var zoom_max: float = 19.0
@export var zoom_step: float = 1.0
@export var zoom_smoothing: float = 10.0

@onready var _camera: Camera3D = $Camera3D
@onready var _camera_target: Node3D = $CameraTarget

var _follow_target: Node3D
var _target_zoom: float
var _warned_missing_target: bool = false
var _focus_saved_target: Node3D
var _focus_saved_zoom: float = 14.0
var _view_yaw: float = -45.0
var _view_pitch: float = -35.0
## Field of view of the photo lens; 0 = the orthographic gameplay view.
var _view_fov: float = 0.0
## Zoom limits of photo mode; Vector2.ZERO = zoom_min..zoom_max.
var _zoom_override := Vector2.ZERO


func _ready() -> void:
	_target_zoom = clampf(zoom_default, zoom_min, zoom_max)
	_camera.size = _target_zoom
	_view_yaw = yaw_degrees
	_view_pitch = pitch_degrees
	_apply_view()


## Assigns the follow anchor and snaps to it immediately, so no visible pan from
## the world origin happens on scene start.
func set_follow_target(target: Node3D) -> void:
	_follow_target = target
	if is_instance_valid(target):
		global_position = target.global_position
		_camera_target.global_position = target.global_position
		reset_physics_interpolation()
		_camera.reset_physics_interpolation()


## Briefly frames another target with a closer zoom (story moments). The
## previous anchor and zoom return with end_focus().
func focus_on(target: Node3D, zoom: float) -> void:
	if _focus_saved_target == null:
		_focus_saved_target = _follow_target
		_focus_saved_zoom = _target_zoom
	_follow_target = target
	_target_zoom = clampf(zoom, zoom_min * 0.6, zoom_max)


func end_focus() -> void:
	if _focus_saved_target == null:
		return
	_follow_target = _focus_saved_target
	_target_zoom = _focus_saved_zoom
	_focus_saved_target = null


func is_focusing() -> bool:
	return _focus_saved_target != null


## The active gameplay camera, used by the PlayerController as movement basis.
func get_camera() -> Camera3D:
	return _camera


## Makes this camera the current one of the viewport.
func activate() -> void:
	_camera.make_current()


## Read-only diagnostics for the debug overlay.
func get_debug_data() -> Dictionary:
	var has_target: bool = is_instance_valid(_follow_target)
	return {
		"has_target": has_target,
		"rig_position": global_position,
		"follow_distance": global_position.distance_to(_follow_target.global_position) if has_target else -1.0,
		"zoom": _camera.size,
		"target_zoom": _target_zoom,
	}


# --- View and zoom (photo mode) -----------------------------------------------------

## Turns and tilts the view (degrees); fov > 0 swaps in a lens with
## perspective, 0 brings the orthographic view back.
func set_view(yaw: float, pitch: float, fov: float = 0.0) -> void:
	_view_yaw = yaw
	_view_pitch = clampf(pitch, -89.0, -5.0)
	_view_fov = clampf(fov, 0.0, 120.0)
	_apply_view()


## Yaw, pitch and field of view (0 = orthographic).
func get_view() -> Vector3:
	return Vector3(_view_yaw, _view_pitch, _view_fov)


func reset_view() -> void:
	set_view(yaw_degrees, pitch_degrees, 0.0)


## Photo mode widens the zoom; Vector2.ZERO restores zoom_min..zoom_max.
func set_zoom_range(limits: Vector2) -> void:
	_zoom_override = limits
	set_target_zoom(_target_zoom)


func get_target_zoom() -> float:
	return _target_zoom


func set_target_zoom(zoom: float) -> void:
	var limits: Vector2 = _zoom_limits()
	_target_zoom = clampf(zoom, limits.x, limits.y)


func _zoom_limits() -> Vector2:
	return _zoom_override if _zoom_override != Vector2.ZERO else Vector2(zoom_min, zoom_max)


## Places the camera for the current view. The perspective lens stands as far
## away as the orthographic view is high, so the yard keeps its size on screen.
func _apply_view() -> void:
	var view_basis := Basis.from_euler(Vector3(deg_to_rad(_view_pitch), deg_to_rad(_view_yaw), 0.0))
	if _view_fov > 0.0:
		var away: float = _camera.size / (2.0 * tan(deg_to_rad(_view_fov) * 0.5))
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = _view_fov
		_camera.transform = Transform3D(view_basis, view_basis.z * away)
		_camera.near = 0.1
		_camera.far = away + 180.0
	else:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.transform = Transform3D(view_basis, view_basis.z * distance)
		_camera.near = 0.5
		_camera.far = distance * 2.5
	_camera.reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_zoom_in"):
		set_target_zoom(_target_zoom - zoom_step)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camera_zoom_out"):
		set_target_zoom(_target_zoom + zoom_step)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Losing focus must not leave a pending zoom animation behind.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(_camera):
		_target_zoom = _camera.size


func _process(delta: float) -> void:
	if absf(_camera.size - _target_zoom) > 0.001:
		_camera.size = lerpf(_camera.size, _target_zoom, 1.0 - exp(-zoom_smoothing * delta))
		if _view_fov > 0.0:
			_apply_view()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_follow_target):
		if _follow_target != null or not _warned_missing_target:
			_follow_target = null
			if OS.is_debug_build() and not _warned_missing_target:
				push_warning("GameplayCamera: no follow target assigned.")
			_warned_missing_target = true
		return
	_camera_target.global_position = _follow_target.global_position
	var target_position: Vector3 = _camera_target.global_position
	if global_position.distance_squared_to(target_position) < 0.000001:
		return
	global_position = global_position.lerp(target_position, 1.0 - exp(-follow_smoothing * delta))
