shader_type spatial;
render_mode unshaded, cull_back;

// Near water surface: animated, TRANSPARENT highlight layer (02_WATER_RENDERING.md 2.18).
// It adds Fresnel sky reflection, a sun glint and a bright rim; the water's depth and
// color come from the opaque shell and the absorption in the underwater materials behind it.
// Coordinates: VERTEX / NORMAL in vertex() are OCEAN-LOCAL (mesh space).

#include "res://shaders/includes/waves.gdshaderinc"
#include "res://shaders/includes/underwater.gdshaderinc"
#include "res://shaders/includes/surface_detail.gdshaderinc"

// The unshaded surface receives the same hull-local lantern in ocean coordinates.
uniform vec3 lamp_position;
uniform vec3 lamp_color : source_color;
uniform float lamp_energy = 0.0;
uniform float lamp_range = 0.85;
// Optional surface treatment. Simulation, buoyancy and the opaque shell are shared.
uniform float painted_churn = 0.62;
uniform vec2 hull_forward = vec2(0.0);

uniform vec3 sky_color : source_color = vec3(0.65, 0.81, 0.90);
uniform vec3 rim_color : source_color = vec3(0.92, 1.0, 1.0);
uniform float base_reflection : hint_range(0.0, 1.0) = 0.02;
uniform float reflection_detail : hint_range(0.0, 1.0) = 0.88;
uniform float minimum_opacity : hint_range(0.0, 1.0) = 0.075;
uniform float maximum_opacity : hint_range(0.0, 1.0) = 0.65;
// Steep wave faces are tinted more so the swell reads even when looking straight down.
uniform float slope_opacity = 0.85;
uniform float glint_shininess = 90.0;
uniform float glint_strength = 0.25;
uniform float rim_width = 0.04;
uniform float crest_low = -0.06;
uniform float crest_high = 0.12;

