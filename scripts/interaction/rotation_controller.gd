class_name RotationController
extends Node
## Free 360-degree quaternion rotation of DioramaPivot with inertia.
##
## Rotation is applied about the camera's screen axes (the camera looks down -Z
## without roll), so dragging always feels like grabbing the surface under the
## cursor, regardless of the current orientation. Composing small
## axis-angle quaternions has no gimbal lock.
##
## Angular quantities are Vector2(yaw, pitch) in radians:
##   x = rotation about screen-up   (+X motion moves the front face right)
##   y = rotation about screen-right (+Y motion moves the front face down)

## Radians per pixel at the reference zoom/window scale.
@export var sensitivity: float = 0.006
## Inertia decay rate (1/s). Higher stops sooner.
@export var damping: float = 4.0
## How quickly the release velocity follows the pointer (1/s).
@export var velocity_smoothing: float = 25.0
@export var max_angular_speed: float = 14.0
## Below this angular speed (rad/s) inertia is considered finished.
@export var stop_speed: float = 0.03
@export var reset_duration: float = 0.45
## Default orientation as Euler degrees (pitch about X, yaw about Y, roll about Z).
## A slight tilt shows the top and two sides of the cube.
@export var default_euler_degrees := Vector3(25.0, -35.0, 0.0)

## Pixels per world unit at default window size (600) and camera size (7.5).
const REFERENCE_PIXELS_PER_UNIT := 80.0
const MIN_STEP_SQUARED := 0.0000000001

var _pivot: Node3D
var _camera: Camera3D
var _window: Window

var _orientation := Quaternion.IDENTITY
var _default_orientation := Quaternion.IDENTITY

var _dragging: bool = false
var _pending_motion := Vector2.ZERO
var _angular_velocity := Vector2.ZERO

var _resetting: bool = false
var _reset_elapsed: float = 0.0
var _reset_from := Quaternion.IDENTITY


func _ready() -> void:
	_window = get_window()
	_default_orientation = _compute_default_orientation()


func setup(pivot: Node3D, camera: Camera3D) -> void:
	_pivot = pivot
	_camera = camera
	_default_orientation = _compute_default_orientation()
	set_orientation(_default_orientation)


func get_orientation() -> Quaternion:
	return _orientation


## Sets the orientation immediately (no animation, no persistence).
func set_orientation(orientation: Quaternion) -> void:
	_orientation = orientation.normalized()
	_apply_to_pivot()


## True while the user is dragging, inertia is running or a reset is animating.
func is_active() -> bool:
	return _dragging or _resetting or _angular_velocity != Vector2.ZERO


func halt() -> void:
	_angular_velocity = Vector2.ZERO
	_pending_motion = Vector2.ZERO
	_resetting = false


func begin_drag() -> void:
	halt()
	_dragging = true


## [param pixels] is mouse movement in window pixels.
func add_drag_motion(pixels: Vector2) -> void:
	if _dragging:
		_pending_motion += pixels * _get_angle_per_pixel()


func end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	# Flush motion that arrived after the last frame; keep the filtered velocity for the fling.
	if _angular_velocity.length() < stop_speed:
		_angular_velocity = Vector2.ZERO
		_commit()


## Smoothly returns to the default orientation (shortest path).
func reset_rotation(animated: bool = true) -> void:
	halt()
	_dragging = false
	if not animated:
		set_orientation(_default_orientation)
		_commit()
		return
	_resetting = true
	_reset_elapsed = 0.0
	_reset_from = _orientation


func _process(delta: float) -> void:
	if delta <= 0.0 or _pivot == null:
		return

	if _resetting:
		_step_reset(delta)
		EventBus.activity_reported.emit()
		return

	var step := Vector2.ZERO
	var settled := false
	if _dragging:
		step = _pending_motion
		_pending_motion = Vector2.ZERO
		var follow := 1.0 - exp(-velocity_smoothing * delta)
		_angular_velocity = _angular_velocity.lerp(step / delta, follow)
		_angular_velocity = _angular_velocity.limit_length(max_angular_speed)
	elif _angular_velocity != Vector2.ZERO:
		step = _angular_velocity * delta
		_angular_velocity *= exp(-damping * delta)
		if _angular_velocity.length() < stop_speed:
			_angular_velocity = Vector2.ZERO
			settled = true

	if step.length_squared() > MIN_STEP_SQUARED:
		_apply_step(step)
	if settled:
		_commit() # After the final step, so the saved value is the resting orientation.

	if is_active():
		EventBus.activity_reported.emit()


func _apply_step(step: Vector2) -> void:
	var angle := step.length()
	var axis := Vector3(step.y, step.x, 0.0) / angle
	_orientation = (Quaternion(axis, angle) * _orientation).normalized()
	_apply_to_pivot()


func _step_reset(delta: float) -> void:
	_reset_elapsed += delta
	var t := clampf(_reset_elapsed / maxf(reset_duration, 0.001), 0.0, 1.0)
	_orientation = _reset_from.slerp(_default_orientation, smoothstep(0.0, 1.0, t)).normalized()
	_apply_to_pivot()
	if t >= 1.0:
		_resetting = false
		_orientation = _default_orientation
		_apply_to_pivot()
		_commit()


func _apply_to_pivot() -> void:
	if _pivot != null:
		_pivot.quaternion = _orientation


func _commit() -> void:
	SettingsManager.set_value("view", "rotation", _orientation)


func _compute_default_orientation() -> Quaternion:
	return Quaternion.from_euler(Vector3(
		deg_to_rad(default_euler_degrees.x),
		deg_to_rad(default_euler_degrees.y),
		deg_to_rad(default_euler_degrees.z),
	))


## Radians per pixel. Scaled so the surface follows the cursor the same way at
## any window size or zoom level.
func _get_angle_per_pixel() -> float:
	if _camera == null or _window == null:
		return sensitivity
	var pixels_per_unit := float(_window.get_visible_rect().size.y) / maxf(CameraZoom.get_size(_camera), 0.001)
	return sensitivity * REFERENCE_PIXELS_PER_UNIT / maxf(pixels_per_unit, 1.0)
