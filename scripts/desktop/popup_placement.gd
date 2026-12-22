class_name PopupPlacement
extends RefCounted
## Pure placement maths for a desktop widget that sits beside the cube window.
##
## Everything is in SCREEN pixels (the desktop). It knows nothing about the ocean: the caller
## passes the rectangle to stay next to (the cube silhouette) and the usable desktop area
## (the monitor without the taskbar).

const LEFT := 0
const RIGHT := 1


## Top-left screen position for a popup of [param popup_size].
## [param anchor]  the rectangle to stay beside (the cube silhouette on the desktop).
## [param usable]  the monitor area the popup must stay inside (taskbar excluded).
## [param gap]     empty pixels between the anchor and the popup.
## [param preferred] side tried first; the other side is used when the preferred one has no room.
## The popup is centered vertically on the anchor and clamped into [param usable]. When neither
## side has room the side with more space is used and the popup is clamped, so it may overlap the
## anchor (a very small desktop) but never leaves the usable area.
static func place(anchor: Rect2i, popup_size: Vector2i, usable: Rect2i, gap: int, preferred: int = LEFT) -> Vector2i:
	var left_x := anchor.position.x - gap - popup_size.x
	var right_x := anchor.end.x + gap
	var left_fits := left_x >= usable.position.x
	var right_fits := right_x + popup_size.x <= usable.end.x

	var side: int = preferred
	if preferred == LEFT and not left_fits and right_fits:
		side = RIGHT
	elif preferred == RIGHT and not right_fits and left_fits:
		side = LEFT
	elif not left_fits and not right_fits:
		var room_left := anchor.position.x - usable.position.x
		var room_right := usable.end.x - anchor.end.x
		side = LEFT if room_left >= room_right else RIGHT

	var x := left_x if side == LEFT else right_x
	var y := anchor.position.y + floori((anchor.size.y - popup_size.y) / 2.0)
	return Vector2i(_clamp_axis(x, popup_size.x, usable.position.x, usable.end.x), _clamp_axis(y, popup_size.y, usable.position.y, usable.end.y))


## Which side [method place] would use (for tests and the UI).
static func chosen_side(anchor: Rect2i, popup_size: Vector2i, usable: Rect2i, gap: int, preferred: int = LEFT) -> int:
	var position := place(anchor, popup_size, usable, gap, preferred)
	return LEFT if position.x + popup_size.x * 0.5 < anchor.position.x + anchor.size.x * 0.5 else RIGHT


static func _clamp_axis(value: int, extent: int, low: int, high: int) -> int:
	return clampi(value, low, maxi(low, high - extent))
