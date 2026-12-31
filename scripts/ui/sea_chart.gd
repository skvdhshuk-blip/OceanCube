class_name SeaChart
extends Control
## A chart of the real seabed around the boat (the same SeabedMap the cube draws), north up and
## centered on the boat. It scrolls as the boat sails, just like the sea floor in the cube.
##
## Two uses:
##   * small, in the boat panel (`interactive = false`): a double click asks for the big chart;
##   * big, in the chart widget (`interactive = true`): left click sends the boat to that spot,
##     right click anchors it, the mouse wheel zooms.
## Coordinates: world units (ocean units, the same scale as the cube); north is up = world -Z.

## The player picked a destination (world XZ).
signal destination_chosen(world_point: Vector2)
## Right click: stop the boat.
signal anchor_requested
## Double click on a non-interactive chart.
signal open_requested

const MIN_RANGE := 10.0
const MAX_RANGE := 36.0
const DEEP := Color("051632")
const MID := Color("14688a")
const SHALLOW := Color("3db8b0")
const SAND := Color("71dcca")
const LAND := Color("99613a")
const BORDER := Color("28506a")
const BOAT_COLOR := Color("fff2c4")
const ROUTE_COLOR := Color("ffd166")

## World units across the width of the chart.
@export_range(10.0, 36.0, 0.5) var view_range: float = 24.0
@export var interactive: bool = false

# One texture per map: the small and the big chart share it.
static var _texture_map: SeabedMap
static var _texture: ImageTexture

var _wildlife: FishSimulation
var _map: SeabedMap
var _travel: TravelSystem
var _time: float = 0.0
var _hover := Vector2(-1.0, -1.0)
var _hovering: bool = false


func _init() -> void:
	clip_contents = true
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	custom_minimum_size = Vector2(0.0, 150.0)


func setup(map: SeabedMap, travel: TravelSystem, wildlife: FishSimulation = null) -> void:
	_wildlife = wildlife
	_map = map
	_travel = travel
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void:
		_hovering = false
	)


func _process(delta: float) -> void:
	if _map == null or not is_visible_in_tree():
		return
	_time += delta
	queue_redraw()


## World position at a point of the control (pixels).
func to_world(point: Vector2) -> Vector2:
	return _travel.get_position() + (point - size * 0.5) / _pixels_per_unit()


## Control position (pixels) of a world point.
func to_screen(world_point: Vector2) -> Vector2:
	return size * 0.5 + (world_point - _travel.get_position()) * _pixels_per_unit()


func _pixels_per_unit() -> float:
	return size.x / view_range


func _gui_input(event: InputEvent) -> void:
	if _map == null:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_hover = motion.position
		_hovering = true
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if not interactive:
		if button.button_index == MOUSE_BUTTON_LEFT and button.double_click:
			open_requested.emit()
			accept_event()
		return
	match button.button_index:
		MOUSE_BUTTON_LEFT:
			destination_chosen.emit(to_world(button.position))
			accept_event()
		MOUSE_BUTTON_RIGHT:
			anchor_requested.emit()
			accept_event()
		MOUSE_BUTTON_WHEEL_UP:
			view_range = clampf(view_range / 1.15, MIN_RANGE, MAX_RANGE)
			accept_event()
		MOUSE_BUTTON_WHEEL_DOWN:
			view_range = clampf(view_range * 1.15, MIN_RANGE, MAX_RANGE)
			accept_event()


func _draw() -> void:
	if _map == null or _travel == null:
		return
	var scale_px := _pixels_per_unit()
	var center_world := _travel.get_position()
	var half_view := size * 0.5 / scale_px

	# The sea floor: the one-period texture, repeated (the world is endless).
	var texture := _get_texture(_map)
	var period := _map.get_period()
	var texels_per_unit := float(texture.get_width()) / period
	var top_left := center_world - half_view
	draw_texture_rect_region(texture, Rect2(Vector2.ZERO, size), Rect2(top_left * texels_per_unit, half_view * 2.0 * texels_per_unit))

	_draw_grid(top_left, scale_px)
	_draw_props(center_world, half_view, scale_px)
	_draw_route(scale_px)
	_draw_boat(size * 0.5)
	_draw_visitor(scale_px)
	_draw_tag(Vector2(13, 21), "Depth %.2f u" % depth_at(center_world))
	if interactive:
		_draw_hover()
		_draw_compass()
		_draw_legend()
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 1.0)


func _draw_grid(top_left: Vector2, scale_px: float) -> void:
	# A line every 4 units (the width of the cube): a feeling for distance.
	var spacing := 4.0
	var line_color := Color(1.0, 1.0, 1.0, 0.07)
	var x := ceilf(top_left.x / spacing) * spacing
	while (x - top_left.x) * scale_px < size.x:
		var px := (x - top_left.x) * scale_px
		draw_line(Vector2(px, 0.0), Vector2(px, size.y), line_color, 1.0)
		x += spacing
	var z := ceilf(top_left.y / spacing) * spacing
	while (z - top_left.y) * scale_px < size.y:
		var py := (z - top_left.y) * scale_px
		draw_line(Vector2(0.0, py), Vector2(size.x, py), line_color, 1.0)
		z += spacing


