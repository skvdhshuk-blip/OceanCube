class_name InteractionController
extends Node
## Central mouse/keyboard state machine (01_PROJECT_IMPLEMENT.md 1.8).
##
## Only one interaction owns the pointer at a time:
##   IDLE -> PENDING_CLICK -> ROTATING            (left press, then > threshold)
##   IDLE -> PENDING_CLICK -> IDLE + clicked      (left press/release, small move)
##   IDLE -> MOVING_WINDOW -> IDLE                (middle press/release)
##   IDLE -> MENU_OPEN -> IDLE                    (right press / menu closed)
##
## Controls: left drag = rotate, double-click = boat panel (reset rotation lives in the right-click menu), middle drag = move window,
## wheel = resize window, Ctrl+wheel = zoom, right click = menu, F3 = debug overlay, F4 = cycle shader debug view,
## F5 / Shift+F5 = step the time-of-day preview.
##
## Only input events that reach the window arrive here, i.e. those inside the
## mouse passthrough polygon. Everything else already belongs to the desktop.

signal clicked(screen_position: Vector2)
signal double_clicked(screen_position: Vector2)
signal context_menu_requested(position: Vector2)
signal debug_toggle_requested
signal shader_debug_cycle_requested
signal water_tuning_requested
## F5 = +1 hour, Shift+F5 = -1 hour of the time-of-day preview (repeats while held).
signal time_step_requested(hours: float)
signal state_changed(new_state: State)

enum State {
	IDLE,
	PENDING_CLICK,
	ROTATING,
	MOVING_WINDOW,
	MENU_OPEN,
}

## Movement (window pixels) before a press becomes a drag instead of a click.
@export var drag_threshold: float = 5.0
## View-size multiplier per Ctrl+wheel notch (< 1 dollies the camera closer). See CameraZoom.
@export var zoom_step_factor: float = 0.92
@export var zoom_min: float = 4.0
@export var zoom_max: float = 9.0

var state: State = State.IDLE

var _rotation: RotationController
var _window_controller: DesktopWindowController
var _window_drag: WindowDragController
var _camera: Camera3D

var _press_position := Vector2.ZERO
var _menu_closed_frame: int = -1


func setup(
	rotation: RotationController,
	window_controller: DesktopWindowController,
	window_drag: WindowDragController,
	camera: Camera3D,
) -> void:
	_rotation = rotation
	_window_controller = window_controller
	_window_drag = window_drag
	_camera = camera


func get_state_name() -> String:
	return State.keys()[state]


## Called by main.gd once the context menu has actually been closed.
func notify_menu_closed() -> void:
	_menu_closed_frame = Engine.get_process_frames()
	if state == State.MENU_OPEN:
		_set_state(State.IDLE)


## Aborts any drag in progress (focus lost, window hidden...).
func cancel_interaction() -> void:
	match state:
		State.ROTATING:
			_rotation.end_drag()
		State.MOVING_WINDOW:
			_window_drag.end_drag()
	if state != State.MENU_OPEN:
		_set_state(State.IDLE)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.MENU_OPEN:
		return
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F3:
			debug_toggle_requested.emit()
		elif key_event.pressed and not key_event.echo and key_event.keycode == KEY_F4:
			shader_debug_cycle_requested.emit()
		elif key_event.pressed and not key_event.echo and key_event.keycode == KEY_F6:
			water_tuning_requested.emit()
		elif key_event.pressed and key_event.keycode == KEY_F5:
			time_step_requested.emit(-1.0 if key_event.shift_pressed else 1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_interaction()


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_handle_left_button(event)
		MOUSE_BUTTON_MIDDLE:
			_handle_middle_button(event)
		MOUSE_BUTTON_RIGHT:
			if event.pressed and state == State.IDLE:
				_set_state(State.MENU_OPEN)
				context_menu_requested.emit(event.position)
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				_handle_wheel(1.0, event)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_handle_wheel(-1.0, event)


func _handle_left_button(event: InputEventMouseButton) -> void:
	if event.pressed:
		# The click that closed the menu must not also start a rotation.
		if Engine.get_process_frames() == _menu_closed_frame or state != State.IDLE:
			return
		EventBus.activity_reported.emit()
		if event.double_click:
			double_clicked.emit(event.position)
			return
		_rotation.halt()
		_press_position = event.position
		_set_state(State.PENDING_CLICK)
		return

	match state:
		State.ROTATING:
			_rotation.end_drag()
			_set_state(State.IDLE)
		State.PENDING_CLICK:
			clicked.emit(event.position)
			_set_state(State.IDLE)


func _handle_middle_button(event: InputEventMouseButton) -> void:
	if event.pressed:
		if state == State.IDLE:
			EventBus.activity_reported.emit()
			_window_drag.begin_drag()
			_set_state(State.MOVING_WINDOW)
	elif state == State.MOVING_WINDOW:
		_window_drag.end_drag()
		_set_state(State.IDLE)


func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	match state:
		State.PENDING_CLICK:
			var offset := event.position - _press_position
			if offset.length() >= drag_threshold:
				_set_state(State.ROTATING)
				_rotation.begin_drag()
				# Include the movement spent crossing the threshold so the cube does not jump.
				_rotation.add_drag_motion(offset)
		State.ROTATING:
			_rotation.add_drag_motion(event.relative)


func _handle_wheel(direction: float, event: InputEventMouseButton) -> void:
	if state != State.IDLE:
		return
	var amount := direction * (event.factor if event.factor > 0.0 else 1.0)
	EventBus.activity_reported.emit()
	if event.ctrl_pressed:
		_zoom(amount)
	else:
		_window_controller.request_resize_steps(amount)


func _zoom(amount: float) -> void:
	CameraZoom.set_size(_camera, clampf(CameraZoom.get_size(_camera) * pow(zoom_step_factor, amount), zoom_min, zoom_max))
	SettingsManager.set_value("view", "zoom", CameraZoom.get_size(_camera))


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(new_state)
