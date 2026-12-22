class_name CameraZoom
extends RefCounted
## Zoom for the perspective camera (the camera looks down -Z from (0, 0, distance)).
##
## "Size" is the visible HEIGHT, in ocean units, at the plane through the ocean center. It is the
## same number the old orthographic camera used, so saved zoom settings, zoom limits and the
## rotation sensitivity keep their meaning. Zooming moves the camera along Z (a dolly) with a fixed
## field of view, so zooming in strengthens the perspective like a real camera moving closer.
##
## At the default size 7.5 the camera is ~9.8 units away with a 42 degree field of view, which
## keeps the whole cube (bounding sphere radius 3.46) inside the window at any rotation.

const FIELD_OF_VIEW_DEGREES := 42.0


static func distance_for_size(size: float) -> float:
	return size / (2.0 * tan(deg_to_rad(FIELD_OF_VIEW_DEGREES) * 0.5))


static func get_size(camera: Camera3D) -> float:
	return 2.0 * camera.position.z * tan(deg_to_rad(camera.fov) * 0.5)


static func set_size(camera: Camera3D, size: float) -> void:
	camera.fov = FIELD_OF_VIEW_DEGREES
	camera.position.z = distance_for_size(size)
