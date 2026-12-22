shader_type canvas_item;

// GPU side of the optics parity check (tests/ocean/inspect_water_optics.gd).
// Includes the PURE optics file, so the exact production code is what gets tested.
// Pixel column = direction index (16), pixel row = position index (8).
// Output is value * inv_scale encoded in two 8-bit channels (R = high, G = low).

#include "res://shaders/includes/water_optics.gdshaderinc"

uniform vec3 probe_directions[16];
uniform vec3 probe_positions[8];
uniform vec3 box_min = vec3(-2.0, -2.0, -2.0);
uniform vec3 box_max = vec3(2.0, 2.0, 2.0);
uniform vec3 absorption = vec3(0.75, 0.28, 0.16);
uniform vec3 object_color = vec3(0.9, 0.6, 0.3);
uniform vec3 water_color = vec3(0.1, 0.4, 0.6);
// 0 distance, 1..3 blended color R/G/B
uniform int mode = 0;
uniform float inv_scale = 0.125;

void fragment() {
	int column = int(floor(UV.x * 16.0));
	int row = int(floor(UV.y * 8.0));
	vec3 direction = normalize(probe_directions[column]);
	vec3 position = probe_positions[row];
	float distance_value = distance_to_water_boundary(position, direction, box_min, box_max);

	float value = distance_value;
	float scale = inv_scale;
	if (mode > 0) {
		vec3 blended = apply_water_absorption(object_color, water_color, absorption, distance_value);
		value = mode == 1 ? blended.r : (mode == 2 ? blended.g : blended.b);
		scale = 1.0;
	}
	float encoded = clamp(value * scale, 0.0, 0.99999) * 255.0;
	float high = floor(encoded);
	COLOR = vec4(high / 255.0, fract(encoded), 0.0, 1.0);
}
