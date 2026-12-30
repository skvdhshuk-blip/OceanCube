shader_type spatial;
render_mode unshaded, cull_front;

// Opaque far boundary of the water volume (02_WATER_RENDERING.md 2.21).
//
// Rendered from the BACK faces of the closed ocean mesh, so the camera sees through the
// nearest boundary and gets the opposite one. It guarantees every pixel inside the
// silhouette is opaque (alpha 1): the desktop can never show through the water.
//
// It deforms with the same wave function as the surface and walls (vertex color R is the
// displacement mask, 1 on the top cap and wall tops), so the far top cap seen from below
// moves with the visible water. No ALPHA is written: it stays in the opaque pass.
//
// Used for two instances: the surface mesh (is_surface = true, needs displaced normals) and
// the wall + floor mesh.

#include "res://shaders/includes/waves.gdshaderinc"
#include "res://shaders/includes/underwater.gdshaderinc"

uniform bool is_surface = false;

varying vec3 v_ocean_position;
varying vec3 v_inward_normal;   // pointing into the water volume
varying float v_height;

void vertex() {
	vec3 offset;
	vec3 wave_normal;
	float jacobian;
	evaluate_ocean_surface(VERTEX.xz, offset, wave_normal, jacobian);

	vec3 normal = is_surface ? wave_normal : NORMAL;
	v_height = offset.y * COLOR.r;
	VERTEX += offset * COLOR.r;
	v_ocean_position = VERTEX; // mesh space of the ocean meshes IS ocean space
	v_inward_normal = -normal;
}

void fragment() {
	vec3 view_dir = ocean_view_direction(INV_VIEW_MATRIX, VIEW);
	vec3 p = v_ocean_position;
	vec3 inward = normalize(v_inward_normal);

	float depth = ocean_vertical_depth(p.y);
	// The whole water column in front of this far point is the optical distance.
	float optical_distance = distance_to_water_boundary(p, view_dir, ocean_bounds_min, ocean_bounds_max);

	vec3 backdrop = mix(ocean_backdrop_color, painted_column(depth), underwater_paint())
		* ocean_daylight_tint * mix(1.0, 0.55, depth);
	// No caustics here: this boundary is open water, not ground. The seabed and the props draw their
	// own, so where the bed drops below the cube the pattern ends with it.

	vec3 transmission = water_transmission(ocean_absorption, optical_distance) * depth_visibility(depth);
	vec3 color = backdrop * transmission + ocean_water_color(depth) * (vec3(1.0) - transmission);

	color = night_water(color) + lantern_scatter(p, view_dir, optical_distance);

	if (debug_mode == 7) {
		color = vec3(clamp(v_height * 3.0 + 0.5, 0.0, 1.0));
	} else if (debug_mode == 10) {
		color = vec3(0.0, 0.0, 1.0); // far boundary
	} else {
		color = underwater_debug_color(debug_mode, p, inward, depth, optical_distance, transmission, 0.0, color);
	}
	ALBEDO = color;
}
