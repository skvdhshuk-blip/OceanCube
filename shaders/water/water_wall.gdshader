shader_type spatial;
render_mode unshaded, cull_back;

// Near boundary: four walls + floor seen from OUTSIDE. Almost invisible: a faint water tint
// plus thin bright edge lines, so the volume reads as a cutaway of ocean, not a glass tank
// (PROJECT_DESIGN.md 16.5). What you see through it is the shell and the underwater props.
//
// The top edge follows the SAME wave function as the surface (vertex color R = 1 on the top
// row, 0 elsewhere), so the boundary stays connected while the water moves.

#include "res://shaders/includes/waves.gdshaderinc"
#include "res://shaders/includes/underwater.gdshaderinc"

uniform vec3 edge_color : source_color = vec3(0.88, 1.0, 1.0);
uniform float tint_alpha : hint_range(0.0, 1.0) = 0.05;
uniform float edge_width = 0.035;
uniform float edge_alpha : hint_range(0.0, 1.0) = 0.85;

varying vec3 v_ocean_position;  // before wave displacement
varying vec3 v_normal;
varying float v_mask;
varying float v_height;

void vertex() {
	v_ocean_position = VERTEX;
	v_normal = NORMAL;
	v_mask = COLOR.r;

	vec3 offset;
	vec3 normal;
	float jacobian;
	evaluate_ocean_surface(VERTEX.xz, offset, normal, jacobian);
	v_height = offset.y * COLOR.r;
	VERTEX += offset * COLOR.r;
}

void fragment() {
	float depth = ocean_vertical_depth(v_ocean_position.y);

	// Distance to the nearest edge of THIS wall: ignore the axis the wall is perpendicular to.
	vec3 plane_distance = ocean_bounds_max - abs(v_ocean_position);
	vec3 across = step(0.5, abs(v_normal));
	plane_distance = mix(plane_distance, vec3(1000.0), across);
	float edge_distance = min(plane_distance.x, min(plane_distance.y, plane_distance.z));
	float edge = 1.0 - smoothstep(0.0, edge_width, edge_distance);

	vec3 color = mix(ocean_water_color(depth), edge_color * ocean_daylight_tint, edge);
	float alpha = clamp(tint_alpha + edge * edge_alpha, 0.0, 1.0);

	if (debug_mode == 7) {
		color = vec3(clamp(v_height * 3.0 + 0.5, 0.0, 1.0));
		alpha = 1.0;
	} else if (debug_mode == 10) {
		color = vec3(v_mask);
		alpha = 1.0;
	} else if (debug_mode == 3) {
		color = vec3(depth);
		alpha = 1.0;
	}

	ALBEDO = color;
	ALPHA = alpha;
}
