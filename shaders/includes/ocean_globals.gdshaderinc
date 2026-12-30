#ifndef OCEAN_GLOBALS_INCLUDED
#define OCEAN_GLOBALS_INCLUDED

// Uniforms shared by every material that lives inside the ocean (02_WATER_RENDERING.md 2.23).
// Set by OceanRoot from OceanConfiguration; never edit them per material by hand.
//
// They are ordinary material uniforms rather than `global uniform` parameters so the
// project needs no shader_globals entries yet. To move to globals later, change the
// keyword here (and register them in Project Settings); no other shader changes.
//
// Space: all positions and directions below are OCEAN-LOCAL unless stated otherwise.

uniform mat4 world_to_ocean = mat4(1.0);
uniform vec3 ocean_bounds_min = vec3(-2.0, -2.0, -2.0);
uniform vec3 ocean_bounds_max = vec3(2.0, 2.0, 2.0);

// Water color by vertical depth: 0 = surface, 1 = floor (02_WATER_RENDERING.md 2.16).
uniform vec3 ocean_shallow_color : source_color = vec3(0.47, 0.94, 0.88);
uniform vec3 ocean_mid_color : source_color = vec3(0.09, 0.55, 0.72);
uniform vec3 ocean_deep_color : source_color = vec3(0.06, 0.23, 0.40);

// Beer-Lambert coefficients per RGB channel, per world unit.
uniform vec3 ocean_absorption = vec3(0.75, 0.28, 0.16);
// Visibility by vertical depth: below depth_murk_start (0 = surface, 1 = floor) things fade into the
// water color; at the floor, depth_murk is the fraction lost. 0 = off.
uniform float depth_murk : hint_range(0.0, 1.0) = 0.0;
uniform float depth_murk_start : hint_range(0.0, 1.0) = 0.3;
// Color of the far boundary before the water in front of it tints it.
uniform vec3 ocean_backdrop_color : source_color = vec3(0.72, 0.95, 0.95);

// Direction the sunlight TRAVELS (normalized by users). Rotates with the diorama.
uniform vec3 ocean_light_direction = vec3(-0.35, -1.0, -0.25);
uniform float ocean_ambient : hint_range(0.0, 1.0) = 0.45;
// Time of day (DaylightSystem). Defaults = midday, so a material nobody updated looks as before.
// Strength of the directional (sun / moon) term, 0..1.
uniform float ocean_sun_energy : hint_range(0.0, 1.0) = 1.0;
// Brightness x color multiplied onto the water color, backdrop and surface; (1, 1, 1) at midday.
uniform vec3 ocean_daylight_tint = vec3(1.0);

uniform vec3 ocean_caustic_color : source_color = vec3(1.0, 0.98, 0.85);
uniform float ocean_caustic_intensity : hint_range(0.0, 3.0) = 1.2;
uniform float ocean_caustic_scale = 0.25;
// Seconds per radian of the breathing cycle, and how much the tiling changes (fraction).
uniform float ocean_caustic_slowdown = 5.0;
uniform float ocean_caustic_breathing = 0.0325;
// Simulation time wrapped to [0, 1000): every scroll offset is an integer at the wrap, so it is seamless.
uniform float ocean_caustic_time = 0.0;
uniform sampler2D ocean_caustic_map : hint_default_white, filter_linear_mipmap, repeat_enable;

// 0 final, 1 ocean position, 2 normal, 3 vertical depth, 4 optical distance,
// 5 transmission, 6 caustics, 7 wave height, 8 foam, 10 boundary mask
uniform int debug_mode : hint_range(0, 10) = 0;

#endif
