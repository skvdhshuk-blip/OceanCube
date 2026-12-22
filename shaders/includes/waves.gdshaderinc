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

float ocean_wave_height(vec2 position_xz) {
	float height;
	vec2 gradient;
	evaluate_ocean(position_xz, height, gradient);
	return height;
}

#endif
