class_name WaterTuningPanel
extends PanelContainer
## Live tuning of the sea: FFT spectrum, foam, surface shading and debug views (F6).
##
## Content of Interface/TuningPopup, an unfocusable native window, so every control is
## mouse-only (no text fields, no drop-down popups).
## Changes apply immediately and are saved as overrides in SettingsManager (section
## "water_tuning"); the project resources are never written. "Reset all" removes the
## overrides, "Copy changes" puts them on the clipboard.

const SECTION := "water_tuning"
const PANEL_SIZE := Vector2(440, 660)

var _ocean: OceanRoot
var _waves: WaveController
var _popup: AnchoredPopupWindow
var _list: VBoxContainer
var _debug_buttons: Dictionary = {}
## id -> {get: Callable, set: Callable, default: Variant, refresh: Callable}
var _parameters: Dictionary = {}


func setup(ocean: OceanRoot, popup: AnchoredPopupWindow) -> void:
	_ocean = ocean
	_waves = ocean.get_wave_controller()
	_popup = popup
	custom_minimum_size = PANEL_SIZE
	_build()
	_load_overrides()
	set_process(false)
	_popup.visibility_changed.connect(func() -> void: set_process(_popup.visible))


func toggle() -> void:
	if _popup.is_open():
		_popup.close_popup()
	else:
		_popup.open_popup()


func get_parameter_ids() -> Array:
	return _parameters.keys()


func get_parameter(id: String) -> Variant:
	return (_parameters[id]["get"] as Callable).call()


## Applies and remembers one value, exactly like moving its control.
func set_parameter(id: String, value: Variant) -> void:
	(_parameters[id]["set"] as Callable).call(value)
	(_parameters[id]["refresh"] as Callable).call()
	SettingsManager.set_value(SECTION, id, value)


func reset_all() -> void:
	for id: String in _parameters:
		var parameter: Dictionary = _parameters[id]
		if SettingsManager.has_value(SECTION, id):
			(parameter["set"] as Callable).call(parameter["default"])
			(parameter["refresh"] as Callable).call()
			SettingsManager.set_value(SECTION, id, null)


## One "id = value" line per value that differs from the project defaults.
func describe_changes() -> String:
	var lines := PackedStringArray()
	for id: String in _parameters:
		if SettingsManager.has_value(SECTION, id):
			lines.append("%s = %s" % [id, str(get_parameter(id))])
	return "\n".join(lines)


func _process(_delta: float) -> void:
	# F4 also changes the debug view.
	for mode: int in _debug_buttons:
		(_debug_buttons[mode] as Button).set_pressed_no_signal(_ocean.get_debug_mode() == mode)


func _load_overrides() -> void:
	for id: String in _parameters:
		if SettingsManager.has_value(SECTION, id):
			(_parameters[id]["set"] as Callable).call(SettingsManager.get_value(SECTION, id))
			(_parameters[id]["refresh"] as Callable).call()


