#ifndef WAVES_INCLUDED
#define WAVES_INCLUDED

// Shared wave evaluation (02_WATER_RENDERING.md 2.9-2.10).
// Space: OCEAN-LOCAL XZ positions. Used by the water surface, the wall tops and
// any other shader that must follow the water.
//
// The wave data is NOT hard coded. It comes from the WaveSettings resource,
// packed by WaveSettings.pack_shape() / compute_phases() and set by
// WaveController, which also feeds the CPU sampler with the same arrays.
//
//   wave_shape[i] = (direction.x, direction.y, amplitude, wave_number)
//   wave_phase[i] = angular_speed * time + phase_offset, wrapped to [0, 2*PI)
//
// MAX_WAVES must equal WaveSettings.MAX_LAYERS (verified by tests).

const int MAX_WAVES = 6;

uniform int wave_count = 0;
uniform vec4 wave_shape[MAX_WAVES];
uniform float wave_phase[MAX_WAVES];
// Gerstner: x = choppiness, y = width of the fade at the walls, z = half size of the ocean.
// Horizontal motion fades to zero at the walls so the water never leaves the cube. x = 0 = plain sines.
uniform vec3 wave_chop = vec3(0.0, 0.6, 2.0);

// FFT sea (OceanFft). When enabled it replaces the Gerstner sum below; FftHeightField
// mirrors the displacement on the CPU.
const int MAX_FFT_CASCADES = 4;
uniform bool fft_enabled = false;
uniform int fft_cascade_count = 0;
// x = tiles per unit, y = metres -> units, z = normal scale.
uniform vec4 fft_cascades[MAX_FFT_CASCADES];
uniform float fft_choppiness = 1.0;
uniform float fft_height_limit = 0.15;
uniform sampler2DArray fft_displacements : filter_linear, repeat_enable;
uniform sampler2DArray fft_normals : filter_linear, repeat_enable;

// Slope (dh/dx, dh/dz) in xy and accumulated foam in z, at a REST position.
vec3 fft_surface_detail(vec2 rest_xz) {
	vec3 total = vec3(0.0);
	for (int i = 0; i < MAX_FFT_CASCADES; i++) {
		if (i >= fft_cascade_count) {
			break;
		}
		vec4 texel = texture(fft_normals, vec3(rest_xz * fft_cascades[i].x, float(i)));
		total += vec3(texel.xy * fft_cascades[i].z, texel.a);
	}
	return total;
}

void evaluate_fft_surface(vec2 rest_xz, out vec3 offset, out vec3 normal, out float jacobian) {
	vec3 total = vec3(0.0);
	for (int i = 0; i < MAX_FFT_CASCADES; i++) {
		if (i >= fft_cascade_count) {
			break;
		}
		if (fft_cascades[i].y > 0.0) {
			total += textureLod(fft_displacements, vec3(rest_xz * fft_cascades[i].x, float(i)), 0.0).xyz * fft_cascades[i].y;
		}
	}
	vec2 t = clamp((vec2(wave_chop.z) - abs(rest_xz)) / max(wave_chop.y, 0.001), 0.0, 1.0);
	vec2 fade = t * t * (3.0 - 2.0 * t);
	offset = vec3(total.x * fft_choppiness * fade.x, fft_height_limit * tanh(total.y / fft_height_limit), total.z * fft_choppiness * fade.y);
	vec3 detail = fft_surface_detail(rest_xz);
	normal = normalize(vec3(-detail.x, 1.0, -detail.y));
	jacobian = 1.0 - clamp(detail.z, 0.0, 1.0);
}

// height:   vertical displacement in units.
// gradient: (dh/dx, dh/dz); the surface normal is normalize(-gradient.x, 1, -gradient.y).
void evaluate_ocean(vec2 position_xz, out float height, out vec2 gradient) {
	height = 0.0;
	gradient = vec2(0.0);
	for (int i = 0; i < MAX_WAVES; i++) {
		if (i >= wave_count) {
			break;
		}
		vec4 wave = wave_shape[i];
		float phase = dot(position_xz, wave.xy) * wave.w + wave_phase[i];
		height += wave.z * sin(phase);
		gradient += wave.z * wave.w * wave.xy * cos(phase);
	}
}

// Gerstner surface point that RESTS at [rest_xz] (WaveSampler mirrors this on the CPU).
//   offset   : displacement from the rest position (xyz)
//   normal   : surface normal, pointing up
//   jacobian : area change of the surface; 1 = flat, towards 0 = squeezed into a breaking crest
void evaluate_ocean_surface(vec2 rest_xz, out vec3 offset, out vec3 normal, out float jacobian) {
	if (fft_enabled) {
		evaluate_fft_surface(rest_xz, offset, normal, jacobian);
	} else {
	float height = 0.0;
	vec2 slope = vec2(0.0);
	vec2 shift = vec2(0.0);
	vec3 stretch = vec3(0.0); // d(shift.x)/dx, d(shift.x)/dz = d(shift.y)/dx, d(shift.y)/dz
	for (int i = 0; i < MAX_WAVES; i++) {
		if (i >= wave_count) {
			break;
		}
		vec4 wave = wave_shape[i];
		float phase = dot(rest_xz, wave.xy) * wave.w + wave_phase[i];
		float s = sin(phase);
		float c = cos(phase);
		height += wave.z * s;
		slope += wave.z * wave.w * wave.xy * c;
		shift += wave_chop.x * wave.z * wave.xy * c;
		float squeeze = -wave_chop.x * wave.z * wave.w * s;
		stretch += squeeze * vec3(wave.x * wave.x, wave.x * wave.y, wave.y * wave.y);
	}
	vec2 t = clamp((vec2(wave_chop.z) - abs(rest_xz)) / max(wave_chop.y, 0.001), 0.0, 1.0);
	vec2 fade = t * t * (3.0 - 2.0 * t);
	vec2 fade_slope = -sign(rest_xz) * 6.0 * t * (1.0 - t) / max(wave_chop.y, 0.001);

	vec3 tangent_x = vec3(1.0 + stretch.x * fade.x + shift.x * fade_slope.x, slope.x, stretch.y * fade.y);
	vec3 tangent_z = vec3(stretch.y * fade.x, slope.y, 1.0 + stretch.z * fade.y + shift.y * fade_slope.y);
	offset = vec3(shift.x * fade.x, height, shift.y * fade.y);
	normal = normalize(cross(tangent_z, tangent_x));
	jacobian = tangent_x.x * tangent_z.z - tangent_z.x * tangent_x.z;
	}
}

// Height of the displaced surface ABOVE the ocean-local point [position_xz]. Gerstner moves points
// sideways, so first find which rest point ends up there.
float ocean_wave_height_at(vec2 position_xz) {
	vec2 rest = position_xz;
	vec3 offset;
	vec3 normal;
	float jacobian;
	for (int i = 0; i < 6; i++) {
		evaluate_ocean_surface(rest, offset, normal, jacobian);
		rest = position_xz - offset.xz;
	}
	evaluate_ocean_surface(rest, offset, normal, jacobian);
	return offset.y;
}

float ocean_wave_height(vec2 position_xz) {
	float height;
	vec2 gradient;
	evaluate_ocean(position_xz, height, gradient);
	return height;
}

#endif