// Zenith color of the reflected sky; sky_color is its horizon.
uniform vec3 sky_zenith_color : source_color = vec3(0.33, 0.52, 0.71);
// Fine ripples: slope strength, and noise cells per unit.
uniform float ripple_strength = 0.08;
uniform float ripple_scale = 5.0;
// Foam appears where the Jacobian (wave compression) drops below foam_start.
uniform vec3 foam_color : source_color = vec3(0.96, 1.0, 1.0);
uniform float foam_amount : hint_range(0.0, 1.0) = 0.65;
uniform float foam_start = 0.82;
uniform float foam_full = 0.52;
// Width (units) of the lapping foam line along the walls.
uniform float shore_foam_width = 0.09;
// FFT sea lighting.
uniform float sun_roughness = 0.29;
uniform float scatter_strength = 0.22;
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

	// Smooth only the optical response. Keep the actual wave normal for foam and debug.
	vec3 optical_normal = normalize(mix(vec3(0.0, 1.0, 0.0), normal, reflection_detail));
	float f = 1.0 - clamp(dot(optical_normal, view_dir), 0.0, 1.0);
	float f2 = f * f;
	float fresnel = base_reflection + (1.0 - base_reflection) * f2 * f2 * f;
	vec3 sun = normalize(-ocean_light_direction);
	float n_dot_h = max(dot(optical_normal, normalize(sun + view_dir)), 0.0);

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

	vec3 reflected = reflect(-view_dir, optical_normal);
	vec3 sky = mix(sky_color, sky_zenith_color, smoothstep(0.0, 0.9, reflected.y));

	// Choppy displacement, elevation and compression identify thin, backlit wave lips.
	// Reuse FFT foam history and the moving noise above for broken whitecap edges.
	float paint = 0.0;
	vec3 original_tint = water_tint;
	float original_foam = foam;
	if (painted_sea && moonlight_mix < 1.0) {
		vec2 shift = v_ocean_position.xz - v_rest_xz;
		float chop = smoothstep(0.004, 0.085, length(shift));
		float peak_mask = smoothstep(0.12, 0.88, crest * 0.73 + chop * 0.35 + crest_foam * 0.38);
		float through = clamp(0.5 - 0.5 * dot(sun, view_dir), 0.0, 1.0);
		float slope_light = clamp(dot(normal, sun), 0.0, 1.0);
		float thin = peak_mask * (0.51 + 0.64 * through + 0.32 * fresnel);
		vec3 body = mix(painted_deep, painted_crest, clamp(thin + slope_light * 0.055, 0.0, 1.0));
		water_tint = mix(water_tint, body, painted_density);
		paint = painted_density * (1.0 - 0.23 * peak_mask);
		float breakage = peak_mask * 0.48 + crest_foam * 0.62 + coarse * 0.23 + fine * 0.17;
		float cutoff = mix(1.24, 0.48, painted_churn);
		float caps = smoothstep(cutoff - 0.12, cutoff + 0.09, breakage) * painted_churn;
		// The boat stays centered. An oriented ellipse approximates the hull contact line.
		vec2 hull = vec2(dot(v_ocean_position.xz, hull_forward),
			dot(v_ocean_position.xz, vec2(-hull_forward.y, hull_forward.x)));
		float ring = length(hull / vec2(0.44, 0.19));
		float contact = 1.0 - smoothstep(0.04, 0.30, abs(ring - 1.0) + 0.08 * fine);
		float froth = max(caps, max(contact, shore * 0.48));
		foam = foam_amount * smoothstep(0.04, 0.78, froth * (0.41 + lace * 0.79));
	}

	vec3 color = mix(water_tint, sky, fresnel * (1.0 - 0.46 * paint)) * ocean_daylight_tint;
	float glint;
	if (fft_enabled) {
		// GGX sun highlight and crest subsurface light, after GodotOceanWaves (MIT).
		float n_dot_l = max(dot(optical_normal, sun), 0.0);
		float a2 = sun_roughness * sun_roughness;
		float d = 1.0 + (a2 - 1.0) * n_dot_h * n_dot_h;
		glint = min(a2 / (PI * d * d) * fresnel * step(0.0, sun.y) * n_dot_l, 1.0);
		float peak = clamp(v_height / fft_height_limit * 0.5 + 0.5, 0.0, 1.0);
		float backlight = max(dot(sun, -view_dir) * 0.5 + 0.5, 0.0);
		color += scatter_color * (peak * peak * backlight * backlight * scatter_strength) * ocean_daylight_tint;
	} else {
		glint = pow(n_dot_h, glint_shininess) * glint_strength;
	}
	if (painted_sea && moonlight_mix < 1.0) {
		// Nearest point on a finite sun disk to the reflected ray. Widen toward sunset.
		vec3 to_ray = reflected * max(dot(sun, reflected), 0.0) - sun;
		float radius = mix(0.24, 0.055, clamp(sun.y, 0.0, 1.0));
		vec3 nearest = normalize(sun + to_ray * min(1.0, radius / max(length(to_ray), 0.001)));
		float sheen = smoothstep(0.967, 0.999, dot(nearest, reflected));
		glint = min(1.0, glint * 0.55 + sheen * (0.19 + 0.66 * fresnel));
	}
	color += vec3(glint * ocean_sun_energy);
	color = mix(color, rim_color * ocean_daylight_tint, rim);
	color = mix(color, foam_color * ocean_daylight_tint, foam);

	// Sunlight brightens the interface without hiding the scene below it.
	float alpha = mix(minimum_opacity, maximum_opacity, fresnel);
	alpha = clamp(alpha + (1.0 - wave_normal.y) * slope_opacity, 0.0, 0.75);
	alpha = mix(alpha, 1.0, paint);
	alpha = mix(alpha, 0.9, rim);
	alpha = mix(alpha, 1.0, foam);

	if (moonlight_mix > 0.0) {
		// Reuse wave compression and the moving foam noise to break the moon path into strokes.
		float pool = moon_opening(v_ocean_position.xz);
		float facets = dot(normal.xz, vec2(0.54, 0.84));
		float gleam = smoothstep(0.08, 0.43, facets + (fine - 0.5) * 0.32);
		float thread = smoothstep(0.58, 0.86, lace * 0.44 + fine * 0.30 + crest * 0.38);
		float froth = clamp(original_foam + foam_amount * thread * (0.22 + crest_foam), 0.0, 1.0);
		vec3 night = original_tint * ocean_daylight_tint * vec3(0.12, 0.19, 0.07);
		night += vec3(0.008, 0.066, 0.044) * crest * (0.3 + pool);
		night += moonlight_color * pool * (0.055 + 0.86 * gleam + 0.04 * coarse);
		vec3 ivory = mix(vec3(0.09, 0.17, 0.15), moonlight_color, 0.15 + 0.8 * pool);
		night = mix(night, ivory, max(froth, rim * 0.32));
		color = mix(color, night, moonlight_mix);
		float coverage = 0.56 + 0.23 * fresnel + 0.20 * pool * gleam;
		alpha = mix(alpha, mix(coverage, 0.97, max(froth, rim)), moonlight_mix);
	}

	if (lamp_energy > 0.0) {
		vec3 to_lamp = lamp_position - v_ocean_position;
		float dist = max(length(to_lamp), 0.001);
		vec3 light_dir = to_lamp / dist;
		float falloff = 1.0 - smoothstep(0.0, lamp_range, dist);
		float shine = pow(max(dot(reflected, light_dir), 0.0), 12.0);
		float diffuse = max(dot(normal, light_dir), 0.0);
		color += lamp_color * lamp_energy * falloff * falloff * (diffuse + 3.0 * shine);
	}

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
