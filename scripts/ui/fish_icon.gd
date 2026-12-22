class_name FishIcon
extends Control
## A small side-view fish drawn from polygons, tinted with a species color. Used for the "rarest
## catch" card of the boat panel (same silhouette as the reference design's golden tuna).

const DESIGN_SIZE := Vector2(100.0, 60.0)
const BODY: Array[Vector2] = [Vector2(5, 32), Vector2(18, 12), Vector2(45, 16), Vector2(62, 17), Vector2(79, 30), Vector2(61, 44), Vector2(39, 43), Vector2(18, 43)]
const TAIL: Array[Vector2] = [Vector2(70, 28), Vector2(94, 10), Vector2(87, 30), Vector2(95, 48), Vector2(70, 35)]
const DORSAL: Array[Vector2] = [Vector2(35, 19), Vector2(46, 5), Vector2(56, 19)]
const BELLY_FIN: Array[Vector2] = [Vector2(43, 39), Vector2(54, 53), Vector2(58, 38)]

var tint := Color("dcc280"):
	set(color):
		tint = color
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(41.0, 26.0)


func _draw() -> void:
	var scale_factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var offset := (size - DESIGN_SIZE * scale_factor) * 0.5
	var dark := tint.darkened(0.45)
	var fin := tint.darkened(0.3)
	_polygon(TAIL, fin, scale_factor, offset)
	_polygon(DORSAL, fin, scale_factor, offset)
	_polygon(BELLY_FIN, dark, scale_factor, offset)
	# Body: darker on top and bottom, lighter along the middle, like the reference.
	var outline := PackedVector2Array()
	var colors := PackedColorArray()
	for point: Vector2 in _smooth_body():
		outline.append(offset + point * scale_factor)
		colors.append(dark.lerp(tint.lightened(0.1), 1.0 - clampf(absf(point.y - 30.0) / 14.0, 0.0, 1.0)))
	draw_polygon(outline, colors)
	draw_polyline(outline + PackedVector2Array([outline[0]]), tint.lightened(0.2), 1.0, true)
	draw_line(offset + Vector2(10, 33) * scale_factor, offset + Vector2(71, 32) * scale_factor, tint.lightened(0.45), 1.5, true)
	draw_circle(offset + Vector2(19, 27) * scale_factor, 3.4 * scale_factor, Color("12191b"))
	draw_circle(offset + Vector2(18, 26) * scale_factor, 1.0 * scale_factor, Color.WHITE)


func _polygon(points: Array[Vector2], color: Color, scale_factor: float, offset: Vector2) -> void:
	var scaled := PackedVector2Array()
	for point: Vector2 in points:
		scaled.append(offset + point * scale_factor)
	draw_colored_polygon(scaled, color)


## The body outline of the reference (four quadratic curves), sampled into points.
static func _smooth_body() -> PackedVector2Array:
	var curves: Array = [
		[Vector2(5, 32), Vector2(18, 12), Vector2(45, 16)],
		[Vector2(45, 16), Vector2(62, 17), Vector2(79, 30)],
		[Vector2(79, 30), Vector2(61, 44), Vector2(39, 43)],
		[Vector2(39, 43), Vector2(18, 43), Vector2(5, 32)],
	]
	var points := PackedVector2Array()
	for curve: Array in curves:
		var a: Vector2 = curve[0]
		var b: Vector2 = curve[1]
		var c: Vector2 = curve[2]
		for i: int in 10:
			var t := float(i) / 10.0
			points.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return points
