class_name PerformanceController
extends Node
## Adaptive frame rate (PROJECT_DESIGN.md 25.2-25.4, 03_FURTHER_WORK 3.1).
##
## The effective mode is re-evaluated every frame from cheap inputs and only
## applied when it changes:
##   HIDDEN       window minimized/hidden: rendering loop off, 5 Hz heartbeat
##   INTERACTIVE  user activity within the last [member interactive_timeout_sec]
##   LOW_POWER    chosen by the user from the context menu
##   AMBIENT      default idle state
##   SHOWCASE     explicit override (API only in Phase 1)
##
## Engine.max_fps = 0 means "unlimited", so it is never used to pause rendering.
## Hidden state disables the render loop instead and keeps a low-rate process
## tick so the window can be restored.
##
## Automatic battery saver is NOT implemented: Godot 4 has no power-state API.
## It needs the optional native extension (Win32 GetSystemPowerStatus,
## 01_PROJECT_IMPLEMENT.md 1.10) and should plug into _evaluate_mode().

signal mode_changed(mode: PerformanceMode)

enum PerformanceMode {
	HIDDEN,
	LOW_POWER,
	AMBIENT,
	INTERACTIVE,
	SHOWCASE,
}

const TARGET_FPS := {
	PerformanceMode.HIDDEN: 5,
	PerformanceMode.LOW_POWER: 15,
	PerformanceMode.AMBIENT: 30,
	PerformanceMode.INTERACTIVE: 60,
	PerformanceMode.SHOWCASE: 60,
}

## Seconds without activity before INTERACTIVE falls back to AMBIENT.
@export var interactive_timeout_sec: float = 5.0

var _window: Window
var _mode: PerformanceMode = PerformanceMode.AMBIENT
var _last_activity_msec: int = -1000000
var _user_low_power: bool = false
var _showcase: bool = false


func _ready() -> void:
	EventBus.activity_reported.connect(report_activity)


func setup(window: Window) -> void:
	_window = window
	_user_low_power = SettingsManager.get_value("performance", "low_power", false)
	apply_mode(_evaluate_mode(), true)


func get_mode() -> PerformanceMode:
	return _mode


func get_mode_name() -> String:
	return PerformanceMode.keys()[_mode]


func get_target_fps() -> int:
	return TARGET_FPS[_mode]


func is_low_power() -> bool:
	return _user_low_power


func set_low_power(enabled: bool) -> void:
	_user_low_power = enabled
	SettingsManager.set_value("performance", "low_power", enabled)


func set_showcase(enabled: bool) -> void:
	_showcase = enabled


func report_activity() -> void:
	_last_activity_msec = Time.get_ticks_msec()


func apply_mode(mode: PerformanceMode, force: bool = false) -> void:
	if mode == _mode and not force:
		return
	_mode = mode
	Engine.max_fps = TARGET_FPS[mode]
	RenderingServer.render_loop_enabled = mode != PerformanceMode.HIDDEN
	mode_changed.emit(mode)
	EventBus.performance_mode_changed.emit(mode)


func _process(_delta: float) -> void:
	apply_mode(_evaluate_mode())


func _exit_tree() -> void:
	RenderingServer.render_loop_enabled = true


func _evaluate_mode() -> PerformanceMode:
	if _window != null and (_window.mode == Window.MODE_MINIMIZED or not _window.visible):
		return PerformanceMode.HIDDEN
	if _showcase:
		return PerformanceMode.SHOWCASE
	var idle_msec := Time.get_ticks_msec() - _last_activity_msec
	if float(idle_msec) < interactive_timeout_sec * 1000.0:
		return PerformanceMode.INTERACTIVE
	if _user_low_power:
		return PerformanceMode.LOW_POWER
	return PerformanceMode.AMBIENT
