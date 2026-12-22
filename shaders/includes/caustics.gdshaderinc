#ifndef CAUSTICS_INCLUDED
#define CAUSTICS_INCLUDED

#include "res://shaders/includes/ocean_globals.gdshaderinc"

// Animated projected caustics (02_WATER_RENDERING.md 2.20): two scrolling layers of a
// seamless texture sampled with OCEAN-LOCAL XZ, so the pattern is fixed to the diorama
// and stable under rotation. No light transport is simulated.

float get_caustics(vec3 ocean_position) {
	vec2 uv = ocean_position.xz * ocean_caustic_scale;
	float t = ocean_caustic_time;

	vec2 offset_a = vec2(t * 0.035, t * 0.018);
	vec2 offset_b = vec2(-t * 0.024, t * 0.030);

	float caustic_a = texture(ocean_caustic_map, uv + offset_a).r;
	float caustic_b = texture(ocean_caustic_map, uv * 1.31 + offset_b).r;

	return smoothstep(0.18, 0.75, caustic_a * caustic_b);
}

// Caustic brightness at a surface point: pattern x facing-the-sun x depth falloff x artist intensity.
// [ocean_normal] must be the surface normal pointing INTO the water volume.
float caustic_lighting(vec3 ocean_position, vec3 ocean_normal, float vertical_depth) {
	float normal_mask = max(dot(ocean_normal, vec3(0.0, 1.0, 0.0)), 0.0);
	float depth_mask = exp(-vertical_depth * 1.5);
	return get_caustics(ocean_position) * normal_mask * depth_mask * ocean_caustic_intensity;
}

#endif