func _draw_props(center_world: Vector2, half_view: Vector2, scale_px: float) -> void:
	var indices := PackedInt32Array()
	var locals := PackedVector2Array()
	var count := _map.collect_visible(center_world, maxf(half_view.x, half_view.y), indices, locals)
	var props := _map.settings.props
	for n: int in count:
		var i := indices[n]
		var kind := props[_map.prop_kind[i]]
		# Kelp is everywhere and tiny: it would only be noise on the chart.
		if kind.shape == SeabedPropKind.Shape.KELP:
			continue
		var point := size * 0.5 + locals[n] * scale_px
		if point.x < -4.0 or point.y < -4.0 or point.x > size.x + 4.0 or point.y > size.y + 4.0:
			continue
		var radius := clampf(0.085 * _map.prop_scale[i] * scale_px, 1.3, 4.5)
		var color := kind.color.lightened(0.2)
		color.a = 0.85
		draw_circle(point, radius, color)


func _draw_route(scale_px: float) -> void:
	if not _travel.travel.has_destination:
		return
	var target := to_screen(_travel.travel.destination)
	var from := size * 0.5
	var journey := _travel.travel
	for i: int in range(journey.leg, journey.route.size()):
		var point := to_screen(journey.route[i])
		if not from.is_equal_approx(point):
			draw_dashed_line(from, point, ROUTE_COLOR, 2.0, 8.0, true, true)
		if i < journey.route.size() - 1:
			draw_circle(point, 2.5, ROUTE_COLOR)
		from = point
	_draw_flag(target, ROUTE_COLOR, scale_px)
	if interactive:
		var distance := _travel.travel.get_distance_to_destination()
		var text := "%.1f u  ·  %s" % [distance, _format_time(_travel.travel.estimate_seconds(distance))]
		_draw_tag(target + Vector2(14.0, -10.0), text)


func _draw_flag(point: Vector2, color: Color, scale_px: float) -> void:
	var pulse := fmod(_time, 1.6) / 1.6
	draw_arc(point, 7.0 + 14.0 * pulse, 0.0, TAU, 32, Color(color, 0.7 * (1.0 - pulse)), 1.5, true)
	draw_circle(point, 4.0, color)
	draw_line(point, point + Vector2(0.0, -16.0), color, 2.0, true)
	draw_colored_polygon(PackedVector2Array([point + Vector2(0.0, -16.0), point + Vector2(11.0, -12.0), point + Vector2(0.0, -8.0)]), color)
	# The boat anchors this far from the exact spot.
	draw_arc(point, _travel.travel.arrival_radius * scale_px, 0.0, TAU, 24, Color(color, 0.5), 1.0, true)


func _draw_visitor(scale_px: float) -> void:
	if _wildlife == null or _wildlife.visitor_index < 0 or _wildlife.visitor_scale < 0.05:
		return
	var p := _wildlife.visitor_position
	var point := size * 0.5 + Vector2(p.x, p.z) * scale_px
	var label := _wildlife.visitors[_wildlife.visitor_index].display_name
	var offset := Vector2(38.0 if p.x >= 0.0 else -38.0, 32.0 if p.z >= 0.0 else -32.0)
	var ink := Color("ffad59")
	draw_line(point, point + offset, ink, 1.5, true)
	draw_circle(point, 6.0, Color("062036"))
	draw_circle(point, 4.0, ink)
	_draw_tag(point + offset + Vector2(-17, 4), label)


func _draw_boat(center: Vector2) -> void:
	var forward := _travel.travel.get_forward()
	var side := Vector2(-forward.y, forward.x)
	var pulse := fmod(_time, 3.0) / 3.0
	draw_arc(center, 14.0 + 10.0 * pulse, 0.0, TAU, 40, Color("7cdbff", 0.55 * (1.0 - pulse)), 1.5, true)
	draw_circle(center, 13.0, Color("092c4c", 0.55))
	var hull := PackedVector2Array([
		center + forward * 13.0,
		center + forward * 5.0 + side * 6.0,
		center - forward * 9.0 + side * 5.0,
		center - forward * 9.0 - side * 5.0,
		center + forward * 5.0 - side * 6.0,
	])
	draw_colored_polygon(hull, BOAT_COLOR)
	draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[4], hull[0]]), Color("092c4c"), 1.5, true)


## Depth in ocean units below mean sea level, independent of passing waves.
func depth_at(world_point: Vector2) -> float:
	return maxf(0.0, OceanBounds.SURFACE_HEIGHT - _map.height_at(world_point))


func _draw_hover() -> void:
	if not _hovering:
		return
	var world_point := to_world(_hover)
	draw_arc(_hover, 6.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.8), 1.5, true)
	draw_line(_hover - Vector2(10.0, 0.0), _hover - Vector2(3.0, 0.0), Color(1.0, 1.0, 1.0, 0.8), 1.5)
	draw_line(_hover + Vector2(10.0, 0.0), _hover + Vector2(3.0, 0.0), Color(1.0, 1.0, 1.0, 0.8), 1.5)
	var distance := world_point.distance_to(_travel.get_position())
	var eta := _format_time(_travel.travel.estimate_seconds(distance))
	var depth := depth_at(world_point)
	var label := "Exposed reef" if depth <= 0.0 else "Depth %.2f u" % depth
	_draw_tag(_hover + Vector2(14, 24), "%s   |   %.1f u away   |   %s" % [label, distance, eta])


