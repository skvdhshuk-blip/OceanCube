#ifndef OCEAN_SPACE_INCLUDED
#define OCEAN_SPACE_INCLUDED

#include "res://shaders/includes/ocean_globals.gdshaderinc"

// World <-> ocean-local conversion (02_WATER_RENDERING.md 2.13).
// Rule: positions use w = 1 (translation applies), directions use w = 0.
// The ocean root must stay at unit scale so distances survive the conversion.

vec3 ocean_point_from_world(vec3 world_position) {
	return (world_to_ocean * vec4(world_position, 1.0)).xyz;
}

vec3 ocean_direction_from_world(vec3 world_direction) {
	return normalize((world_to_ocean * vec4(world_direction, 0.0)).xyz);
}

// Direction from the fragment toward the camera, in ocean space.
// Pass the engine's INV_VIEW_MATRIX and VIEW: with the perspective camera the direction differs per pixel (it was constant when the camera was orthographic).
vec3 ocean_view_direction(mat4 inv_view_matrix, vec3 view) {
	return ocean_direction_from_world((inv_view_matrix * vec4(view, 0.0)).xyz);
}

// 0 at the reference surface, 1 at the floor. Independent of the camera.
float ocean_vertical_depth(float ocean_y) {
	return clamp(
		(ocean_bounds_max.y - ocean_y) / max(ocean_bounds_max.y - ocean_bounds_min.y, 0.001),
		0.0, 1.0);
}

#endif
