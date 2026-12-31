shader_type spatial;
render_mode unshaded, cull_disabled;

// The sea floor: one static grid, lifted by a tileable height map. The map is sampled at
// (local XZ + world_offset) / period, so changing world_offset slides the whole floor under the
// boat without touching the mesh. SeabedMap.height_at() reads the same image on the CPU.
//
// Vertex colors from SeabedMeshBuilder: r = lift to the map height, b = skirt (cut side of the block).
// Lit and tinted by the shared underwater pipeline, so it takes absorption, caustics and depth like any prop.

#include "res://shaders/includes/underwater.gdshaderinc"
#include "res://shaders/includes/waves.gdshaderinc"

uniform sampler2D height_map : filter_linear, repeat_enable;
// World position of the cube center, wrapped into [0, period) by the CPU.
uniform vec2 world_offset = vec2(0.0);
uniform float period = 32.0;
// Ripple waves per period along X and Z; whole numbers, so the ripples tile with the map.
uniform vec2 ripple_cycles = vec2(80.0, 34.0);
uniform float wave_margin;
uniform float height_low = -1.95;
uniform float height_high = -1.32;
uniform vec3 low_color : source_color = vec3(0.62, 0.52, 0.36);
uniform vec3 high_color : source_color = vec3(0.95, 0.86, 0.6);
uniform vec3 slope_color : source_color = vec3(0.45, 0.42, 0.4);

varying vec3 v_ocean_position;
varying vec3 v_ocean_normal;
varying vec2 v_world_xz;
varying float v_height;
varying float v_skirt;

float seabed_height(vec2 world_xz) {
	return textureLod(height_map, world_xz / period, 0.0).r;
}

void vertex() {
	vec2 world_xz = VERTEX.xz + world_offset;
	v_world_xz = world_xz;
	v_skirt = COLOR.b;
	vec3 normal = NORMAL;
	float h = seabed_height(world_xz);
	if (COLOR.r > 0.5) {
		VERTEX.y = h;
	}
	if (COLOR.b < 0.5) {
		float e = 0.06;
		float dx = seabed_height(world_xz + vec2(e, 0.0)) - seabed_height(world_xz - vec2(e, 0.0));
		float dz = seabed_height(world_xz + vec2(0.0, e)) - seabed_height(world_xz - vec2(0.0, e));
		normal = normalize(vec3(-dx / (2.0 * e), 1.0, -dz / (2.0 * e)));
	}
	v_height = h;
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ocean_position = ocean_point_from_world(world_position);
	v_ocean_normal = ocean_direction_from_world((MODEL_MATRIX * vec4(normal, 0.0)).xyz);
}

void fragment() {
	// Leave the opaque water shell visible where the reef falls below the cube.
	if (v_ocean_position.y < ocean_bounds_min.y) {
		discard;
	}
	vec3 normal = normalize(v_ocean_normal);
	float t = clamp((v_height - height_low) / (height_high - height_low), 0.0, 1.0);
	vec3 base = mix(low_color, high_color, t);

	// Sand ripples: a whole number of waves per period in both axes, so the pattern tiles with the map.
	float ripple = sin(TAU * (v_world_xz.x * ripple_cycles.x + v_world_xz.y * ripple_cycles.y) / period);
	float flat_ground = smoothstep(0.85, 0.97, normal.y);
	base *= 1.0 + 0.05 * ripple * flat_ground;
	// Steep flanks show rock.
	base = mix(slope_color, base, smoothstep(0.55, 0.85, normal.y));
	if (v_skirt > 0.5) {
		// The cut side of the block: darker toward the bottom.
		base = mix(base, low_color * 0.5, clamp((v_height - v_ocean_position.y) * 1.5, 0.0, 0.8));
	}

	vec3 view_dir = ocean_view_direction(INV_VIEW_MATRIX, VIEW);
	// Limestone layers and moss over the taller reef. Use world XZ so the strata travel with it.
	float y = v_ocean_position.y;
	vec2 tile = fract(v_world_xz / period) * TAU;
	float cracks = sin(dot(tile, vec2(82.0, 61.0)) + 8.0 * y) * cos(dot(tile, vec2(35.0, -96.0)) - 12.0 * y);
	float strata = sin(16.0 * y + 2.1 * sin(dot(tile, vec2(15.0, 20.0))) + cracks);
	vec3 stone = mix(vec3(0.105, 0.12, 0.135), vec3(0.42, 0.35, 0.25), 0.5 + 0.33 * strata);
	stone = mix(stone, vec3(0.23, 0.41, 0.09), smoothstep(0.38, 0.84, normal.y + cracks * 0.26));
	stone *= 0.9 + 0.25 * cracks;
	base = mix(base, stone, smoothstep(height_high - 0.12, height_high + 0.38, y));
	float relative = y - ocean_bounds_max.y;
	if (abs(relative) < wave_margin) {
		relative -= ocean_wave_height_at(v_ocean_position.xz);
	}
	if (relative > 0.0) {
		ALBEDO = underwater_stylized_light(base * mix(0.53, 1.0, smoothstep(0.0, 0.14, relative)), normal);
	} else {
		ALBEDO = shade_underwater_object(base, v_ocean_position, normal, view_dir);
	}
}
