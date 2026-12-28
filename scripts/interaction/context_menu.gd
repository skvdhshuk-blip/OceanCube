class_name ContextMenu
extends PopupMenu
## Minimal right-click menu (PROJECT_DESIGN.md 27.2, reduced to Phase 1 needs).
##
## Purely presentational: it only emits signals. main.gd decides what they do.

signal reset_rotation_requested
signal boat_panel_requested
signal always_on_top_toggled(enabled: bool)
signal low_power_toggled(enabled: bool)
signal debug_overlay_toggled(enabled: bool)
signal wireframe_toggled(enabled: bool)
signal water_tuning_requested
signal moonlit_requested(enabled: bool)
## Day/night cycle on or off (off = the static midday look).
signal daylight_toggled(enabled: bool)
## Time-of-day preview: an hour 0..24, or [constant CLOCK_HOUR] to follow the PC clock again.
signal daylight_hour_requested(hour: float)
signal quit_requested

## Sent by daylight_hour_requested for "follow the PC clock".
const CLOCK_HOUR := -1.0

enum ItemId {
	BOAT_PANEL,
	RESET_ROTATION,
	ALWAYS_ON_TOP,
	LOW_POWER,
	DEBUG_OVERLAY,
	WIREFRAME,
	DAYLIGHT,
	TIME_OF_DAY,
	QUIT,
	WATER_TUNING,
	WEATHER,
}

## Time-of-day submenu entries: label, hour (CLOCK_HOUR = PC clock). Ids are the submenu indices.
const TIME_PRESETS: Array = [
	["PC Clock (local time zone)", CLOCK_HOUR],
	["Dawn  06:30", 6.5],
	["Noon  12:00", 12.0],
	["Dusk  18:30", 18.5],
	["Midnight  00:00", 0.0],
]

var _weather_menu: PopupMenu
var _time_menu: PopupMenu


func _ready() -> void:
	add_item("Boat Status (double click)", ItemId.BOAT_PANEL)
	add_item("Reset Rotation", ItemId.RESET_ROTATION)
	add_separator()
	add_check_item("Always on Top", ItemId.ALWAYS_ON_TOP)
	add_check_item("Low Power Mode", ItemId.LOW_POWER)
	add_check_item("Debug Overlay (F3)", ItemId.DEBUG_OVERLAY)
	add_check_item("Wireframe", ItemId.WIREFRAME)
	add_item("Water Tuning (F6)", ItemId.WATER_TUNING)
	add_separator()
	add_check_item("Day/Night Cycle", ItemId.DAYLIGHT)
	_time_menu = PopupMenu.new()
	_time_menu.name = "TimeOfDayMenu"
	for index: int in TIME_PRESETS.size():
		_time_menu.add_radio_check_item(str((TIME_PRESETS[index] as Array)[0]), index)
	_time_menu.id_pressed.connect(_on_time_preset_pressed)
	add_child(_time_menu)
	add_submenu_node_item("Time of Day  (F5 / Shift+F5 steps)", _time_menu, ItemId.TIME_OF_DAY)
	add_separator()
	_weather_menu = PopupMenu.new()
	_weather_menu.name = "WeatherMenu"
	_weather_menu.add_radio_check_item("Moonlit", 0)
	_weather_menu.add_radio_check_item("Overcast", 1)
	_weather_menu.id_pressed.connect(func(id: int) -> void: moonlit_requested.emit(id == 0))
	add_child(_weather_menu)
	add_submenu_node_item("Weather", _weather_menu, ItemId.WEATHER)
	add_item("Quit", ItemId.QUIT)
	id_pressed.connect(_on_id_pressed)


## Syncs the check marks with the current application state.
func set_states(always_on_top: bool, low_power: bool, debug_overlay: bool, wireframe: bool) -> void:
	set_item_checked(get_item_index(ItemId.ALWAYS_ON_TOP), always_on_top)
	set_item_checked(get_item_index(ItemId.LOW_POWER), low_power)
	set_item_checked(get_item_index(ItemId.DEBUG_OVERLAY), debug_overlay)
	set_item_checked(get_item_index(ItemId.WIREFRAME), wireframe)


func set_weather(moonlit: bool) -> void:
	_weather_menu.set_item_checked(0, moonlit)
	_weather_menu.set_item_checked(1, not moonlit)


## Syncs the day/night entries. [param preview_hour] is the pinned hour, or CLOCK_HOUR when following the clock.
func set_daylight_states(enabled: bool, preview_hour: float) -> void:
	set_item_checked(get_item_index(ItemId.DAYLIGHT), enabled)
	set_item_disabled(get_item_index(ItemId.TIME_OF_DAY), not enabled)
	var selected := 0
	if preview_hour >= 0.0:
		selected = -1 # a stepped hour that matches no preset leaves every entry unchecked
		for index: int in TIME_PRESETS.size():
			if is_equal_approx(float((TIME_PRESETS[index] as Array)[1]), preview_hour):
				selected = index
	for index: int in TIME_PRESETS.size():
		_time_menu.set_item_checked(index, index == selected)


## Opens the menu near [param position] (window pixels), kept inside [param bounds].
func open_at(position: Vector2i, bounds: Vector2i) -> void:
	var menu_size := Vector2i(get_contents_minimum_size())
	var clamped := Vector2i(
		clampi(position.x, 0, maxi(0, bounds.x - menu_size.x)),
		clampi(position.y, 0, maxi(0, bounds.y - menu_size.y)),
	)
	popup(Rect2i(clamped, Vector2i.ZERO))


func _on_id_pressed(id: int) -> void:
	match id:
		ItemId.BOAT_PANEL:
			boat_panel_requested.emit()
		ItemId.RESET_ROTATION:
			reset_rotation_requested.emit()
		ItemId.ALWAYS_ON_TOP:
			always_on_top_toggled.emit(not is_item_checked(get_item_index(id)))
		ItemId.LOW_POWER:
			low_power_toggled.emit(not is_item_checked(get_item_index(id)))
		ItemId.DEBUG_OVERLAY:
			debug_overlay_toggled.emit(not is_item_checked(get_item_index(id)))
		ItemId.WIREFRAME:
			wireframe_toggled.emit(not is_item_checked(get_item_index(id)))
		ItemId.DAYLIGHT:
			daylight_toggled.emit(not is_item_checked(get_item_index(id)))
		ItemId.WATER_TUNING:
			water_tuning_requested.emit()
		ItemId.QUIT:
			quit_requested.emit()


func _on_time_preset_pressed(index: int) -> void:
	daylight_hour_requested.emit(float((TIME_PRESETS[index] as Array)[1]))
