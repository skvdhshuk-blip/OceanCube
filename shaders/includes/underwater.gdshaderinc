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

uniform float night_mix = 0.0;
uniform vec3 lamp_position;
uniform vec3 lamp_color : source_color;
uniform float lamp_energy = 0.0;
uniform float lantern_shaft_length = 1.35;
uniform float lantern_shaft_strength = 0.75;

// Closest approach of the visible water segment to a narrow, tilted beam.
// Shear into beam space and compress the vertical axis to avoid end-on singularities.
vec3 lantern_scatter(vec3 p, vec3 view_dir, float path) {
	if (lamp_energy <= 0.0 || lantern_shaft_strength <= 0.0) {
		return vec3(0.0);
	}
	vec2 outward = lamp_position.xz / max(length(lamp_position.xz), 0.01);
	vec2 tilt = outward * 0.22;
	float depth = ocean_bounds_max.y - p.y;
	vec2 lateral = p.xz - lamp_position.xz - outward * 0.10 - tilt * depth;
	vec2 slope = view_dir.xz + tilt * view_dir.y;
	float stretch = 0.16 / lantern_shaft_length;
	vec3 origin = vec3(lateral, stretch * depth - 0.05);
	vec3 ray = vec3(slope, -stretch * view_dir.y);
	float t = clamp(-dot(origin, ray) / dot(ray, ray), 0.0, path);
	depth -= t * view_dir.y;
	float fade = 1.0 - smoothstep(0.0, lantern_shaft_length, depth);
	fade *= smoothstep(-0.05, 0.02, depth);
	float radius = 0.082 + 0.15 * max(depth, 0.0);
	vec2 q = (lateral + slope * t) / radius;
	float beam = exp(-dot(q, q) * 1.65);
	return lamp_color * (lamp_energy * lantern_shaft_strength * fade * beam * smoothstep(0.0, 0.2, path));
}

// Night grade: darkens the water and everything seen through it.
vec3 night_water(vec3 color) {
	return mix(color, color * vec3(0.44, 0.51, 0.29), night_mix);
}

// Composes an underwater color (PROJECT_DESIGN.md 17.3 order):
//   1. base color   2. stylized light   3. caustics   4. vertical depth darkening
//   5. optical absorption toward the water color
// Lighting is computed here, in ocean space, and the material is rendered UNSHADED, because
// absorption applied to ALBEDO alone would not affect light the engine adds afterwards.

// The shell and the light scattered toward the camera share the crest-to-trough
// palette. Apply the night grade after palette selection, independently of the style.
float underwater_paint() {
	return painted_sea ? painted_density : 0.0;
}

vec3 painted_column(float depth) {
	float light = 1.0 - smoothstep(0.0, 0.94, depth);
	return mix(painted_deep, painted_crest, light * light * 0.62);
}

vec3 ocean_water_color(float vertical_depth) {
	vec3 original = calculate_water_color(vertical_depth, ocean_shallow_color, ocean_mid_color, ocean_deep_color);
	return mix(original, painted_column(vertical_depth), underwater_paint()) * ocean_daylight_tint;
}

// Fraction of an object's own color that survives at this depth.
float depth_visibility(float vertical_depth) {
	return 1.0 - depth_murk * smoothstep(min(depth_murk_start, 0.99), 1.0, vertical_depth);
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
	// Light multiplies the ground color; the small constant keeps dark rock and kelp catching a glint.
	lit += (base_color + 0.25) * ocean_caustic_color * caustics;
	lit *= mix(1.0, 0.55, depth);

	float optical_distance = distance_to_water_boundary(ocean_position, ocean_view_dir, ocean_bounds_min, ocean_bounds_max);
	vec3 transmission = water_transmission(ocean_absorption * absorption_scale, optical_distance) * depth_visibility(depth);
	vec3 final_color = lit * transmission + ocean_water_color(depth) * (vec3(1.0) - transmission);

	if (night_mix > 0.0) {
		vec3 scattered = night_water(final_color);
		final_color = mix(final_color, scattered, clamp(absorption_scale, 0.0, 1.0));
	}
	final_color += lantern_scatter(ocean_position, ocean_view_dir, optical_distance);
	return underwater_debug_color(debug_mode, ocean_position, ocean_normal, depth, optical_distance, transmission, caustics, final_color);
}

vec3 shade_underwater_object(vec3 base_color, vec3 ocean_position, vec3 ocean_normal, vec3 ocean_view_dir) {
	return shade_underwater_object_scaled(base_color, ocean_position, ocean_normal, ocean_view_dir, 1.0);
}

#endif
