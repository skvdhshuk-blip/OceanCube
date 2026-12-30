class_name BoatPanel
extends Control
## Boat status screen, opened by a double click on the cube (or from the context menu). It is the
## content of an AnchoredPopupWindow: its own desktop window beside the cube.
## Layout and colors follow FishingBoatUI/FishingBoat.html: boat properties on the left, an
## interactive 3D boat with the live fishing status in the middle, location and catch information
## on the right. Everything is positioned in DESIGN pixels (980 x 636); the popup window scales it.
##
## Presentational: it reads the boat settings, the fishing loop and the hold and changes nothing.
## The location card holds a small live chart of the seabed (SeaChart); double click opens the big one.
## Real data: speed, hold weight and counts, rarest catch, fishing status. Display-only data
## (type, level, durability, fuel, gear, location) lives in BoatSettings until upgrades exist.

## The player double clicked the small chart in the location card: open the big sea chart.
signal chart_requested

## The picture area (the reference design) and, above it, the window bar used to drag the widget.
const BODY_SIZE := Vector2(980.0, 636.0)
const BAR_HEIGHT := 30.0
const GRIP_SIZE := 22.0
const DESIGN_SIZE := Vector2(980.0, 666.0)
const REFRESH_INTERVAL_SEC := 0.25
## The storage bar shows the capacity against this size (the biggest hold in the game so far).
const STORAGE_BAR_MAX_KG := 800.0
const STATUS_TEXT := {
	FishingSimulation.Phase.WAITING: "Line in the water, waiting for a bite",
	FishingSimulation.Phase.APPROACHING: "A fish is going for the hook",
	FishingSimulation.Phase.REELING: "Reeling a fish in",
	FishingSimulation.Phase.RECASTING: "Casting the line again",
}

# Panel rectangles in design pixels (from the percentages of the reference).
const RECT_PROPERTIES := Rect2(26.0, 69.0, 244.0, 518.0)
const RECT_LOCATION := Rect2(706.0, 69.0, 249.0, 291.0)
const RECT_CATCH := Rect2(706.0, 377.0, 249.0, 216.0)
const RECT_PREVIEW := Rect2(245.0, 95.0, 490.0, 439.0)
const RECT_STATUS := Rect2(328.0, 518.0, 319.0, 66.0)

var _body: Control
var _minimap: SeaChart
var _grip: Control
var _boat: Boat
var _fishing: FishingSystem
var _popup: AnchoredPopupWindow
var _last_catch_species: int = -1
var _last_catch_msec: int = 0
var _elapsed: float = 0.0

var _title: Label
var _level: Label
var _boat_name: Label
var _boat_type: Label
var _durability: Label
var _durability_bar: StatBar
var _speed: Label
var _speed_bar: StatBar
var _storage: Label
var _storage_bar: StatBar
var _fuel: Label
var _fuel_bar: StatBar
var _gear: Label
var _area: Label
var _region: Label
var _held: Label
var _capacity: Label
var _held_bar: StatBar
var _count: Label
var _count_card: Control
var _rarest: Label
var _rarest_icon: FishIcon
var _status: Label
var _last_catch: Label


func _ready() -> void:
	custom_minimum_size = DESIGN_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)
	_build_frame()
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_body, Rect2(Vector2(0.0, BAR_HEIGHT), BODY_SIZE))
	add_child(_body)
	_build_ring()
	_build_preview() # under the panels: it may reach a little behind them, like in the reference
	_build_header()
	_build_properties_panel()
	_build_status_box()
	_build_location_panel()
	_build_catch_panel()
	_build_bar()
	_build_grip()


func setup(boat: Boat, fishing: FishingSystem, popup: AnchoredPopupWindow, seabed: Seabed = null, travel: TravelSystem = null, wildlife: FishSimulation = null) -> void:
	if seabed != null and travel != null:
		_minimap.setup(seabed.map, travel, wildlife)
	_boat = boat
	_fishing = fishing
	_popup = popup
	_popup.visibility_changed.connect(_on_popup_visibility_changed)
	_popup.side_changed.connect(_on_side_changed)
	_on_side_changed(_popup.current_side)
	_fishing.fish_caught.connect(_on_fish_caught)


func is_open() -> bool:
	return _popup != null and _popup.is_open()


func toggle() -> void:
	if is_open():
		close_panel()
	else:
		open_panel()


func open_panel() -> void:
	if _boat == null or _popup == null:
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


