shader_type canvas_item;

// Test-only. Evaluates the SHARED wave include (the same file the water shaders
// use) over a square of ocean-local XZ and encodes the result in two 8-bit
// channels (about 16 bits of precision) so it can be compared with the CPU sampler.
//   mode 0 = height, 1 = dh/dx, 2 = dh/dz, 3/4 = Gerstner offset x/z, 5 = height above the point. Encoded range: [-0.5, 0.5].

#include "res://shaders/includes/waves.gdshaderinc"

uniform int mode = 0;
uniform vec2 area_min = vec2(-2.0, -2.0);
uniform vec2 area_size = vec2(4.0, 4.0);

void fragment() {
	vec2 position_xz = area_min + UV * area_size;
	float height;
	vec2 gradient;
	evaluate_ocean(position_xz, height, gradient);

	float value = height;
	if (mode == 1) {
		value = gradient.x;
	} else if (mode == 2) {
		value = gradient.y;
	}

	vec3 offset;
	vec3 normal;
	float jacobian;
	evaluate_ocean_surface(position_xz, offset, normal, jacobian);
	if (mode == 3) {
		value = offset.x;
	} else if (mode == 4) {
		value = offset.z;
	} else if (mode == 5) {
		value = ocean_wave_height_at(position_xz);
	}

	float scaled = clamp(value + 0.5, 0.0, 0.999999) * 255.0;
	COLOR = vec4(floor(scaled) / 255.0, fract(scaled), 0.0, 1.0);
}
