shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

// Basic boat wake (PROJECT_DESIGN.md 19.6): a flat strip behind the stern with a V-shaped foam
// pattern, lifted onto the animated surface per vertex. The mesh is static; only the shader moves.
//
// The wake node is a child of the boat's yaw frame: no pitch/roll, resting on the undisturbed water
// level, so a local Y is the wave displacement. XZ is converted to ocean space first, so the height
// always matches the water under it, whatever the diorama rotation.

#include "res://shaders/includes/waves.gdshaderinc"
#include "res://shaders/includes/ocean_space.gdshaderinc"

uniform vec3 foam_color : source_color = vec3(0.95, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.7;
uniform float lift = 0.02;

varying vec2 v_uv;
varying vec2 v_ocean_xz;

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 ocean_position = ocean_point_from_world(world_position);
	VERTEX.y += ocean_wave_height_at(ocean_position.xz) + lift;
	v_uv = UV;
	v_ocean_xz = ocean_position.xz;
}

void fragment() {
	float u = v_uv.x;
	float v = v_uv.y;
	// Scroll in whole cycles per 1000 s so the pattern does not jump when the clock wraps.
	float cycles = ocean_caustic_time * 0.6;

	float arms = exp(-pow((abs(u) - 0.85) / 0.13, 2.0));
	float center_band = 1.0 - smoothstep(0.0, 0.6, abs(u));
	float ripples = 0.5 + 0.5 * sin(v * 38.0 + u * 6.0 - TAU * cycles);
	float bow_foam = (1.0 - smoothstep(0.0, 0.12, v)) * (1.0 - smoothstep(0.5, 1.0, abs(u)));

	float fade = pow(1.0 - v, 1.5);
	float alpha = (arms * 0.9 + center_band * ripples * 0.55 + bow_foam) * fade * strength;

	// The wake trails behind the boat and would poke out of the walls at the ends of the route:
	// fade it out before it reaches them so nothing is ever drawn over the desktop.
	vec2 wall_distance = ocean_bounds_max.xz - abs(v_ocean_xz);
	alpha *= smoothstep(0.02, 0.14, min(wall_distance.x, wall_distance.y));

	ALBEDO = foam_color;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
