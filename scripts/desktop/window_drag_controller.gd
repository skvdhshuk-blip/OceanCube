class_name WindowDragController
extends Node
## Moves the borderless window by following the global mouse position.
##
## Uses the manual approach from PROJECT_DESIGN.md 10.3 (store pointer and
## window position, apply the delta) rather than Window.start_drag(): a native
## drag loop on Windows is tied to the left button, but this app drags with the
## middle button. Screen coordinates are used so the drag stays stable while
## the window itself is moving underneath the cursor.

signal drag_started
signal drag_finished

var _window_controller: DesktopWindowController
var _dragging: bool = false
var _grab_mouse := Vector2i.ZERO
var _grab_window := Vector2i.ZERO


func _ready() -> void:
	set_process(false)


func setup(window_controller: DesktopWindowController) -> void:
	_window_controller = window_controller


func is_dragging() -> bool:
	return _dragging


func begin_drag() -> void:
	if _dragging:
		return
	_dragging = true
	_grab_mouse = DisplayServer.mouse_get_position()
	_grab_window = _window_controller.window.position
	set_process(true)
	drag_started.emit()


func end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	set_process(false)
	_window_controller.validate_position()
	_window_controller.commit_state()
	drag_finished.emit()


func _process(_delta: float) -> void:
	var offset := DisplayServer.mouse_get_position() - _grab_mouse
	_window_controller.set_window_position(_grab_window + offset)
	EventBus.activity_reported.emit()


func _notification(what: int) -> void:
	# A lost button-release (focus stolen mid-drag) must never leave us dragging.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _dragging:
		end_drag()
