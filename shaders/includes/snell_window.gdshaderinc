#ifndef SNELL_WINDOW_INCLUDED
#define SNELL_WINDOW_INCLUDED

// Viewed from the water side. The sky is procedural, so the desktop never enters the image.
uniform vec3 sky_color : source_color;
uniform vec3 sky_zenith_color : source_color;
uniform float reflection_detail = 0.88;
uniform float ripple_strength = 0.08;
uniform float water_ior = 1.333;
uniform float snell_eye_depth = 1.32;

vec3 snell_sky(vec3 ray) {
	float elevation = clamp(ray.y, 0.0, 1.0);
	vec3 sky = mix(sky_color, sky_zenith_color, sqrt(elevation));
	// Project soft cloud banks onto the upper hemisphere. They distort with the same waves as the sun.
	vec2 uv = ray.xz / (0.32 + elevation);
	float bank = detail_noise(uv * 3.2).x * 0.65 + detail_noise(uv * 8.5).x * 0.35;
	float clouds = smoothstep(0.48, 0.73, bank) * smoothstep(0.0, 0.28, elevation);
	sky = mix(sky, vec3(1.0, 0.97, 0.88), clouds * 0.74);
	vec3 sun = normalize(-ocean_light_direction);
	float alignment = clamp(dot(ray, sun), 0.0, 1.0);
	float glow = pow(alignment, 26.0) + 3.0 * pow(alignment, 340.0);
	return (sky * 2.35 + vec3(1.0, 0.91, 0.72) * glow * ocean_sun_energy) * ocean_daylight_tint;
}

vec3 snell_window(vec3 p, vec3 view_dir, vec3 wave_normal, vec2 rest, float path) {
	vec3 n = wave_normal;
	if (fft_enabled) {
		vec2 slope = fft_surface_detail(rest).xy;
		n = normalize(vec3(-slope.x, 1.0, -slope.y));
	} else {
		vec2 cells = p.xz * 5.0;
		vec2 ripple = detail_noise(cells + ocean_caustic_time * vec2(0.512, 0.256)).yz;
		ripple += 0.5 * detail_noise(cells * 2.0 + ocean_caustic_time * vec2(-0.768, 0.512)).yz;
		n = normalize(n - vec3(ripple.x, 0.0, ripple.y) * ripple_strength);
	}
	n = normalize(mix(vec3(0.0, 1.0, 0.0), n, reflection_detail * 0.35));

	// The desktop camera is far outside the cube. Widen its per-pixel ray to the
	// angular field of a swimmer looking up while retaining the actual viewing tilt.
	vec3 ray = -view_dir;
	float eye_depth = max(0.1, snell_eye_depth + p.y - ocean_bounds_max.y);
	ray.xz += p.xz * max(ray.y, 0.0) / eye_depth;
	ray = normalize(ray);
	float cos_i = clamp(dot(ray, n), 0.0, 1.0);
	float discriminant = 1.0 - water_ior * water_ior * (1.0 - cos_i * cos_i);
	float cos_t = sqrt(max(0.0, discriminant));
	vec3 air = water_ior * (ray - n * cos_i) + n * cos_t;
	// Unpolarized Fresnel reflectance. Below the critical cosine all light reflects.
	float rs = (water_ior * cos_i - cos_t) / max(water_ior * cos_i + cos_t, 0.0001);
	float rp = (cos_i - water_ior * cos_t) / max(cos_i + water_ior * cos_t, 0.0001);
	float through = (1.0 - 0.5 * (rs * rs + rp * rp)) * smoothstep(0.0, 0.04, discriminant);
	vec3 reflected = reflect(ray, n);
	vec3 water = ocean_water_color(clamp(-reflected.y, 0.0, 1.0));
	vec3 radiance = water * 0.58;
	if (through > 0.0) {
		radiance = mix(radiance, snell_sky(air), through);
	}
	vec3 transmission = water_transmission(ocean_absorption, path);
	return radiance * transmission + ocean_water_color(0.7) * (vec3(1.0) - transmission);
}

#endif
