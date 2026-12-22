class_name DebugOverlay
extends Control
## Development overlay (F3): performance numbers plus the passthrough polygon.
##
## The overlay ignores the mouse so it never steals input. Its text box is
## registered as an extra passthrough region while visible, otherwise the
## Windows window region would clip it away.

const REGION_ID := &"debug_overlay"
const REFRESH_INTERVAL_SEC := 0.25
const POLYGON_COLOR := Color(1.0, 0.1, 0.8, 0.95)

var _performance: PerformanceController
var _mouse_region: MouseRegionController
var _interaction: InteractionController
var _rotation: RotationController
var _window_controller: DesktopWindowController
var _camera: Camera3D
var _ocean: OceanRoot
var _fish: FishManager
var _daylight: DaylightSystem

var _label: Label
var _elapsed: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_label = Label.new()
	_label.position = Vector2(8.0, 8.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.9, 1.0, 0.9))
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.0, 0.0, 0.0, 0.78)
	background.set_content_margin_all(6.0)
	background.set_corner_radius_all(4)
	_label.add_theme_stylebox_override("normal", background)
	add_child(_label)

	visible = false
	set_process(false)


func setup(
	performance: PerformanceController,
	mouse_region: MouseRegionController,
	interaction: InteractionController,
	rotation: RotationController,
	window_controller: DesktopWindowController,
	camera: Camera3D,
	ocean: OceanRoot,
	fish: FishManager,
	daylight: DaylightSystem = null,
) -> void:
	_daylight = daylight
	_performance = performance
	_mouse_region = mouse_region
	_interaction = interaction
	_rotation = rotation
	_window_controller = window_controller
	_camera = camera
	_ocean = ocean
	_fish = fish
	_mouse_region.polygon_changed.connect(_on_polygon_changed)


func is_overlay_visible() -> bool:
	return visible


func set_overlay_visible(enabled: bool) -> void:
	visible = enabled
	set_process(enabled)
	SettingsManager.set_value("debug", "overlay_visible", enabled)
	if enabled:
		_refresh()
	else:
		_mouse_region.clear_extra_region(REGION_ID)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= REFRESH_INTERVAL_SEC:
		_elapsed = 0.0
		_refresh()


func _draw() -> void:
	if _mouse_region == null:
		return
	var polygon := _mouse_region.get_polygon()
	if polygon.size() < 3:
		return
	var outline := polygon.duplicate()
	outline.append(polygon[0])
	draw_polyline(outline, POLYGON_COLOR, 2.0)


func _on_polygon_changed(_polygon: PackedVector2Array) -> void:
	if visible:
		queue_redraw()


func _get_time_line() -> String:
	if _daylight == null:
		return "Time of day: n/a"
	var zone := Time.get_time_zone_from_system()
	var hour := _daylight.get_current_hour()
	var source := "preview (F5)" if _daylight.get_hour_override() >= 0.0 else "PC clock, %s" % str(zone.get("name", "?"))
	if not _daylight.is_enabled():
		source = "cycle off"
	return "Time of day %02d:%02d  %s" % [int(hour), int(fmod(hour, 1.0) * 60.0), source]


func _refresh() -> void:
	var window := _window_controller.window
	var euler := Basis(_rotation.get_orientation()).get_euler()
	var window_area := float(window.size.x * window.size.y)
	var coverage := 100.0 * _mouse_region.get_polygon_area() / maxf(window_area, 1.0)

	var lines := PackedStringArray([
		"OCEAN CUBE  debug (F3)",
		"FPS %d  (target %d)   frame %.2f ms" % [
			Engine.get_frames_per_second(),
			_performance.get_target_fps(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		],
		"Mode %s   Input %s" % [_performance.get_mode_name(), _interaction.get_state_name()],
		"Renderer %s / %s" % [
			RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name(),
		],
		"Window %dx%d at (%d, %d)  topmost=%s" % [
			window.size.x, window.size.y, window.position.x, window.position.y,
			str(window.always_on_top),
		],
		"Zoom (view height) %.2f" % CameraZoom.get_size(_camera),
		"Rotation pitch %.0f  yaw %.0f  roll %.0f" % [
			rad_to_deg(euler.x), rad_to_deg(euler.y), rad_to_deg(euler.z),
		],
		"Passthrough %d pts, %.0f%% of window" % [_mouse_region.get_polygon().size(), coverage],
		"Shader view: %s (F4)" % _ocean.get_debug_mode_name(),
		_get_time_line(),
		"Fish %d   selected: %s" % [_fish.get_fish_count(), _fish.get_selection_text() if _fish.get_selected_index() >= 0 else "none (click a fish)"],
		"Draw calls %d   primitives %d" % [
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		],
		"Mem %.1f MB   VRAM %.1f MB" % [
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		],
	])
	_label.text = "\n".join(lines)
	_label.reset_size()
	_mouse_region.set_extra_region(REGION_ID, Rect2(_label.position, _label.size))