func _build() -> void:
	var root := VBoxContainer.new()
	add_child(root)
	_build_title_bar(root)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	_header("Water style")
	_toggle("painted_sea", "Painted Sea (off = original)",
		func() -> bool: return bool(_ocean.get_surface_parameter("painted_sea")),
		func(on: bool) -> void: _ocean.set_surface_parameter("painted_sea", on))
	_surface_slider("painted_churn", "Whitecaps (calm to storm)", 0.0, 1.0)
	_surface_slider("painted_fft_foam", "Painted: use FFT foam", 0.0, 1.0)
	_surface_slider("painted_density", "Painted color strength", 0.0, 1.0)
	_surface_color("sea_color", "Unpainted water color")
	_surface_slider("sea_opacity", "Unpainted water opacity", 0.0, 1.0)
	_surface_slider("depth_murk", "Deep water murk", 0.0, 1.0)
	_surface_slider("depth_murk_start", "Murk starts at depth", 0.0, 1.0)
	_build_debug_views()
	var settings := _waves.get_settings()
	var fft := settings.fft

	_header("Foam")
	_surface_slider("foam_amount", "Foam opacity", 0.0, 1.0)
	_surface_slider("shore_foam_width", "Wall foam width", 0.0, 0.4)
	_surface_color("foam_color", "Foam color")
	_surface_slider("foam_detail", "Foam sharpness", 0.0, 1.0)
	_surface_slider("foam_detail_scale", "Foam pattern fineness", 0.2, 3.0)
	if fft != null:
		for i: int in fft.cascades.size():
			_resource_slider(fft.cascades[i], "foam_amount", "cascade%d_foam_amount" % i, "Wave %d foam build-up" % (i + 1), 0.0, 10.0)
			_resource_slider(fft.cascades[i], "whitecap", "cascade%d_whitecap" % i, "Wave %d whitecap threshold" % (i + 1), 0.0, 2.0)

	if fft != null:
		_header("FFT sea")
		_toggle("fft_enabled", "Use FFT (off = Gerstner)", func() -> bool: return fft.enabled,
			func(on: bool) -> void:
				if fft.enabled != on:
					fft.enabled = on
					_waves.set_wave_settings(settings))
		_resource_slider(fft, "height_scale", "fft_height_scale", "Wave height", 0.0, 2.0)
		_resource_slider(fft, "choppiness", "fft_choppiness", "Choppiness", 0.0, 2.0)
		_resource_slider(fft, "time_scale", "fft_time_scale", "Speed", 0.1, 3.0)
		_resource_slider(fft, "meters_per_unit", "fft_meters_per_unit", "Sea size (m per unit)", 4.0, 40.0)
		_resource_slider(fft, "updates_per_second", "fft_updates_per_second", "Updates per second", 5.0, 60.0)
		_resource_slider(fft, "low_power_updates_per_second", "fft_low_power_updates", "Updates/s in low power", 1.0, 30.0)
		for i: int in fft.cascades.size():
			var cascade := fft.cascades[i]
			var prefix := "cascade%d_" % i
			_header("FFT wave %d (%d m tile)" % [i + 1, roundi(cascade.tile_length)])
			_resource_slider(cascade, "displacement_scale", prefix + "displacement_scale", "Height", 0.0, 2.0)
			_resource_slider(cascade, "normal_scale", prefix + "normal_scale", "Normal strength", 0.0, 2.0)
			_resource_slider(cascade, "wind_speed", prefix + "wind_speed", "Wind speed (m/s)", 0.5, 30.0)
			_resource_slider(cascade, "wind_direction", prefix + "wind_direction", "Wind direction (deg)", -180.0, 180.0)
			_resource_slider(cascade, "fetch_length", prefix + "fetch_length", "Fetch (km)", 1.0, 1000.0)
			_resource_slider(cascade, "swell", prefix + "swell", "Swell", 0.0, 2.0)
			_resource_slider(cascade, "spread", prefix + "spread", "Spread", 0.0, 1.0)
			_resource_slider(cascade, "detail", prefix + "detail", "Small-wave detail", 0.0, 1.0)

	_header("Surface light")
	_surface_slider("sun_roughness", "Sun roughness (FFT)", 0.02, 1.0)
	_surface_slider("scatter_strength", "Crest glow (FFT)", 0.0, 2.0)
	_surface_color("scatter_color", "Crest glow color (FFT)")
	_surface_slider("base_reflection", "Reflection head-on", 0.0, 0.3)
	_surface_slider("reflection_detail", "Reflection detail", 0.0, 1.0)
	_surface_slider("minimum_opacity", "Opacity head-on", 0.0, 1.0)
	_surface_slider("maximum_opacity", "Opacity grazing", 0.0, 1.0)
	_surface_color("sky_color", "Sky horizon color")
	_surface_color("sky_zenith_color", "Sky zenith color")

	_surface_slider("snell_eye_depth", "Snell window depth", 0.5, 3.0)
	_surface_slider("water_ior", "Water refractive index", 1.01, 1.6)

	_header("Gerstner fallback")
	_resource_slider(settings, "choppiness", "gerstner_choppiness", "Choppiness", 0.0, 3.0)
	_resource_slider(settings, "edge_fade", "wall_edge_fade", "Wall fade width (both)", 0.1, 2.0)
	_surface_slider("ripple_strength", "Ripple strength", 0.0, 0.4)
	_surface_slider("foam_start", "Foam starts at", 0.3, 1.0)
	_surface_slider("foam_full", "Foam full at", 0.0, 0.9)


func _build_title_bar(root: VBoxContainer) -> void:
	var bar := HBoxContainer.new()
	root.add_child(bar)
	var title := Label.new()
	title.text = "Water tuning (drag here)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	title.gui_input.connect(func(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			_popup.begin_drag())
	bar.add_child(title)
	_button(bar, "Copy changes", func() -> void: DisplayServer.clipboard_set(describe_changes()))
	_button(bar, "Reset all", reset_all)
	_button(bar, "Close", func() -> void: _popup.close_popup())


