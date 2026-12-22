class_name StatBar
extends Control
## A thin progress bar: plain (rounded) or segmented (7 blocks), as in the boat panel design.
## [member value] is 0..1; it is clamped.

enum Style { PLAIN, SEGMENTED }

const TRACK := Color("142f45")
const BLUE_FILL := Color("2f8fc6")
const GREEN_FILL := Color("48a85f")
const SEGMENT_COUNT := 7
const SEGMENT_GAP := 2.0

var value: float = 0.0:
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		queue_redraw()
var bar_style: Style = Style.PLAIN
var fill_color: Color = BLUE_FILL


func _init(style: Style = Style.PLAIN, color: Color = BLUE_FILL) -> void:
	bar_style = style
	fill_color = color
	custom_minimum_size = Vector2(0.0, 8.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var radius := size.y * 0.5
	if bar_style == Style.PLAIN:
		_draw_round_rect(Rect2(Vector2.ZERO, size), TRACK, radius)
		if value > 0.0:
			_draw_round_rect(Rect2(Vector2.ZERO, Vector2(maxf(size.x * value, size.y), size.y)), fill_color, radius)
		return

	var width := (size.x - SEGMENT_GAP * (SEGMENT_COUNT - 1)) / SEGMENT_COUNT
	for i: int in SEGMENT_COUNT:
		var rect := Rect2(i * (width + SEGMENT_GAP), 0.0, width, size.y)
		_draw_round_rect(rect, TRACK, 2.0)
		# Each block fills left to right with the part of the value that falls into it.
		var fill := clampf(value * SEGMENT_COUNT - i, 0.0, 1.0)
		if fill > 0.0:
			_draw_round_rect(Rect2(rect.position, Vector2(rect.size.x * fill, rect.size.y)), fill_color, 2.0)


func _draw_round_rect(rect: Rect2, color: Color, radius: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(roundi(minf(radius, minf(rect.size.x, rect.size.y) * 0.5)))
	style.anti_aliasing = true
	draw_style_box(style, rect)
