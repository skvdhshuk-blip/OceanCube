shader_type spatial;
render_mode unshaded, cull_back;

// Near water surface: animated, TRANSPARENT highlight layer (02_WATER_RENDERING.md 2.18).
// It adds Fresnel sky reflection, a sun glint and a bright rim; the water's depth and
// color come from the opaque shell and the absorption in the underwater materials behind it.
// Coordinates: VERTEX / NORMAL in vertex() are OCEAN-LOCAL (mesh space).

#include "res://shaders/includes/waves.gdshaderinc"
#include "res://shaders/includes/underwater.gdshaderinc"

uniform vec3 sky_color : source_color = vec3(0.82, 0.98, 1.0);
uniform vec3 rim_color : source_color = vec3(0.92, 1.0, 1.0);
uniform float base_reflection : hint_range(0.0, 1.0) = 0.06;
uniform float fresnel_power : hint_range(1.0, 8.0) = 4.0;
uniform float minimum_opacity : hint_range(0.0, 1.0) = 0.14;
uniform float maximum_opacity : hint_range(0.0, 1.0) = 0.85;
// Steep wave faces are tinted more so the swell reads even when looking straight down.
uniform float slope_opacity = 3.0;
uniform float glint_shininess = 90.0;
uniform float glint_strength = 0.6;
uniform float rim_width = 0.04;
uniform float crest_low = -0.06;
uniform float crest_high = 0.12;

varying vec3 v_normal;
varying vec3 v_ocean_position;
varying float v_height;

void vertex() {
	float height;
	vec2 gradient;
	evaluate_ocean(VERTEX.xz, height, gradient);

	VERTEX.y += height;
	v_normal = normalize(vec3(-gradient.x, 1.0, -gradient.y));
	NORMAL = v_normal;
	v_height = height;
	v_ocean_position = VERTEX;
}

void fragment() {
	vec3 normal = normalize(v_normal);
	vec3 view_dir = ocean_view_direction(INV_VIEW_MATRIX, VIEW);

	float facing = clamp(dot(normal, view_dir), 0.0, 1.0);
	float fresnel = base_reflection + (1.0 - base_reflection) * pow(1.0 - facing, fresnel_power);

	vec3 half_vector = normalize(-normalize(ocean_light_direction) + view_dir);
	float glint = pow(max(dot(normal, half_vector), 0.0), glint_shininess) * glint_strength;

	float crest = smoothstep(crest_low, crest_high, v_height);
	vec3 water_tint = mix(ocean_mid_color, ocean_shallow_color, crest);

	// Bright rim where the surface meets the side walls.
	vec2 edge_distance = vec2(ocean_bounds_max.x - abs(v_ocean_position.x), ocean_bounds_max.z - abs(v_ocean_position.z));
	float rim = 1.0 - smoothstep(0.0, rim_width, min(edge_distance.x, edge_distance.y));

	vec3 color = mix(water_tint, sky_color, fresnel) * ocean_daylight_tint + vec3(glint * ocean_sun_energy);
	color = mix(color, rim_color * ocean_daylight_tint, rim);

	float alpha = mix(minimum_opacity, maximum_opacity, fresnel) + (1.0 - normal.y) * slope_opacity + glint;
	alpha = clamp(max(alpha, rim * 0.9), 0.0, 1.0);

	if (debug_mode == 2) {
		color = normal * 0.5 + 0.5;
		alpha = 1.0;
	} else if (debug_mode == 7) {
		color = vec3(clamp(v_height * 3.0 + 0.5, 0.0, 1.0));
		alpha = 1.0;
	}

	ALBEDO = color;
	ALPHA = alpha;
}
