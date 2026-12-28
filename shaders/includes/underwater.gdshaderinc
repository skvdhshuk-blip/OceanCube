#ifndef UNDERWATER_INCLUDED
#define UNDERWATER_INCLUDED

#include "res://shaders/includes/ocean_globals.gdshaderinc"
#include "res://shaders/includes/ocean_space.gdshaderinc"
#include "res://shaders/includes/water_optics.gdshaderinc"
#include "res://shaders/includes/caustics.gdshaderinc"

uniform bool painted_sea = false;
uniform float painted_density = 0.86;
uniform vec3 painted_deep : source_color = vec3(0.024, 0.20, 0.39);
uniform vec3 painted_crest : source_color = vec3(0.145, 0.90, 0.74);

uniform bool moon_visible = true;
uniform float moonlight_mix = 0.0;
uniform vec3 moonlight_color : source_color = vec3(1.0, 0.89, 0.63);
uniform float moonlight_width = 1.15;
uniform float shaft_strength = 0.85;

// The break in the cloud cover is long along Z. Coordinates are ocean-local.
float moon_opening(vec2 xz) {
	if (!moon_visible) { return 0.0; }
	vec2 q = vec2((xz.x + 0.25 - 0.18 * xz.y) / moonlight_width, xz.y * 0.43);
	return 1.0 - smoothstep(0.04, 1.4, dot(q, q));
}

// Approximate scattering with one representative point on the visible water segment.
// The opaque hit clips the segment, so nearer fish receive less haze than the far shell.
vec3 moonlit_water(vec3 color, vec3 p, vec3 view_dir, float distance_in_water) {
	if (moonlight_mix <= 0.0) {
		return color;
	}
	vec3 entry = p + view_dir * distance_in_water;
	float reach = min(distance_in_water, 1.35);
	vec3 sample_p = entry - view_dir * reach;
	float depth = max(ocean_bounds_max.y - sample_p.y, 0.0);
	vec2 source = sample_p.xz - ocean_light_direction.xz * depth * 0.7;
	float pool = moon_opening(source);
	vec2 uv = vec2(source.x * 0.52, source.y * 0.22);
	float n = texture(ocean_caustic_map, uv + vec2(0.009, -0.004) * ocean_caustic_time).r;
	float broad = texture(ocean_caustic_map, uv * 0.44 + vec2(-0.005, 0.003) * ocean_caustic_time).r;
	float beams = smoothstep(0.22, 0.85, mix(n, broad, 0.46));
	float haze = (1.0 - exp(-distance_in_water * 0.85)) * exp(-depth * 0.68);
	vec3 night = color * vec3(0.44, 0.51, 0.29);
	night += moonlight_color * vec3(0.52, 0.93, 0.83) * pool * haze * (0.035 + 0.24 * beams) * shaft_strength;
	return mix(color, night, moonlight_mix);
}

// Composes an underwater color (PROJECT_DESIGN.md 17.3 order):
//   1. base color   2. stylized light   3. caustics   4. vertical depth darkening
//   5. optical absorption toward the water color
// Lighting is computed here, in ocean space, and the material is rendered UNSHADED, because
// absorption applied to ALBEDO alone would not affect light the engine adds afterwards.

// The shell and the light scattered toward the camera share the crest-to-trough
// palette. Keep the original night treatment and the optical distance unchanged.
float underwater_paint() {
	return painted_sea ? painted_density * (1.0 - moonlight_mix) : 0.0;
}

vec3 painted_column(float depth) {
	float light = 1.0 - smoothstep(0.0, 0.94, depth);
	return mix(painted_deep, painted_crest, light * light * 0.62);
}

vec3 ocean_water_color(float vertical_depth) {
	vec3 original = calculate_water_color(vertical_depth, ocean_shallow_color, ocean_mid_color, ocean_deep_color);
	return mix(original, painted_column(vertical_depth), underwater_paint()) * ocean_daylight_tint;
}

// Half-Lambert sun term mixed with ambient, tinted by the time of day. Rotates with the diorama.
vec3 underwater_stylized_light(vec3 base_color, vec3 ocean_normal) {
	float facing = dot(ocean_normal, -normalize(ocean_light_direction)) * 0.5 + 0.5;
	return base_color * ocean_daylight_tint * mix(ocean_ambient, 1.0, facing * facing * ocean_sun_energy);
}

// Debug visualizations (02_WATER_RENDERING.md 2.24). Returns [fallback] for unhandled modes.
vec3 underwater_debug_color(
		int mode, vec3 ocean_position, vec3 ocean_normal, float vertical_depth,
		float optical_distance, vec3 transmission, float caustics, vec3 fallback) {
	if (mode == 1) {
		return (ocean_position - ocean_bounds_min) / (ocean_bounds_max - ocean_bounds_min);
	} else if (mode == 2) {
		return ocean_normal * 0.5 + 0.5;
	} else if (mode == 3) {
		return vec3(vertical_depth);
	} else if (mode == 4) {
		// 6.93 = diagonal of the four-unit cube
		return vec3(clamp(optical_distance / 6.93, 0.0, 1.0));
	} else if (mode == 5) {
		return transmission;
	} else if (mode == 6) {
		return vec3(clamp(caustics, 0.0, 1.0));
	}
	return fallback;
}

// Shades an opaque object that sits inside the water.
//   ocean_position / ocean_normal : fragment position and surface normal in ocean space
//   ocean_view_dir                : toward the camera, ocean space
// [absorption_scale] < 1 keeps small, important objects (fish) readable by letting less water tint them.
vec3 shade_underwater_object_scaled(vec3 base_color, vec3 ocean_position, vec3 ocean_normal, vec3 ocean_view_dir, float absorption_scale) {
	float depth = ocean_vertical_depth(ocean_position.y);

	vec3 lit = underwater_stylized_light(base_color, ocean_normal);
	float caustics = caustic_lighting(ocean_position, ocean_normal, depth);
	lit += ocean_caustic_color * caustics;
	lit *= mix(1.0, 0.55, depth);

	float optical_distance = distance_to_water_boundary(ocean_position, ocean_view_dir, ocean_bounds_min, ocean_bounds_max);
	vec3 transmission = water_transmission(ocean_absorption * absorption_scale, optical_distance);
	vec3 final_color = lit * transmission + ocean_water_color(depth) * (vec3(1.0) - transmission);

	if (moonlight_mix > 0.0) {
		vec3 scattered = moonlit_water(final_color, ocean_position, ocean_view_dir, optical_distance);
		final_color = mix(final_color, scattered, clamp(absorption_scale, 0.0, 1.0));
	}
	return underwater_debug_color(debug_mode, ocean_position, ocean_normal, depth, optical_distance, transmission, caustics, final_color);
}

vec3 shade_underwater_object(vec3 base_color, vec3 ocean_position, vec3 ocean_normal, vec3 ocean_view_dir) {
	return shade_underwater_object_scaled(base_color, ocean_position, ocean_normal, ocean_view_dir, 1.0);
}

#endif
