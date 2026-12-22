class_name BuoyancySolver
extends RefCounted
## Four-point buoyancy (PROJECT_DESIGN.md 19.4). Pure math: it knows nothing about nodes,
## rendering or the diorama. Everything is in OCEAN-LOCAL space, which is why rotating the
## whole diorama cannot change the result.
##
## Boat convention: forward is local -Z, right is local +X, yaw is about +Y.
## Orientation = Basis.from_euler(Vector3(pitch, yaw, roll), EULER_ORDER_YXZ):
## positive pitch raises the bow, positive roll raises the right side.


## Returns Vector3(height, pitch, roll) for a boat centered at [param center] (ocean XZ)
## heading [param yaw]. [param sample_height] is a Callable(Vector2) -> float.
static func solve(
	sample_height: Callable,
	center: Vector2,
	yaw: float,
	length: float,
	width: float,
) -> Vector3:
	var forward := forward_vector(yaw)
	# Local +X rotated by yaw about +Y: (cos yaw, -sin yaw) in (X, Z).
	var right := Vector2(cos(yaw), -sin(yaw))

	var front: float = sample_height.call(center + forward * (length * 0.5))
	var back: float = sample_height.call(center - forward * (length * 0.5))
	var right_h: float = sample_height.call(center + right * (width * 0.5))
	var left_h: float = sample_height.call(center - right * (width * 0.5))

	var height := (front + back + right_h + left_h) * 0.25
	var pitch := atan2(front - back, length)
	var roll := atan2(right_h - left_h, width)
	return Vector3(height, pitch, roll)


## Horizontal (XZ) direction the boat faces for [param yaw].
static func forward_vector(yaw: float) -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


static func orientation(yaw: float, pitch: float, roll: float) -> Quaternion:
	return Quaternion(Basis.from_euler(Vector3(pitch, yaw, roll), EULER_ORDER_YXZ))