func _draw_compass() -> void:
	var at := Vector2(size.x - 28.0, 30.0)
	draw_circle(at, 17.0, Color("041625", 0.7))
	draw_arc(at, 17.0, 0.0, TAU, 32, BORDER, 1.0, true)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -12.0), at + Vector2(4.0, 2.0), at + Vector2(-4.0, 2.0)]), Color("ff8a7a"))
	draw_string(BoatUIStyle.font_semibold(), at + Vector2(-4.5, 14.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("cfe3f2"))


func _draw_legend() -> void:
	var font := BoatUIStyle.font_body()
	var at := Vector2(14.0, size.y - 26.0)
	draw_rect(Rect2(at - Vector2(6.0, 6.0), Vector2(242.0, 32.0)), Color("041625", 0.75))
	for i: int in 48:
		var t := float(i) / 47.0
		var color := _depth_color(lerpf(_map.settings.height_low - _map.settings.basin_depth, OceanBounds.SURFACE_HEIGHT, t), _map.settings)
		draw_rect(Rect2(at + Vector2(i * 1.6, 0.0), Vector2(1.7, 7.0)), color)
	var deepest := OceanBounds.SURFACE_HEIGHT - _map.settings.height_low + _map.settings.basin_depth
	draw_string(font, at + Vector2(0, 19), "%.1f u" % deepest, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("d3e5ef"))
	draw_string(font, at + Vector2(47, 19), "0 u", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("d3e5ef"))
	draw_rect(Rect2(at + Vector2(184, 0), Vector2(8, 8)), LAND)
	draw_string(font, at + Vector2(196, 8), "Land", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("d3e5ef"))
	draw_circle(at + Vector2(98.0, 3.0), 3.0, Color("7c7f8c").lightened(0.2))
	draw_string(font, at + Vector2(105.0, 7.0), "rock", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("9fb8cb"))
	draw_circle(at + Vector2(140.0, 3.0), 3.0, Color("ff6b6b").lightened(0.2))
	draw_string(font, at + Vector2(147.0, 7.0), "coral", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("9fb8cb"))


func _draw_tag(at: Vector2, text: String) -> void:
	var font := BoatUIStyle.font_body()
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14)
	var rect := Rect2(at - Vector2(6.0, 14.0), text_size + Vector2(12.0, 8.0))
	# Keep the tag inside the chart.
	rect.position.x = clampf(rect.position.x, 2.0, maxf(2.0, size.x - rect.size.x - 2.0))
	rect.position.y = clampf(rect.position.y, 2.0, maxf(2.0, size.y - rect.size.y - 2.0))
	draw_rect(rect, Color("041625", 0.82))
	draw_rect(rect, BORDER, false, 1.0)
	draw_string(font, rect.position + Vector2(6.0, 15.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color("e7edf4"))


static func _format_time(seconds: float) -> String:
	var total := roundi(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


## Reserve dark blues for terrain below the cube and turquoise for visible reef.
static func _depth_color(h: float, settings: SeabedSettings) -> Color:
	if h >= OceanBounds.SURFACE_HEIGHT:
		return LAND
	if h > settings.height_high:
		return SAND.lerp(Color("d4fff0"), inverse_lerp(settings.height_high, OceanBounds.SURFACE_HEIGHT, h))
	var floor_y := OceanBounds.FLOOR_HEIGHT
	if h < floor_y:
		var span := maxf(floor_y - settings.height_low + settings.basin_depth, 0.001)
		return MID.lerp(DEEP, clampf((floor_y - h) / span, 0.0, 1.0))
	var t := clampf((h - floor_y) / maxf(settings.height_high - floor_y, 0.001), 0.0, 1.0)
	if t < 0.65:
		return MID.lerp(SHALLOW, t / 0.65)
	return SHALLOW.lerp(SAND, (t - 0.65) / 0.35)


## The depth picture of one period of the world, built once and shared (about 0.1 s).
static func _get_texture(map: SeabedMap) -> ImageTexture:
	if _texture != null and _texture_map == map:
		return _texture
	var n := map.size
	var image := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y: int in n:
		for x: int in n:
			var h := map.heights[y * n + x]
			var color := _depth_color(h, map.settings)
			# Light from the north-west.
			var shade := (map.heights[posmod(y - 1, n) * n + posmod(x - 1, n)] - map.heights[posmod(y + 1, n) * n + posmod(x + 1, n)]) * 5.0
			var factor := 1.0 if h >= OceanBounds.SURFACE_HEIGHT else clampf(1.0 + shade, 0.78, 1.12)
			image.set_pixel(x, y, Color(minf(color.r * factor, 1.0), minf(color.g * factor, 1.0), minf(color.b * factor, 1.0)))
	_texture = ImageTexture.create_from_image(image)
	_texture_map = map
	return _texture
