shader_type spatial;
render_mode unshaded;

// Opaque object inside the water: stylized ocean-space light, caustics, vertical depth
// darkening and Beer-Lambert absorption by optical distance (02_WATER_RENDERING.md 2.17).
// Unshaded on purpose: all lighting happens in underwater.gdshaderinc so absorption can act on
// the final lit color. Works at any model transform and any diorama rotation because every
// calculation is done in ocean-local space via world_to_ocean.

#include "res://shaders/includes/underwater.gdshaderinc"

uniform vec3 albedo : source_color = vec3(1.0, 0.55, 0.2);

varying vec3 v_ocean_position;
varying vec3 v_ocean_normal;

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ocean_position = ocean_point_from_world(world_position);
	v_ocean_normal = ocean_direction_from_world((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 view_dir = ocean_view_direction(INV_VIEW_MATRIX, VIEW);
	ALBEDO = shade_underwater_object(albedo, v_ocean_position, normalize(v_ocean_normal), view_dir);
}
