shader_type spatial;
render_mode unshaded, cull_back;

// Near water surface: animated, TRANSPARENT highlight layer (02_WATER_RENDERING.md 2.18).
// It adds Fresnel sky reflection, a sun glint and a bright rim; the water's depth and
// color come from the opaque shell and the absorption in the underwater materials behind it.
// Coordinates: VERTEX / NORMAL in vertex() are OCEAN-LOCAL (mesh space).

#include "res://shaders/includes/waves.gdshaderinc"
#include "res://shaders/includes/underwater.gdshaderinc"
#include "res://shaders/includes/surface_detail.gdshaderinc"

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

// Zenith color of the reflected sky; sky_color is its horizon.
uniform vec3 sky_zenith_color : source_color = vec3(0.45, 0.70, 0.95);
// Fine ripples: slope strength, and noise cells per unit.
uniform float ripple_strength = 0.15;
uniform float ripple_scale = 5.0;
// Foam appears where the Jacobian (wave compression) drops below foam_start.
uniform vec3 foam_color : source_color = vec3(0.96, 1.0, 1.0);
uniform float foam_amount : hint_range(0.0, 1.0) = 0.85;
uniform float foam_start = 0.82;
uniform float foam_full = 0.52;
// Width (units) of the lapping foam line along the walls.
uniform float shore_foam_width = 0.09;
// FFT sea lighting.
uniform float sun_roughness = 0.22;
uniform float scatter_strength = 0.35;
uniform vec3 scatter_color : source_color = vec3(0.20, 0.85, 0.65);

varying vec2 v_rest_xz;
varying vec3 v_ocean_position;
varying float v_height;

void vertex() {
	vec3 offset;
	vec3 normal;
	float jacobian;
	v_rest_xz = VERTEX.xz;
	evaluate_ocean_surface(v_rest_xz, offset, normal, jacobian);

	VERTEX += offset;
	NORMAL = normal;
	v_height = offset.y;
	v_ocean_position = VERTEX;
}