func _on_fish_caught(species_index: int) -> void:
	_last_catch_species = species_index
	_last_catch_msec = Time.get_ticks_msec()
	if is_open():
		_refresh()


# --- Building -------------------------------------------------------------------------------

func _build_frame() -> void:
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", BoatUIStyle.box(Color("041625"), BoatUIStyle.BORDER_BRIGHT, 18.0, 2))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(frame, Rect2(Vector2.ZERO, DESIGN_SIZE))
	add_child(frame)

	# A soft light in the middle, inset by the corner radius so the rounded corners stay clean.
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color("123954"), Color("0a263d"), Color("041625")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.48)
	texture.fill_to = Vector2(1.0, 0.0)
	texture.width = 256
	texture.height = 256
	var glow := TextureRect.new()
	glow.texture = texture
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(glow, Rect2(Vector2(18.0, 18.0), DESIGN_SIZE - Vector2(36.0, 36.0)))
	add_child(glow)

	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", BoatUIStyle.box(Color(0.0, 0.0, 0.0, 0.0), Color("244c6b"), 12.0))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(inner, Rect2(Vector2(5.0, 5.0), DESIGN_SIZE - Vector2(10.0, 10.0)))
	add_child(inner)


func _build_ring() -> void:
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		var center := ring.size * 0.5
		ring.draw_arc(center, 161.0, 0.0, TAU, 96, Color("3076a2", 0.22), 1.0, true)
		ring.draw_circle(center, 161.0, Color("3194ca", 0.04))
	)
	_place(ring, Rect2(Vector2(RECT_PREVIEW.get_center().x - 161.0, 140.0), Vector2(322.0, 322.0)))
	_body.add_child(ring)