func _build_debug_views() -> void:
	_header("Debug view (F4)")
	var flow := HFlowContainer.new()
	_list.add_child(flow)
	for mode: int in OceanRoot.DEBUG_MODES:
		var button := _button(flow, str(OceanRoot.DEBUG_NAMES[mode]), func() -> void: _ocean.set_debug_mode(mode))
		button.toggle_mode = true
		button.button_pressed = mode == _ocean.get_debug_mode()
		_debug_buttons[mode] = button
	var pause := CheckBox.new()
	pause.text = "Pause waves"
	pause.focus_mode = Control.FOCUS_NONE
	pause.toggled.connect(func(on: bool) -> void: _waves.paused = on)
	_list.add_child(pause)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _header(text: String) -> void:
	_list.add_child(HSeparator.new())
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	_list.add_child(label)


func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 215
	row.add_child(label)
	_list.add_child(row)
	return row


func _register(id: String, getter: Callable, setter: Callable, refresh: Callable) -> void:
	_parameters[id] = {"get": getter, "set": setter, "default": getter.call(), "refresh": refresh}
	refresh.call()


## A slider on [param row] that reports to [param changed]; returns [slider, value label].
func _slider(row: HBoxContainer, minimum: float, maximum: float, changed: Callable) -> Array:
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 0.001 if maximum <= 1.0 else (0.01 if maximum <= 10.0 else 0.1)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false # the wheel scrolls the panel instead of changing values
	slider.value_changed.connect(changed)
	row.add_child(slider)
	var readout := Label.new()
	readout.custom_minimum_size.x = 52
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(readout)
	return [slider, readout]


func _value_slider(id: String, text: String, minimum: float, maximum: float, getter: Callable, setter: Callable) -> void:
	var widgets := _slider(_row(text), minimum, maximum, func(value: float) -> void: set_parameter(id, value))
	_register(id, getter, setter, func() -> void:
		var value: float = getter.call()
		(widgets[0] as HSlider).set_value_no_signal(value)
		(widgets[1] as Label).text = String.num(value, 3 if absf(value) < 10.0 else 1))


## A float property of a wave resource (FFT settings, cascade or Gerstner settings).
func _resource_slider(resource: Resource, property: String, id: String, text: String, minimum: float, maximum: float) -> void:
	_value_slider(id, text, minimum, maximum,
		func() -> float: return resource.get(property),
		func(value: float) -> void:
			resource.set(property, value)
			_waves.apply_tuning())


func _surface_slider(uniform_name: String, text: String, minimum: float, maximum: float) -> void:
	_value_slider(uniform_name, text, minimum, maximum,
		func() -> float:
			var value: Variant = _ocean.get_surface_parameter(uniform_name)
			return minimum if value == null else float(value),
		func(value: float) -> void: _ocean.set_surface_parameter(uniform_name, value))


func _surface_color(uniform_name: String, text: String) -> void:
	var getter := func() -> Color:
		var value: Variant = _ocean.get_surface_parameter(uniform_name)
		return Color.WHITE if value == null else value as Color
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(36, 14)
	var header := _row(text)
	header.add_child(swatch)
	var sliders: Array[HSlider] = []
	var readouts: Array[Label] = []
	for channel: int in 3:
		var widgets := _slider(_row("      " + ["red", "green", "blue"][channel]), 0.0, 1.0,
			func(value: float) -> void:
				var color: Color = getter.call()
				color[channel] = value
				set_parameter(uniform_name, color))
		sliders.append(widgets[0])
		readouts.append(widgets[1])
	_register(uniform_name, getter,
		func(color: Color) -> void: _ocean.set_surface_parameter(uniform_name, color),
		func() -> void:
			var color: Color = getter.call()
			swatch.color = color
			for channel: int in 3:
				sliders[channel].set_value_no_signal(color[channel])
				readouts[channel].text = String.num(color[channel], 2))


func _toggle(id: String, text: String, getter: Callable, setter: Callable) -> void:
	var box := CheckBox.new()
	box.focus_mode = Control.FOCUS_NONE
	box.toggled.connect(func(on: bool) -> void: set_parameter(id, on))
	_row(text).add_child(box)
	_register(id, getter, setter, func() -> void: box.set_pressed_no_signal(getter.call()))
