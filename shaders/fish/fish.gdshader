shader_type spatial;
render_mode unshaded, cull_disabled;

// Fish body for MultiMeshInstance3D (PROJECT_DESIGN.md 20.6-20.7).
//
// Per instance (INSTANCE_CUSTOM): x = swim phase (radians, accumulated on the CPU),
// y = individual variation 0..1, z = swim intensity 0..1, w = 1 when selected.
// Mesh data: UV.x = tail-wag mask, UV.y = position along the body (0 nose .. 1 tail tip).
//
// Shaded with the shared underwater pipeline (ocean-space light, caustics, depth, absorption),
// so fish are tinted by the water exactly like every other prop.

#include "res://shaders/includes/underwater.gdshaderinc"

uniform bool use_model_colors = false;
uniform vec3 primary_color : source_color = vec3(1.0, 0.54, 0.17);
uniform vec3 secondary_color : source_color = vec3(1.0, 1.0, 1.0);
uniform int stripe_count = 0;
uniform float color_variation : hint_range(0.0, 1.0) = 0.3;
// Sideways tail displacement at the tip, in model units (species length * fraction).
uniform bool vertical_tail = false;
uniform float tail_amplitude = 0.02;
// Phase offset along the body: radians from nose to tail tip.
uniform float body_wave = 5.0;
// Fish are small and must stay readable: they are tinted by only part of the water in front of them.
uniform float absorption_scale : hint_range(0.0, 1.0) = 0.4;
// 1 for fish lying on the boat's deck: lit by the sun and ambient only (no caustics, no water tint).
uniform float above_water : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_ocean_position;
varying vec3 v_ocean_normal;
varying vec2 v_body;
varying vec3 v_local_normal;
varying float v_variation;
varying float v_selected;

void vertex() {
	float mask = UV.x;
	float swing = sin(INSTANCE_CUSTOM.x - UV.y * body_wave);
	float beat = swing * tail_amplitude * mask * INSTANCE_CUSTOM.z;
	VERTEX.xy += vertical_tail ? vec2(0.0, beat) : vec2(beat, 0.0);

	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ocean_position = ocean_point_from_world(world_position);
	v_ocean_normal = ocean_direction_from_world((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_body = UV;
	v_local_normal = NORMAL;
	v_variation = INSTANCE_CUSTOM.y;
	v_selected = INSTANCE_CUSTOM.w;
}

void fragment() {
	float along = v_body.y;

	vec3 base = primary_color;
	if (use_model_colors) {
		base = COLOR.rgb;
	} else {
		// Lighter belly.
		base = mix(base, base + vec3(0.22), smoothstep(-0.2, -0.9, v_local_normal.y));

		// Stripes on the body, fins and tail in the secondary color.
		float body_area = smoothstep(0.10, 0.14, along) * (1.0 - smoothstep(0.80, 0.84, along));
		float stripe = stripe_count > 0 ? step(0.5, fract(along * float(stripe_count))) * body_area : 0.0;
		float fin = smoothstep(0.84, 0.88, along);
		base = mix(base, secondary_color, max(stripe, fin * 0.85));

		// Dark eye spot near the nose, on both sides.
		float eye = 1.0 - smoothstep(0.012, 0.03, abs(along - 0.14));
		float side = smoothstep(0.45, 0.7, abs(v_local_normal.x)) * (1.0 - smoothstep(0.15, 0.4, abs(v_local_normal.y)));
		base = mix(base, vec3(0.02), eye * side);
	}
	// Individual variation: brightness plus a slight channel rotation.
	base *= 0.85 + 0.3 * v_variation;
	base = mix(base, base.gbr, (v_variation - 0.5) * color_variation);

	vec3 normal = normalize(v_ocean_normal);
	if (!FRONT_FACING) {
		normal = -normal;
	}
	vec3 view_dir = ocean_view_direction(INV_VIEW_MATRIX, VIEW);
	vec3 color;
	if (above_water > 0.5) {
		color = underwater_stylized_light(base, normal);
	} else {
		color = shade_underwater_object_scaled(base, v_ocean_position, normal, view_dir, absorption_scale);
	}

	// Selection highlight: bright, slowly pulsing (whole cycles per 1000 s keep the loop seamless).
	float pulse = 0.5 + 0.5 * sin(TAU * ocean_caustic_time * 1.0);
	color += v_selected * (0.25 + 0.2 * pulse) * vec3(1.0, 0.95, 0.6);
	ALBEDO = color;
}