void fragment() {
	// Gerstner recomputes the normal per pixel; the FFT sea reads it from its maps further down,
	// so nothing is evaluated here for it.
	vec3 normal = vec3(0.0, 1.0, 0.0);
	float jacobian = 1.0;
	if (!fft_enabled) {
		vec3 offset;
		evaluate_ocean_surface(v_rest_xz, offset, normal, jacobian);
	}
	vec3 view_dir = ocean_view_direction(INV_VIEW_MATRIX, VIEW);

	// Two ripple layers scrolling against each other (ocean-local, so they rotate with the cube).
	float t = ocean_caustic_time;
	vec2 cells = v_ocean_position.xz * ripple_scale;
	vec3 ripple_a = fft_enabled ? vec3(0.0) : detail_noise(cells + t * vec2(0.512, 0.256));
	vec3 ripple_b = fft_enabled ? vec3(0.0) : detail_noise(cells * 2.0 + t * vec2(-0.768, 0.512));
	vec2 ripple_slope = (ripple_a.yz + ripple_b.yz * 0.5) * ripple_strength;
	vec3 wave_normal = normal;
	normal = normalize(normal + vec3(-ripple_slope.x, 0.0, -ripple_slope.y));
	float sea_foam = 0.0;
	if (fft_enabled) {
		// The FFT maps carry their own fine slopes and foam history; the noise ripples are not needed.
		vec3 detail = fft_surface_detail(v_rest_xz);
		wave_normal = normalize(vec3(-detail.x, 1.0, -detail.y));
		normal = wave_normal;
		sea_foam = smoothstep(0.0, 1.0, detail.z * 0.75);
		jacobian = 1.0 - clamp(detail.z, 0.0, 1.0); // foam debug view
	}

	float facing = clamp(dot(normal, view_dir), 0.0, 1.0);
	float fresnel = base_reflection + (1.0 - base_reflection) * pow(1.0 - facing, fresnel_power);

	vec3 half_vector = normalize(-normalize(ocean_light_direction) + view_dir);
	float glint = pow(max(dot(normal, half_vector), 0.0), glint_shininess) * glint_strength;

	float crest = smoothstep(crest_low, crest_high, v_height);
	vec3 water_tint = mix(ocean_mid_color, ocean_shallow_color, crest);

	// Bright rim where the surface meets the side walls.
	vec2 edge_distance = vec2(ocean_bounds_max.x - abs(v_ocean_position.x), ocean_bounds_max.z - abs(v_ocean_position.z));
	float wall_distance = min(edge_distance.x, edge_distance.y);
	float rim = 1.0 - smoothstep(0.0, rim_width, wall_distance);

	// Foam: squeezed crests, plus a lapping line at the walls that widens as the water rises.
	// Lacy pattern: thin veins along the mid level of two noise layers, plus small bubbles.
	float coarse = detail_noise(cells * 1.8 + t * vec2(0.256, -0.256)).x;
	float fine = detail_noise(cells * 4.5 + t * vec2(-0.512, 0.256)).x;
	float veins = 1.0 - smoothstep(0.04, 0.22, abs(coarse * 0.6 + fine * 0.4 - 0.5));
	float bubbles = smoothstep(0.62, 0.82, detail_noise(cells * 9.0 + t * vec2(0.768, 0.512)).x);
	float lace = max(veins, bubbles * 0.7);

	float crest_foam = (1.0 - smoothstep(foam_full, foam_start, jacobian)) * smoothstep(0.0, 0.04, v_height);
	float shore = 1.0 - smoothstep(0.0, shore_foam_width * (1.0 + v_height * 4.0), wall_distance);
	float crest_cover = crest_foam * smoothstep(0.2, 0.7, coarse + crest_foam * 0.3);
	if (fft_enabled) {
		crest_foam = sea_foam;
		crest_cover = sea_foam;
		lace = mix(lace, 1.0, sea_foam * 0.6);
	}
	float foam = max(crest_cover * lace, shore * max(lace, 0.25)) * foam_amount;

	vec3 reflected = reflect(-view_dir, normal);
	vec3 sky = mix(sky_color, sky_zenith_color, smoothstep(0.0, 0.9, reflected.y));

	vec3 color = mix(water_tint, sky, fresnel) * ocean_daylight_tint + vec3(glint * ocean_sun_energy);
	float scatter = 0.0;
	if (fft_enabled) {
		// GGX sun highlight and crest subsurface light, after GodotOceanWaves (MIT).
		vec3 sun = normalize(-ocean_light_direction);
		float n_dot_l = max(dot(normal, sun), 0.0);
		float n_dot_h = max(dot(normal, normalize(sun + view_dir)), 0.0);
		float a2 = sun_roughness * sun_roughness;
		float d = 1.0 + (a2 - 1.0) * n_dot_h * n_dot_h;
		float highlight = min(a2 / (PI * d * d) * fresnel * step(0.0, sun.y) * n_dot_l, 1.0);
		float crest = clamp(v_height / fft_height_limit * 0.5 + 0.5, 0.0, 1.0);
		scatter = crest * crest * pow(max(dot(sun, -view_dir) * 0.5 + 0.5, 0.0), 2.0) * scatter_strength;
		color = mix(water_tint, sky, fresnel) * ocean_daylight_tint + scatter_color * scatter * ocean_daylight_tint
			+ vec3(highlight * ocean_sun_energy);
		glint = highlight;
	}
	color = mix(color, rim_color * ocean_daylight_tint, rim);
	color = mix(color, foam_color * ocean_daylight_tint, foam);

	float alpha = mix(minimum_opacity, maximum_opacity, fresnel) + (1.0 - wave_normal.y) * slope_opacity + glint;
	alpha = clamp(max(alpha, rim * 0.9) + foam, 0.0, 1.0);

	if (debug_mode == 2) {
		color = normal * 0.5 + 0.5;
		alpha = 1.0;
	} else if (debug_mode == 7) {
		color = vec3(clamp(v_height * 3.0 + 0.5, 0.0, 1.0));
		alpha = 1.0;
	} else if (debug_mode == 8) {
		color = vec3(crest_foam, shore, clamp(jacobian, 0.0, 1.0) * 0.5);
		alpha = 1.0;
	}

	ALBEDO = color;
	ALPHA = alpha;
}
