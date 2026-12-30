class_name SeaChartPanel
extends Control
## The big sea chart widget: a second native popup next to the boat panel. It shows the seabed
## around the boat; a left click sends the boat there, a right click (or the Anchor button) stops it.
## Built in code in design pixels like the boat panel; the popup scales it with `ui_scale`.

const DESIGN_SIZE := Vector2(760.0, 600.0)
const BAR_HEIGHT := 30.0
const GRIP_SIZE := 22.0
const CHART_RECT := Rect2(14.0, 40.0, 732.0, 500.0)
const REFRESH_INTERVAL_SEC := 0.2

var _popup: AnchoredPopupWindow
var _travel: TravelSystem
var _settings: BoatSettings
var _chart: SeaChart
var _grip: Control
var _state: Label
var _detail: Label
var _anchor_button: Button
var _elapsed: float = 0.0


func _ready() -> void:
	custom_minimum_size = DESIGN_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)
	_build_frame()
	_build_bar()
	_build_chart()
	_build_footer()
	_build_grip()


func setup(seabed: Seabed, travel: TravelSystem, boat_settings: BoatSettings, popup: AnchoredPopupWindow, wildlife: FishSimulation = null) -> void:
	_travel = travel
	_settings = boat_settings
	_popup = popup
	_chart.setup(seabed.map, travel, wildlife)
	_popup.visibility_changed.connect(_on_popup_visibility_changed)
	_popup.side_changed.connect(_on_side_changed)
	_on_side_changed(_popup.current_side)
	_chart.destination_chosen.connect(_on_destination_chosen)
	_chart.anchor_requested.connect(_on_anchor_pressed)


func get_chart() -> SeaChart:
	return _chart


func is_open() -> bool:
	return _popup != null and _popup.is_open()


func toggle() -> void:
	if is_open():
		close_panel()
	else:
		open_panel()


func open_panel() -> void:
	if _popup == null or _travel == null:
		return
	_refresh()
	_popup.open_popup()


func close_panel() -> void:
	if _popup != null:
		_popup.close_popup()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= REFRESH_INTERVAL_SEC:
		_elapsed = 0.0
		_refresh()


func _on_popup_visibility_changed() -> void:
	set_process(_popup.visible)
	if _popup.visible:
		_elapsed = 0.0
		_refresh()


func _on_destination_chosen(world_point: Vector2) -> void:
	_travel.go_to(world_point)
	_refresh()


func _on_anchor_pressed() -> void:
	_travel.stop()
	_refresh()


func _refresh() -> void:
	var travel := _travel.travel
	var position := travel.position
	if travel.has_destination:
		_state.text = "SAILING"
		_state.add_theme_color_override("font_color", Color("ffd166"))
		_detail.text = "%.1f units to go  ·  %.1f knots" % [travel.get_distance_to_destination(), _settings.to_display_knots(travel.speed)]
	elif travel.is_moving():
		_state.text = "ANCHORING"
		_state.add_theme_color_override("font_color", Color("ffd166"))
		_detail.text = "Slowing down"
	else:
		_state.text = "AT ANCHOR"
		_state.add_theme_color_override("font_color", BoatUIStyle.GREEN)
		_detail.text = "Click the chart to choose where to sail   ·   Position %.1f E, %.1f S" % [position.x, position.y]
	_anchor_button.disabled = not (travel.has_destination or travel.is_moving())


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _build_frame() -> void:
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", BoatUIStyle.box(Color("041625"), BoatUIStyle.BORDER_BRIGHT, 18.0, 2))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(frame, Rect2(Vector2.ZERO, DESIGN_SIZE))
	add_child(frame)
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", BoatUIStyle.box(Color(0.0, 0.0, 0.0, 0.0), Color("244c6b"), 12.0))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(inner, Rect2(Vector2(5.0, 5.0), DESIGN_SIZE - Vector2(10.0, 10.0)))
	add_child(inner)


