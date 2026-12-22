class_name OceanBounds
extends RefCounted
## Ocean-local geometry constants (PROJECT_DESIGN.md section 9).
##
## Space: ocean-local (child space of DioramaPivot/OceanRoot), Y-up, units are
## world units. The same numbers are used by the Phase 1 placeholder cube and
## by the mouse-passthrough polygon, so the interactive region always matches
## what is rendered.

const SIZE := Vector3(4.0, 4.0, 4.0)
const MINIMUM := Vector3(-2.0, -2.0, -2.0)
const SURFACE_HEIGHT := 2.0
const FLOOR_HEIGHT := -2.0

## Extra headroom above the surface for wave displacement (design doc 14.1).
const WAVE_MARGIN := 0.15

## Further headroom above the surface for things that stick out of the water (boat mast).
## Only the mouse-passthrough polygon uses it; the Windows region clips anything outside it.
const PROP_HEADROOM := 0.85


## Returns the ocean bounding box in ocean-local space.
## [param top_margin] grows the box upward (+Y) only.
static func get_aabb(top_margin: float = 0.0) -> AABB:
	return AABB(MINIMUM, SIZE + Vector3(0.0, top_margin, 0.0))
