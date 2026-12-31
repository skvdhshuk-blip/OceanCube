shader_type spatial;
render_mode unshaded, cull_disabled;

// Rocks, coral and kelp standing on the seabed (MultiMesh, one per kind).
// Per instance: COLOR.rgb = tint, COLOR.a = individual phase 0..1 (kelp sway).
// The mesh is centered on its origin, so VERTEX.y / mesh_height + 0.5 is how far up the vertex is.

#include "res://shaders/includes/underwater.gdshaderinc"

// Sideways sway of the top of the mesh in model units; 0 = rigid.
uniform float absorption_scale = 1.0;
uniform float sway = 0.0;
uniform float mesh_height = 1.0;
// Seconds for one sway cycle; the clock wraps at 1000 s, so keep 1000 / cycle_seconds a whole number.
uniform float cycle_seconds = 5.0;

varying vec3 v_ocean_position;
varying vec3 v_ocean_normal;
varying vec3 v_tint;

void vertex() {
	float up = clamp(VERTEX.y / mesh_height + 0.5, 0.0, 1.0);
	float phase = COLOR.a * TAU;
	VERTEX.x += sway * up * up * sin(TAU * ocean_caustic_time / cycle_seconds + phase + up * 1.5);
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ocean_position = ocean_point_from_world(world_position);
	v_ocean_normal = ocean_direction_from_world((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Keep the sunlit tips legible against the blue water at desktop scale.
	v_tint = COLOR.rgb * mix(1.0, 2.0, up);
}

void fragment() {
	// Leave the opaque water shell visible where the reef falls below the cube.
	if (v_ocean_position.y < ocean_bounds_min.y) {
		discard;
	}
	vec3 normal = normalize(v_ocean_normal);
	if (!FRONT_FACING) {
		normal = -normal;
	}
	vec3 view_dir = ocean_view_direction(INV_VIEW_MATRIX, VIEW);
	// Darker toward the foot so the props sit in the sand instead of floating over it.
	float foot = clamp((v_ocean_position.y + 2.0) * 1.2, 0.0, 1.0);
	vec3 base = v_tint * mix(0.7, 1.0, foot);
	ALBEDO = shade_underwater_object_scaled(base, v_ocean_position, normal, view_dir, absorption_scale);
}
