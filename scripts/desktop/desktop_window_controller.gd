class_name DesktopWindowController
extends Node
## Owns the native OS window: transparency, borderless, topmost, size, position.
##
## Coordinate space: screen pixels (DisplayServer coordinates, physical pixels).
## This controller knows nothing about the ocean or the 3D scene
## (PROJECT_DESIGN.md architecture rule 5).

signal window_layout_changed
signal always_on_top_changed(enabled: bool)

@export var initial_size: int = 600
@export var minimum_size: int = 250
@export var maximum_size: int = 1024
@export var desktop_margin: int = 32
## Multiplicative window size change per mouse wheel notch.
@export var resize_step_factor: float = 1.06
@export var always_on_top_default: bool = true

var window: Window

var _resize_pending: bool = false
var _resize_target: float = 0.0


func _ready() -> void:
	window = get_window()
	set_process(false)


## Applies the desktop-window flags and restores the saved layout.
func initialize_window() -> void:
	window.borderless = true
	window.transparent = true
	window.transparent_bg = true
	window.title = "Ocean Cube"
	window.min_size = Vector2i(minimum_size, minimum_size)
	window.max_size = Vector2i(maximum_size, maximum_size)
	RenderingServer.set_default_clear_color(Color(0.0, 0.0, 0.0, 0.0))
	restore_window()


## Restores size, topmost state and position from SettingsManager.
func restore_window() -> void:
	var saved_size: int = SettingsManager.get_value("window", "size", initial_size)
	var screen_id := _find_best_screen(Rect2i(window.position, window.size))
	var restored_size := clampi(saved_size, minimum_size, _get_max_size_for_screen(screen_id))
	window.size = Vector2i(restored_size, restored_size)

	var topmost: bool = SettingsManager.get_value("window", "always_on_top", always_on_top_default)
	window.always_on_top = topmost

	if SettingsManager.has_value("window", "position"):
		window.position = SettingsManager.get_value("window", "position", window.position)
		validate_position()
	else:
		move_to_corner()
	window_layout_changed.emit()


func move_to_corner() -> void:
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.get_primary_screen())
	window.position = area.end - window.size - Vector2i(desktop_margin, desktop_margin)


## Resizes the (square) window around its current center.
func set_window_size(requested_size: int) -> void:
	var screen_id := _find_best_screen(Rect2i(window.position, window.size))
	var new_size := clampi(requested_size, minimum_size, _get_max_size_for_screen(screen_id))
	if new_size == window.size.x and new_size == window.size.y:
		return

	var center := window.position + window.size / 2
	window.size = Vector2i(new_size, new_size)
	window.position = center - window.size / 2
	validate_position()
	commit_state()
	window_layout_changed.emit()


## Accumulates mouse wheel steps; the resize itself is applied once per frame
## because native window resizes are comparatively expensive.
func request_resize_steps(steps: float) -> void:
	if not _resize_pending:
		_resize_target = float(window.size.x)
	_resize_target *= pow(resize_step_factor, steps)
	_resize_pending = true
	set_process(true)


func _process(_delta: float) -> void:
	if _resize_pending:
		_resize_pending = false
		set_window_size(roundi(_resize_target))
	set_process(false)


func set_always_on_top(enabled: bool) -> void:
	window.always_on_top = enabled
	SettingsManager.set_value("window", "always_on_top", enabled)
	always_on_top_changed.emit(enabled)


func is_always_on_top() -> bool:
	return window.always_on_top


## Used by WindowDragController. No clamping while dragging, so the user may
## move the window across monitors freely; validate_position() runs on release.
func set_window_position(new_position: Vector2i) -> void:
	window.position = new_position


## Keeps the window inside the usable area (excludes taskbar) of the monitor it
## overlaps most, or the nearest monitor if it is completely off-screen.
func validate_position() -> void:
	var screen_id := _find_best_screen(Rect2i(window.position, window.size))
	var area := DisplayServer.screen_get_usable_rect(screen_id)
	var max_position := area.end - window.size
	window.position = Vector2i(
		clampi(window.position.x, area.position.x, maxi(area.position.x, max_position.x)),
		clampi(window.position.y, area.position.y, maxi(area.position.y, max_position.y)),
	)


## Persists position, size and topmost state.
func commit_state() -> void:
	SettingsManager.set_value("window", "size", window.size.x)
	SettingsManager.set_value("window", "position", window.position)
	SettingsManager.set_value("window", "always_on_top", window.always_on_top)


## Index of the screen with the largest usable-area overlap with [param rect],
## or the screen whose center is nearest if none overlaps.
func _find_best_screen(rect: Rect2i) -> int:
	var best_screen := DisplayServer.get_primary_screen()
	var best_overlap: int = 0
	var best_distance: float = INF
	var rect_center := Vector2(rect.get_center())

	for screen_id: int in DisplayServer.get_screen_count():
		var area := DisplayServer.screen_get_usable_rect(screen_id)
		var overlap := area.intersection(rect).get_area()
		if overlap > best_overlap:
			best_overlap = overlap
			best_screen = screen_id
		elif best_overlap == 0:
			var distance := rect_center.distance_to(Vector2(area.get_center()))
			if distance < best_distance:
				best_distance = distance
				best_screen = screen_id
	return best_screen


func _get_max_size_for_screen(screen_id: int) -> int:
	var area := DisplayServer.screen_get_usable_rect(screen_id)
	var screen_limit := mini(area.size.x, area.size.y)
	return maxi(minimum_size, mini(maximum_size, screen_limit))
