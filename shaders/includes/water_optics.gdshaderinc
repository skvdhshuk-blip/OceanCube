#ifndef WATER_OPTICS_INCLUDED
#define WATER_OPTICS_INCLUDED

// Pure optics functions (02_WATER_RENDERING.md 2.14-2.16). No uniforms and no built-ins on
// purpose: they can be unit-tested on the GPU against a CPU reference
// (tests/ocean/inspect_water_optics.gd).

// Distance travelled from [position] along [direction] until the ray leaves the box.
// [direction] must be normalized. [position] is assumed inside or on the box; outside
// positions return 0. For an underwater fragment, pass the direction TOWARD the camera:
// the result is the water the view ray crosses (the optical distance), not the
// distance to the camera.
float distance_to_water_boundary(vec3 position, vec3 direction, vec3 box_min, vec3 box_max) {
	float distance_to_exit = 100000.0;

	if (abs(direction.x) > 0.00001) {
		float boundary_x = direction.x > 0.0 ? box_max.x : box_min.x;
		distance_to_exit = min(distance_to_exit, (boundary_x - position.x) / direction.x);
	}
	if (abs(direction.y) > 0.00001) {
		float boundary_y = direction.y > 0.0 ? box_max.y : box_min.y;
		distance_to_exit = min(distance_to_exit, (boundary_y - position.y) / direction.y);
	}
	if (abs(direction.z) > 0.00001) {
		float boundary_z = direction.z > 0.0 ? box_max.z : box_min.z;
		distance_to_exit = min(distance_to_exit, (boundary_z - position.z) / direction.z);
	}
	return max(distance_to_exit, 0.0);
}

// T = exp(-sigma * d), per channel.
vec3 water_transmission(vec3 absorption, float optical_distance) {
	return exp(-absorption * max(optical_distance, 0.0));
}

// C_final = C_object * T + C_water * (1 - T). The second term is an artistic
// approximation of in-scattering.
vec3 apply_water_absorption(vec3 object_color, vec3 water_color, vec3 absorption, float optical_distance) {
	vec3 transmission = water_transmission(absorption, optical_distance);
	return object_color * transmission + water_color * (vec3(1.0) - transmission);
}

// Three-stop vertical gradient; depth 0 = surface, 1 = floor.
vec3 calculate_water_color(float depth, vec3 shallow_color, vec3 middle_color, vec3 deep_color) {
	vec3 upper_color = mix(shallow_color, middle_color, smoothstep(0.0, 0.55, depth));
	return mix(upper_color, deep_color, smoothstep(0.45, 1.0, depth));
}

#endif