func _build_header() -> void:
	var header := VBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_BEGIN
	header.add_theme_constant_override("separation", 0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(header, Rect2(274.0, 16.0, 431.0, 74.0))
	_body.add_child(header)

	var decoration := HBoxContainer.new()
	decoration.alignment = BoxContainer.ALIGNMENT_CENTER
	decoration.add_theme_constant_override("separation", 10)
	decoration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	decoration.add_child(_fade_line(false))
	decoration.add_child(BoatUIStyle.icon_rect("ship-wheel", 28.0, Color("b9ccda"), 1.6))
	decoration.add_child(_fade_line(true))
	header.add_child(decoration)

	_title = BoatUIStyle.label("FISHING BOAT", BoatUIStyle.font_bold(), 36, Color("f1f1ed"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_shadow_color", Color.BLACK)
	_title.add_theme_constant_override("shadow_offset_y", 3)
	header.add_child(_title)

	var level_row := HBoxContainer.new()
	level_row.alignment = BoxContainer.ALIGNMENT_CENTER
	level_row.add_theme_constant_override("separation", 7)
	level_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_row.add_child(_fade_line(false, 29.0))
	var chip := PanelContainer.new()
	var chip_style := BoatUIStyle.box(Color("10324d"), Color("17405e"), 4.0)
	chip_style.content_margin_left = 8.0
	chip_style.content_margin_right = 8.0
	chip_style.content_margin_top = 1.0
	chip_style.content_margin_bottom = 1.0
	chip.add_theme_stylebox_override("panel", chip_style)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level = BoatUIStyle.label("LVL 1", BoatUIStyle.font_semibold(), 17, BoatUIStyle.CYAN)
	chip.add_child(_level)
	level_row.add_child(chip)
	level_row.add_child(_fade_line(true, 29.0))
	header.add_child(level_row)


func _build_properties_panel() -> void:
	var column := _make_panel(RECT_PROPERTIES, 11.0)
	var title := BoatUIStyle.label("Boat Properties", BoatUIStyle.font_semibold(), 18, BoatUIStyle.BLUE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 31.0
	column.add_child(title)
	column.add_child(_spacer(8.0))

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(list)

	_boat_name = _text_card(list, "ship", "Boat Name", 58.0).value
	_boat_type = _text_card(list, "sailboat", "Boat Type", 58.0).value
	var durability_card := _bar_card(list, "shield-plus", "Durability", StatBar.Style.PLAIN, StatBar.GREEN_FILL, 58.0)
	_durability = durability_card.value
	_durability.add_theme_color_override("font_color", BoatUIStyle.GREEN)
	_durability_bar = durability_card.bar
	var speed_card := _bar_card(list, "gauge", "Speed", StatBar.Style.SEGMENTED, StatBar.BLUE_FILL, 58.0)
	_speed = speed_card.value
	_speed_bar = speed_card.bar
	var storage_card := _bar_card(list, "package", "Storage Capacity", StatBar.Style.SEGMENTED, StatBar.BLUE_FILL, 58.0)
	_storage = storage_card.value
	_storage_bar = storage_card.bar
	var fuel_card := _bar_card(list, "fuel", "Fuel Capacity", StatBar.Style.SEGMENTED, StatBar.BLUE_FILL, 58.0)
	_fuel = fuel_card.value
	_fuel_bar = fuel_card.bar
	_gear = _text_card(list, "fish-symbol", "Weapon / Gear", 58.0).value


func _build_preview() -> void:
	var preview := BoatPreview.new()
	_place(preview, RECT_PREVIEW)
	_body.add_child(preview)


func _build_status_box() -> void:
	var box := PanelContainer.new()
	var style := BoatUIStyle.box(Color("091f31", 0.87), Color("20435e"), 6.0)
	style.content_margin_left = 15.0
	style.content_margin_right = 15.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(box, RECT_STATUS)
	_body.add_child(box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	row.add_child(BoatUIStyle.icon_rect("grid-3x3", 38.0, Color("6789a3"), 1.3))

	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_status = BoatUIStyle.label("", BoatUIStyle.font_body(), 14, Color("c3d4e0"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(_status)
	_last_catch = BoatUIStyle.label("", BoatUIStyle.font_body(), 13, Color("7f98ab"))
	_last_catch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(_last_catch)


func _build_location_panel() -> void:
	var column := _make_panel(RECT_LOCATION, 9.0)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_row.custom_minimum_size.y = 34.0
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(BoatUIStyle.icon_rect("map-pin", 25.0, BoatUIStyle.ICON_COLOR, 1.8))
	title_row.add_child(BoatUIStyle.label("Location", BoatUIStyle.font_semibold(), 18, BoatUIStyle.BLUE, true))
	column.add_child(title_row)
	column.add_child(_spacer(4.0))

	_minimap = SeaChart.new()
	_minimap.custom_minimum_size.y = 149.0
	_minimap.view_range = 16.0
	_minimap.tooltip_text = "Double click to open the sea chart"
	_minimap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_minimap.open_requested.connect(func() -> void: chart_requested.emit())
	column.add_child(_minimap)

	column.add_child(_spacer(11.0))
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(info)
	info.add_child(BoatUIStyle.label("Current Area", BoatUIStyle.font_semibold(), 14, Color("7899b5"), true))
	_area = BoatUIStyle.label("", BoatUIStyle.font_body(), 18, BoatUIStyle.CYAN)
	info.add_child(_area)
	var region_row := HBoxContainer.new()
	region_row.add_theme_constant_override("separation", 8)
	region_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	region_row.add_child(BoatUIStyle.icon_rect("crosshair", 19.0, Color("7596ad"), 1.7))
	_region = BoatUIStyle.label("", BoatUIStyle.font_body(), 14, Color("849daf"))
	region_row.add_child(_region)
	info.add_child(_spacer(4.0))
	info.add_child(region_row)


func _build_catch_panel() -> void:
	var column := _make_panel(RECT_CATCH, 8.0)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_row.custom_minimum_size.y = 33.0
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(BoatUIStyle.icon_rect("fish", 30.0, BoatUIStyle.ICON_COLOR, 1.8))
	title_row.add_child(BoatUIStyle.label("Catch Information", BoatUIStyle.font_semibold(), 18, BoatUIStyle.BLUE, true))
	column.add_child(title_row)
	column.add_child(_spacer(2.0))

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(list)

	var held_card := _bar_card(list, "shopping-basket", "Fish Held", StatBar.Style.PLAIN, StatBar.GREEN_FILL, 56.0, 27.0)
	_held = held_card.value
	_held.add_theme_color_override("font_color", BoatUIStyle.GREEN)
	_held_bar = held_card.bar
	# "128 / 600 kg": the number is green, the rest is grey, so the number gets a grey label next to it.
	var number_row: HBoxContainer = _held.get_parent()
	_capacity = BoatUIStyle.label("", BoatUIStyle.font_semibold(), 14, Color("a1b6c7"))
	number_row.add_child(_capacity)

	var count_card := _text_card(list, "fish", "Fish Count", 43.0, 27.0, true)
	_count = count_card.value
	_count_card = count_card.card

	var rare_card := _text_card(list, "star", "Rarest Catch", 51.0, 27.0)
	_rarest = rare_card.value
	_rarest.add_theme_color_override("font_color", BoatUIStyle.PURPLE)
	_rarest_icon = FishIcon.new()
	_rarest_icon.custom_minimum_size = Vector2(41.0, 26.0)
	rare_card.row.add_child(_rarest_icon)


## The window bar: drag it to move the widget, double click it to put the widget back beside the cube.
func _build_bar() -> void:
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	bar.tooltip_text = "Drag to move, double click to reset"
	_place(bar, Rect2(12.0, 8.0, DESIGN_SIZE.x - 24.0, BAR_HEIGHT - 8.0))
	bar.draw.connect(func() -> void:
		bar.draw_line(Vector2(0.0, bar.size.y), Vector2(bar.size.x, bar.size.y), Color("244c6b", 0.7), 1.0)
		# Grip dots in the middle: "this can be dragged".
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
	row.add_child(BoatUIStyle.icon_rect("ship", 16.0, Color("7fa6c2"), 1.8))
	row.add_child(BoatUIStyle.label("Boat Status", BoatUIStyle.font_semibold(), 14, Color("8fb2cb"), true))
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(filler)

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
	row.add_child(close)


## The corner that resizes the widget. It sits on the side away from the cube, because that is the
## side the widget grows towards.
func _build_grip() -> void:
	_grip = Control.new()
	_grip.mouse_filter = Control.MOUSE_FILTER_STOP
	_grip.tooltip_text = "Drag to resize"
	_grip.custom_minimum_size = Vector2(GRIP_SIZE, GRIP_SIZE)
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


# --- Cards ----------------------------------------------------------------------------------

## A card with an icon, a caption and one value line below it (or, with [param number_right],
## the value on the caption's line). Returns {card, row, content, value}.
func _text_card(parent: Control, icon_name: String, caption: String, min_height: float, icon_size: float = 31.0, number_right: bool = false) -> Dictionary:
	var parts := _card_shell(parent, icon_name, min_height, icon_size)
	var content: VBoxContainer = parts.content
	content.add_theme_constant_override("separation", 1)
	if number_right:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var caption_label := BoatUIStyle.label(caption, BoatUIStyle.font_semibold(), 14, BoatUIStyle.SECONDARY_TEXT, true)
		caption_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption_label)
		var number := BoatUIStyle.label("", BoatUIStyle.font_semibold(), 15, BoatUIStyle.CYAN)
		line.add_child(number)
		content.add_child(line)
		parts["value"] = number
		return parts
	content.add_child(BoatUIStyle.label(caption, BoatUIStyle.font_semibold(), 14, BoatUIStyle.SECONDARY_TEXT, true))
	var value := BoatUIStyle.label("", BoatUIStyle.font_body(), 15, BoatUIStyle.CYAN)
	content.add_child(value)
	parts["value"] = value
	return parts


## A card with a caption, a number on the right and a bar below. Returns {card, row, content, value, bar}.
func _bar_card(parent: Control, icon_name: String, caption: String, style: StatBar.Style, color: Color, min_height: float, icon_size: float = 31.0) -> Dictionary:
	var parts := _card_shell(parent, icon_name, min_height, icon_size)
	var content: VBoxContainer = parts.content
	content.add_theme_constant_override("separation", 6)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption_label := BoatUIStyle.label(caption, BoatUIStyle.font_semibold(), 14, BoatUIStyle.SECONDARY_TEXT, true)
	caption_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(caption_label)
	var number := BoatUIStyle.label("", BoatUIStyle.font_semibold(), 14, BoatUIStyle.CYAN)
	line.add_child(number)
	content.add_child(line)
	var bar := StatBar.new(style, color)
	content.add_child(bar)
	parts["value"] = number
	parts["bar"] = bar
	return parts


func _card_shell(parent: Control, icon_name: String, min_height: float, icon_size: float) -> Dictionary:
	var card := PanelContainer.new()
	card.custom_minimum_size.y = min_height
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var normal := BoatUIStyle.card_style(false)
	var hovered := BoatUIStyle.card_style(true)
	for style: StyleBoxFlat in [normal, hovered]:
		style.content_margin_left = 11.0
		style.content_margin_right = 11.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
	card.add_theme_stylebox_override("panel", normal)
	card.mouse_entered.connect(func() -> void: card.add_theme_stylebox_override("panel", hovered))
	card.mouse_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", normal))
	parent.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var icon_slot := CenterContainer.new()
	icon_slot.custom_minimum_size.x = icon_size + 8.0
	icon_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_slot.add_child(BoatUIStyle.icon_rect(icon_name, icon_size, BoatUIStyle.ICON_COLOR, 1.7))
	row.add_child(icon_slot)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(content)
	return {"card": card, "row": row, "content": content}


## A glass panel at [param rect] with [param padding] inside; returns the column to fill.
func _make_panel(rect: Rect2, padding: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := BoatUIStyle.panel_style()
	style.set_content_margin_all(padding)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(panel, rect)
	_body.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	return column


func _fade_line(flip: bool, width: float = 59.0) -> Control:
	var line := Control.new()
	line.custom_minimum_size = Vector2(width, 6.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void:
		var y := line.size.y * 0.5
		var steps := 24
		for i: int in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var from_x := (1.0 - t0) * line.size.x if flip else t0 * line.size.x
			var to_x := (1.0 - t1) * line.size.x if flip else t1 * line.size.x
			line.draw_line(Vector2(from_x, y), Vector2(to_x, y), Color("42749c", t1), 1.0)
		var tip_x := 0.0 if flip else line.size.x - 4.0
		line.draw_rect(Rect2(tip_x, y - 2.0, 4.0, 4.0), Color("467da5"))
	)
	return line


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


## Puts [param control] at [param rect] (design pixels). Containers also get it as their minimum.
func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	if control is Container:
		control.custom_minimum_size = rect.size


# --- Data -----------------------------------------------------------------------------------

## Updates the numbers and texts. The popup window keeps its size (the layout is fixed).
func _refresh() -> void:
	var settings := _boat.settings
	var hold := _fishing.get_hold()
	var knots := settings.to_display_knots(_boat.get_speed())
	var load_kg := hold.get_total_weight()

	_title.text = settings.boat_type.to_upper()
	_level.text = "LVL %d" % settings.level
	_boat_name.text = settings.display_name
	_boat_type.text = settings.boat_type
	_durability.text = "%d%%" % roundi(settings.durability)
	_durability_bar.value = settings.durability / 100.0
	_speed.text = "%d Knots" % roundi(knots)
	_speed_bar.value = knots / settings.max_display_knots
	_storage.text = "%d kg" % roundi(settings.storage_capacity_kg)
	_storage_bar.value = settings.storage_capacity_kg / STORAGE_BAR_MAX_KG
	_fuel.text = "%d L" % roundi(settings.fuel_capacity_l)
	_fuel_bar.value = settings.fuel_fill
	_gear.text = settings.gear_name
	_area.text = settings.area_name
	_region.text = settings.region_name

	_held.text = _format_kg(load_kg)
	_capacity.text = " / %d kg" % roundi(settings.storage_capacity_kg)
	_held_bar.value = load_kg / settings.storage_capacity_kg
	_count.text = str(hold.get_total_count())
	_count_card.tooltip_text = _count_breakdown()
	var rarest := hold.get_rarest_species()
	if rarest >= 0:
		_rarest.text = hold.get_species(rarest).display_name
		_rarest_icon.tint = hold.get_species(rarest).primary_color
		_rarest_icon.visible = true
	else:
		_rarest.text = "None yet"
		_rarest_icon.visible = false

	_status.text = STATUS_TEXT.get(_fishing.get_simulation().phase, "")
	_last_catch.text = _describe_last_catch()


## One line per species, shown when the mouse rests on the Fish Count card.
func _count_breakdown() -> String:
	var hold := _fishing.get_hold()
	var lines := PackedStringArray()
	for i: int in hold.get_species_count():
		lines.append("%s: %d" % [hold.get_species(i).display_name, hold.get_count(i)])
	return "\n".join(lines)


func _describe_last_catch() -> String:
	if _last_catch_species < 0:
		return "No catch yet this session"
	var species := _fishing.get_hold().get_species(_last_catch_species)
	var seconds := floori((Time.get_ticks_msec() - _last_catch_msec) / 1000.0)
	return "Last catch: %s, %s ago" % [species.display_name, _format_age(seconds)]


static func _format_age(seconds: int) -> String:
	if seconds < 60:
		return "%d s" % seconds
	return "%d min" % floori(seconds / 60.0)


static func _format_kg(kilograms: float) -> String:
	return "%d" % roundi(kilograms) if kilograms >= 100.0 else "%.1f" % kilograms
