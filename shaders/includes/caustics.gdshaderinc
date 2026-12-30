#ifndef CAUSTICS_INCLUDED
#define CAUSTICS_INCLUDED

#include "res://shaders/includes/ocean_globals.gdshaderinc"

// Animated projected caustics: two reads of one seamless black and white web texture whose tiling
// breathes in opposite phase (sin / cos), the second read with swapped axes, multiplied together.
// Only where both webs overlap does light focus, so the lines knot, split and drift like real ones.
// Sampled in OCEAN-LOCAL space, so the pattern belongs to the diorama and is stable under rotation.
//
// Caustics are light landing on something: seabed, props, fish. The water shell is not a surface,
// so it must never call caustic_lighting(); where the bed drops out of the cube there are none.

// [uv] in texture repeats; [grad_x] / [grad_y] its screen derivatives, so this may run inside a branch.
float caustic_pattern(vec2 uv, vec2 grad_x, vec2 grad_y) {
	float t = ocean_caustic_time;
	// Nearest speed with a whole number of cycles per 1000 s, so the clock wrap is seamless.
	float speed = TAU * max(round(1000.0 / (TAU * ocean_caustic_slowdown)), 1.0) / 1000.0;
	vec2 uv_a = uv * (1.0 + sin(t * speed) * ocean_caustic_breathing) + t * vec2(0.012, 0.006);
	vec2 uv_b = uv * (1.0 + cos(t * speed) * ocean_caustic_breathing) + t * vec2(-0.008, 0.010);

	float web_a = textureGrad(ocean_caustic_map, uv_a, grad_x, grad_y).r;
	float web_b = textureGrad(ocean_caustic_map, uv_b.yx, grad_x.yx, grad_y.yx).r;
	// Cubing thins the web to bright filaments with dark water between them.
	float focus = web_a * web_b;
	return min(focus * focus * focus * 2.6, 1.6);
}

// Caustic brightness at a surface point: pattern x facing up x depth falloff x artist intensity.
// [ocean_normal] must be the surface normal pointing INTO the water volume.
float caustic_lighting(vec3 ocean_position, vec3 ocean_normal, float vertical_depth) {
	// Follow the sun ray back up to the water surface, so the web slides over slopes and props
	// instead of smearing down them. The clamp keeps a low sun from stretching it.
	vec3 light = normalize(ocean_light_direction);
	vec2 entry = ocean_position.xz
		+ light.xz / min(light.y, -0.35) * (ocean_bounds_max.y - ocean_position.y);
	vec2 uv = entry * ocean_caustic_scale;
	vec2 grad_x = dFdx(uv);
	vec2 grad_y = dFdy(uv);

	float strength = max(ocean_normal.y, 0.0) * exp(-vertical_depth * 1.5) * ocean_caustic_intensity;
	// Undersides, cut sides and the night skip both texture reads.
	if (strength < 0.004 || ocean_position.y < ocean_bounds_min.y) {
		return 0.0;
	}
	return caustic_pattern(uv, grad_x, grad_y) * strength;
}

#endif