func _build_bar() -> void:
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	bar.tooltip_text = "Drag to move, double click to reset"
	_place(bar, Rect2(12.0, 8.0, DESIGN_SIZE.x - 24.0, BAR_HEIGHT - 8.0))
	bar.draw.connect(func() -> void:
		bar.draw_line(Vector2(0.0, bar.size.y), Vector2(bar.size.x, bar.size.y), Color("244c6b", 0.7), 1.0)
		for i: int in 3:
			for j: int in 2:
				bar.draw_circle(Vector2(bar.size.x * 0.5 + (i - 1) * 7.0, bar.size.y * 0.5 - 2.5 + j * 5.0), 1.3, Color("4f7a99"))
	)
	bar.gui_input.connect(_on_bar_input)
	add_child(bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.add_child(row)
	row.add_child(BoatUIStyle.icon_rect("map-pin", 16.0, Color("7fa6c2"), 1.8))
	row.add_child(BoatUIStyle.label("Sea Chart", BoatUIStyle.font_semibold(), 14, Color("8fb2cb"), true))
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(filler)
	row.add_child(_make_close_button())


func _make_close_button() -> Button:
	var close := Button.new()
	close.focus_mode = Control.FOCUS_NONE
	close.icon = BoatUIStyle.icon("x", 14.0, Color("93aec1"), 2.0)
	close.expand_icon = false
	close.custom_minimum_size = Vector2(24.0, 20.0)
	close.mouse_default_cursor_shape = Control.CURSOR_ARROW
	for state: String in ["normal", "hover", "pressed"]:
		var fill := Color("0b2437") if state == "normal" else Color("14405f")
		close.add_theme_stylebox_override(state, BoatUIStyle.box(fill, Color("28516a"), 6.0))
	close.tooltip_text = "Close"
	close.pressed.connect(close_panel)
	return close


func _build_chart() -> void:
	_chart = SeaChart.new()
	_chart.interactive = true
	_chart.view_range = 24.0
	_chart.custom_minimum_size = CHART_RECT.size
	_chart.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_chart.tooltip_text = ""
	_place(_chart, CHART_RECT)
	add_child(_chart)


func _build_footer() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(row, Rect2(20.0, CHART_RECT.end.y + 8.0, DESIGN_SIZE.x - 40.0 - GRIP_SIZE - 6.0, 36.0))
	add_child(row)

	_state = BoatUIStyle.label("AT ANCHOR", BoatUIStyle.font_bold(), 18, BoatUIStyle.GREEN)
	_state.custom_minimum_size.x = 120.0
	_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_state)
	_detail = BoatUIStyle.label("", BoatUIStyle.font_body(), 14, Color("9fb8cb"))
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail.clip_text = true
	row.add_child(_detail)

	_anchor_button = Button.new()
	_anchor_button.text = "Drop anchor"
	_anchor_button.focus_mode = Control.FOCUS_NONE
	_anchor_button.custom_minimum_size = Vector2(120.0, 30.0)
	_anchor_button.tooltip_text = "Stop the boat (right click on the chart does the same)"
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var fill := Color("0b2437") if state in ["normal", "disabled"] else Color("14405f")
		var border := Color("28516a") if state != "disabled" else Color("1a3347")
		_anchor_button.add_theme_stylebox_override(state, BoatUIStyle.box(fill, border, 8.0))
	_anchor_button.add_theme_color_override("font_color", Color("cfe3f2"))
	_anchor_button.add_theme_color_override("font_disabled_color", Color("587186"))
	_anchor_button.add_theme_font_override("font", BoatUIStyle.font_semibold())
	_anchor_button.add_theme_font_size_override("font_size", 15)
	_anchor_button.pressed.connect(_on_anchor_pressed)
	row.add_child(_anchor_button)


func _build_grip() -> void:
	_grip = Control.new()
	_grip.mouse_filter = Control.MOUSE_FILTER_STOP
	_grip.tooltip_text = "Drag to resize"
	_grip.size = Vector2(GRIP_SIZE, GRIP_SIZE)
	_grip.draw.connect(func() -> void:
		var left := _popup != null and _popup.current_side == PopupPlacement.LEFT
		for i: int in 3:
			var inset := 5.0 + i * 5.0
			var a := Vector2(GRIP_SIZE - inset, GRIP_SIZE - 3.0) if not left else Vector2(inset, GRIP_SIZE - 3.0)
			var b := Vector2(GRIP_SIZE - 3.0, GRIP_SIZE - inset) if not left else Vector2(3.0, GRIP_SIZE - inset)
			_grip.draw_line(a, b, Color("4f7a99"), 1.5, true)
	)
	_grip.gui_input.connect(_on_grip_input)
	add_child(_grip)
	_on_side_changed(PopupPlacement.LEFT)


func _on_side_changed(side: int) -> void:
	if _grip == null:
		return
	var left := side == PopupPlacement.LEFT
	_grip.position = Vector2(10.0 if left else DESIGN_SIZE.x - 10.0 - GRIP_SIZE, DESIGN_SIZE.y - 10.0 - GRIP_SIZE)
	_grip.mouse_default_cursor_shape = Control.CURSOR_BDIAGSIZE if left else Control.CURSOR_FDIAGSIZE
	_grip.queue_redraw()


func _on_bar_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		if button.double_click:
			_popup.reset_layout()
		else:
			_popup.begin_drag()
	else:
		_popup.end_drag()


func _on_grip_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_popup.begin_resize()
	else:
		_popup.end_drag()
